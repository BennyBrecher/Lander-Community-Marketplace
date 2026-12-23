// Demo controls' Time of day, round 4 (2026-12-21): a quick choice lands on the most recent fitting moment at or
// before the base clock (the real time plus any jumps), and names that day; and a clock set back 12 hours never prints
// an age in the future anywhere the app says how long ago something was (notes, chats, notifications, listings, the
// dashboards).
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/util/words.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart' as bounties;
import 'package:lcm/features/listings/data/listing_words.dart' as listings;
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/notifications/presentation/notifications_screen.dart';
import 'package:lcm/features/settings/presentation/settings_screen.dart';

void main() {
  // Monday 21 December 2026 at 9:00 AM, and the days after it.
  DateTime on(int day, [int hour = 9]) => collegeInstant(2026, 12, day, hour);
  final PracticeTimeChoice lunch = practiceTimeChoices[1];
  final PracticeTimeChoice saturday = practiceTimeChoices[5];

  test('a meal choice lands on the last meal day whose time is not after the base clock, and names it', () {
    const List<String> names = <String>[
      '', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday', //
    ];
    // (base day, base hour, the day 12:10 PM lands on): Sunday 20 to Saturday 26 December.
    for (final (int day, int hour, int lands) in <(int, int, int)>[
      (20, 14, 20), (21, 14, 21), (22, 14, 22), (23, 14, 23), (24, 14, 24), (25, 14, 24), (26, 14, 24), //
      (20, 9, 17), (21, 9, 20), (22, 9, 21), (23, 9, 22), (24, 9, 23), (25, 9, 24), (26, 9, 24), //
    ]) {
      final DateTime base = on(day, hour);
      final CollegeWall at = collegeWall(practiceChoiceMoment(base, lunch));
      expect((at.day, at.hour, at.minute), (lands, 12, 10), reason: 'Dec $day at $hour');
      expect(practiceChoiceWords(base, lunch), '${names[at.weekday]} 12:10 PM, lunch: free, trade and wanted');
      expect(practiceChoiceMoment(base, lunch).isAfter(base), isFalse);
    }
    expect(practiceChoiceWords(on(21), saturday), 'Saturday, no meals');
    final CollegeWall sat = collegeWall(practiceChoiceMoment(on(21), saturday));
    expect((sat.day, sat.hour), (19, 12));
    final CollegeWall sameDay = collegeWall(practiceChoiceMoment(on(26, 13), saturday));
    expect((sameDay.day, sameDay.hour), (26, 12));
  });

  test('with the clock set back 12 hours, every age reads "just now", never one in the future', () {
    final DateTime now = on(21);
    final DateTime later = now.add(const Duration(hours: 12));
    expect(agoWords(later, now), 'just now');
    expect(bounties.postedAgo(later, now), 'just now');
    expect(listings.postedAgo(later, now), 'Posted just now');
    expect(chatTimeShort(later, now), 'Now');
    expect(chatTimeSpoken(later, now), 'just now');
    expect(notificationAge(later, now), 'just now');
  });
}
