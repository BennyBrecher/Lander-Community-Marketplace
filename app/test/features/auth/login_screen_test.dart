// Widget tests for the login screen (SRS 3.1, Login): what it shows, a wrong password and then the right one, an
// empty field named in words, the demo sheet, the way into the wizard, and the drifting pictures.
import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/brand_logo.dart';
import 'package:lcm/features/auth/presentation/login_screen.dart' show signInTagline, signInTaglineLines;
import 'package:lcm/core/widgets/account_avatar.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';

import '../../support/accounts.dart';
import '../../support/dashboard_driver.dart' show testOnDesktop, useWindow;
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

/// The text field inside the field with [key].
CupertinoTextField fieldOf(WidgetTester tester, String key) => tester.widget<CupertinoTextField>(
      find.descendant(of: find.byKey(Key(key)), matching: find.byType(CupertinoTextField)),
    );

/// The text typed in the field with [key] right now.
String typedIn(WidgetTester tester, String key) => fieldOf(tester, key).controller!.text;

/// The outline of the field with [key].
BorderSide outlineOf(WidgetTester tester, String key) => (fieldOf(tester, key).decoration!.border! as Border).top;

Future<void> typeAndSignIn(WidgetTester tester, {required String username, required String password}) async {
  await tester.enterText(find.byKey(const Key('login-username')), username);
  await tester.enterText(find.byKey(const Key('login-password')), password);
  await tester.tap(find.byKey(const Key('login-submit')));
  await tester.pumpAndSettle();
}

/// The name and the line under it (the owner's words, 2026-12-22): the cycle mark in place of the gold full stop,
/// standing on the letters' line right after them, and a tagline that names no one college and has no dash.
void expectNameAndTagline(WidgetTester tester) {
  final Finder name = find.byKey(const Key('sign-in-wordmark'));
  final TextSpan words = tester.widget<Text>(name).textSpan! as TextSpan;
  expect(words.text, 'LCM');
  expect(words.style, AppType.wordmark);
  expect(words.toPlainText(includePlaceholders: false), 'LCM', reason: 'no full stop');
  final Finder mark = find.byKey(const Key('sign-in-mark'));
  expect((tester.widget<Image>(mark).image as AssetImage).assetName, brandCycleLightAsset);
  // The letters alone, as they were before there was anything after them.
  final TextPainter letters = TextPainter(
    text: TextSpan(text: 'LCM', style: DefaultTextStyle.of(tester.element(name)).style.merge(AppType.wordmark)),
    textDirection: TextDirection.ltr,
  )..layout();
  final Rect line = tester.getRect(name);
  final Rect at = tester.getRect(mark);
  expect(line.height, letters.height, reason: 'the line is no taller');
  // Close after the M: the picture's own empty columns make the gap.
  expect(at.left - line.left - letters.width, inInclusiveRange(-2, 4));
  // The arrows end 22 of the picture's 192 rows above its foot, and 2 points under the line the letters stand on.
  final double foot = line.top + letters.computeDistanceToActualBaseline(TextBaseline.alphabetic);
  expect(at.bottom - at.height * 22 / 192, closeTo(foot + 2, 0.5));
  letters.dispose();
  // Heard as the name alone, a heading.
  expect(tester.getSemantics(name), isSemantics(label: 'LCM', isHeader: true));

  final Finder tagline = find.text('Buy, sell and find student-run services,\nall from within your own college.');
  expect(tagline, findsOneWidget);
  // Its second half is the whole of the last line, and is read with the first as one sentence.
  final RenderParagraph lines = tester.renderObject<RenderParagraph>(find.descendant(
    of: tagline,
    matching: find.byType(RichText),
  ));
  final int second = signInTaglineLines.indexOf('all from');
  double topOf(int at) =>
      lines.getBoxesForSelection(TextSelection(baseOffset: at, extentOffset: at + 1)).single.top;
  expect(topOf(second), greaterThan(topOf(second - 3)), reason: '"all" starts a line');
  expect(topOf(signInTaglineLines.length - 1), topOf(second), reason: 'the second half is on one line');
  expect(
    tester.getSemantics(tagline).label,
    'Buy, sell and find student-run services, all from within your own college.',
  );
  expect(signInTagline, isNot(matches(RegExp('[\u2010-\u2015]| - '))));
  expect(find.textContaining('Lander community'), findsNothing);
}

void main() {
  setUpAll(loadRealFontOnPhone);

  for (final double width in <double>[320, 375, 390, 430]) {
    testOnPhone('at ${width.toInt()} wide the tagline breaks after its comma, also at larger text', (
      WidgetTester tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester);
      tester.view.physicalSize = Size(width, 844) * phonePixelRatio;
      for (final double text in <double>[1, 1.15, 1.3]) {
        tester.platformDispatcher.textScaleFactorTestValue = text;
        await tester.pumpAndSettle();
        expectNameAndTagline(tester);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testOnDesktop('on a laptop: the same name with the cycle mark, and the same tagline', (WidgetTester tester) async {
    await pumpApp(tester);
    for (final Size window in const <Size>[Size(1280, 800), Size(1024, 640)]) {
      await useWindow(tester, window);
      expectNameAndTagline(tester);
      expect(tester.takeException(), isNull);
    }
  });

  testOnPhone('the login screen: "LCM" with the cycle mark, and a card with username, password, Sign in, '
      'Create an account and Try the demo', (WidgetTester tester) async {
    await pumpApp(tester);
    expectNameAndTagline(tester);
    expect(find.byKey(const Key('sign-in-card')), findsOneWidget);
    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Students and alumni only.'), findsOneWidget);
    // Both fields are marked as required before anything is pressed (SRS 4.1.1).
    expect(find.text('Username  Required'), findsOneWidget);
    expect(find.text('Password  Required'), findsOneWidget);
    expect(fieldOf(tester, 'login-password').obscureText, isTrue);
    expect(find.byKey(const Key('login-create')), findsOneWidget);
    expect(find.byKey(const Key('login-demo')), findsOneWidget);
    // No email field is left from the first prototype.
    expect(find.textContaining('@'), findsNothing);
    // No Touro shield, no tab bar.
    expect(find.byIcon(AppIcons.verified), findsNothing);
    // The card sits inside the screen, 16 from each side, clear of the home bar.
    final Rect card = tester.getRect(find.byKey(const Key('sign-in-card')));
    expect(card.left, AppSpace.chromeInset);
    expect(card.right, phoneSize.width - AppSpace.chromeInset);
    expect(card.bottom, lessThan(phoneSize.height - phoneSafeBottom));
  });

  testOnPhone('a wrong password: a red outline, an icon and a sentence; the username stays and the password is '
      'cleared; tries are unlimited, and the right password then goes through to Home', (WidgetTester tester) async {
    await pumpApp(tester, stored: storedAccounts(<StoredAccount>[testAccount(username: 'sara_k')]));
    for (int attempt = 1; attempt <= 3; attempt++) {
      await typeAndSignIn(tester, username: 'sara_k', password: 'wrong horse $attempt');
      expect(find.byKey(const Key('sign-in-title')), findsOneWidget, reason: 'try $attempt');
      expect(find.byKey(const Key('login-error')), findsOneWidget);
      expect(find.text('That username and password do not match. Check both and try again.'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('login-error')), matching: find.byIcon(AppIcons.error)),
          findsOneWidget);
      expect(outlineOf(tester, 'login-password').color, AppColors.danger);
      expect(outlineOf(tester, 'login-password').width, AppGate.errorOutline);
      expect(typedIn(tester, 'login-username'), 'sara_k');
      expect(typedIn(tester, 'login-password'), isEmpty);
    }
    // Typing clears the error.
    await tester.enterText(find.byKey(const Key('login-password')), 'c');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-error')), findsNothing);
    // The right password, with the username in other capitals.
    await typeAndSignIn(tester, username: 'Sara_K', password: testPassword);
    expect(titlePill('Home'), findsOneWidget);
    expect(containerOf(tester).read(sessionProvider), testAccount().account.id);
  });

  testOnPhone('an empty field is named in words under it, and nothing typed is lost', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Type your username.'), findsOneWidget);
    expect(outlineOf(tester, 'login-username').color, AppColors.danger);

    await tester.enterText(find.byKey(const Key('login-username')), 'sara_k');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Type your username.'), findsNothing);
    expect(find.text('Type your password.'), findsOneWidget);
    expect(typedIn(tester, 'login-username'), 'sara_k');
  });

  testOnPhone('the keyboard\'s Done key on the password submits', (WidgetTester tester) async {
    await pumpApp(tester, stored: storedAccounts(<StoredAccount>[testAccount()]));
    await tester.enterText(find.byKey(const Key('login-username')), 'sara_k');
    await tester.enterText(find.byKey(const Key('login-password')), testPassword);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(titlePill('Home'), findsOneWidget);
  });

  testOnPhone('Try the demo: a sheet of demo accounts with no password; one tap signs in as Yoni Adler', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('login-demo')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Demo accounts have no password'), findsOneWidget);
    await tester.tap(find.byKey(const Key('demo-sign-in-$demoStudentId')));
    await tester.pumpAndSettle();
    expect(titlePill('Home'), findsOneWidget);
    final AccountAvatar disc = tester.widget<AccountAvatar>(
      find.descendant(of: find.byKey(const Key('shell-account')), matching: find.byType(AccountAvatar)),
    );
    expect(disc.initials, 'YA');
    // Nothing was saved as an account: a demo person has no password to save.
    expect(containerOf(tester).read(accountsProvider), isEmpty);
  });

  testOnPhone('Create an account opens the wizard at its first step', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('login-create')));
    await tester.pumpAndSettle();
    expect(find.text('STEP 1 OF 5'), findsOneWidget);
    expect(find.text('Which college are you from?'), findsOneWidget);
  });

  testOnPhone('with the keyboard up the card rides above it and the words above the card step aside', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    final double resting = tester.getRect(find.byKey(const Key('sign-in-card'))).bottom;
    // Pretend the keyboard is 336 tall.
    tester.view.viewInsets = const FakeViewPadding(bottom: 336 * phonePixelRatio);
    await tester.pumpAndSettle();
    final double lifted = tester.getRect(find.byKey(const Key('sign-in-card'))).bottom;
    expect(lifted, phoneSize.height - 336 - AppSpace.s12);
    expect(lifted, lessThan(resting));
    final Finder wordmark = find.byKey(const Key('sign-in-wordmark'));
    final AnimatedOpacity fade =
        tester.widget<AnimatedOpacity>(find.ancestor(of: wordmark, matching: find.byType(AnimatedOpacity)).first);
    expect(fade.opacity, 0);
  });

  testOnPhone('at 200 % text nothing on the card overflows', (WidgetTester tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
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
    expect(book.bottom, greaterThan(card.top + AppSpace.s12));
    expect(book.bottom, lessThan(tester.getRect(find.text('Username  Required')).top));
    // No word of the card is behind it (the box is grown by 8 for the book's small tilt). A line of text is
    // measured by its words, not by its box, which stretches across the whole card.
    for (final String words in <String>['Students and alumni only.', 'Username  Required']) {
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
