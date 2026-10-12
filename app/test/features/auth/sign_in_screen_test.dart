// Widget tests for the sign-in gate: what it shows, a refused address, and the way in.
import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/features/auth/data/lander_email.dart';

import '../../support/pump_app.dart';

void main() {
  testOnPhone('the gate: "LCM." with a flame full stop, the card with its field, button and the demo note', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    // "LCM" then a full stop in flame, as one piece of text.
    final Text wordmark = tester.widget<Text>(
      find.byWidgetPredicate((Widget w) => w is Text && w.textSpan?.toPlainText() == 'LCM.'),
    );
    final TextSpan stop = (wordmark.textSpan! as TextSpan).children!.single as TextSpan; // ignore: unnecessary_cast
    expect(stop.text, '.');
    expect(stop.style!.color, AppColors.brandFlame);
    expect(find.byKey(const Key('sign-in-card')), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Students and alumni only.'), findsOneWidget);
    expect(find.text('School email'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    // One plain line about the demo; the technical detail lives in Settings, under About LCM.
    expect(find.text('Demo sign-in: email verification is not switched on yet.'), findsOneWidget);
    expect(find.textContaining('AWS'), findsNothing);
    // The placeholder and the helper are built from the data file, not typed by hand.
    expect(find.text('you@${landerEmailDomains.first}'), findsOneWidget);
    for (final String domain in landerEmailDomains) {
      expect(find.textContaining('@$domain'), findsWidgets);
    }
    // No Touro shield, no tab bar.
    expect(find.byIcon(AppIcons.verified), findsNothing);
    // The card sits inside the screen, 16 from each side.
    final Rect card = tester.getRect(find.byKey(const Key('sign-in-card')));
    expect(card.left, AppSpace.chromeInset);
    expect(card.right, phoneSize.width - AppSpace.chromeInset);
    expect(card.bottom, lessThan(phoneSize.height - phoneSafeBottom));
  });

  testOnPhone('a refused address gets a red outline, an icon and a sentence; typing clears them', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    expect(find.byKey(const Key('sign-in-helper')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('sign-in-email')), 'someone@mail.touro.edu');
    await tester.tap(find.byKey(const Key('sign-in-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sign-in-error')), findsOneWidget);
    expect(find.byIcon(AppIcons.error), findsOneWidget);
    expect(find.textContaining('That is not a Lander address'), findsOneWidget);
    final CupertinoTextField field = tester.widget<CupertinoTextField>(find.byKey(const Key('sign-in-email')));
    final Border border = field.decoration!.border! as Border;
    expect(border.top.color, AppColors.danger);
    expect(border.top.width, AppGate.errorOutline);

    await tester.enterText(find.byKey(const Key('sign-in-email')), 'someone@mail.touro.ed');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sign-in-error')), findsNothing);
    expect(find.byKey(const Key('sign-in-helper')), findsOneWidget);
  });

  testOnPhone('the keyboard\'s Done key submits, and a Lander address goes through to Home', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('sign-in-email')), '  Yadler@Student.Touro.edu ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(titlePill('Home'), findsOneWidget);
  });

  testOnPhone('with the keyboard up the card rides above it', (WidgetTester tester) async {
    await pumpApp(tester);
    final double resting = tester.getRect(find.byKey(const Key('sign-in-card'))).bottom;
    // Pretend the keyboard is 336 tall.
    tester.view.viewInsets = const FakeViewPadding(bottom: 336 * phonePixelRatio);
    await tester.pumpAndSettle();
    final double lifted = tester.getRect(find.byKey(const Key('sign-in-card'))).bottom;
    expect(lifted, phoneSize.height - 336 - AppSpace.s12);
    expect(lifted, lessThan(resting));
  });

  testOnPhone('at 200 % text nothing on the card overflows', (WidgetTester tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Continue'), findsOneWidget);
  });

  testOnPhone('only the book tucks behind the card, in its top corner where there are no words; the pictures fade '
      'away while the keyboard is up', (WidgetTester tester) async {
    await pumpApp(tester);
    final Finder pictures = find.byKey(const Key('sign-in-pictures'));
    final Rect card = tester.getRect(find.byKey(const Key('sign-in-card')));
    // The headphones and the lamp stay above the card, with air to spare for their drift.
    for (final String key in <String>['gate-headphones', 'gate-lamp']) {
      expect(tester.getRect(find.byKey(Key(key))).bottom, lessThan(card.top - AppSpace.s4), reason: key);
    }
    // The book reaches behind the card's top edge, but only a little way, and only to the right of the words.
    final Rect book = tester.getRect(find.byKey(const Key('gate-book')));
    expect(book.top, lessThan(card.top));
    expect(book.bottom, greaterThan(card.top + AppSpace.s24));
    expect(book.bottom, lessThan(tester.getRect(find.text('School email')).top));
    // No word of the card is behind it (the box is grown by 8 for the book's small tilt). A line of text is
    // measured by its words, not by its box, which stretches across the whole card.
    for (final String words in <String>['Sign in', 'Students and alumni only.', 'School email']) {
      final Rect box = tester.getRect(find.text(words));
      final double inked = tester.renderObject<RenderParagraph>(find.text(words)).getMaxIntrinsicWidth(double.infinity);
      final Rect text = Rect.fromLTWH(box.left, box.top, inked < box.width ? inked : box.width, box.height);
      expect(book.inflate(AppSpace.s8).overlaps(text), isFalse, reason: words);
    }
    expect(tester.widget<AnimatedOpacity>(pictures).opacity, 1);

    // Keyboard up: the card rides up over the room, so the pictures go (no sliver of them above the keyboard).
    tester.view.viewInsets = const FakeViewPadding(bottom: 336 * phonePixelRatio);
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedOpacity>(pictures).opacity, 0);
    // Keyboard down again: they are back, the book tucked behind the card's corner once more.
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedOpacity>(pictures).opacity, 1);
    expect(tester.getRect(find.byKey(const Key('gate-book'))).bottom, greaterThan(card.top));
  });
}
