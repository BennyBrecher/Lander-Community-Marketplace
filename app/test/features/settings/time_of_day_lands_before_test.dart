// Settings → Demo controls → Time of day, round 4 R1 (2026-12-21): a choice never moves the practice clock forward.
// Every quick choice and the free day-and-time pick land on the most recent fitting moment at or before the base clock
// (the real time plus any 31-day jumps), never more than 7 days back, on the same moment whatever was chosen before;
// so no auction that is live at the base clock reads ended, and Home keeps "Bids ending soon".
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/listings/data/home_feed.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/settings/presentation/settings_screen.dart';

import '../../support/dashboard_driver.dart' show useWindow;
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

Future<void> _tap(WidgetTester tester, String key) async {
  if (_keyed(key).evaluate().isEmpty) {
    await tester.scrollUntilVisible(_keyed(key), 300, scrollable: find.byType(Scrollable).first);
  }
  await Scrollable.ensureVisible(tester.element(_keyed(key).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key).last);
  await tester.pumpAndSettle();
}

/// Opens Settings, then Time of day, and taps [keys] in turn (the last one closes the sheet).
Future<void> _inSheet(WidgetTester tester, List<String> keys) async {
  containerOf(tester).read(appRouterProvider).push(RoutePaths.settings);
  await tester.pumpAndSettle();
  await _tap(tester, 'settings-demo-time');
  for (final String key in keys) {
    await _tap(tester, key);
  }
  containerOf(tester).read(appRouterProvider).pop();
  await tester.pumpAndSettle();
}

List<String> _bidsEndingSoon(WidgetTester tester) {
  final List<HomeRow> rows = containerOf(tester).read(homeRowsProvider);
  final HomeRow? auctions = rows.where((HomeRow r) => r.kind == HomeRowKind.auctions).firstOrNull;
  return <String>[for (final Listing l in auctions?.listings ?? const <Listing>[]) l.id];
}

void main() {
  setUpAll(loadRealFontOnPhone);

  // R1 (round 4): the Clock row speaks only of the 31-day jump, and at 1280 its words never leave "30 days." alone on
  // a line of its own.
  testWidgets('at 1280 by 800 the Clock row\'s words end on a line with more than "30 days."', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await useWindow(tester, const Size(1280, 800));
    containerOf(tester).read(appRouterProvider).push(RoutePaths.settings);
    await tester.pumpAndSettle();
    final Finder words = find.descendant(
      of: _keyed('settings-demo-clock'),
      matching: find.textContaining('bookmarks', findRichText: true),
    );
    if (words.evaluate().isEmpty) {
      await tester.scrollUntilVisible(_keyed('settings-demo-clock'), 300, scrollable: find.byType(Scrollable).first);
    }
    final RenderParagraph p = tester.renderObject<RenderParagraph>(words.first);
    final String text = p.text.toPlainText();
    expect(
      text.replaceAll('\u00A0', ' '),
      'Today. Jump ahead to see what happens after 30 days: deleted listings leave bookmarks and Looking For posts end.',
    );
    expect(text, allOf(contains('30\u00A0days:'), endsWith('posts\u00A0end.')), reason: 'kept together');
    final TextPainter painter = TextPainter(text: p.text, textDirection: TextDirection.ltr, textScaler: p.textScaler)
      ..layout(maxWidth: p.size.width);
    final List<LineMetrics> lines = painter.computeLineMetrics();
    final TextRange last = painter.getLineBoundary(TextPosition(offset: text.length - 1));
    final String lastLine = text.substring(last.start, last.end).replaceAll('\u00A0', ' ').trim();
    expect(lastLine, isNot('30 days.'), reason: '${lines.length} lines; last "$lastLine"');
    expect(lastLine.split(' ').length, greaterThan(2), reason: lastLine);
    painter.dispose();
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  for (final (String name, DateTime base) in <(String, DateTime)>[
    ('Monday 2:30 AM', collegeInstant(2026, 12, 21, 2, 30)),
    ('Monday 2:00 PM', collegeInstant(2026, 12, 21, 14)),
    ('Saturday 1:00 PM', collegeInstant(2026, 12, 26, 13)),
    ('Friday 8:00 PM', collegeInstant(2026, 12, 25, 20)),
  ]) {
    test('from $name every quick choice lands at or before the base clock, within 7 days', () {
      for (final PracticeTimeChoice c in practiceTimeChoices) {
        final DateTime at = practiceChoiceMoment(base, c);
        expect(at.isAfter(base), isFalse, reason: c.what);
        expect(base.difference(at), lessThanOrEqualTo(const Duration(days: 7)), reason: c.what);
        final CollegeWall w = collegeWall(at);
        expect((w.hour, w.minute), (c.hour, c.minute), reason: c.what);
        expect(c.mealDay ? practiceMealDays.contains(w.weekday) : w.weekday == DateTime.saturday, isTrue);
      }
      for (int day = 1; day <= 7; day++) {
        final DateTime at = practiceMomentBefore(base, weekdays: <int>{day}, hour: 23, minute: 55);
        expect(at.isAfter(base), isFalse);
        expect(base.difference(at), lessThanOrEqualTo(const Duration(days: 7)));
        expect(collegeWall(at).weekday, day);
      }
    });

    testOnPhone('from $name the choices in any order land on the same moments, and no live auction ends', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true, now: base, clock: () => base);
      containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
      await tester.pumpAndSettle();
      final List<String> liveAtBase = _bidsEndingSoon(tester);
      expect(liveAtBase, isNotEmpty);
      DateTime shown() => containerOf(tester).read(demoClockProvider)();

      final Map<int, DateTime> first = <int, DateTime>{};
      for (final int choice in <int>[0, 1, 2, 3, 4, 5, 3, 0, 5, 1, 4, 2]) {
        await _inSheet(tester, <String>['demo-time-$choice']);
        final DateTime at = shown();
        expect(at.isAfter(base), isFalse, reason: 'choice $choice');
        expect(base.difference(at), lessThanOrEqualTo(const Duration(days: 7)), reason: 'choice $choice');
        expect(at, first.putIfAbsent(choice, () => at), reason: 'choice $choice again');
        // The base clock stays where it was.
        expect(containerOf(tester).read(demoBaseClockProvider)(), base);
        expect(_bidsEndingSoon(tester), containsAll(liveAtBase), reason: 'choice $choice');
      }

      // A day and a time of one's own: the weekday after the base clock's lands a week back, never ahead.
      final int tomorrow = collegeWall(base).weekday % 7 + 1;
      await _inSheet(tester, <String>['demo-time-day-$tomorrow', 'demo-time-set']);
      expect(shown().isAfter(base), isFalse);
      expect(base.difference(shown()), lessThanOrEqualTo(const Duration(days: 7)));
      expect(collegeWall(shown()).weekday, tomorrow);
      expect(_bidsEndingSoon(tester), containsAll(liveAtBase));
      expect(tester.takeException(), isNull);
    });
  }
}
