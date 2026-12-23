// The numbers of matching, read together from the Rules page (settings/settings_registry.dart), and the one SQL
// piece every match query shares: the category head start.
import 'package:serverpod/serverpod.dart';

import '../settings/settings_registry.dart';
import '../settings/settings_service.dart';

class MatchRules {
  const MatchRules({
    required this.answerBar,
    required this.answerSpread,
    required this.sellerBar,
    required this.alertBar,
    required this.alertsPerDay,
    required this.headStart,
    required this.besidePenalty,
    required this.wordShare,
  });

  final double answerBar;
  final double answerSpread;
  final double sellerBar;
  final double alertBar;
  final int alertsPerDay;
  final double headStart;
  final double besidePenalty;
  final double wordShare;

  static const _settings = SettingsService();

  static Future<MatchRules> load(Session session) async => MatchRules(
    answerBar: await _settings.decimal(session, SettingKeys.answerBar),
    answerSpread: await _settings.decimal(session, SettingKeys.answerSpread),
    sellerBar: await _settings.decimal(session, SettingKeys.sellerBar),
    alertBar: await _settings.decimal(session, SettingKeys.alertBar),
    alertsPerDay: await _settings.wholeNumber(
      session,
      SettingKeys.alertsPerDay,
    ),
    headStart: await _settings.decimal(session, SettingKeys.categoryHeadStart),
    besidePenalty: await _settings.decimal(session, SettingKeys.besidePenalty),
    wordShare: await _settings.decimal(session, SettingKeys.wordShare),
  );
}

/// The head start as SQL, for a query that compares a request's category with a thing's.
///
/// [requestTop] and [requestIsItem] are SQL for the request's side: the id of its top-level category (its own
/// id when it is one) and whether that category is an item category; either may be SQL for NULL when the
/// request has no category. [thing] is the alias of the thing's category row. The piece reads: plus @head when
/// the thing is in the request's top-level category, minus @head when it is the other kind of thing (an item
/// against a service or a request-only category, which are both things a student does for you).
String headStartSql({
  required String requestTop,
  required String requestIsItem,
  required String thing,
}) =>
    '(CASE WHEN $requestTop = COALESCE($thing.parent_id, $thing.id) '
    'THEN @head::double precision ELSE 0.0 END '
    "- CASE WHEN $requestIsItem <> ($thing.kind = 'item') "
    'THEN @head::double precision ELSE 0.0 END)';
