// The PRACTICE copy's list of majors: the built-in list, kept in memory and changeable while the app runs, so the
// practice dashboard's Majors page can add, rename, move, retire, bring back and merge majors, and sign-up, Account,
// the listing form and Home follow at once. Closing the app puts it back.
//
// It follows the server's rules (lcm_server/lib/src/accounts/majors_service.dart) and refuses in its sentences:
// - a name is 2 to 60 characters with a letter or a digit, and no two majors share one, capitals ignored;
// - a rename and a merge keep the old names as former names; a name in use is nobody's former name;
// - a move names every major exactly once, retired ones included;
// - the last open major is neither retired nor merged away, and nothing is merged into a retired one.
//
// NOTHING IS REWRITTEN. The server gives every student and listing the new name; here the old name is translated
// where it is READ (session.dart, listings_providers.dart). So a rename never reaches an account saved on the phone,
// which outlives this list: what is written there is the name the list has when the app opens ([nameToKeep]).
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'majors.dart';

/// The longest a major's name may be (the server's limit).
const int majorNameMaxLength = 60;

/// One major of the practice list, with an id that stays when its name changes.
@immutable
class PracticeMajor {
  const PracticeMajor({required this.id, required this.major, this.startName});

  final String id;
  final Major major;

  /// Its name when the app opened, or null for one added since.
  final String? startName;

  String get name => major.name;

  PracticeMajor _with({String? name, List<String>? formerNames, bool? retired}) => PracticeMajor(
        id: id,
        startName: startName,
        major: Major(
          name ?? major.name,
          formerNames: formerNames ?? major.formerNames,
          retired: retired ?? major.retired,
        ),
      );
}

/// What one change came to: done, with the id of the major it touched, or refused with the server's sentence and the
/// name of the entry at fault ("name", "ids", "intoId"; null when the action itself is not allowed).
@immutable
class MajorChange {
  const MajorChange.done([this.id])
      : sentence = null,
        field = null;

  const MajorChange.refused(String this.sentence, {this.field}) : id = null;

  final String? id;
  final String? sentence;
  final String? field;

  bool get done => sentence == null;
}

class DemoMajorStore extends Notifier<List<PracticeMajor>> {
  int _added = 0;

  @override
  List<PracticeMajor> build() => List<PracticeMajor>.unmodifiable(<PracticeMajor>[
        for (int i = 0; i < builtInMajors.length; i++)
          PracticeMajor(id: '${i + 1}', major: builtInMajors[i], startName: builtInMajors[i].name),
      ]);

  /// Adds a major, last on the list.
  MajorChange add(String name) {
    final String clean = _clean(name);
    final MajorChange? no = _badName(clean, among: state);
    if (no != null) return no;
    final String id = '${builtInMajors.length + (_added += 1)}';
    _set(<PracticeMajor>[..._forgetFormer(clean), PracticeMajor(id: id, major: Major(clean))]);
    return MajorChange.done(id);
  }

  /// Renames the major [id]. Its old name joins its former names.
  MajorChange rename(String id, String name) {
    final PracticeMajor? row = byId(id);
    if (row == null) return _noSuch;
    final String clean = _clean(name);
    final MajorChange? no = _badName(clean, among: state.where((PracticeMajor m) => m.id != id));
    if (no != null) return no;
    if (row.name == clean) return MajorChange.done(id);
    _set(<PracticeMajor>[
      for (final PracticeMajor m in _forgetFormer(clean))
        if (m.id == id)
          m._with(name: clean, formerNames: _joined(<String>[...row.major.formerNames, row.name], clean))
        else
          m,
    ]);
    return MajorChange.done(id);
  }

  /// Puts the list in the order of [ids], which must name every major once, retired ones included.
  MajorChange reorder(List<String> ids) {
    if (ids.length != state.length || !ids.toSet().containsAll(state.map((PracticeMajor m) => m.id))) {
      return const MajorChange.refused(
        'The list must name every major exactly once. Reload the page and try again.',
        field: 'ids',
      );
    }
    _set(<PracticeMajor>[for (final String id in ids) byId(id)!]);
    return const MajorChange.done();
  }

  /// Retires the major [id] (nobody new may pick it, whoever has it keeps it), or offers it again.
  MajorChange setRetired(String id, {required bool retired}) {
    final PracticeMajor? row = byId(id);
    if (row == null) return _noSuch;
    if (row.major.retired == retired) return MajorChange.done(id);
    if (retired && _isLastOpen(row)) {
      return const MajorChange.refused('This is the last open major. Add or reopen another before retiring it.');
    }
    _set(<PracticeMajor>[
      for (final PracticeMajor m in state)
        if (m.id == id) m._with(retired: retired) else m,
    ]);
    return MajorChange.done(id);
  }

  /// Merges the major [id] into [intoId], which takes over its name and its former names. The major [id] leaves the
  /// list for good.
  MajorChange merge(String id, {required String intoId}) {
    final PracticeMajor? from = byId(id);
    final PracticeMajor? into = byId(intoId);
    if (from == null || into == null) return _noSuch;
    if (id == intoId) {
      return const MajorChange.refused('A major cannot be merged into itself. Pick another one.', field: 'intoId');
    }
    if (_isLastOpen(from)) {
      return const MajorChange.refused('This is the last open major. Add or reopen another before merging it.');
    }
    if (into.major.retired) {
      return MajorChange.refused(
        '"${into.name}" is retired. Bring it back first, or pick another one.',
        field: 'intoId',
      );
    }
    final List<String> former =
        _joined(<String>[...into.major.formerNames, ...from.major.formerNames, from.name], into.name);
    _set(<PracticeMajor>[
      for (final PracticeMajor m in state)
        if (m.id == intoId) m._with(formerNames: former) else if (m.id != id) m,
    ]);
    return MajorChange.done(intoId);
  }

  PracticeMajor? byId(String id) {
    for (final PracticeMajor m in state) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// The name to write on the phone for someone who picks [name] now: the one that major has when the app opens, since
  /// the list starts again there. A major added since has only its own name.
  String nameToKeep(String name) {
    for (final PracticeMajor m in state) {
      if (m.name == name) return m.startName ?? name;
    }
    return name;
  }

  // ─── The rules ──────────────────────────────────────────────────────────────────────────────────────────────────

  static const MajorChange _noSuch = MajorChange.refused('No such major.');

  static String _clean(String name) => name.replaceAll(RegExp(r'[\s\x00-\x1F]+'), ' ').trim();

  static MajorChange? _badName(String clean, {required Iterable<PracticeMajor> among}) {
    if (clean.length < 2 || clean.length > majorNameMaxLength) {
      return const MajorChange.refused('A major name is 2 to $majorNameMaxLength characters.', field: 'name');
    }
    if (!clean.contains(RegExp(r'[\p{L}\p{N}]', unicode: true))) {
      return const MajorChange.refused('A major name needs a letter or a digit.', field: 'name');
    }
    if (among.any((PracticeMajor m) => m.name.toLowerCase() == clean.toLowerCase())) {
      return const MajorChange.refused('A major already has that name.', field: 'name');
    }
    return null;
  }

  bool _isLastOpen(PracticeMajor row) =>
      !row.major.retired && !state.any((PracticeMajor m) => m.id != row.id && !m.major.retired);

  /// Former names, each once, without the name in use.
  static List<String> _joined(List<String> names, String current) => <String>[
        for (final String n in <String>{...names})
          if (n != current) n,
      ];

  /// The list with [name] taken off every major's former names: it belongs to one major from now on.
  List<PracticeMajor> _forgetFormer(String name) => <PracticeMajor>[
        for (final PracticeMajor m in state)
          m._with(
            formerNames: <String>[
              for (final String f in m.major.formerNames)
                if (f.toLowerCase() != name.toLowerCase()) f,
            ],
          ),
      ];

  void _set(List<PracticeMajor> next) => state = List<PracticeMajor>.unmodifiable(next);
}

final NotifierProvider<DemoMajorStore, List<PracticeMajor>> demoMajorStoreProvider =
    NotifierProvider<DemoMajorStore, List<PracticeMajor>>(DemoMajorStore.new);

/// The majors people picked on Account since the app opened, by account id, as they were called then. An account made
/// on the phone keeps its pick there too; a made-up person is written in the code, so theirs lasts until the app
/// closes.
class PracticeMajorPicks extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => const <String, String>{};

  void picked(String accountId, String major) =>
      state = Map<String, String>.unmodifiable(<String, String>{...state, accountId: major});
}

final NotifierProvider<PracticeMajorPicks, Map<String, String>> practiceMajorPicksProvider =
    NotifierProvider<PracticeMajorPicks, Map<String, String>>(PracticeMajorPicks.new);
