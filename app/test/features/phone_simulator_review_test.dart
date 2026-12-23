// The fixes from a review of the practice copy in the iOS Simulator, on an iPhone 15 (393 x 852, keyboard 336 tall)
// and an iPhone SE (375 x 667, keyboard 260 tall), each measured here in a real font (support/real_font.dart). The
// numbers of the groups are the review's (P1 to P21).

import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/form_parts.dart';
import 'package:lcm/core/widgets/toast.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/data/bounty_writes.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';

import '../support/dashboard_driver.dart' show dashNow, openAddress, openDeveloperPhone, rowIds;
import '../support/pump_app.dart';
import '../support/real_font.dart';

/// A phone of the review: its size in points, the strips kept clear at its top and bottom, its keyboard's height.
typedef _Phone = ({String name, Size size, double top, double bottom, double keyboard});

const _Phone _iphone15 = (name: 'iPhone 15', size: Size(393, 852), top: 59, bottom: 34, keyboard: 336);
const _Phone _iphoneSE = (name: 'iPhone SE', size: Size(375, 667), top: 20, bottom: 0, keyboard: 260);

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

Future<void> _use(WidgetTester tester, _Phone phone) async {
  tester.view.physicalSize = phone.size * phonePixelRatio;
  tester.view.padding = FakeViewPadding(top: phone.top * phonePixelRatio, bottom: phone.bottom * phonePixelRatio);
  tester.view.viewPadding = tester.view.padding;
  tester.view.viewInsets = FakeViewPadding.zero;
  await tester.pumpAndSettle();
}

/// Brings the keyboard up (or down with [up] false), as an iPhone reports it: the bottom strip is under it.
Future<void> _keyboard(WidgetTester tester, _Phone phone, {bool up = true}) async {
  tester.view.viewInsets = up ? FakeViewPadding(bottom: phone.keyboard * phonePixelRatio) : FakeViewPadding.zero;
  tester.view.padding =
      FakeViewPadding(top: phone.top * phonePixelRatio, bottom: up ? 0 : phone.bottom * phonePixelRatio);
  await tester.pumpAndSettle();
}

/// The open sheet's panel: the rounded shape its content is drawn in.
Rect _panel(WidgetTester tester, String insideKey) =>
    tester.getRect(find.ancestor(of: _keyed(insideKey), matching: find.byType(ClipRSuperellipse)).first);

/// Every bit of text under [where] that ends cut ("…" or lines left out).
List<String> cutIn(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines) (e.widget as RichText).text.toPlainText(),
    ];

/// Taps [key] after bringing it into view.
Future<void> _tap(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key).last);
  await tester.pumpAndSettle();
}

/// Opens the "Rate `seller`" sheet from the chat about the listing the demo student bought, glass drawn [mode].
Future<void> _openRateSeller(WidgetTester tester, _Phone phone, {GlassMode mode = GlassMode.frosted}) async {
  await pumpApp(tester, signedIn: true, mode: mode);
  await _use(tester, phone);
  await openAddress(tester, RoutePaths.chatRateSeller(demoBoughtChatId, demoBoughtListingId));
  expect(_keyed('seller-rate-title'), findsOneWidget);
}

/// Types [text] into the box [key], brought into view first.
Future<void> _type(WidgetTester tester, String key, String text) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.enterText(find.descendant(of: _keyed(key), matching: find.byType(EditableText), matchRoot: true), text);
  await tester.pumpAndSettle();
}

/// Opens another student's listing (the TI-84) and presses "Message seller": the message sheet opens.
Future<void> _toMessageSeller(WidgetTester tester, _Phone phone) async {
  await pumpApp(tester, signedIn: true, mode: GlassMode.frosted);
  await _use(tester, phone);
  await openAddress(tester, RoutePaths.listing('e2'));
  await _tap(tester, 'detail-message');
  expect(find.text('Message Eitan Roth'), findsOneWidget);
}

void main() {
  setUpAll(loadRealFontOnPhone);

  group('P7 "Rate <name>" ends one margin under "Cancel", as the confirm sheets do', () {
    for (final _Phone phone in <_Phone>[_iphone15, _iphoneSE]) {
      testOnPhone('${phone.name}: the seller rating sheet', (WidgetTester tester) async {
        await _openRateSeller(tester, phone);
        final Rect panel = _panel(tester, 'seller-rate-title');
        expect(panel.bottom - tester.getRect(_keyed('seller-rate-cancel')).bottom, closeTo(24, 1));
        expect(tester.getRect(_keyed('seller-rate-title')).top, greaterThan(panel.top));
      });
    }
  });

  group('P8 the rating sheet with the keyboard up shows as much of its top as fits', () {
    for (final _Phone phone in <_Phone>[_iphone15, _iphoneSE]) {
      testOnPhone('${phone.name}: no empty band between "Cancel" and the keyboard; Save reachable', (
        WidgetTester tester,
      ) async {
        await _openRateSeller(tester, phone);
        await tester.tap(_keyed('seller-rate-text'));
        await _keyboard(tester, phone);
        final double keyboardTop = phone.size.height - phone.keyboard;
        final Rect cancel = tester.getRect(_keyed('seller-rate-cancel'));
        final Rect save = tester.getRect(_keyed('seller-rate-save'));
        expect(cancel.bottom, lessThanOrEqualTo(keyboardTop + 0.5), reason: 'Cancel above the keyboard');
        expect(save.top, greaterThanOrEqualTo(_panel(tester, 'seller-rate-title').top + 20));
        // Under "Cancel" only the sheet's own margin, at most, before the keyboard.
        expect(keyboardTop - cancel.bottom, lessThanOrEqualTo(24 + 1), reason: 'room under Cancel');
      });
    }
  });

  group('P9 "Cancel" on a rating with words typed asks first', () {
    testOnPhone('words typed: "Discard changes?"; Keep editing keeps them; Discard closes', (
      WidgetTester tester,
    ) async {
      await _openRateSeller(tester, _iphone15, mode: GlassMode.solid);
      await tester.tap(_keyed('seller-rate-star-4'));
      await tester.enterText(_keyed('seller-rate-text'), 'Quick and friendly.');
      await tester.pumpAndSettle();
      await _tap(tester, 'seller-rate-cancel');
      expect(find.text('Discard changes?'), findsOneWidget);
      await _tap(tester, 'discard-keep');
      expect(_keyed('seller-rate-title'), findsOneWidget);
      expect(find.text('Quick and friendly.'), findsOneWidget);
      await _tap(tester, 'seller-rate-cancel');
      await _tap(tester, 'discard-confirm');
      expect(_keyed('seller-rate-title'), findsNothing);
    });

    testOnPhone('stars alone: closes with no question', (WidgetTester tester) async {
      await _openRateSeller(tester, _iphone15, mode: GlassMode.solid);
      await tester.tap(_keyed('seller-rate-star-4'));
      await tester.pumpAndSettle();
      await _tap(tester, 'seller-rate-cancel');
      expect(find.text('Discard changes?'), findsNothing);
      expect(_keyed('seller-rate-title'), findsNothing);
    });
  });

  group('P2 the "Message seller" sheet keeps Send clear of the keyboard', () {
    testOnPhone('iPhone SE: Send and its shadow at least 12 points above the keyboard', (WidgetTester tester) async {
      await _toMessageSeller(tester, _iphoneSE);
      await _keyboard(tester, _iphoneSE);
      final Rect send = tester.getRect(_keyed('message-send'));
      // The button's shadow reaches 8 points under it (AppShadows.button).
      expect(send.bottom + 8 + 12, lessThanOrEqualTo(_iphoneSE.size.height - _iphoneSE.keyboard + 0.5));
      expect(send.top, greaterThanOrEqualTo(_iphoneSE.top));
    });

    testOnPhone('iPhone 15: nothing moves when the keyboard comes up; Send was clear already', (
      WidgetTester tester,
    ) async {
      await _toMessageSeller(tester, _iphone15);
      final Rect send = tester.getRect(_keyed('message-send'));
      await _keyboard(tester, _iphone15);
      expect(tester.getRect(_keyed('message-send')).top, closeTo(send.top, 0.01));
      expect(send.bottom + 8 + 12, lessThanOrEqualTo(_iphone15.size.height - _iphone15.keyboard));
    });
  });

  group('P6 "Mark all as read" moves no row', () {
    testOnPhone('iPhone 15: titles of every length keep their rows\' tops and heights', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await _use(tester, _iphone15);
      final List<AppNotification> notes = <AppNotification>[
        // One title for each length from a short line to two full ones, so some wrap in the heavier weight only.
        for (final String thing in <String>[
          'mug', 'lamp', 'chair', 'kettle', 'toaster', 'backpack', 'bookshelf', 'calculator', 'desk lamp 2',
          'mini fridge 3', 'winter coat, M', 'graphing calculator', 'rain jacket, size M', 'TI-84 Plus CE calculator',
        ])
          containerOf(tester).read(notificationsStoreProvider.notifier).raise(
                recipientId: demoStudentId,
                kind: NotificationKind.bookmarks,
                title: 'Dov Brenner bookmarked your $thing',
                body: 'Logitech MX Master 2S mouse',
                route: RoutePaths.listing('e8'),
                banner: false,
              ),
      ];
      await openAddress(tester, RoutePaths.notifications);
      final Map<String, Rect> before = <String, Rect>{
        for (final AppNotification n in notes) n.id: tester.getRect(_keyed('notification-${n.id}')),
      };
      await tester.tap(_keyed('notifications-read-all'));
      await tester.pumpAndSettle();
      for (final AppNotification n in notes) {
        final Rect after = tester.getRect(_keyed('notification-${n.id}'));
        expect(after.top, closeTo(before[n.id]!.top, 0.01), reason: n.title);
        expect(after.height, closeTo(before[n.id]!.height, 0.01), reason: n.title);
      }
    });
  });

  group('P10 the toast hides the page under it', () {
    testOnPhone('a toast is drawn on a sheet\'s tint, 95 % or more', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await _use(tester, _iphone15);
      showLcmToast(tester.element(_keyed('home-row-history')), message: 'Posted.');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Posted.'), findsOneWidget);
      final LcmGlassSurface toast = tester.widget<LcmGlassSurface>(_keyed('toast'));
      expect(lcmGlassTint(toast.tier, GlassScheme.light).a, greaterThanOrEqualTo(0xF2 / 0xFF));
      expect(lcmGlassTint(toast.tier, GlassScheme.board).a, greaterThanOrEqualTo(0xF2 / 0xFF));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  });

  group('P13 an edit form says "Nothing changed yet." until something differs from what is saved', () {
    Future<void> check(WidgetTester tester, String prefix, String box, String readyStart) async {
      expect(tester.widget<Text>(_keyed('$prefix-missing')).data, 'Nothing changed yet.');
      await _type(tester, box, 'A new title for it');
      expect(tester.widget<Text>(_keyed('$prefix-missing')).data, startsWith(readyStart));
    }

    testOnPhone('Edit listing', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await _use(tester, _iphone15);
      await openAddress(tester, RoutePaths.editListing('e8'));
      await check(tester, 'post', 'post-title', 'Ready to save. The listing changes at once.');
    });

    testOnPhone('Edit service', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoOwnerId);
      await _use(tester, _iphone15);
      await openAddress(tester, RoutePaths.editService('p01'));
      await check(tester, 'service', 'service-name', 'Ready to save.');
    });

    testOnPhone('Edit request', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await _use(tester, _iphone15);
      containerOf(tester).read(bountyWritesProvider).post(
            const BountyDraft(title: 'Shofar for Elul', kind: BountyKind.item, details: "A ram's horn.", budget: '40'),
          );
      final Bounty mine =
          containerOf(tester).read(openBountiesProvider).firstWhere((Bounty b) => b.ownerId == demoStudentId);
      await openAddress(tester, RoutePaths.editBounty(mine.id));
      await check(tester, 'bounty', 'bounty-title', 'Ready to save. The note on the Bounty Board changes at once.');
    });
  });

  group('P3 and P4 the sign-in screen on a phone', () {
    /// The part of [words] that is drawn: inside the clip around it, if there is one.
    Rect drawn(WidgetTester tester, Finder words) {
      final Rect rect = tester.getRect(words);
      final Finder clip = find.ancestor(of: words, matching: find.byType(ClipRect));
      return clip.evaluate().isEmpty ? rect : rect.intersect(tester.getRect(clip.first));
    }

    /// True when none of the words at the top is drawn over the card. The wordmark's letters end on its line: its
    /// box reaches lower than they do.
    void wordsClearOfCard(WidgetTester tester, String at) {
      final double card = tester.getRect(_keyed('sign-in-card')).top;
      for (final String words in <String>[
        'LANDER COMMUNITY MARKETPLACE',
        'Buy, sell and find student-run services — inside the Lander community only.',
      ]) {
        final Rect shown = drawn(tester, find.text(words));
        expect(shown.isEmpty || shown.bottom <= card + 0.5, isTrue, reason: '"$words" at $at');
      }
      final Finder mark = find.text('LCM.', findRichText: true);
      final Rect shown = drawn(tester, mark);
      expect(shown.isEmpty || shown.top + 0.8 * shown.height <= card, isTrue, reason: '"LCM." at $at');
    }

    Future<void> pressSignInEmpty(WidgetTester tester, _Phone phone) async {
      await pumpApp(tester);
      await _use(tester, phone);
      await tester.tap(_keyed('login-submit'));
      await tester.pumpAndSettle();
      expect(_keyed('login-username-error'), findsOneWidget);
      expect(_keyed('login-password-error'), findsOneWidget);
    }

    for (final _Phone phone in <_Phone>[_iphone15, _iphoneSE]) {
      testOnPhone('P3 ${phone.name}, keyboard up: the link is not drawn over the card; the card stays under the '
          'status bar', (WidgetTester tester) async {
        await pressSignInEmpty(tester, phone);
        await _keyboard(tester, phone);
        final Rect card = tester.getRect(_keyed('sign-in-card'));
        expect(card.top, greaterThanOrEqualTo(phone.top + 8 - 0.5));
        expect(tester.getRect(_keyed('sign-in-title')).top, greaterThan(card.top));
        final Rect link = tester.getRect(_keyed('login-status'));
        final double shown = tester
            .widget<AnimatedOpacity>(find.ancestor(of: _keyed('login-status'), matching: find.byType(AnimatedOpacity))
                .first)
            .opacity;
        expect(shown == 0 || !link.overlaps(card), isTrue, reason: 'the link over the card');
      });
    }

    // Browser run of 2026-12-17 (after 77446b6): on an SE with both red lines and the keyboard up, the card's lower
    // part, "Sign in" with it, sat under the keyboard.
    testOnPhone('P3 iPhone SE, both red lines, keyboard up: the card ends above the keyboard, its content scrolls, so '
        'the focused box and then "Sign in" come into view; Done on the password signs in', (
      WidgetTester tester,
    ) async {
      await pressSignInEmpty(tester, _iphoneSE);
      await _keyboard(tester, _iphoneSE);
      final double keyboardTop = _iphoneSE.size.height - _iphoneSE.keyboard;
      final Rect card = tester.getRect(_keyed('sign-in-card'));
      expect(card.top, greaterThanOrEqualTo(_iphoneSE.top + 8 - 0.5), reason: 'under the status bar');
      expect(card.bottom, lessThanOrEqualTo(keyboardTop + 0.5), reason: 'above the keyboard');
      expect(tester.takeException(), isNull);
      // The box with the keyboard (the username, named in red) is in view.
      final Rect username = tester.getRect(_keyed('login-username'));
      expect(username.top, greaterThanOrEqualTo(card.top));
      expect(username.bottom, lessThanOrEqualTo(card.bottom));
      // "Sign in" is brought into view by scrolling the card's content.
      await tester.ensureVisible(_keyed('login-submit'));
      await tester.pumpAndSettle();
      final Rect button = tester.getRect(_keyed('login-submit'));
      expect(button.top, greaterThanOrEqualTo(card.top - 0.5));
      expect(button.bottom, lessThanOrEqualTo(math.min(card.bottom, keyboardTop) + 0.5), reason: 'reachable');
      await tester.tap(_keyed('login-submit'));
      await tester.pumpAndSettle();
      expect(_keyed('login-password-error'), findsOneWidget, reason: 'the tap reached "Sign in"');
      // The keyboard's own key on the password box presses "Sign in".
      await tester.enterText(_keyed('login-username'), 'sara_k');
      await tester.enterText(_keyed('login-password'), 'not-the-password');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(_keyed('login-error'), findsOneWidget, reason: 'Done on the password tried to sign in');
    });

    testOnPhone('P3 iPhone 15, keyboard up: a card that fits is as tall as with the keyboard down, and does not scroll',
        (WidgetTester tester) async {
      await pumpApp(tester);
      await _use(tester, _iphone15);
      final double resting = tester.getRect(_keyed('sign-in-card')).height;
      await tester.tap(_keyed('login-username'));
      await _keyboard(tester, _iphone15);
      expect(tester.getRect(_keyed('sign-in-card')).height, resting, reason: 'a taller phone is as it was');
      final ScrollableState inCard = tester.state<ScrollableState>(
        find.descendant(of: _keyed('sign-in-card'), matching: find.byType(Scrollable)).first,
      );
      expect(inCard.position.maxScrollExtent, 0, reason: 'nothing to scroll');
    });

    testOnPhone('P4 iPhone SE: at rest and with both red lines, no word at the top is drawn over the card; "LCM." '
        'shows at rest', (WidgetTester tester) async {
      await pumpApp(tester);
      await _use(tester, _iphoneSE);
      wordsClearOfCard(tester, 'rest');
      expect(drawn(tester, find.text('LCM.', findRichText: true)).height, greaterThan(80));
      await tester.tap(_keyed('login-submit'));
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      wordsClearOfCard(tester, 'both red lines');
    });

    testOnPhone('P4 iPhone 15: the words are where they were, whole', (WidgetTester tester) async {
      await pumpApp(tester);
      await _use(tester, _iphone15);
      expect(tester.getRect(find.text('LANDER COMMUNITY MARKETPLACE')).top, 96);
      expect(tester.getRect(find.text('LCM.', findRichText: true)).topLeft, const Offset(20, 118));
      final Finder lead = find.text('Buy, sell and find student-run services — inside the Lander community only.');
      expect(tester.getRect(lead).topLeft, const Offset(24, 222));
      expect(drawn(tester, lead), tester.getRect(lead));
      wordsClearOfCard(tester, 'rest');
    });
  });

  group('P5 the Bounty Board\'s two lead papers show whole sentences', () {
    for (final _Phone phone in <_Phone>[_iphone15, _iphoneSE]) {
      testOnPhone('${phone.name}: both sentences whole, the button\'s words on one line', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await _use(tester, phone);
        await tester.tap(tab('Looking For'));
        await tester.pumpAndSettle();
        expect(find.text('Each note is something a student is looking for. Tap one you can help with.'),
            findsOneWidget);
        expect(find.text("Post what you need and what you'd pay. Students who can help will message you."),
            findsOneWidget);
        final RenderParagraph label = tester.renderObject<RenderParagraph>(
            find.descendant(of: _keyed('bounty-post'), matching: find.text("Post what you're looking for")));
        expect(label.didExceedMaxLines, isFalse);
        // On one line: as wide as the whole label laid out without a break.
        expect(label.size.width, closeTo(label.getMaxIntrinsicWidth(double.infinity), 0.5));
        for (final Element e in find.descendant(of: _keyed('bounty-post-card'), matching: find.byType(RichText))
            .evaluate()) {
          expect((e.renderObject! as RenderParagraph).didExceedMaxLines, isFalse);
        }
      });
    }
  });

  group('P17 the title pill keeps 8 points from the bell', () {
    testOnPhone('iPhone SE: every tab\'s title pill, its title whole', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await _use(tester, _iphoneSE);
      for (final String name in <String>['Home', 'Services', 'Looking For', 'Chats', 'Bookmarks']) {
        await tester.tap(tab(name));
        await tester.pumpAndSettle();
        final Rect pill = tester.getRect(_keyed('title-pill'));
        expect(tester.getRect(_keyed('shell-notifications')).left - pill.right, greaterThanOrEqualTo(8 - 0.01),
            reason: name);
        expect(pill.left - tester.getRect(_keyed('shell-account')).right, greaterThanOrEqualTo(8 - 0.01),
            reason: name);
        final RenderParagraph words = tester.renderObject<RenderParagraph>(
            find.descendant(of: _keyed('title-pill'), matching: find.byType(RichText)).first);
        expect(words.didExceedMaxLines, isFalse, reason: name);
      }
    });
  });

  group('P15 the developer dashboard on a phone', () {
    /// The tops of the lines [part] of [paragraph] is drawn on.
    Set<double> linesOf(RenderParagraph paragraph, String part) {
      final String text = paragraph.text.toPlainText();
      final int at = text.indexOf(part);
      expect(at, greaterThanOrEqualTo(0), reason: '"$part" in "$text"');
      return <double>{
        for (final TextBox b
            in paragraph.getBoxesForSelection(TextSelection(baseOffset: at, extentOffset: at + part.length)))
          b.top.roundToDouble(),
      };
    }

    for (final _Phone phone in <_Phone>[_iphone15, _iphoneSE]) {
      testOnPhone('P15 ${phone.name}: "Newest table change": the number on one line, the date whole on the next', (
        WidgetTester tester,
      ) async {
        dashNow = DateTime(2026, 12, 2, 12);
        await openDeveloperPhone(tester);
        await _use(tester, phone);
        await Scrollable.ensureVisible(tester.element(_keyed('dash-health-table-change')), alignment: 0.5);
        await tester.pumpAndSettle();
        final RenderParagraph value = tester.renderObject<RenderParagraph>(find
            .descendant(of: _keyed('dash-health-table-change'), matching: find.byType(RichText))
            .last);
        final Set<double> number = linesOf(value, '20261130065632039');
        final Set<double> date = linesOf(value, '30\u00A0Nov');
        final Set<double> utc = linesOf(value, 'UTC)');
        expect(number, hasLength(1));
        expect(date, utc, reason: 'the date whole on one line');
        expect(date.single, greaterThan(number.single));
      });

    }
  });

  group('P11 the Looking For form: a box that takes the keyboard shows whole with its note, above the bar', () {
    for (final _Phone phone in <_Phone>[_iphone15, _iphoneSE]) {
      testOnPhone('${phone.name}: the price box and "Whole dollars. ..." clear of the bar\'s fade and the keyboard', (
        WidgetTester tester,
      ) async {
        await pumpApp(tester, signedIn: true);
        await _use(tester, phone);
        await openAddress(tester, RoutePaths.newBounty);
        // Scrolled down until the box shows low on the screen, above the bar, as a thumb leaves it before tapping.
        await Scrollable.ensureVisible(tester.element(_keyed('bounty-budget')), alignment: 0.7);
        await tester.pumpAndSettle();
        await tester.tap(find.descendant(of: _keyed('bounty-budget'), matching: find.byType(EditableText)));
        await tester.pump();
        await _keyboard(tester, phone);
        final double barTop = tester.getRect(find.byType(FormSubmitBar)).top;
        expect(barTop, lessThanOrEqualTo(phone.size.height - phone.keyboard + 0.5), reason: 'the bar above the keyboard');
        final Rect box = tester.getRect(_keyed('bounty-budget'));
        final Rect note = tester.getRect(find.text(r'Whole dollars. $0 is fine if you hope to get it free or swap.'));
        expect(box.bottom, lessThanOrEqualTo(barTop - AppMetrics.chromeFade + 0.5), reason: 'the box');
        expect(note.bottom, lessThanOrEqualTo(barTop - AppMetrics.chromeFade + 0.5), reason: 'its note');
        expect(box.top, greaterThan(phone.top), reason: 'the box under the top bar');
      });
    }
  });

  group('P11 the Sell and service forms: a box that takes the keyboard shows whole above the bar', () {
    for (final _Phone phone in <_Phone>[_iphone15, _iphoneSE]) {
      for (final (String form, String address, String box, String? owner) in <(String, String, String, String?)>[
        ('Sell', RoutePaths.postListing, 'post-price', null),
        ('service', RoutePaths.editService('p01'), 'service-price', demoOwnerId),
      ]) {
        testOnPhone('${phone.name}: the $form form\'s price box', (WidgetTester tester) async {
          await pumpApp(tester, signedIn: owner == null, sessionId: owner);
          await _use(tester, phone);
          await openAddress(tester, address);
          await Scrollable.ensureVisible(tester.element(_keyed(box)), alignment: 0.7);
          await tester.pumpAndSettle();
          await tester.tap(find.descendant(of: _keyed(box), matching: find.byType(EditableText)));
          await tester.pump();
          await _keyboard(tester, phone);
          final double barTop = tester.getRect(find.byType(FormSubmitBar)).top;
          expect(tester.getRect(_keyed(box)).bottom, lessThanOrEqualTo(barTop - AppMetrics.chromeFade + 0.5));
        });
      }
    }
  });

  group('P19 the largest text size (iPhone 15)', () {
    /// The iPhone's "extra extra extra large" text: body text 23 points where it is usually 17.
    const double largest = 23 / 17;

    Future<void> useLargest(WidgetTester tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = largest;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
    }

    testOnPhone('a. New listing: the title pill keeps 8 points from "Cancel"; a title that does not fit ends after a '
        'whole word', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await _use(tester, _iphone15);
      await useLargest(tester);
      await openAddress(tester, RoutePaths.postListing);
      // The form's own bar is the last drawn (Home's is under the form).
      final Finder pillOf = _keyed('title-pill').last;
      final Rect pill = tester.getRect(pillOf);
      expect(pill.left - tester.getRect(_keyed('post-cancel').last).right, greaterThanOrEqualTo(8 - 0.01));
      final String shown = tester
          .renderObject<RenderParagraph>(find.descendant(of: pillOf, matching: find.byType(RichText)).first)
          .text
          .toPlainText();
      expect('New listing'.startsWith(shown.replaceAll('…', '')), isTrue, reason: shown);
      expect(shown == 'New listing' || shown.endsWith('…') && 'New listing'[shown.length - 1] == ' ', isTrue,
          reason: '"$shown" ends after a whole word');
    });

  });

  group('P20 a service page on a phone (the practice service "Screen Doctor")', () {
    for (final _Phone phone in <_Phone>[_iphone15, _iphoneSE]) {
      testOnPhone('${phone.name}: every rating of the opened list can be scrolled into the paper whole; no tear-off '
          'label is drawn past its tab', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await _use(tester, phone);
        await openAddress(tester, RoutePaths.service('b13'));
        expect(find.text('Screen Doctor'), findsWidgets);
        // The tear-off strip: each tab's lettering, turned on its side, fits across its tab.
        final Rect strip = tester.getRect(_keyed('flyer-message'));
        final List<Element> turned =
            find.descendant(of: _keyed('flyer-message'), matching: find.byType(RotatedBox)).evaluate().toList();
        expect(turned, isNotEmpty);
        final double tabWidth = strip.width / turned.length;
        for (final Element e in turned) {
          final Rect drawn = tester.getRect(find.byWidget(e.widget));
          expect(drawn.width, lessThanOrEqualTo(tabWidth + 0.5), reason: 'a label wider than its tab');
          expect(drawn.height, lessThanOrEqualTo(strip.height + 0.5), reason: 'a label taller than the strip');
        }
        for (final Element e
            in find.descendant(of: _keyed('flyer-message'), matching: find.byType(RichText)).evaluate()) {
          expect((e.renderObject! as RenderParagraph).didExceedMaxLines, isFalse,
              reason: (e.widget as RichText).text.toPlainText());
        }
        // The ratings, opened, each brought into view in turn: whole inside the paper's scrolling area.
        await tester.ensureVisible(_keyed('flyer-ratings-fold'));
        await tester.pumpAndSettle();
        await tester.tap(_keyed('flyer-ratings-fold'));
        await tester.pumpAndSettle();
        final List<String> ids = rowIds(tester, 'flyer-rating-').where((String id) => id.startsWith('rating-')).toList();
        expect(ids, isNotEmpty);
        for (final String id in ids) {
          final Finder row = _keyed('flyer-rating-$id');
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          final Rect area = tester.getRect(find.ancestor(of: row, matching: find.byType(Scrollable)).first);
          final Rect it = tester.getRect(row);
          expect(it.top, greaterThanOrEqualTo(area.top - 0.5), reason: id);
          expect(it.bottom, lessThanOrEqualTo(area.bottom + 0.5), reason: id);
          expect(it.bottom, lessThanOrEqualTo(phone.size.height - phone.bottom + 0.5), reason: '$id on the screen');
        }
      });
    }
  });

}
