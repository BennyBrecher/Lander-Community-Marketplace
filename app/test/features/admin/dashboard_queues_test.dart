// The AWS page's Queues card (features/admin/presentation/dashboard_system.dart, QueuesCard), on a phone and in a
// laptop's window: both queues set up, neither set up, a queue AWS would not read, and jobs in a dead-letter queue.
// And the words the card uses (features/admin/data/admin_words.dart).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_words.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/auth/data/people.dart';

import '../../support/dashboard_driver.dart';
import '../../support/developer_entry.dart';
import '../../support/pump_app.dart';

/// The words of the fact row with [key]: its label and its value.
List<String?> factOf(WidgetTester tester, String key) => <String?>[
  for (final Element e
      in find.descendant(of: find.byKey(Key(key), skipOffstage: false), matching: find.byType(Text)).evaluate())
    (e.widget as Text).data,
];

/// The red sentences inside the Queues card.
Finder redLines() =>
    find.descendant(of: find.byKey(const Key('dash-queues'), skipOffstage: false), matching: find.byType(ErrorLine));

/// Brings the card into view on the phone (it is far down the AWS section).
Future<void> showQueuesOnPhone(WidgetTester tester) async {
  await openSection(tester, DashSection.aws);
  await scrollTo(tester, find.byKey(const Key('dash-queue-image')));
}

/// What every layout must show of the practice copy's two queues: the calm one and the one that needs a look.
void expectBothSetUp(WidgetTester tester) {
  expect(find.byKey(const Key('dash-queues'), skipOffstage: false), findsOneWidget);
  expect(find.text('Notification queue', skipOffstage: false), findsOneWidget);
  expect(find.text('Push alerts and the timed clean-up jobs.', skipOffstage: false), findsOneWidget);
  expect(find.text('Image queue', skipOffstage: false), findsOneWidget);
  expect(find.text('Photo resizing.', skipOffstage: false), findsOneWidget);

  // The calm queue: everything at zero, a green chip, nothing red.
  expect(chipWords(tester, 'dash-queue-notification-state'), 'OK');
  expect(
    tester.widget<DashChip>(find.byKey(const Key('dash-queue-notification-state'), skipOffstage: false)).tone,
    DashTone.good,
  );
  expect(factOf(tester, 'dash-queue-notification-waiting'), <String>['Waiting', '0']);
  expect(factOf(tester, 'dash-queue-notification-working'), <String>['Being worked on', '0']);
  expect(factOf(tester, 'dash-queue-notification-delayed'), <String>['Delayed', '0']);
  expect(factOf(tester, 'dash-queue-notification-oldest'), <String>['Oldest waiting job', 'Nothing is waiting']);
  expect(factOf(tester, 'dash-queue-notification-failed'), <String>['In its dead-letter queue', '0 jobs']);
  expect(find.byKey(const Key('dash-queue-notification-failed-warning'), skipOffstage: false), findsNothing);

  // The busy one: jobs waiting, the oldest some seconds old, and one that failed five times.
  expect(chipWords(tester, 'dash-queue-image-state'), 'Needs a look');
  expect(
    tester.widget<DashChip>(find.byKey(const Key('dash-queue-image-state'), skipOffstage: false)).tone,
    DashTone.bad,
  );
  expect(factOf(tester, 'dash-queue-image-waiting'), <String>['Waiting', '3']);
  expect(factOf(tester, 'dash-queue-image-working'), <String>['Being worked on', '1']);
  expect(factOf(tester, 'dash-queue-image-delayed'), <String>['Delayed', '0']);
  expect(factOf(tester, 'dash-queue-image-oldest'), <String>['Oldest waiting job', '42 seconds']);
  expect(factOf(tester, 'dash-queue-image-failed'), <String>['In its dead-letter queue', '1 job']);
  expect(
    tester.widget<ErrorLine>(find.byKey(const Key('dash-queue-image-failed-warning'), skipOffstage: false)).message,
    'This job failed five times and needs a look.',
  );
  expect(redLines(), findsOneWidget, reason: 'only the warning is red');
  expect(find.byKey(const Key('dash-queue-notification-off'), skipOffstage: false), findsNothing);
  expect(find.byKey(const Key('dash-queue-image-off'), skipOffstage: false), findsNothing);
}

/// Neither queue exists yet (the live site until the photos update): one quiet line each, and nothing red.
void expectNeitherSetUp(WidgetTester tester) {
  for (final String queue in <String>['notification', 'image']) {
    expect(chipWords(tester, 'dash-queue-$queue-state'), 'Not set up yet', reason: queue);
    expect(
      tester.widget<DashChip>(find.byKey(Key('dash-queue-$queue-state'), skipOffstage: false)).tone,
      DashTone.quiet,
      reason: queue,
    );
    expect(
      tester.widget<DashQuiet>(find.byKey(Key('dash-queue-$queue-off'), skipOffstage: false)).text,
      'Not set up yet. This queue is created with the photos update. Nothing is wrong.',
      reason: queue,
    );
    for (final String fact in <String>['waiting', 'working', 'delayed', 'oldest', 'failed']) {
      expect(find.byKey(Key('dash-queue-$queue-$fact'), skipOffstage: false), findsNothing, reason: '$queue $fact');
    }
  }
  expect(find.text('Notification queue', skipOffstage: false), findsOneWidget);
  expect(find.text('Image queue', skipOffstage: false), findsOneWidget);
  expect(redLines(), findsNothing, reason: 'not set up is calm, not an error');
}

/// AWS would not read the image queue: its sentence is shown as the page's other failed parts are, with no figures
/// that would read as "nothing waiting". The other queue is untouched.
void expectAProblem(WidgetTester tester, String sentence) {
  expect(chipWords(tester, 'dash-queue-image-state'), 'Not read');
  expect(
    tester.widget<ErrorLine>(find.byKey(const Key('dash-queue-image-error'), skipOffstage: false)).message,
    sentence,
  );
  for (final String fact in <String>['waiting', 'working', 'delayed', 'oldest']) {
    expect(find.byKey(Key('dash-queue-image-$fact'), skipOffstage: false), findsNothing, reason: fact);
  }
  expect(factOf(tester, 'dash-queue-image-failed'), <String>['In its dead-letter queue', 'No reading']);
  expect(find.byKey(const Key('dash-queue-image-failed-warning'), skipOffstage: false), findsNothing);
  expect(chipWords(tester, 'dash-queue-notification-state'), 'OK');
  expect(factOf(tester, 'dash-queue-notification-waiting'), <String>['Waiting', '0']);
}

void main() {
  const String refused = 'AWS refused this reading.';

  group('the words', () {
    test('a wait is said in whole units', () {
      expect(waitWords(0), '0 seconds');
      expect(waitWords(1), '1 second');
      expect(waitWords(42), '42 seconds');
      expect(waitWords(60), '1 minute');
      expect(waitWords(185), '3 minutes');
      expect(waitWords(7200), '2 hours');
      expect(waitWords(5 * 86400 + 9), '5 days');
    });

    test('the oldest job: its age, or why there is none', () {
      expect(oldestJobWords(const QueueFigures(key: 'image', configured: true, waiting: 2, oldestAgeSeconds: 90)), '1 minute');
      expect(oldestJobWords(const QueueFigures(key: 'image', configured: true)), 'Nothing is waiting');
      expect(oldestJobWords(const QueueFigures(key: 'image', configured: true, waiting: 2)), 'No reading yet');
    });

    test('names, what each carries, the chip and the warning', () {
      expect(queueNameWords('notification'), 'Notification queue');
      expect(queueNameWords('image'), 'Image queue');
      expect(queueNameWords('video_clip'), 'Video clip queue', reason: 'a queue the app does not know yet');
      expect(queueCarriesWords('notification'), 'Push alerts and the timed clean-up jobs.');
      expect(queueCarriesWords('image'), 'Photo resizing.');
      expect(queueStateWords(const QueueFigures(key: 'image', configured: false)), 'Not set up yet');
      expect(queueStateWords(const QueueFigures(key: 'image', configured: true)), 'OK');
      expect(queueStateWords(const QueueFigures(key: 'image', configured: true, deadLetterWaiting: 2)), 'Needs a look');
      expect(queueStateWords(const QueueFigures(key: 'image', configured: true, problem: refused)), 'Not read');
      expect(failedJobsWords(1), 'This job failed five times and needs a look.');
      expect(failedJobsWords(4), 'These jobs failed five times and need a look.');
    });
  });

  group('on a phone', () {
    testOnPhone('both queues set up: the calm one and the one with a job in its dead-letter queue', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await showQueuesOnPhone(tester);
      expectBothSetUp(tester);
      // The card sits with the other AWS cards, before the cost.
      expect(find.byKey(const Key('dash-storage'), skipOffstage: false), findsOneWidget);
      expect(find.byKey(const Key('dash-cost'), skipOffstage: false), findsOneWidget);
    });

    testOnPhone('neither queue set up: one quiet line each, nothing red', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow);
      demoApi(tester).queuesSetUp = false;
      await openDeveloperEntry(tester);
      await showQueuesOnPhone(tester);
      expectNeitherSetUp(tester);
    });

    testOnPhone("a queue AWS would not read shows the server's sentence, and no made-up zeros", (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow);
      demoApi(tester).queueProblem = refused;
      await openDeveloperEntry(tester);
      await showQueuesOnPhone(tester);
      expectAProblem(tester, refused);
    });

    testOnPhone('only the dead-letter queue unread: the queue keeps its figures, and the sentence says which part', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow);
      demoApi(tester).queueProblem = '${deadLetterProblemLead}AWS did not answer in time.';
      await openDeveloperEntry(tester);
      await showQueuesOnPhone(tester);
      expect(
        tester.widget<ErrorLine>(find.byKey(const Key('dash-queue-image-error'), skipOffstage: false)).message,
        'Its dead-letter queue: AWS did not answer in time.',
      );
      expect(factOf(tester, 'dash-queue-image-waiting'), <String>['Waiting', '3']);
      expect(factOf(tester, 'dash-queue-image-oldest'), <String>['Oldest waiting job', '42 seconds']);
      expect(factOf(tester, 'dash-queue-image-failed'), <String>['In its dead-letter queue', 'No reading']);
    });
  });

  group("in a laptop's window", () {
    testOnDesktop('the AWS page has a Queues panel with both queues', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.aws);
      expectBothSetUp(tester);
      // A panel of its own, titled without the page's name.
      expect(
        find.descendant(of: find.byKey(const Key('dash-queues'), skipOffstage: false), matching: find.text('Queues')),
        findsOneWidget,
      );
      expect(find.text('AWS · Queues', skipOffstage: false), findsNothing);
    });

    testOnDesktop('neither queue set up: one quiet line each, nothing red', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow);
      demoApi(tester).queuesSetUp = false;
      await useWindow(tester, laptopWindow);
      await openDeveloperEntry(tester);
      await go(tester, DeskSection.aws);
      expectNeitherSetUp(tester);
    });

    testOnDesktop("a queue AWS would not read shows the server's sentence, and no made-up zeros", (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow);
      demoApi(tester).queueProblem = refused;
      await useWindow(tester, laptopWindow);
      await openDeveloperEntry(tester);
      await go(tester, DeskSection.aws);
      expectAProblem(tester, refused);
    });

    testOnDesktop('a server with no AWS settings shows the one calm panel, and no Queues panel', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow);
      demoApi(tester).awsConfigured = false;
      await useWindow(tester, laptopWindow);
      await openDeveloperEntry(tester);
      await go(tester, DeskSection.aws);
      expect(find.byKey(const Key('dash-aws-off')), findsOneWidget);
      expect(find.byKey(const Key('dash-queues'), skipOffstage: false), findsNothing);
    });
  });
}
