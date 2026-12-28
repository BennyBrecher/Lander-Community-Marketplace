// Reads and changes the marketplace rules listed in settings_registry.dart (developer dashboard, Rules page).
//
// Code that needs a rule asks here for a typed value: a whole number, a decimal, or a number of days. The values
// are read from the setting table and kept in memory for a short while, because some rules are read on every
// listing view. A change made here clears that memory at once, so the next request already uses the new value.
// Another server process would see it within [SettingsService.cacheLife]; production runs one.
import 'package:serverpod/serverpod.dart';

import '../admin/admin_audit_log.dart';
import '../generated/protocol.dart';
import '../shared/rule_failure.dart';
import 'settings_registry.dart';

class SettingsService {
  const SettingsService();

  static const _audit = AdminAuditLog();

  /// How long values read from the table are trusted before they are read again. Only a test changes it:
  /// Duration.zero switches the memory off.
  static Duration cacheLife = const Duration(seconds: 30);

  static Map<String, String>? _cached;
  static DateTime? _cachedAt;

  /// Counts the writes. A read that started before a write does not keep what it read: it may be the old value.
  static int _generation = 0;

  /// Forgets the values held in memory. A write calls it; a test calls it after the database was rolled back.
  static void forgetCached() {
    _generation++;
    _cached = null;
    _cachedAt = null;
  }

  // -------------------------------------------------------------------------------------------------------
  // Typed reads
  // -------------------------------------------------------------------------------------------------------

  Future<int> wholeNumber(Session session, String key) async =>
      (await _number(session, key)).toInt();

  Future<double> decimal(Session session, String key) async =>
      (await _number(session, key)).toDouble();

  Future<Duration> days(Session session, String key) async =>
      Duration(days: (await _number(session, key)).toInt());

  Future<num> _number(Session session, String key) async {
    final definition = settingDefinition(key);
    if (definition == null) {
      throw ArgumentError.value(key, 'key', 'Not a registered setting');
    }
    final stored = (await _values(session))[key];
    final parsed = stored == null ? null : _parse(definition, stored);
    // A value outside the limits can only come from a hand edit of the table; the default is safer than it.
    if (parsed == null || parsed < definition.min || parsed > definition.max) {
      return definition.defaultValue;
    }
    return parsed;
  }

  Future<Map<String, String>> _values(Session session) async {
    final held = _cached;
    final at = _cachedAt;
    if (held != null &&
        at != null &&
        DateTime.now().difference(at) < cacheLife) {
      return held;
    }
    final generation = _generation;
    final rows = await Setting.db.find(session);
    final values = {for (final row in rows) row.key: row.value};
    if (generation == _generation) {
      _cached = values;
      _cachedAt = DateTime.now();
    }
    return values;
  }

  // -------------------------------------------------------------------------------------------------------
  // The Rules page
  // -------------------------------------------------------------------------------------------------------

  /// Every registered rule with its value now.
  Future<List<SettingRow>> rows(Session session) async {
    final stored = {
      for (final row in await Setting.db.find(
        session,
        where: (t) => t.key.inSet({for (final d in settingsRegistry) d.key}),
      ))
        row.key: row,
    };
    final editors = <int>{
      for (final row in stored.values)
        if (row.updatedBy != null) row.updatedBy!,
    };
    final names = editors.isEmpty
        ? const <int, String>{}
        : {
            for (final s in await Student.db.find(
              session,
              where: (t) => t.id.inSet(editors),
            ))
              s.id!: s.username,
          };
    return [
      for (final definition in settingsRegistry)
        () {
          final row = stored[definition.key];
          final parsed = row == null ? null : _parse(definition, row.value);
          return SettingRow(
            key: definition.key,
            group: definition.group,
            label: definition.label,
            help: definition.help,
            kind: definition.kind,
            unit: definition.unit,
            value: parsed == null
                ? definition.format(definition.defaultValue)
                : definition.format(parsed),
            defaultValue: definition.format(definition.defaultValue),
            min: definition.min.toDouble(),
            max: definition.max.toDouble(),
            changed: row != null,
            updatedByUsername: row == null ? null : names[row.updatedBy],
            updatedAt: row?.updatedAt,
          );
        }(),
    ];
  }

  /// Changes one rule. [value] must be of the rule's kind and within its limits; it is refused otherwise, with
  /// the rule's key as the field so the page can mark the right box.
  Future<void> set(
    Session session, {
    required Student actor,
    required String key,
    required String value,
  }) async {
    final definition = _registered(key);
    final parsed = _parse(definition, value);
    if (parsed == null || parsed < definition.min || parsed > definition.max) {
      throw RuleFailure.invalid(
        key,
        '${definition.label} takes ${_kindWords(definition.kind)} from '
        '${definition.format(definition.min)} to '
        '${definition.format(definition.max)}.',
      );
    }
    final text = definition.format(parsed);
    await session.db.transaction((tx) async {
      final existing = await Setting.db.findFirstRow(
        session,
        where: (t) => t.key.equals(key),
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      final old = existing?.value ?? definition.format(definition.defaultValue);
      if (existing != null && existing.value == text) return;
      // One statement that inserts or updates, so two developers saving the same rule at once both land
      // (the later one wins) instead of one failing on the unique key.
      await Setting.db.upsertRow(
        session,
        Setting(
          key: key,
          value: text,
          updatedBy: actor.id,
          updatedAt: DateTime.now().toUtc(),
        ),
        conflictColumns: (t) => [t.key],
        updateColumns: (t) => [t.value, t.updatedBy, t.updatedAt],
        transaction: tx,
      );
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'setting.change',
        targetKind: 'setting',
        detail:
            'Changed "${definition.label}" ($key) from $old to $text '
            '${definition.unit}.',
      );
    });
    forgetCached();
  }

  /// Puts one rule back to its default.
  Future<void> reset(
    Session session, {
    required Student actor,
    required String key,
  }) async {
    final definition = _registered(key);
    await session.db.transaction((tx) async {
      final removed = await Setting.db.deleteWhere(
        session,
        where: (t) => t.key.equals(key),
        transaction: tx,
      );
      if (removed.isEmpty) return;
      final text = definition.format(definition.defaultValue);
      await _audit.record(
        session,
        tx: tx,
        actor: actor,
        action: 'setting.reset',
        targetKind: 'setting',
        detail:
            'Reset "${definition.label}" ($key) from ${removed.first.value} '
            'to its default, $text ${definition.unit}.',
      );
    });
    forgetCached();
  }

  // -------------------------------------------------------------------------------------------------------
  // Internal values: kept in the same table under keys the registry does not list, so the dashboard can
  // neither show nor change them.
  // -------------------------------------------------------------------------------------------------------

  /// The stored text of an internal value, or null when it was never set.
  Future<String?> internal(
    Session session,
    String key, {
    Transaction? tx,
  }) async {
    final row = await Setting.db.findFirstRow(
      session,
      where: (t) => t.key.equals(key),
      transaction: tx,
    );
    return row?.value;
  }

  /// Saves an internal value, replacing any earlier one.
  Future<void> setInternal(
    Session session,
    String key,
    String value, {
    Transaction? tx,
    int? updatedBy,
  }) async {
    assert(settingDefinition(key) == null, 'An internal key is not editable');
    await Setting.db.upsertRow(
      session,
      Setting(
        key: key,
        value: value,
        updatedBy: updatedBy,
        updatedAt: DateTime.now().toUtc(),
      ),
      conflictColumns: (t) => [t.key],
      updateColumns: (t) => [t.value, t.updatedBy, t.updatedAt],
      transaction: tx,
    );
  }

  // -------------------------------------------------------------------------------------------------------

  SettingDefinition _registered(String key) {
    final definition = settingDefinition(key.trim());
    if (definition == null) {
      throw RuleFailure.invalid('key', 'There is no rule by that name.');
    }
    return definition;
  }

  /// The number in [text] if it is of the rule's kind, or null. A whole number or a number of days takes no
  /// decimal point; a decimal takes either.
  static num? _parse(SettingDefinition definition, String text) {
    final clean = text.trim();
    if (clean.isEmpty || clean.length > 20) return null;
    if (definition.kind == SettingKind.decimal) {
      final value = double.tryParse(clean);
      return (value == null || !value.isFinite) ? null : value;
    }
    return int.tryParse(clean);
  }

  static String _kindWords(SettingKind kind) => switch (kind) {
    SettingKind.whole_number => 'a whole number',
    SettingKind.decimal => 'a number',
    SettingKind.days => 'a whole number of days',
  };
}
