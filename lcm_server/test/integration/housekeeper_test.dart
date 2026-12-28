// The hourly clean-up's timer and the order of its steps (shared/housekeeper.dart, export F, spec 3.1): the first
// run after a start only counts, a step deletes only once its own count was printed, the rule cleanup.deletes_on
// holds every run at counting (and so does anything stored for it but 1), steps 1 and 2 end a run when they fail
// and every later step stands alone, and the lines it prints. Each step has a test file of its own
// (cleanup_*_test.dart); here they run together. A file of its own, because a run looks at everything there is.
import 'dart:async';

import 'package:lcm_server/src/admin/activity_service.dart';
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/listings/listings_service.dart';
import 'package:lcm_server/src/notifications/notifications_service.dart';
import 'package:lcm_server/src/notifications/push_job_queue.dart';
import 'package:lcm_server/src/settings/settings_registry.dart';
import 'package:lcm_server/src/settings/settings_service.dart';
import 'package:lcm_server/src/shared/housekeeper.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'cleanup_support.dart';
import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

/// Steps that do no work: each notes that it was called, and how, and answers with a fixed count. One of them can
/// be made to fail.
class _NotedSteps extends HousekeeperSteps {
  _NotedSteps({this.failing, this.failuresLeft = 1 << 30, this.after});

  /// The step that throws, by the name it is printed under, and how many more times it does.
  final String? failing;
  int failuresLeft;

  /// Runs after a step was noted and before it answers.
  final FutureOr<void> Function(String step)? after;

  final List<String> called = [];

  /// For each of steps 3 to 9 that ran, in order: whether it was told to count only.
  final List<bool> toldToCount = [];
  int? warningDays;

  Future<int> _note(String step, int answer, {bool? counting}) async {
    called.add(step);
    if (counting != null) toldToCount.add(counting);
    await after?.call(step);
    if (step == failing && failuresLeft > 0) {
      failuresLeft--;
      throw StateError('This step is down.');
    }
    return answer;
  }

  @override
  Future<void> databaseExtras(Session session) =>
      _note('the database extras', 0);

  @override
  Future<void> lifetimeChart(Session session) => _note('the lifetime chart', 0);

  @override
  Future<int> expiryWarnings(
    Session session, {
    required int days,
    required bool countOnly,
  }) {
    warningDays = days;
    return _note('the expiry warnings', 1, counting: countOnly);
  }

  @override
  Future<int> requestIds(Session session, {required bool countOnly}) =>
      _note('request ids', 340, counting: countOnly);

  @override
  Future<int> listingViews(Session session, {required bool countOnly}) =>
      _note('listing views', 12, counting: countOnly);

  @override
  Future<int> listings(Session session, {required bool countOnly}) =>
      _note('listings', 2, counting: countOnly);

  @override
  Future<int> services(Session session, {required bool countOnly}) =>
      _note('services', 1, counting: countOnly);

  @override
  Future<int> meals(Session session, {required bool countOnly}) =>
      _note('old meals', 0, counting: countOnly);

  @override
  Future<int> chats(Session session, {required bool countOnly}) =>
      _note('deleted chats', 0, counting: countOnly);
}

/// The steps in the order a run takes them, by the names they are printed under. Chats come before listings,
/// services and meals: a chat is held while the thing it is about exists, so a count names the chats the next run
/// deletes, and not the ones that run frees by deleting their listing first.
const _order = [
  'the database extras',
  'the lifetime chart',
  'the expiry warnings',
  'request ids',
  'listing views',
  'deleted chats',
  'listings',
  'services',
  'old meals',
];

/// Steps 3 to 9, the ones that count and delete. Handed to a run as "each of these has printed a count since the
/// start", the way the timer has them after a first run in which nothing failed, so every step may delete.
final _everyStep = _order.sublist(2).toSet();

// The spec's own lines, letter for letter (reports/export-F/spec.md, 3.1).
const _started =
    'LCM housekeeper: started. First run in 90 seconds, then every 3600 '
    'seconds.';
const _runDone =
    'LCM housekeeper: run done. Deleted 2 listings, 1 service, 340 request '
    'ids, 12 views, 0 chats, 0 meals. Warned 1.';
const _firstRun =
    'LCM housekeeper: first run, count only. Would delete 2 listings, 1 '
    'service, 340 request ids, 12 views, 0 chats, 0 meals. Would warn 1.';
const _skipped = 'LCM housekeeper: the last run is still going, skipped.';
// Not in the spec, which names one count line: a later run held at counting by the rule is not a first run.
const _ruleAtZero =
    'LCM housekeeper: count only, the rule is at 0. Would delete 2 listings, '
    '1 service, 340 request ids, 12 views, 0 chats, 0 meals. Would warn 1.';

/// The line of a step that only counts while the others delete, because no count of it was printed since the
/// start: one for each of steps 3 to 9, with the number the noted steps answer.
const _lateLine = {
  'the expiry warnings':
      'LCM housekeeper: the expiry warnings had no count yet, so it only '
      'counted. Would warn 1.',
  'request ids':
      'LCM housekeeper: request ids had no count yet, so it only counted. '
      'Would delete 340 request ids.',
  'listing views':
      'LCM housekeeper: listing views had no count yet, so it only counted. '
      'Would delete 12 views.',
  'deleted chats':
      'LCM housekeeper: deleted chats had no count yet, so it only counted. '
      'Would delete 0 chats.',
  'listings':
      'LCM housekeeper: listings had no count yet, so it only counted. Would '
      'delete 2 listings.',
  'services':
      'LCM housekeeper: services had no count yet, so it only counted. Would '
      'delete 1 service.',
  'old meals':
      'LCM housekeeper: old meals had no count yet, so it only counted. '
      'Would delete 0 meals.',
};

/// [line], a run's line with what the noted steps answer, as it reads when [step] counts as nothing: the step
/// failed, or it only counted while the others deleted. Chats and meals answer 0 as it is.
String _without(String step, String line) => switch (step) {
  'the expiry warnings' =>
    line
        .replaceFirst('Warned 1.', 'Warned 0.')
        .replaceFirst('Would warn 1.', 'Would warn 0.'),
  'request ids' => line.replaceFirst('340 request', '0 request'),
  'listing views' => line.replaceFirst('12 views', '0 views'),
  'listings' => line.replaceFirst('2 listings', '0 listings'),
  'services' => line.replaceFirst('1 service', '0 services'),
  _ => line,
};

void main() {
  withServerpod(
    'Given the hourly clean-up',
    (sessionBuilder, endpoints) {
      const listings = ListingsService();
      const limit = Timeout(Duration(seconds: 90));
      final lines = HousekeeperLines();
      late Session session;
      late ChatTools chats;
      late TestStudent developer;
      late TestStudent seller;
      late TestStudent buyer;
      late Category serviceCategory;
      late Category requestCategory;
      late RecordingPushQueue queue;

      setUpAll(() async {
        session = sessionBuilder.build();
        chats = ChatTools(endpoints, session);
        await lander(session);
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        seller = await makeStudent(sessionBuilder);
        buyer = await makeStudent(sessionBuilder);
        serviceCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('tech-repair'),
        ))!;
        requestCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('rides'),
        ))!;
      });
      setUp(() async {
        resetRateLimits();
        restoreMarketClock();
        final now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        queue = RecordingPushQueue();
        NotificationsService.pushQueue = queue;
        // Both rules at their defaults, and whatever an earlier test of this file left due is taken by a real run,
        // so each test counts its own.
        for (final key in [
          SettingKeys.cleanupDeletesOn,
          SettingKeys.expiryWarningDays,
        ]) {
          await endpoints.admin.resetSetting(developer.calls, key);
        }
        Housekeeper.steps = const HousekeeperSteps();
        await Housekeeper.runOnce(
          session,
          firstSinceStart: false,
          counted: _everyStep,
        );
        lines.listen();
      });
      tearDown(() {
        Housekeeper.stop();
        Housekeeper.steps = const HousekeeperSteps();
        lines.stop();
      });
      tearDownAll(() {
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
        NotificationsService.pushQueue = PushNotConfigured();
        SettingsService.forgetCached();
      });

      String tag() => requestId().substring(0, 8);

      Future<void> setRule(String key, String value) async {
        final saved = await endpoints.admin.setSetting(
          developer.calls,
          key,
          value,
        );
        expect(saved.outcome.code, OutcomeCode.success);
      }

      /// A listing of the seller's that was taken down and is past its date. Returns its id and its title.
      Future<({int id, String title})> overdueListing() async {
        final title = 'Graphing calculator ${tag()}';
        final id = (await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(title: title),
          requestId(),
        )).listingId!;
        final down = await endpoints.listings.delistMyListing(seller.calls, id);
        expect(down.outcome.code, OutcomeCode.success);
        await Listing.db.updateWhere(
          session,
          columnValues: (t) => [
            t.deleteAfter(
              DateTime.now().toUtc().subtract(const Duration(seconds: 1)),
            ),
          ],
          where: (t) => t.id.equals(id),
        );
        return (id: id, title: title);
      }

      Future<bool> listingExists(int id) async =>
          await Listing.db.findById(session, id) != null;

      int said(String start) =>
          lines.said.where((line) => line.startsWith(start)).length;

      // -----------------------------------------------------------------------------------------------------
      // The order of the steps, and a step that fails (no real work: the steps only note that they ran)
      // -----------------------------------------------------------------------------------------------------

      test('FC50: when a run is not the first then its nine steps run in '
          'their order, each told to delete, and its line is the spec\'s, '
          'letter for letter', () async {
        final steps = _NotedSteps();
        Housekeeper.steps = steps;
        final run = await Housekeeper.runOnce(
          session,
          firstSinceStart: false,
          counted: _everyStep,
        );
        expect(steps.called, _order);
        expect(steps.toldToCount, List.filled(7, false));
        expect(run!.countOnly, isFalse);
        expect(run.failedSteps, isEmpty);
        expect(lines.said, [_runDone]);
        expect(lines.complained, isEmpty);
      });

      test('FC51: when a run is the first after a start then every step is '
          'told to count only, and its line is the spec\'s, letter for '
          'letter', () async {
        final steps = _NotedSteps();
        Housekeeper.steps = steps;
        final run = await Housekeeper.runOnce(
          session,
          firstSinceStart: true,
          counted: const {},
        );
        expect(steps.called, _order);
        expect(steps.toldToCount, List.filled(7, true));
        expect(run!.countOnly, isTrue);
        expect(lines.said, [_firstRun]);
      });

      test(
        'FC52: when the rule "The hourly clean-up deletes..." is at 0 '
        'then every run only counts and prints its counts, and at 1 again '
        'the next run deletes; the warning\'s days are the rule\'s',
        () async {
          await setRule(SettingKeys.cleanupDeletesOn, '0');
          await setRule(SettingKeys.expiryWarningDays, '5');
          var steps = _NotedSteps();
          Housekeeper.steps = steps;
          var run = await Housekeeper.runOnce(
            session,
            firstSinceStart: false,
            counted: _everyStep,
          );
          expect(steps.toldToCount, List.filled(7, true));
          expect(steps.warningDays, 5);
          expect(run!.countOnly, isTrue);
          expect(lines.said, [_ruleAtZero]);

          // The rule is read at the start of each run.
          await setRule(SettingKeys.cleanupDeletesOn, '1');
          steps = _NotedSteps();
          Housekeeper.steps = steps;
          run = await Housekeeper.runOnce(
            session,
            firstSinceStart: false,
            counted: _everyStep,
          );
          expect(steps.toldToCount, List.filled(7, false));
          expect(run!.countOnly, isFalse);
          expect(lines.said, [_ruleAtZero, _runDone]);
        },
      );

      for (final failing in _order.sublist(2)) {
        test('FC53: when "$failing" fails in the counting run then every '
            'other step still runs, the failure is printed as its type only '
            'and the count line counts that step as nothing; in the next run '
            'that step alone only counts, in a line of its own, and it '
            'deletes in the run after; a step that fails while it deletes is '
            'printed and counted as nothing too', () async {
          final steps = _NotedSteps(failing: failing, failuresLeft: 1);
          Housekeeper.steps = steps;
          final others = [
            for (final step in _order.sublist(2))
              if (step != failing) step,
          ];
          // The steps whose count was printed, kept from run to run the way the timer keeps them.
          final counted = <String>{};

          // Run 1, the first after a start: every step is told to count, and this one fails.
          var run = await Housekeeper.runOnce(
            session,
            firstSinceStart: true,
            counted: counted,
          );
          expect(steps.called, _order);
          expect(steps.toldToCount, List.filled(7, true));
          expect(run!.failedSteps, [failing]);
          expect(lines.complained, [
            'LCM housekeeper: $failing failed: StateError.',
          ]);
          expect(lines.said, [_without(failing, _firstRun)]);
          // Its count was not printed, so it is not among the steps that may delete next.
          expect(run.countedNow, others);
          counted.addAll(run.countedNow);

          // Run 2: the others delete; this step only counts, and its count is printed in a line of its own.
          steps.toldToCount.clear();
          run = await Housekeeper.runOnce(
            session,
            firstSinceStart: false,
            counted: counted,
          );
          expect(steps.toldToCount, [
            for (final step in _order.sublist(2)) step == failing,
          ]);
          expect(run!.countOnly, isFalse);
          expect(run.failedSteps, isEmpty);
          expect(lines.said.sublist(1), [
            _without(failing, _runDone),
            _lateLine[failing],
          ]);
          expect(run.lateLines, [_lateLine[failing]]);
          expect(run.countedNow, [failing]);
          counted.addAll(run.countedNow);

          // Run 3: every step has printed a count, and every step deletes.
          steps.toldToCount.clear();
          run = await Housekeeper.runOnce(
            session,
            firstSinceStart: false,
            counted: counted,
          );
          expect(steps.toldToCount, List.filled(7, false));
          expect(run!.countedNow, isEmpty);
          expect(lines.said.sublist(3), [_runDone]);

          // Run 4: the step fails while it deletes. The others still run, and the run's line has it as nothing.
          steps
            ..failuresLeft = 1
            ..called.clear();
          run = await Housekeeper.runOnce(
            session,
            firstSinceStart: false,
            counted: counted,
          );
          expect(steps.called, _order);
          expect(run!.failedSteps, [failing]);
          expect(lines.said.sublist(4), [_without(failing, _runDone)]);
          expect(
            lines.complained,
            List.filled(2, 'LCM housekeeper: $failing failed: StateError.'),
          );
        });
      }

      for (final failing in _order.sublist(0, 2)) {
        test('FC54: when "$failing" fails then the run ends there: no later '
            'step runs and no counts are printed', () async {
          final steps = _NotedSteps(failing: failing);
          Housekeeper.steps = steps;
          final run = await Housekeeper.runOnce(
            session,
            firstSinceStart: false,
            counted: _everyStep,
          );
          expect(run, isNull);
          expect(steps.called, _order.sublist(0, _order.indexOf(failing) + 1));
          expect(lines.complained, [
            'LCM housekeeper: $failing failed: StateError.',
          ]);
          expect(lines.said, isEmpty);
        });
      }

      test('FC55: when a real run did nothing then it prints nothing, and a '
          'count prints its line even when every count is 0: a whole run '
          'that counts, and one step that has no count yet', () async {
        // The real steps, with nothing due: setUp's run took what there was.
        final real = await Housekeeper.runOnce(
          session,
          firstSinceStart: false,
          counted: _everyStep,
        );
        expect(real!.counts.nothing, isTrue);
        expect(lines.said, isEmpty);
        final count = await Housekeeper.runOnce(
          session,
          firstSinceStart: true,
          counted: const {},
        );
        expect(count!.countOnly, isTrue);
        expect(lines.said, [
          'LCM housekeeper: first run, count only. Would delete 0 listings, '
              '0 services, 0 request ids, 0 views, 0 chats, 0 meals. Would '
              'warn 0.',
        ]);
        // One step has no count yet: its line is printed even at 0, and the steps that deleted nothing print none.
        final late = await Housekeeper.runOnce(
          session,
          firstSinceStart: false,
          counted: _everyStep.difference({'deleted chats'}),
        );
        expect(late!.countOnly, isFalse);
        expect(late.counts.nothing, isTrue);
        expect(lines.said.sublist(1), [
          'LCM housekeeper: deleted chats had no count yet, so it only '
              'counted. Would delete 0 chats.',
        ]);
        expect(lines.complained, isEmpty);
      });

      test('FC56: when one of each is counted then each word is in the '
          'singular', () {
        final counts = HousekeeperCounts()
          ..listings = 1
          ..services = 1
          ..requestIds = 1
          ..views = 1
          ..chats = 1
          ..meals = 1
          ..warned = 1;
        expect(
          HousekeeperRun(
            countOnly: false,
            firstSinceStart: false,
            counts: counts,
            failedSteps: const [],
          ).line,
          'LCM housekeeper: run done. Deleted 1 listing, 1 service, 1 request '
          'id, 1 view, 1 chat, 1 meal. Warned 1.',
        );
      });

      test('FC57: when the run is stopped on the way then it does no more '
          'steps and prints no line', () async {
        var stopped = false;
        final steps = _NotedSteps(
          after: (step) {
            if (step == 'listing views') stopped = true;
          },
        );
        Housekeeper.steps = steps;
        final run = await Housekeeper.runOnce(
          session,
          firstSinceStart: false,
          counted: _everyStep,
          stopped: () => stopped,
        );
        expect(run, isNull);
        expect(steps.called, _order.sublist(0, 5));
        expect(lines.said, isEmpty);
      });

      // -----------------------------------------------------------------------------------------------------
      // The real steps together
      // -----------------------------------------------------------------------------------------------------

      test(
        'FC58: when the first run after a start, and a run with the rule at '
        '0, find one thing of every kind then each prints what it would do '
        'and leaves every table as it was, and the run after deletes '
        'exactly that',
        () async {
          // A chat both students deleted, about a listing the 30-day delete already took.
          final up = (await endpoints.listings.createListing(
            seller.calls,
            fixedDraft(title: 'Desk ${tag()}'),
            requestId(),
          )).listingId!;
          final orphan = (await endpoints.chat.startConversation(
            buyer.calls,
            ConversationContextKind.listing,
            up,
            'Is the desk still there?',
            requestId(),
          )).conversationId!;
          await chats.say(seller, orphan, 'Sold it yesterday, sorry.');
          await endpoints.listings.delistMyListing(seller.calls, up);
          await Listing.db.updateWhere(
            session,
            columnValues: (t) => [
              t.deleteAfter(
                DateTime.now().toUtc().subtract(const Duration(seconds: 1)),
              ),
            ],
            where: (t) => t.id.equals(up),
          );
          expect(await listings.sweepUnlisted(session), 1);
          await chats.goneForBoth(orphan, buyer, seller);

          // Two listings past their date, one of them with a chat nobody deleted.
          final first = await overdueListing();
          final keptListing = (await endpoints.listings.createListing(
            seller.calls,
            fixedDraft(title: 'Lamp ${tag()}'),
            requestId(),
          )).listingId!;
          final keptChat = (await endpoints.chat.startConversation(
            buyer.calls,
            ConversationContextKind.listing,
            keptListing,
            'Does the lamp work?',
            requestId(),
          )).conversationId!;
          await endpoints.listings.delistMyListing(seller.calls, keptListing);
          await Listing.db.updateWhere(
            session,
            columnValues: (t) => [
              t.deleteAfter(
                DateTime.now().toUtc().subtract(const Duration(seconds: 1)),
              ),
            ],
            where: (t) => t.id.equals(keptListing),
          );
          // One service past its date.
          final service = await Service.db.insertRow(
            session,
            Service(
              collegeId: seller.row.collegeId,
              ownerId: seller.id,
              categoryId: serviceCategory.id!,
              name: 'Laptop fixes ${tag()}',
              description: 'Screens and batteries.',
              status: ServiceStatus.unlisted,
              unlistedAt: DateTime.now().toUtc().subtract(
                const Duration(days: 31),
              ),
              deleteAfter: DateTime.now().toUtc().subtract(
                const Duration(days: 1),
              ),
            ),
          );
          // Three request ids older than a day, and two views older than two days, of a listing that stays.
          for (var i = 0; i < 3; i++) {
            await IdempotencyRecord.db.insertRow(
              session,
              IdempotencyRecord(
                studentId: buyer.id,
                operation: 'test',
                requestId: requestId(),
                result: '{}',
                createdAt: DateTime.now().toUtc().subtract(
                  const Duration(days: 2),
                ),
              ),
            );
          }
          final stays = (await endpoints.listings.createListing(
            seller.calls,
            fixedDraft(title: 'Chair ${tag()}'),
            requestId(),
          )).listingId!;
          final today = DateTime.now().toUtc();
          for (final daysAgo in [5, 9]) {
            await ListingView.db.insertRow(
              session,
              ListingView(
                studentId: buyer.id,
                listingId: stays,
                viewedOn: DateTime.utc(
                  today.year,
                  today.month,
                  today.day - daysAgo,
                ),
              ),
            );
          }
          // One Looking For post that ends in two days.
          final post = await LookingForPost.db.insertRow(
            session,
            LookingForPost(
              collegeId: buyer.row.collegeId,
              requesterId: buyer.id,
              categoryId: requestCategory.id!,
              title: 'Ride home ${tag()}',
              details: 'Friday afternoon.',
              expiresAt: DateTime.now().toUtc().add(const Duration(days: 2)),
            ),
          );

          const counts =
              '2 listings, 1 service, 3 request ids, 2 views, 1 chat, 0 meals';
          // Steps 1 and 2 write what a start writes too; they have run, so a count changes nothing at all.
          await const ActivityService().settle(session);
          final before = await tableFingerprints(session);
          // The chat messages above queued pushes of their own; from here on a push is a warning's.
          queue.jobs.clear();

          // The first run after a start.
          final firstRun = await Housekeeper.runOnce(
            session,
            firstSinceStart: true,
            counted: const {},
          );
          expect(firstRun!.countOnly, isTrue);
          expect(lines.said, [
            'LCM housekeeper: first run, count only. Would delete $counts. '
                'Would warn 1.',
          ]);
          expect(await tableFingerprints(session), before);
          expect(queue.jobs, isEmpty);

          // A later run with the rule at 0.
          await setRule(SettingKeys.cleanupDeletesOn, '0');
          final ruled = await tableFingerprints(session);
          final held = await Housekeeper.runOnce(
            session,
            firstSinceStart: false,
            counted: _everyStep,
          );
          expect(held!.countOnly, isTrue);
          expect(
            lines.said.last,
            'LCM housekeeper: count only, the rule is at 0. Would delete '
            '$counts. Would warn 1.',
          );
          expect(await tableFingerprints(session), ruled);
          expect(queue.jobs, isEmpty);

          // At 1 again: the run that deletes, and exactly what was counted.
          await setRule(SettingKeys.cleanupDeletesOn, '1');
          final real = await Housekeeper.runOnce(
            session,
            firstSinceStart: false,
            counted: _everyStep,
          );
          expect(real!.countOnly, isFalse);
          expect(
            lines.said.last,
            'LCM housekeeper: run done. Deleted $counts. Warned 1.',
          );
          expect(lines.complained, isEmpty);
          expect(await listingExists(first.id), isFalse);
          expect(await listingExists(keptListing), isFalse);
          expect(await listingExists(stays), isTrue);
          expect(await Service.db.findById(session, service.id!), isNull);
          expect(
            await IdempotencyRecord.db.count(
              session,
              where: (t) => t.operation.equals('test'),
            ),
            0,
          );
          expect(await ListingView.db.count(session), 0);
          expect(await chats.exists(orphan), isFalse);
          // The chat nobody deleted outlives its listing.
          expect(await chats.exists(keptChat), isTrue);
          final warnings = await Notification.db.find(
            session,
            where: (t) =>
                t.kind.equals(NotificationKind.request_expiring) &
                t.subjectId.equals(post.id!),
          );
          expect(warnings, hasLength(1));
          expect([
            for (final job in queue.jobs) job.notificationId,
          ], contains(warnings.single.id));

          // Nothing left: the next run prints nothing.
          final printed = lines.said.length;
          await Housekeeper.runOnce(
            session,
            firstSinceStart: false,
            counted: _everyStep,
          );
          expect(lines.said, hasLength(printed));

          // No line holds a title, a name or a message.
          final all = [...lines.said, ...lines.complained].join('\n');
          for (final secret in [
            first.title,
            'Desk',
            'Lamp',
            'Laptop fixes',
            'Ride home',
            seller.row.username,
            buyer.row.username,
            'Sold it yesterday',
          ]) {
            expect(all, isNot(contains(secret)));
          }
        },
        timeout: limit,
      );

      test('FC63: when warning the owner of one post fails inside a run '
          'then the other owners are still warned, the later steps still '
          'run, and the failed post is printed by its id and the kind of '
          'error only', () async {
        Future<int> endingSoon(String title) async =>
            (await LookingForPost.db.insertRow(
              session,
              LookingForPost(
                collegeId: buyer.row.collegeId,
                requesterId: buyer.id,
                categoryId: requestCategory.id!,
                title: title,
                details: 'Friday afternoon.',
                expiresAt: DateTime.now().toUtc().add(const Duration(days: 1)),
              ),
            )).id!;
        final bad = await endingSoon('Ride to the airport ${tag()}');
        final good = await endingSoon('Ride home ${tag()}');
        final due = await overdueListing();
        await session.db.unsafeSimpleExecute('''
CREATE FUNCTION refuse_one_warning() RETURNS trigger AS \$\$
BEGIN
  IF NEW.subject_id = $bad THEN RAISE EXCEPTION 'refused'; END IF;
  RETURN NEW;
END \$\$ LANGUAGE plpgsql;
CREATE TRIGGER refuse_one_warning BEFORE INSERT ON notification
  FOR EACH ROW EXECUTE FUNCTION refuse_one_warning();
''');
        addTearDown(
          () => session.db.unsafeSimpleExecute(
            'DROP TRIGGER IF EXISTS refuse_one_warning ON notification; '
            'DROP FUNCTION IF EXISTS refuse_one_warning();',
          ),
        );

        final run = await Housekeeper.runOnce(
          session,
          firstSinceStart: false,
          counted: _everyStep,
        );
        expect(run!.counts.warned, 1);
        expect(run.counts.listings, 1);
        expect(run.failedSteps, isEmpty);
        expect(await listingExists(due.id), isFalse);
        expect(
          await Notification.db.count(
            session,
            where: (t) =>
                t.kind.equals(NotificationKind.request_expiring) &
                t.subjectId.equals(good),
          ),
          1,
        );
        expect(
          lines.complained.single,
          matches(
            RegExp(
              '^LCM housekeeper: the owner of Looking For post $bad was not '
              r'warned: \w+\.$',
            ),
          ),
        );
        expect(lines.complained.single, isNot(contains('airport')));
        // The post that failed is tidied away, so the next test's first run has nothing to warn about.
        await LookingForPost.db.deleteWhere(
          session,
          where: (t) => t.id.equals(bad),
        );
      });

      // -----------------------------------------------------------------------------------------------------
      // The timer
      // -----------------------------------------------------------------------------------------------------

      test('FC59: when the timer is started as the server starts it '
          'then it says so in the spec\'s words, once, however often it is '
          'started', () {
        Housekeeper.start(session.serverpod);
        Housekeeper.start(session.serverpod);
        expect(lines.said, [_started]);
        Housekeeper.stop();
      });

      test(
        'FC60: when the timer runs then its first run only counts, a later '
        'run deletes, a run that finds nothing prints nothing, nothing runs '
        'once it is stopped, and the first run after the next start only '
        'counts again',
        () async {
          void start() => Housekeeper.start(
            session.serverpod,
            first: const Duration(milliseconds: 50),
            every: const Duration(seconds: 1),
          );
          const counted = 'LCM housekeeper: first run, count only.';
          const deleted = 'LCM housekeeper: run done.';

          final first = await overdueListing();
          start();
          // A second start changes nothing: there is still one timer.
          start();
          await waitUntil(() => said(counted) == 1);
          expect(
            lines.said.last,
            '$counted Would delete 1 listing, 0 services, 0 request ids, 0 '
            'views, 0 chats, 0 meals. Would warn 0.',
          );
          expect(await listingExists(first.id), isTrue);

          // The next run, a second later, is the first that deletes.
          await waitFor(() async => !await listingExists(first.id));
          await waitUntil(() => said(deleted) == 1);
          expect(
            lines.said.last,
            '$deleted Deleted 1 listing, 0 services, 0 request ids, 0 views, '
            '0 chats, 0 meals. Warned 0.',
          );

          // Two more runs find nothing and print nothing.
          await Future<void>.delayed(const Duration(milliseconds: 2300));
          expect(said(deleted), 1);
          expect(said(counted), 1);
          expect(said('LCM housekeeper: started.'), 1);

          // Stopped: nothing runs.
          Housekeeper.stop();
          final second = await overdueListing();
          await Future<void>.delayed(const Duration(milliseconds: 1500));
          expect(await listingExists(second.id), isTrue);
          expect(said(deleted), 1);

          // Started again: the first run only counts again.
          start();
          await waitUntil(() => said(counted) == 2);
          expect(await listingExists(second.id), isTrue);
          await waitFor(() async => !await listingExists(second.id));
          // Nothing failed. (On a slow machine a run can still be going when the next is due, which is said.)
          expect(lines.complained.where((line) => line != _skipped), isEmpty);
        },
        timeout: limit,
      );

      test(
        'FC61: when a run is still going as the next one is due '
        'then the next one is skipped and says so, and there is never more '
        'than one run at a time',
        () async {
          final letGo = Completer<void>();
          var running = 0;
          var most = 0;
          final steps = _NotedSteps(
            after: (step) async {
              if (step != 'request ids') return;
              running++;
              most = running > most ? running : most;
              await letGo.future;
              running--;
            },
          );
          Housekeeper.steps = steps;
          Housekeeper.start(
            session.serverpod,
            first: const Duration(milliseconds: 20),
            every: const Duration(milliseconds: 50),
          );
          await waitUntil(() => lines.complained.length >= 3);
          expect(lines.complained.toSet(), {_skipped});
          expect(most, 1);
          letGo.complete();
          // The flag was cleared: a later run goes through.
          await waitUntil(
            () => steps.called.where((s) => s == 'deleted chats').length >= 2,
          );
          expect(most, 1);
        },
        timeout: limit,
      );

      test(
        'FC62: when the first run after a start ends at step 1 '
        'then the run after it is still the one that only counts, and the '
        'one after that deletes',
        () async {
          final steps = _NotedSteps(
            failing: 'the database extras',
            failuresLeft: 1,
          );
          Housekeeper.steps = steps;
          Housekeeper.start(
            session.serverpod,
            first: const Duration(milliseconds: 20),
            every: const Duration(milliseconds: 100),
          );
          await waitUntil(() => steps.toldToCount.length >= 14);
          Housekeeper.stop();
          expect(lines.complained.first, contains('the database extras'));
          // The second run counted (seven steps told to count), the third deleted.
          expect(steps.toldToCount.sublist(0, 14), [
            ...List.filled(7, true),
            ...List.filled(7, false),
          ]);
          expect(lines.said.sublist(1, 3), [_firstRun, _runDone]);
        },
        timeout: limit,
      );

      // -----------------------------------------------------------------------------------------------------
      // The mends after the server review: the counting gate of each step, the rule read strictly, and chats
      // before listings
      // -----------------------------------------------------------------------------------------------------

      test(
        'FC64: when a step failed in the counting run then the next run '
        'deletes with every other step and only counts with that one, in a '
        'line of its own, and the run after that deletes with it too; a '
        'count from before the last start is no count',
        () async {
          void start() => Housekeeper.start(
            session.serverpod,
            first: const Duration(milliseconds: 20),
            every: const Duration(milliseconds: 100),
          );
          // An earlier start, in which every step counted and then deleted.
          final earlier = _NotedSteps();
          Housekeeper.steps = earlier;
          start();
          await waitUntil(() => earlier.toldToCount.length >= 14);
          Housekeeper.stop();
          expect(earlier.toldToCount.sublist(7, 14), List.filled(7, false));

          final steps = _NotedSteps(failing: 'deleted chats', failuresLeft: 1);
          Housekeeper.steps = steps;
          lines.listen();
          start();
          await waitUntil(() => steps.toldToCount.length >= 21);
          Housekeeper.stop();

          // Run 1, the first after the start: every step counts; 'deleted chats' fails and prints no count.
          expect(steps.toldToCount.sublist(0, 7), List.filled(7, true));
          expect(
            lines.complained,
            contains('LCM housekeeper: deleted chats failed: StateError.'),
          );
          // Run 2: six steps have printed a count and delete; 'deleted chats' has not, and only counts.
          expect(steps.toldToCount.sublist(7, 14), [
            for (final step in _order.sublist(2)) step == 'deleted chats',
          ]);
          // Run 3: every step has printed a count since the start.
          expect(steps.toldToCount.sublist(14, 21), List.filled(7, false));
          // The first run's line stays the spec's, letter for letter (the failed step counts as nothing: 0 chats),
          // and so does the line of the steps that deleted in run 2. The late step's count follows it.
          expect(lines.said.sublist(1, 4), [
            _firstRun,
            _runDone,
            'LCM housekeeper: deleted chats had no count yet, so it only '
                'counted. Would delete 0 chats.',
          ]);
        },
        timeout: limit,
      );

      test(
        'FC65: when a step fails in every run then it never deletes and is '
        'printed as failed each time, and the other steps delete from the '
        'second run on',
        () async {
          final steps = _NotedSteps(failing: 'listings');
          Housekeeper.steps = steps;
          Housekeeper.start(
            session.serverpod,
            first: const Duration(milliseconds: 20),
            every: const Duration(milliseconds: 100),
          );
          await waitUntil(() => steps.toldToCount.length >= 21);
          Housekeeper.stop();

          final place = _order.sublist(2).indexOf('listings');
          for (final run in [0, 1, 2]) {
            final told = steps.toldToCount.sublist(run * 7, run * 7 + 7);
            // Never told to delete: it has printed no count since the start.
            expect(told[place], isTrue, reason: 'run ${run + 1}');
            expect(
              told..removeAt(place),
              List.filled(6, run == 0),
              reason: 'run ${run + 1}',
            );
          }
          // Once in each run. (On a slow machine a fourth run can have started before the timer was stopped.)
          expect(
            lines.complained.where(
              (line) => line == 'LCM housekeeper: listings failed: StateError.',
            ),
            hasLength(greaterThanOrEqualTo(3)),
          );
          // A step that failed has no count to print, in a line of its own or in the run's.
          expect(lines.said.sublist(1, 3), [
            _firstRun.replaceFirst('2 listings', '0 listings'),
            _runDone.replaceFirst('2 listings', '0 listings'),
          ]);
          expect(
            lines.said.where((line) => line.contains('had no count yet')),
            isEmpty,
          );
        },
        timeout: limit,
      );

      test(
        'FC66: when the text stored for the rule "The hourly clean-up '
        'deletes..." is anything but 1 then the run only counts, whatever a '
        'hand wrote into the table; with 1, or with no row, it deletes',
        () async {
          /// The rule's row as a hand would leave it: past the Rules page, which takes only 0 or 1.
          Future<void> writeByHand(String? value) async {
            await Setting.db.deleteWhere(
              session,
              where: (t) => t.key.equals(SettingKeys.cleanupDeletesOn),
            );
            if (value != null) {
              await Setting.db.insertRow(
                session,
                Setting(key: SettingKeys.cleanupDeletesOn, value: value),
              );
            }
            // The Rules page's memory of the table is not the hand's to clear; here it must not hide the row.
            SettingsService.forgetCached();
          }

          for (final text in ['off', 'false', '0.0', '1.0', '2', 'on', '']) {
            await writeByHand(text);
            final steps = _NotedSteps();
            Housekeeper.steps = steps;
            lines.listen();
            final run = await Housekeeper.runOnce(
              session,
              firstSinceStart: false,
              counted: _everyStep,
            );
            expect(
              steps.toldToCount,
              List.filled(7, true),
              reason: 'stored as "$text"',
            );
            expect(run!.countOnly, isTrue, reason: 'stored as "$text"');
            expect(lines.said, [_ruleAtZero], reason: 'stored as "$text"');
          }

          for (final text in ['1', null]) {
            await writeByHand(text);
            final steps = _NotedSteps();
            Housekeeper.steps = steps;
            lines.listen();
            final run = await Housekeeper.runOnce(
              session,
              firstSinceStart: false,
              counted: _everyStep,
            );
            expect(steps.toldToCount, List.filled(7, false), reason: '$text');
            expect(run!.countOnly, isFalse, reason: '$text');
            expect(lines.said, [_runDone], reason: '$text');
          }
        },
      );

      test(
        'FC70: when a chat both students deleted is about a listing past its '
        'date then the count and the run after it name the same things, the '
        'listing and no chat, and the chat goes on the run after that',
        () async {
          final listingId = (await endpoints.listings.createListing(
            seller.calls,
            fixedDraft(title: 'Bookshelf ${tag()}'),
            requestId(),
          )).listingId!;
          final chatId = (await endpoints.chat.startConversation(
            buyer.calls,
            ConversationContextKind.listing,
            listingId,
            'Is the bookshelf still there?',
            requestId(),
          )).conversationId!;
          await chats.say(seller, chatId, 'It went this morning, sorry.');
          await endpoints.listings.delistMyListing(seller.calls, listingId);
          await Listing.db.updateWhere(
            session,
            columnValues: (t) => [
              t.deleteAfter(
                DateTime.now().toUtc().subtract(const Duration(seconds: 1)),
              ),
            ],
            where: (t) => t.id.equals(listingId),
          );
          await chats.goneForBoth(chatId, buyer, seller);

          // The chat is held while its listing exists, and a count deletes no listing.
          const counts =
              '1 listing, 0 services, 0 request ids, 0 views, 0 chats, 0 meals';
          await Housekeeper.runOnce(
            session,
            firstSinceStart: true,
            counted: const {},
          );
          expect(lines.said, [
            'LCM housekeeper: first run, count only. Would delete $counts. '
                'Would warn 0.',
          ]);

          // The run that deletes looks at the chats before it deletes the listing: exactly what was counted.
          await Housekeeper.runOnce(
            session,
            firstSinceStart: false,
            counted: _everyStep,
          );
          expect(
            lines.said.last,
            'LCM housekeeper: run done. Deleted $counts. Warned 0.',
          );
          expect(await listingExists(listingId), isFalse);
          expect(await chats.exists(chatId), isTrue);

          // Nothing holds the chat any more: it goes an hour later, in a run that says so.
          await Housekeeper.runOnce(
            session,
            firstSinceStart: false,
            counted: _everyStep,
          );
          expect(
            lines.said.last,
            'LCM housekeeper: run done. Deleted 0 listings, 0 services, 0 '
            'request ids, 0 views, 1 chat, 0 meals. Warned 0.',
          );
          expect(await chats.exists(chatId), isFalse);
          expect(lines.complained, isEmpty);
        },
        timeout: limit,
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
