// The words the dashboards use for numbers and times (features/admin/data/admin_words.dart), checked one rule at a
// time.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_words.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 2, 14, 5);

  test('whole numbers get a comma every three digits, and a word its plural', () {
    expect(countWords(0), '0');
    expect(countWords(999), '999');
    expect(countWords(1000), '1,000');
    expect(countWords(1234567), '1,234,567');
    expect(plural(1, 'student'), '1 student');
    expect(plural(3, 'student'), '3 students');
    expect(plural(0, 'listing'), '0 listings');
  });

  test('bytes are said as people say them: bytes, KB, MB, GB', () {
    expect(bytesWords(0), '0 bytes');
    expect(bytesWords(1), '1 byte');
    expect(bytesWords(512), '512 bytes');
    expect(bytesWords(4096), '4.0 KB');
    expect(bytesWords(50646221), '48.3 MB');
    expect(bytesWords(18467201024), '17.2 GB');
  });

  test('a fraction is said as a percent; no figure yet says so', () {
    expect(percentWords(0), '0 %');
    expect(percentWords(0.02), '2 %');
    expect(percentWords(0.0213), '2.1 %');
    expect(percentWords(1), '100 %');
    expect(percentWords(null), 'no figure yet');
  });

  test('cents are said as dollars, with cents only when there are some', () {
    expect(dollarsFromCents(4000), r'$40');
    expect(dollarsFromCents(1250), r'$12.50');
    expect(dollarsFromCents(5), r'$0.05');
    expect(dollarsFromCents(123456), r'$1,234.56');
  });

  test('how long ago, and how long from now', () {
    expect(agoWords(now.subtract(const Duration(seconds: 10)), now), 'just now');
    expect(agoWords(now.subtract(const Duration(minutes: 1)), now), '1 minute ago');
    expect(agoWords(now.subtract(const Duration(minutes: 3)), now), '3 minutes ago');
    expect(agoWords(now.subtract(const Duration(hours: 2)), now), '2 hours ago');
    expect(agoWords(now.subtract(const Duration(days: 5)), now), '5 days ago');
    // A clock set back puts what happened ahead of it: it still reads "just now", never "in ..." (2026-12-21); a
    // moment that is truly to come (a certificate that runs out) is said by whenWords.
    expect(agoWords(now.add(const Duration(days: 88)), now), 'just now');
    expect(agoWords(now.add(const Duration(seconds: 5)), now), 'just now');
    expect(whenWords(now.add(const Duration(days: 88)), now), 'in 88 days');
    expect(whenWords(now.add(const Duration(seconds: 5)), now), 'in a moment');
  });

  test('the exact moment, for where it matters', () {
    expect(exactTime(DateTime(2026, 12, 2, 14, 5)), '2 Dec 2026, 2:05 PM');
    expect(exactTime(DateTime(2026, 1, 9, 0, 30)), '9 Jan 2026, 12:30 AM');
    expect(exactTime(DateTime(2026, 7, 4, 12)), '4 Jul 2026, 12:00 PM');
    // The exact time holds together: its spaces are non-breaking, so a narrow row never cuts the date in two.
    expect(
      agoWithExact(now.subtract(const Duration(minutes: 3)), now),
      '3 minutes ago (${unbroken('2 Dec 2026, 2:02 PM')})',
    );
    expect(unbroken('2 Dec 2026, 2:02 PM'), isNot(contains(' ')));
    expect(shortDay(DateTime(2026, 11, 19)), '19 Nov');
  });

  test('a sentence keeps its last two words together, so its last word never stands alone on a line', () {
    expect(keepLastTwo('waiting for your reply about Dorm Room Haircuts.'),
        'waiting for your reply about Dorm Room\u00A0Haircuts.');
    expect(keepLastTwo('Haircuts.'), 'Haircuts.');
    expect(keepLastTwo(''), '');
  });

  test('what a delete removes, as one line, with each kind in the right number', () {
    expect(purgeCountWords(const PurgeCount('listings', 3)), '3 listings');
    expect(purgeCountWords(const PurgeCount('students', 1)), '1 student');
    expect(purgeCountWords(const PurgeCount('notification settings', 1)), '1 notification setting');
    expect(
      purgeWords(const <PurgeCount>[
        PurgeCount('listings', 3),
        PurgeCount('conversations', 2),
        PurgeCount('messages', 14),
      ]),
      '3 listings, 2 conversations and 14 messages',
    );
    expect(purgeWords(const <PurgeCount>[PurgeCount('listings', 1)]), '1 listing');
    expect(purgeWords(const <PurgeCount>[]), 'nothing');
    expect(listInWords(const <String>['a', 'b']), 'a and b');
  });

  test("AWS's status words, alarm states and log actions are put in plain words", () {
    expect(statusChipWords('available'), 'Available');
    expect(statusChipWords('backing-up'), 'Backing up');
    expect(statusChipWords(''), 'Unknown');
    expect(alarmStateWords('OK'), 'OK');
    expect(alarmStateWords('ALARM'), 'In alarm');
    expect(alarmStateWords('INSUFFICIENT_DATA'), 'Not enough data yet');
    expect(auditActionWords('database.stop'), 'Stopped the database');
    expect(auditActionWords('student.delete'), 'Deleted a student');
    // An action this build does not know yet is shown as the server wrote it.
    expect(auditActionWords('something.new'), 'something.new');
  });

  test('every action the server writes to its log has words of its own', () {
    // Every action name the server writes: each `action:` given to the log in lcm_server/lib/src
    // (AdminAuditLog.record), majors_service.dart's six, which go through its own helper, and 'database.start', which
    // ops_service.dart keeps while the database is off. A new action there needs its line here and in
    // auditActionWords.
    const List<String> serverActions = <String>[
      'activity.reset',
      'auction.cancel',
      'category.add',
      'category.reopen',
      'category.reorder',
      'category.retire',
      'category.update',
      'college.add',
      'college.view',
      'database.snapshot',
      'database.start',
      'database.stop',
      'demo.clear',
      'demo.populate',
      'email.add_tester',
      'email.failed',
      'listing.delete',
      'listing.restore',
      'listing.unlist',
      'login.delete',
      'login.resend_verification',
      'major.add',
      'major.merge',
      'major.reopen',
      'major.reorder',
      'major.retire',
      'major.update',
      'matching.fill',
      'meal_dish.add',
      'meal_dish.off',
      'meal_dish.on',
      'meal_dish.reorder',
      'meal_dish.update',
      'rating.keep',
      'rating.remove',
      'rating.restore',
      'request.close',
      'request.delete',
      'service.approve',
      'service.delete',
      'service.reject',
      'service.restore',
      'service.unlist',
      'setting.change',
      'setting.reset',
      'staff.invite',
      'staff.invite_accept',
      'staff.invite_resend',
      'staff.invite_withdraw',
      'student.close',
      'student.delete',
      'student.reopen',
      'student.role',
    ];
    expect(
      <String>[
        for (final String action in serverActions)
          if (auditActionWords(action) == action) action,
      ],
      isEmpty,
      reason: "these would be headed by the code's own name",
    );
    expect(auditActionWords('rating.remove'), 'Removed a rating');
    expect(auditActionWords('rating.restore'), 'Restored a rating');
    expect(auditActionWords('rating.keep'), 'Kept a reported rating');
  });

  test('the build is up to date, behind, or unknown', () {
    SystemHealth health({String? deployed, String? latest}) => SystemHealth(
      serverStartedAt: now,
      databaseOk: true,
      keycloakOk: true,
      deployedCommit: deployed,
      latestCommit: latest,
    );
    expect(buildFreshness(health(deployed: 'abc', latest: 'abc')), BuildFreshness.upToDate);
    expect(buildFreshness(health(deployed: 'abc', latest: 'def')), BuildFreshness.newerOnGitHub);
    expect(buildFreshness(health(latest: 'def')), BuildFreshness.unknown);
    expect(buildFreshness(health(deployed: 'abc')), BuildFreshness.unknown);
    expect(freshnessWords(BuildFreshness.newerOnGitHub), 'A newer build is on GitHub');
    expect(shortCommit('4f1c2a9d7b3e8a6c5d0f9e1b2a3c4d5e6f708192'), '4f1c2a9');
  });

  test('a request that did not get through has a plain sentence, with no dash in it', () {
    for (final FailureReason reason in FailureReason.values) {
      final String sentence = sentenceForFailure(Failed(reason));
      expect(sentence, isNotEmpty);
      expect(sentence.contains('—'), isFalse, reason: sentence);
    }
  });

  test('a listing is priced, free or an auction', () {
    ListingRow row(AdminSaleKind sale, int? cents) => ListingRow(
      id: '1',
      title: 'Desk lamp',
      collegeId: '1',
      collegeName: 'Lander College',
      sellerId: '2',
      sellerUsername: 'covy',
      listed: true,
      sale: sale,
      priceCents: cents,
      conversations: 0,
      createdAt: now,
    );
    expect(priceWords(row(AdminSaleKind.priced, 1500)), r'$15');
    expect(priceWords(row(AdminSaleKind.free, null)), 'Free');
    expect(priceWords(row(AdminSaleKind.auction, null)), 'Auction');
  });
}
