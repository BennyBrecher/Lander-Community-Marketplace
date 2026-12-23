// Large text stays tidy in two places an iPhone 17 Pro Max showed it did not (2026-12-17):
//   - the count on the bell (core/widgets/count_badge.dart) keeps its corner and its size: an icon does not grow with
//     the text size, so the badge on it stops where chrome's words do, at 130 %. It used to follow the setting all the
//     way, and at the largest one a single digit was a 34-point disc over the bell;
//   - Home's row titles (core/widgets/section_header.dart) wrap between words, never inside one: "Recommended based
//     on history" used to break as "Recommen" / "ded" once the word was wider than the page.
//
// At three text sizes: 100 %, 130 %, and the largest an iPhone has (Accessibility > Larger Text, all the way up: 310 %;
// the app sets no cap of its own), on phones 375, 393 and 440 wide. The words are drawn in Roboto
// (support/real_font.dart), so a word's width is a reader's.
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/count_badge.dart';
import 'package:lcm/core/widgets/section_header.dart';
import 'package:lcm/core/widgets/whole_word_text.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';

import '../support/pump_app.dart';
import '../support/real_font.dart';

/// The iPhone's largest text size: 310 % (the last step of Accessibility > Larger Text).
const double largestTextScale = 3.12;

const List<double> _scales = <double>[1.0, 1.3, largestTextScale];

const List<({Size size, double top, double bottom})> _phones = <({Size size, double top, double bottom})>[
  (size: Size(375, 667), top: 20, bottom: 0),
  (size: Size(393, 852), top: 59, bottom: 34),
  (size: Size(440, 956), top: 62, bottom: 34),
];

Future<void> _open(
  WidgetTester tester,
  ({Size size, double top, double bottom}) phone,
  double scale, {
  int notices = 0,
}) async {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await pumpApp(tester, signedIn: true);
  tester.view.physicalSize = phone.size * phonePixelRatio;
  tester.view.padding = FakeViewPadding(top: phone.top * phonePixelRatio, bottom: phone.bottom * phonePixelRatio);
  tester.view.viewPadding = tester.view.padding;
  for (int i = 0; i < notices; i++) {
    containerOf(tester).read(notificationsStoreProvider.notifier).raise(
          recipientId: demoStudentId,
          kind: NotificationKind.bookmarks,
          title: 'dov.brenner bookmarked your listing',
          body: 'Bookshelf, 3-tier, white ($i)',
          route: RoutePaths.home,
          banner: false,
        );
  }
  await tester.pumpAndSettle();
  // Other parts of Home are not this file's business at 310 %: what they report is set aside.
  if (scale > 2) tester.takeException();
}

/// The words of [paragraph] that are split across two lines. (A word with a hyphen may end a line at its hyphen.)
List<String> brokenWords(RenderParagraph paragraph) {
  final String text = paragraph.text.toPlainText();
  final List<String> broken = <String>[];
  for (final RegExpMatch word in RegExp(r'[^\s-]+').allMatches(text)) {
    final Set<double> lines = <double>{
      for (final TextBox box
          in paragraph.getBoxesForSelection(TextSelection(baseOffset: word.start, extentOffset: word.end)))
        box.top.roundToDouble(),
    };
    if (lines.length > 1) broken.add(word.group(0)!);
  }
  return broken;
}

void main() {
  setUpAll(loadRealFontOnPhone);

  group('the count on the bell', () {
    Finder bell() => find.byKey(const Key('shell-notifications'));
    Rect badgeOf(WidgetTester tester) =>
        tester.getRect(find.descendant(of: bell(), matching: find.byType(CountBadge)));
    Rect iconOf(WidgetTester tester) => tester.getRect(find.descendant(of: bell(), matching: find.byType(Icon)));

    for (final int notices in <int>[3, 12]) {
      final String shown = countBadgeText(notices);
      testOnPhone('"$shown" keeps its corner, and is no larger at the largest text size than at 130 %', (
        WidgetTester tester,
      ) async {
        for (final ({Size size, double top, double bottom}) phone in _phones) {
          final Map<double, Size> sizes = <double, Size>{};
          for (final double scale in _scales) {
            await _open(tester, phone, scale, notices: notices);
            final String at = '"$shown" at ${(scale * 100).round()} %, ${phone.size.width.round()} wide';
            expect(find.descendant(of: bell(), matching: find.text(shown)), findsOneWidget, reason: at);
            final Rect badge = badgeOf(tester);
            final Rect icon = iconOf(tester);
            sizes[scale] = badge.size;
            // Its place: hung on the icon's top right corner.
            expect(badge.top, closeTo(icon.top - AppSpace.s4, 0.01), reason: at);
            expect(badge.right, closeTo(icon.right + AppSpace.s8, 0.01), reason: at);
            // Its size: the badge's own 18 points tall, and a single digit keeps it all but round.
            expect(badge.height, AppCards.countBadge, reason: at);
            if (notices < 10) expect(badge.width, inInclusiveRange(AppCards.countBadge, 21), reason: at);
            // The bell under it stays a bell: its lower part and its left side show (at the largest size a single
            // digit used to cover four fifths of the icon, top to bottom).
            final Rect covered = badge.intersect(icon);
            final double share = covered.width * covered.height / (icon.width * icon.height);
            expect(share, lessThan(notices < 10 ? 0.35 : 0.55), reason: '$at: how much of the bell the badge covers');
            expect(icon.bottom - badge.bottom, greaterThanOrEqualTo(10), reason: '$at: the bell\'s foot shows');
            expect(tester.widget<Icon>(find.descendant(of: bell(), matching: find.byType(Icon))).size, 24);
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
            tester.takeException();
          }
          expect(sizes[largestTextScale], sizes[1.3], reason: 'no growth past 130 % at ${phone.size.width} wide');
          expect(sizes[1.3]!.width - sizes[1.0]!.width, lessThan(6), reason: 'and little growth up to it');
        }
      });
    }
  });

  group('Home\'s row titles', () {
    testOnPhone('wrap between words at every text size, on every phone', (WidgetTester tester) async {
      for (final ({Size size, double top, double bottom}) phone in _phones) {
        for (final double scale in _scales) {
          await _open(tester, phone, scale);
          final String at = 'at ${(scale * 100).round()} %, ${phone.size.width.round()} wide';
          final Finder scroll = find.descendant(of: find.byType(HomeScreen), matching: find.byType(Scrollable)).first;
          final Set<String> seen = <String>{};
          for (int i = 0; i < 40; i++) {
            for (final Element header in find.byType(SectionHeader).evaluate()) {
              final String title = (header.widget as SectionHeader).title;
              final Finder words = find.descendant(of: find.byWidget(header.widget), matching: find.text(title));
              if (words.evaluate().isEmpty) continue;
              seen.add(title);
              final RenderParagraph drawn = tester.renderObject<RenderParagraph>(
                find.descendant(of: words, matching: find.byType(RichText)),
              );
              expect(brokenWords(drawn), isEmpty, reason: '"$title" $at');
              expect(drawn.didExceedMaxLines, isFalse, reason: '"$title" is whole $at');
              // The whole title sits inside the page's margins.
              final Rect rect = tester.getRect(words);
              expect(rect.left, greaterThanOrEqualTo(AppSpace.gutter - 0.01), reason: '"$title" $at');
              expect(rect.right, lessThanOrEqualTo(phone.size.width - AppSpace.s12 + 0.01), reason: '"$title" $at');
              // At ordinary sizes it is drawn at exactly the size the phone asks for.
              if (scale <= 2) {
                expect(drawn.textScaler.scale(22), closeTo(22 * scale, 0.01), reason: '"$title" $at: not shrunk');
              } else {
                expect(drawn.textScaler.scale(22), greaterThanOrEqualTo(22 * 2), reason: '"$title" $at: still large');
              }
            }
            final double before = tester.state<ScrollableState>(scroll).position.pixels;
            await tester.drag(scroll, const Offset(0, -600), warnIfMissed: false);
            await tester.pumpAndSettle();
            if (scale > 2) tester.takeException();
            if (tester.state<ScrollableState>(scroll).position.pixels == before) break;
          }
          expect(seen, contains('Recommended based on history'), reason: at);
          expect(seen.length, greaterThanOrEqualTo(5), reason: 'every row of Home was looked at $at');
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
          tester.takeException();
        }
      }
    });

    test('a title is shrunk only when a word of it is wider than the line, and only as far as that word needs', () {
      // In the phone's font (support/real_font.dart), as the page draws it.
      final TextStyle style = AppType.title2.copyWith(fontFamily: 'CupertinoSystemDisplay');
      // Every word fits: the phone's own size is kept.
      expect(
        WholeWordText.scalerForWholeWords(
          'Recommended based on history',
          style: style,
          maxWidth: 361,
          textScaler: const TextScaler.linear(1.3),
        ),
        const TextScaler.linear(1.3),
      );
      // "Recommended" at 310 % is wider than a 393-wide phone's line: smaller than asked, larger than 200 %.
      final TextScaler fitted = WholeWordText.scalerForWholeWords(
        'Recommended based on history',
        style: style,
        maxWidth: 361,
        textScaler: const TextScaler.linear(largestTextScale),
      );
      expect(fitted.scale(22), lessThan(22 * largestTextScale));
      expect(fitted.scale(22), greaterThan(22 * 2));
      final TextPainter word = TextPainter(
        text: TextSpan(text: 'Recommended', style: style),
        textDirection: TextDirection.ltr,
        textScaler: fitted,
      )..layout();
      expect(word.width, lessThanOrEqualTo(361));
      expect(word.width, greaterThan(361 * 0.95), reason: 'as large as the word allows');
      word.dispose();
    });
  });
}
