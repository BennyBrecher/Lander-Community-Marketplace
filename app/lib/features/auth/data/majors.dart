// The majors a student can pick at sign-up and on Account, and a seller can tick on a listing.
//
// The list is data: developers change it on the dashboard's Majors page, and every screen reads it through
// [majorCatalogProvider] (major_providers.dart). [builtInMajors] is the app's own copy of the list the server starts
// with (lcm_server/lib/src/accounts/major_seed.dart; a test holds the two equal). It stands in until the server's
// list has arrived and when it does not, and it is what the practice copy starts from.
//
// Students and listings carry a major's NAME. So a major remembers the names it had before, and [MajorCatalog] tells
// what a name kept from earlier (a sign-up left half done, an account saved on a phone) is called now.
import 'package:flutter/foundation.dart';

/// One major: its name now, the names it had before, and whether it was retired (not offered any more, though whoever
/// has it keeps it).
@immutable
class Major {
  const Major(this.name, {this.formerNames = const <String>[], this.retired = false});

  final String name;
  final List<String> formerNames;
  final bool retired;

  @override
  bool operator ==(Object other) =>
      other is Major &&
      other.name == name &&
      listEquals(other.formerNames, formerNames) &&
      other.retired == retired;

  @override
  int get hashCode => Object.hash(name, Object.hashAll(formerNames), retired);
}

const List<Major> builtInMajors = <Major>[
  Major('Accounting'),
  Major('Biology'),
  Major('Computer Science'),
  Major('Education'),
  Major('Finance'),
  Major('Management/Marketing', formerNames: <String>['Business Management', 'Marketing']),
  Major('Mathematics'),
  Major('Political Science'),
  Major('Psychology'),
];

/// The server's sentences for a name that is not on the list, on a student and on a listing
/// (lcm_server/lib/src/accounts/majors_service.dart).
const String majorNotOnTheListWords = 'That major is not on the list. Pick one from the list.';
const String pickMajorsFromTheListWords = 'Pick majors from the list.';

/// The list of majors as the app holds it, in the order they are offered, retired ones included.
@immutable
class MajorCatalog {
  const MajorCatalog(this.majors);

  static const MajorCatalog builtIn = MajorCatalog(builtInMajors);

  final List<Major> majors;

  /// The names offered, in order.
  List<String> get open => <String>[
        for (final Major m in majors)
          if (!m.retired) m.name,
      ];

  bool offers(String name) => majors.any((Major m) => !m.retired && m.name == name);

  /// What [name] is called now: itself while a major has it, the new name of the major that had it before, and itself
  /// again for a name no major knows.
  String nowCalled(String name) {
    if (majors.any((Major m) => m.name == name)) return name;
    for (final Major m in majors) {
      if (m.formerNames.contains(name)) return m.name;
    }
    return name;
  }

  /// [names] as they are called now, each once, in the same order. The very same list when nothing changes.
  List<String> allNowCalled(List<String> names) {
    final List<String> now = <String>{for (final String n in names) nowCalled(n)}.toList();
    return listEquals(now, names) ? names : now;
  }

  /// The name a student's or a listing's [name] is saved under, by the server's rule: the name an open major has now.
  /// A name that is not on offer is kept only when it is one of [saved], the names already there. Null: refused.
  String? settled(String name, {Iterable<String> saved = const <String>[]}) {
    final String now = nowCalled(name);
    if (offers(now)) return now;
    return saved.contains(name) ? name : null;
  }

  @override
  bool operator ==(Object other) => other is MajorCatalog && listEquals(other.majors, majors);

  @override
  int get hashCode => Object.hashAll(majors);
}
