// The meals' fixes from the laptop review of 2026-12-17, in a window 1280 x 800 and the real font:
//   R  "Release this meal": its ring is round its words, clear of "Open chat"; in "Release this meal?" the first Tab
//      shows the ring on the safe choice; in "Give my meal" Lunch and Dinner are heard as a choice of one;
//   H  a held meal's card shows the giver's name whole beside Chat and Pass; giving from the quiet line with Home
//      scrolled down brings the row into view.
import 'dart:ui' show CheckedState;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';

import '../../../support/real_font.dart';
import '../../laptop_keyboard_review_test.dart' show keyboardOn, press, ringShows;
import 'meals_screens_test.dart'
    show
        Clock,
        Screen,
        app,
        at,
        dovsLunch,
        homeScroll,
        keyed,
        laptop1280,
        meirsDinner,
        naftalisLunch,
        onEach,
        open,
        tap;

/// Where the focus ring is drawn round the words [words] (a link draws it round its words).
Rect _ringRound(WidgetTester tester, String words) =>
    tester.getRect(find.text(words).last).inflate(AppDesk.focusGap + AppDesk.focusRing);

Future<void> _tabTo(WidgetTester tester, String key, {int most = 40}) async {
  for (int i = 0; i < most && !(find.byKey(Key(key)).evaluate().isNotEmpty && keyboardOn(tester, key)); i++) {
    await press(tester, LogicalKeyboardKey.tab);
  }
  expect(keyboardOn(tester, key), isTrue, reason: 'Tab reaches $key');
  expect(ringShows(tester, key), isTrue, reason: 'the ring shows on $key');
}

void main() {
  setUpAll(loadRealFontOnPhone);

  onEach(<Screen>[laptop1280], 'R "Release this meal": its ring is round its words, clear of "Open chat"; in the '
      'question the first Tab is on "Keep it", with the ring', (WidgetTester tester, Screen screen) async {
    await open(tester, screen, Clock(at(18, 12)));
    await tap(tester, 'meal-claim-$meirsDinner');
    await _tabTo(tester, 'meal-release');
    final Rect ring = _ringRound(tester, 'Release this meal');
    expect(ring.top - tester.getRect(keyed('meal-pass-chat')).bottom, greaterThanOrEqualTo(AppSpace.s8));
    await press(tester, LogicalKeyboardKey.enter);
    expect(keyed('meal-release-cancel'), findsOneWidget);
    await press(tester, LogicalKeyboardKey.tab);
    expect(keyboardOn(tester, 'meal-release-cancel'), isTrue, reason: 'the first Tab is on the safe choice');
    expect(ringShows(tester, 'meal-release-cancel'), isTrue);
  });

  onEach(<Screen>[laptop1280], 'R "Give my meal": Lunch and Dinner are heard as a choice of one, the chosen one as '
      'chosen', (WidgetTester tester, Screen screen) async {
    final SemanticsHandle reader = tester.ensureSemantics();
    await open(tester, screen, Clock(at(9)), simulated: false);
    await tap(tester, 'meals-give'); // "Give, ask or trade", then its first choice (2026-12-20).
      await tap(tester, 'meal-action-give');
    SemanticsData lunch() => tester
        .getSemantics(find.descendant(of: keyed('give-lunch'), matching: find.byType(Semantics), matchRoot: true).first)
        .getSemanticsData();
    expect(lunch().flagsCollection.isInMutuallyExclusiveGroup, isTrue);
    expect(lunch().flagsCollection.isChecked, CheckedState.isFalse);
    await _tabTo(tester, 'give-lunch', most: 4);
    await press(tester, LogicalKeyboardKey.space);
    expect(lunch().flagsCollection.isChecked, CheckedState.isTrue);
    reader.dispose();
  });

  onEach(<Screen>[laptop1280], 'H a held meal\'s card shows the giver\'s name whole beside Chat and Pass',
      (WidgetTester tester, Screen screen) async {
    await open(tester, screen, Clock(at(12)));
    for (final String meal in <String>[naftalisLunch, dovsLunch]) {
      if (keyed('meal-claim-$meal').evaluate().isEmpty) continue;
      await app(tester).read(mealsTodayProvider.notifier).claim(meal);
      await tester.pumpAndSettle();
      break;
    }
    final Finder chat = find.byWidgetPredicate((Widget w) {
      final Key? k = w.key;
      return k is ValueKey<String> && k.value.startsWith('meal-chat-');
    });
    expect(chat, findsOneWidget, reason: 'a held meal, with Chat and Pass');
    final String meal = (tester.widget(chat).key! as ValueKey<String>).value.substring('meal-chat-'.length);
    final List<String> lines = <String>[];
    for (final Element e in find.descendant(of: keyed('meal-stub-$meal'), matching: find.byType(RichText)).evaluate()) {
      final RenderParagraph p = e.renderObject! as RenderParagraph;
      expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
      lines.add(p.text.toPlainText());
    }
    final String first = lines.firstWhere((String l) => l.startsWith('Lunch from '));
    expect(first, isNot(contains('…')));
    expect(first, endsWith('.'), reason: 'the name whole, to its initial: "$first"');
  });

  onEach(<Screen>[laptop1280], 'H giving from the quiet line with Home scrolled down brings the row into view',
      (WidgetTester tester, Screen screen) async {
    await open(tester, screen, Clock(at(9)), simulated: false);
    final ScrollPosition home = tester.state<ScrollableState>(homeScroll()).position;
    expect(home.pixels, greaterThan(0), reason: 'Home is scrolled down to the quiet line');
    await tap(tester, 'meals-give'); // "Give, ask or trade", then its first choice (2026-12-20).
      await tap(tester, 'meal-action-give');
    await tap(tester, 'give-lunch');
    await tap(tester, 'give-confirm');
    expect(home.pixels, 0);
    final Rect row = tester.getRect(keyed('meals-today'));
    expect(row.top, greaterThanOrEqualTo(0));
    expect(row.bottom, lessThanOrEqualTo(screen.size.height));
  });

  // Audit of 2026-12-17: Home's scrolling was taken before the dialog opened and used after it closed, unchecked.
  onEach(<Screen>[laptop1280], 'H Home\'s page gone by the time the meal is given (the window narrowed to a phone\'s '
      'meanwhile): nothing throws', (WidgetTester tester, Screen screen) async {
    await open(tester, screen, Clock(at(9)), simulated: false);
    expect(tester.state<ScrollableState>(homeScroll()).position.pixels, greaterThan(0));
    await tap(tester, 'meals-give'); // "Give, ask or trade", then its first choice (2026-12-20).
      await tap(tester, 'meal-action-give');
    await tap(tester, 'give-lunch');
    // The meal is up, and the window becomes a phone's before the dialog's answer reaches Home: Home's laptop page
    // is built afresh as the phone's, and the old one is gone.
    app(tester).listen<Object?>(mealsTodayProvider, (Object? before, Object? now) {
      if (before != null && now != null) tester.view.physicalSize = const Size(393, 852);
    });
    await tap(tester, 'give-confirm');
    expect(tester.takeException(), isNull);
  });
}
