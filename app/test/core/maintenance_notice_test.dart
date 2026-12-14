// Widget tests for the maintenance notice (core/widgets/maintenance_notice.dart) with a pretend status call: when it
// shows (a failed request AND the status call says LCM is paused), when it does not (one failed request while all is
// well), "Check again", the gentle re-check, going away by itself, and the page moving down under it. Also which
// failures the outcome mapping reports (core/backend/server_outcome.dart). No feature is involved.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/server_outcome.dart';
import 'package:lcm/core/backend/server_trouble.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/widgets/maintenance_notice.dart';
import 'package:lcm_client/lcm_client.dart' as api;

/// The status call, played by the test: it answers by [paused] and [unreachable], and counts how often it was asked.
class _Status {
  /// The server answers, and says it cannot reach its database.
  bool paused = false;

  /// The call itself cannot be made.
  bool unreachable = false;
  int asked = 0;

  Future<LcmReach> check() async {
    asked += 1;
    return unreachable ? LcmReach.unreachable : (paused ? LcmReach.paused : LcmReach.fine);
  }
}

/// The page under the notice: it shows the top inset it was given, so a test can see the strip push it down.
class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) =>
      Text('page top inset ${MediaQuery.paddingOf(context).top.round()}', key: const Key('page'));
}

Future<void> _pump(
  WidgetTester tester,
  _Status status, {
  bool watching = true,
  bool checkOnStart = false,
  Listenable? changes,
  VoidCallback? onOpenStatus,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(size: Size(440, 956), padding: EdgeInsets.only(top: 62)),
        child: MaintenanceNoticeHost(
          watching: watching,
          check: status.check,
          onOpenStatus: onOpenStatus ?? () {},
          checkOnStart: checkOnStart,
          changes: changes,
          child: const _Page(),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// A request that failed because LCM did not answer, as the outcome mapping reports it.
Future<void> _aRequestFails(WidgetTester tester) async {
  ServerTrouble.report(FailureReason.serviceDown);
  await tester.pump();
  await tester.pump();
}

Finder get _notice => find.byKey(const Key('maintenance-notice'));

void main() {
  testWidgets('nothing shows until a request fails, and one failed request while all is well shows nothing', (
    WidgetTester tester,
  ) async {
    final _Status status = _Status();
    await _pump(tester, status);
    expect(_notice, findsNothing);
    expect(status.asked, 0, reason: 'nothing failed, so nothing is asked');

    await _aRequestFails(tester);
    expect(status.asked, 1);
    expect(_notice, findsNothing, reason: 'the status call says all is well');

    // A burst of failures right after asks nothing more.
    await _aRequestFails(tester);
    await _aRequestFails(tester);
    expect(status.asked, 1);
    // A while later, a failure is checked again.
    await tester.pump(maintenanceQuietAfterAllWell);
    await _aRequestFails(tester);
    expect(status.asked, 2);
    expect(_notice, findsNothing);
  });

  testWidgets('a failed request while the database is stopped shows the notice across the top', (
    WidgetTester tester,
  ) async {
    final _Status status = _Status()..paused = true;
    await _pump(tester, status);
    expect(find.text('page top inset 62'), findsOneWidget);

    await _aRequestFails(tester);
    expect(_notice, findsOneWidget);
    expect(find.text(maintenanceWords), findsOneWidget);
    expect(
      maintenanceWords,
      'LCM is paused for maintenance. Your posts and messages are safe. Try again in a little while.',
    );
    expect(find.text('Check again'), findsOneWidget);
    expect(find.text('Status page'), findsOneWidget);
    // The strip covers the clock strip and sits at the very top; the page below starts under it.
    expect(tester.getTopLeft(_notice).dy, 0);
    expect(find.text('page top inset 0'), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(const Key('page'))).dy, greaterThanOrEqualTo(tester.getBottomLeft(_notice).dy));
    // Its buttons are big enough to tap.
    expect(tester.getSize(find.byKey(const Key('maintenance-check-again'))).height, greaterThanOrEqualTo(44));
    expect(tester.getSize(find.byKey(const Key('maintenance-status'))).height, greaterThanOrEqualTo(44));
  });

  testWidgets('"Check again" asks at once, and the notice goes once LCM answers', (WidgetTester tester) async {
    final _Status status = _Status()..paused = true;
    await _pump(tester, status);
    await _aRequestFails(tester);
    expect(_notice, findsOneWidget);

    // Still stopped: it stays.
    await tester.tap(find.byKey(const Key('maintenance-check-again')));
    await tester.pump();
    expect(status.asked, 2);
    expect(_notice, findsOneWidget);

    status.paused = false;
    await tester.tap(find.byKey(const Key('maintenance-check-again')));
    await tester.pump();
    expect(status.asked, 3);
    expect(_notice, findsNothing);
    expect(find.text('page top inset 62'), findsOneWidget);
  });

  testWidgets('while it shows it asks again every little while, and goes by itself when LCM is back', (
    WidgetTester tester,
  ) async {
    final _Status status = _Status()..paused = true;
    await _pump(tester, status);
    await _aRequestFails(tester);
    expect(status.asked, 1);

    await tester.pump(maintenanceRecheckEvery);
    expect(status.asked, 2);
    expect(_notice, findsOneWidget);

    status.paused = false;
    await tester.pump(maintenanceRecheckEvery);
    await tester.pump();
    expect(status.asked, 3);
    expect(_notice, findsNothing);
    // Gone, it stops asking.
    await tester.pump(maintenanceRecheckEvery * 3);
    expect(status.asked, 3);
  });

  testWidgets('a status call that cannot be asked counts as "cannot reach LCM", not as maintenance', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MaintenanceNoticeHost(
          watching: true,
          check: () async => throw StateError('no answer'),
          onOpenStatus: () {},
          child: const _Page(),
        ),
      ),
    );
    await _aRequestFails(tester);
    expect(_notice, findsOneWidget);
    expect(find.text(unreachableWords), findsOneWidget);
    expect(find.text(maintenanceWords), findsNothing);
  });

  testWidgets('the two cases say different things, and the words follow when one turns into the other', (
    WidgetTester tester,
  ) async {
    expect(maintenanceWords, 'LCM is paused for maintenance. Your posts and messages are safe. Try again in a little while.');
    expect(unreachableWords, "Can't reach LCM right now. Check your connection, or try again in a little while.");
    expect(noticeWordsFor(LcmReach.fine), isNull);
    expect(noticeWordsFor(LcmReach.paused), maintenanceWords);
    expect(noticeWordsFor(LcmReach.unreachable), unreachableWords);

    // The phone is offline: the status call cannot be made.
    final _Status status = _Status()..unreachable = true;
    await _pump(tester, status);
    await _aRequestFails(tester);
    expect(tester.widget<Text>(find.byKey(const Key('maintenance-words'))).data, unreachableWords);
    expect(find.byKey(const Key('maintenance-check-again')), findsOneWidget);
    expect(find.byKey(const Key('maintenance-status')), findsOneWidget);

    // Back online, and the server now answers that its database is stopped: the same strip, the other sentence.
    status
      ..unreachable = false
      ..paused = true;
    await tester.tap(find.byKey(const Key('maintenance-check-again')));
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(const Key('maintenance-words'))).data, maintenanceWords);

    // And all well again: gone.
    status.paused = false;
    await tester.pump(maintenanceRecheckEvery);
    await tester.pump();
    expect(_notice, findsNothing);
  });

  testWidgets('"Status page" opens the status page', (WidgetTester tester) async {
    int opened = 0;
    final _Status status = _Status()..paused = true;
    await _pump(tester, status, onOpenStatus: () => opened += 1);
    await _aRequestFails(tester);
    await tester.tap(find.byKey(const Key('maintenance-status')));
    expect(opened, 1);
  });

  testWidgets('nobody signed in: nothing is asked and nothing shows', (WidgetTester tester) async {
    final _Status status = _Status()..paused = true;
    await _pump(tester, status, watching: false, checkOnStart: true);
    await _aRequestFails(tester);
    expect(status.asked, 0);
    expect(_notice, findsNothing);

    // Signing out hides a notice that was showing.
    await _pump(tester, status);
    await _aRequestFails(tester);
    expect(_notice, findsOneWidget);
    await _pump(tester, status, watching: false);
    expect(_notice, findsNothing);
  });

  testWidgets('the demo build: asks at sign-in and whenever it is told something changed', (
    WidgetTester tester,
  ) async {
    final _Status status = _Status();
    final ValueNotifier<int> moves = ValueNotifier<int>(0);
    addTearDown(moves.dispose);
    await _pump(tester, status, checkOnStart: true, changes: moves);
    expect(status.asked, 1);
    expect(_notice, findsNothing);

    status.paused = true;
    moves.value += 1;
    await tester.pump();
    await tester.pump();
    expect(status.asked, 2);
    expect(_notice, findsOneWidget);
  });

  group('which failures the outcome mapping reports', () {
    late List<FailureReason> heard;
    setUp(() {
      heard = <FailureReason>[];
      final subscription = ServerTrouble.reports.listen(heard.add);
      addTearDown(subscription.cancel);
    });

    test('LCM\'s temporary failure and no answer at all; not "too many requests" and not a network filter', () async {
      outcomeFrom(api.Outcome(code: api.OutcomeCode.temporary_failure));
      outcomeFrom(api.Outcome(code: api.OutcomeCode.temporary_failure, reason: 'Too many requests. Slow down.'));
      outcomeFrom(api.Outcome(code: api.OutcomeCode.invalid_input, field: 'title', reason: 'Give it a name.'));
      failureFromError(const api.ServerpodClientNetworkException('down'));
      failureFromError(const FormatException('a filter page'));
      await Future<void>.delayed(Duration.zero);
      expect(heard, <FailureReason>[FailureReason.serviceDown, FailureReason.noConnection]);
    });
  });
}
