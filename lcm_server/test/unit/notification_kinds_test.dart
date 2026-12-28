// The two tables every notice kind has a place in: the level an app needs to be sent it
// (lib/src/notifications/notice_levels.dart) and the Settings switch that covers it
// (lib/src/notifications/notification_groups.dart).
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/notifications/notice_levels.dart';
import 'package:lcm_server/src/notifications/notification_groups.dart';
import 'package:test/test.dart';

void main() {
  test('every kind but unknown is in exactly one switch\'s group', () {
    for (final kind in NotificationKind.values) {
      final groups = [
        for (final group in NotificationGroups.values)
          if (group.kinds.contains(kind)) group,
      ];
      if (kind == NotificationKind.unknown) {
        expect(groups, isEmpty, reason: kind.name);
        expect(NotificationGroups.of(kind), isNull);
      } else {
        expect(groups, hasLength(1), reason: kind.name);
        expect(NotificationGroups.of(kind), groups.single);
      }
    }
  });

  test('the 19 kinds from before export F are level 0; its six and unknown '
      'are level 1, the level of this version\'s app', () {
    final byLevel = <int, Set<NotificationKind>>{};
    for (final kind in NotificationKind.values) {
      (byLevel[NoticeLevels.of(kind)] ??= {}).add(kind);
    }
    expect(byLevel.keys.toSet(), {0, NoticeLevels.current});
    expect(byLevel[0], hasLength(19));
    expect(byLevel[1], {
      NotificationKind.bounty_settled,
      NotificationKind.staff_took_down,
      NotificationKind.staff_deleted,
      NotificationKind.request_expiring,
      NotificationKind.rating_report_kept,
      NotificationKind.rating_report_removed,
      NotificationKind.unknown,
    });
  });

  test('a word this version does not know reads as unknown', () {
    expect(
      NotificationKind.fromJson('a_kind_of_next_year'),
      NotificationKind.unknown,
    );
  });
}
