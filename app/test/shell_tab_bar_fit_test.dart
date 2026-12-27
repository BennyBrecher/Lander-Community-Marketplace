// The tab bar's five words on phones of every width, 320 to 440 (iPhone 17 Pro Max), with each of the five tabs
// selected: on Services, Looking For and Home the "+" narrows the bar, on Chats and Bookmarks it runs the full width:
//   - every label is whole, at the one size all five share, and not squeezed;
//   - the selected label sits inside its pill with at least AppMetrics.tabLabelPillAir (5) on each side, also
//     where the "+" narrows the bar (there "Looking For" has a wider pill than the others);
//   - the first and last labels keep at least AppMetrics.tabBarEndAir (8) from the bar's round ends;
//   - neighbouring labels keep a clear gap, each icon stays above its own label, and the "+" is there on the three.
// The defect (2026-12-16): on any phone narrower than the 440-wide reference one, "Bookmarks" at the normal 11 points
// did not fit. It ran to the bar's round right end on Home, and to its pill's edge when selected.
//
// Three kinds of check, because none says everything alone:
//   1. The solid bar (what a widget test draws), with the words in Roboto (support/real_font.dart).
//   2. The glass package's own bar (GlassMode.frosted draws it without the shader), where the labels are the
//      package's widgets and the pill is where the package puts it.
//   3. The two sums themselves, with the widths the iPhone's own font gives the five words.
// A widget test is not a phone: the simulator is still where the bar has to be looked at (AGENTS.md, rule 6).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/glass/glass.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/router/app_shell.dart';
import 'package:lcm/core/theme/app_tokens.dart';

import 'support/pump_app.dart';
import 'support/real_font.dart';

/// A phone to test on: its size in points and the strips kept clear at its top and bottom.
typedef Phone = ({String name, Size size, double top, double bottom});

const List<Phone> phones = <Phone>[
  (name: '320 wide (iPhone SE, Display Zoom)', size: Size(320, 568), top: 20, bottom: 0),
  (name: '375 wide (iPhone SE)', size: Size(375, 667), top: 20, bottom: 0),
  (name: '390 wide (iPhone 12 to 14, 16e)', size: Size(390, 844), top: 47, bottom: 34),
  (name: '393 wide (iPhone 15, 16)', size: Size(393, 852), top: 59, bottom: 34),
  (name: '402 wide (iPhone 16 Pro, 17)', size: Size(402, 874), top: 62, bottom: 34),
  (name: '430 wide (iPhone 16 Plus)', size: Size(430, 932), top: 59, bottom: 34),
  (name: '440 wide (iPhone 17 Pro Max)', size: Size(440, 956), top: 62, bottom: 34),
];

/// Home first (the app opens there, with the "+"), then each of the other four, then Home again.
const List<String> pages = <String>['Home', 'Services', 'Looking For', 'Chats', 'Bookmarks', 'Home'];

/// The least clear space between two neighbouring labels: about two of their own spaces. (It was 8 while "Bounties"
/// stood between "Services" and "Home"; "Looking For" is longer, and leaves 7 on a 375 phone and 5.7 on a 320 one.)
const double leastGap = 5;

/// True on the tabs with the "+" beside the bar.
bool hasPost(String page) => shellPostDoors.containsKey(shellTabs.indexWhere((ShellTab t) => t.label == page));

/// Makes the pretend screen [phone].
Future<void> usePhone(WidgetTester tester, Phone phone) async {
  tester.view.physicalSize = phone.size * phonePixelRatio;
  tester.view.padding = FakeViewPadding(top: phone.top * phonePixelRatio, bottom: phone.bottom * phonePixelRatio);
  tester.view.viewPadding = tester.view.padding;
  await tester.pumpAndSettle();
}

/// One label of the SOLID bar: the box it is drawn in, the words inside, and the size they are set in.
Finder solidLabel(String label) => find.byKey(Key('tab-label-${tabName(label)}'));
Finder solidWords(String label) => find.descendant(of: solidLabel(label), matching: find.text(label));
double? solidSize(WidgetTester tester, String label) => tester.widget<Text>(solidWords(label)).style?.fontSize;

/// Every copy of one label inside the GLASS package's bar (it draws the selected tab's label twice: once in the
/// plain row and once, in the selected colour, clipped to the pill).
Finder glassWords(String label) =>
    find.descendant(of: find.byType(GlassTabBar), matching: find.text(label), skipOffstage: false);

/// Checks one paragraph is whole: laid out on one line at the full width its words need, nothing turned into "...".
void expectWhole(WidgetTester tester, Finder words, String why) {
  final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(words);
  expect(paragraph.didExceedMaxLines, isFalse, reason: why);
  expect(paragraph.size.width, greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity) - 0.01),
      reason: why);
  // Not squeezed: it is drawn as wide as it was laid out (a FittedBox around it would draw it narrower).
  expect(tester.getRect(words).width, closeTo(paragraph.size.width, 0.01), reason: '$why is squeezed');
}

/// Checks a row of label boxes, left to right, inside the bar from [barLeft] to [barRight].
void expectRowFits(List<Rect> labels, double barLeft, double barRight, String why) {
  expect(labels.first.left - barLeft, greaterThanOrEqualTo(AppMetrics.tabBarEndAir - 0.01),
      reason: '$why: "Services" is ${labels.first.left - barLeft} from the bar\'s left end');
  expect(barRight - labels.last.right, greaterThanOrEqualTo(AppMetrics.tabBarEndAir - 0.01),
      reason: '$why: "Bookmarks" is ${barRight - labels.last.right} from the bar\'s right end');
  for (int i = 1; i < labels.length; i++) {
    expect(labels[i].left - labels[i - 1].right, greaterThanOrEqualTo(leastGap),
        reason: '$why: ${shellTabs[i - 1].label} and ${shellTabs[i].label} are too close');
  }
}

/// Checks that no label comes within [clearOfPill] of the selected tab's [pill], but the selected label itself, tab [at].
void expectClearOfPill(List<Rect> labels, Rect pill, int at, String why) {
  for (int i = 0; i < labels.length; i++) {
    if (i == at) continue;
    final double air = i < at ? pill.left - labels[i].right : labels[i].left - pill.right;
    expect(air, greaterThanOrEqualTo(clearOfPill), reason: '$why: "${shellTabs[i].label}" is $air from the pill');
  }
}

/// The least clear space between a label and a neighbour's pill. (On both iPhones "Looking For" ended exactly where
/// Home's pill began in the glass styles, and this file did not look: round 7, L1.)
const double clearOfPill = 4;

void main() {
  setUpAll(loadRealFontOnPhone);

  group('the solid bar, words in Roboto', () {
    for (final Phone phone in phones) {
      testOnPhone('${phone.name}: every label whole, the selected one inside its pill, the ends clear', (
        WidgetTester tester,
      ) async {
        await pumpApp(tester, signedIn: true);
        await usePhone(tester, phone);
        final Set<double?> sizesSeen = <double?>{};
        for (final String page in pages) {
          await tester.tap(tab(page));
          await tester.pumpAndSettle();
          final String where = '$page selected, ${phone.name}';

          // The "+" is on Services, Looking For and Home and nowhere else, and it is still the 64 circle.
          final Finder post = find.byKey(const Key('shell-post'));
          if (hasPost(page)) {
            expect(tester.getSize(post), const Size.square(AppCards.postButton), reason: where);
          } else {
            expect(post, findsNothing, reason: where);
          }

          // One size for all five, and the same on every tab.
          final Set<double?> sizes = <double?>{for (final ShellTab t in shellTabs) solidSize(tester, t.label)};
          expect(sizes, hasLength(1), reason: 'label sizes with $where: $sizes');
          sizesSeen.add(sizes.single);
          expect(sizes.single, greaterThanOrEqualTo(AppType.tabLabelSmallest), reason: where);
          expect(sizes.single, lessThanOrEqualTo(AppType.tabLabel.fontSize!), reason: where);

          final double barLeft = tester.getRect(tab(shellTabs.first.label)).left;
          final double barRight = tester.getRect(tab(shellTabs.last.label)).right;
          final List<Rect> drawn = <Rect>[];
          for (final ShellTab t in shellTabs) {
            expectWhole(tester, solidWords(t.label), '"${t.label}" with $where');
            final Rect words = tester.getRect(solidWords(t.label));
            drawn.add(words);
            // The icon stays above its own label.
            final Rect icon = tester.getRect(find.descendant(of: tab(t.label), matching: find.byType(Icon)));
            expect(icon.center.dx, closeTo(words.center.dx, 0.01), reason: 'the icon of "${t.label}" with $where');
          }
          expectRowFits(drawn, barLeft, barRight, where);

          // The selected label, inside its pill with the room on both sides, and in the middle of it.
          final Rect pill = tester.getRect(find.byKey(const Key('tab-pill')));
          final Rect selected = tester.getRect(solidWords(page));
          expect(selected.left - pill.left, greaterThanOrEqualTo(AppMetrics.tabLabelPillAir - 0.01), reason: where);
          expect(pill.right - selected.right, greaterThanOrEqualTo(AppMetrics.tabLabelPillAir - 0.01), reason: where);
          expect(selected.center.dx, closeTo(pill.center.dx, 0.01), reason: '$where: the label is off its pill');
          expect(selected.top, greaterThan(pill.top), reason: where);
          expect(selected.bottom, lessThan(pill.bottom), reason: where);
          expectClearOfPill(drawn, pill, shellTabs.indexWhere((ShellTab t) => t.label == page), where);
        }
        expect(sizesSeen, hasLength(1), reason: 'the labels change size between tabs on ${phone.name}: $sizesSeen');
      });
    }

    testOnPhone('with no "+" every label is in the middle of its own fifth; on Home only Home is, and with a "+" each '
        'label is still over the fifth that answers its tap', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      double offCentre(String label) =>
          tester.getRect(solidWords(label)).center.dx - tester.getRect(tab(label)).center.dx;
      await tester.tap(tab('Bookmarks'));
      await tester.pumpAndSettle();
      for (final ShellTab t in shellTabs) {
        expect(offCentre(t.label), closeTo(0, 0.01), reason: t.label);
      }
      for (final String page in <String>['Services', 'Looking For', 'Home']) {
        await tester.tap(tab(page));
        await tester.pumpAndSettle();
        if (page == 'Home') expect(offCentre('Home'), closeTo(0, 0.01));
        for (final ShellTab t in shellTabs) {
          final Rect fifth = tester.getRect(tab(t.label));
          final double middle = tester.getRect(solidWords(t.label)).center.dx;
          expect(middle, inInclusiveRange(fifth.left + 10, fifth.right - 10), reason: '${t.label} on $page');
        }
      }
    });

    testOnPhone('the selected pill is wider for Looking For only, as round as on the other tabs', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await usePhone(tester, phones[3]);
      final Map<String, double> widths = <String, double>{};
      for (final String page in pages) {
        await tester.tap(tab(page));
        await tester.pumpAndSettle();
        final Finder pill = find.byKey(const Key('tab-pill'));
        widths[page] = tester.getSize(pill).width;
        expect(tester.getSize(pill).height, AppMetrics.tabBarHeight - 2 * AppMetrics.tabPillInset, reason: page);
        expect(
          ((tester.widget<AnimatedContainer>(pill).decoration! as ShapeDecoration).shape as RoundedSuperellipseBorder)
              .borderRadius,
          BorderRadius.circular(AppMetrics.tabIndicatorRadius),
          reason: page,
        );
      }
      expect(widths['Looking For'], greaterThan(widths['Services']! + 4));
      expect(widths['Services'], closeTo(narrowPillWidth(281, shellTabs.length), 0.01));
    });

    // The phone's text size: the bar's own text stops growing at 130 %, and what does not fit shares a smaller size.
    for (final double textSize in <double>[1.15, 1.3, 2]) {
      for (final Phone phone in <Phone>[phones[0], phones[1], phones[2], phones[6]]) {
        testOnPhone('at ${(textSize * 100).round()} % text on ${phone.name} the labels are drawn no wider than at '
            '100 %: whole, inside the pill, clear of the ends', (WidgetTester tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = textSize;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpApp(tester, signedIn: true);
          await usePhone(tester, phone);
          for (final String page in pages) {
            await tester.tap(tab(page));
            await tester.pumpAndSettle();
            final String where = '$page selected, ${phone.name}, ${(textSize * 100).round()} %';
            final List<Rect> drawn = <Rect>[];
            for (final ShellTab t in shellTabs) {
              expectWhole(tester, solidWords(t.label), '"${t.label}" with $where');
              drawn.add(tester.getRect(solidWords(t.label)));
            }
            expectRowFits(
              drawn,
              tester.getRect(tab(shellTabs.first.label)).left,
              tester.getRect(tab(shellTabs.last.label)).right,
              where,
            );
            final Rect pill = tester.getRect(find.byKey(const Key('tab-pill')));
            final Rect selected = tester.getRect(solidWords(page));
            expect(selected.left - pill.left, greaterThanOrEqualTo(AppMetrics.tabLabelPillAir - 0.01), reason: where);
            expect(pill.right - selected.right, greaterThanOrEqualTo(AppMetrics.tabLabelPillAir - 0.01),
                reason: where);
            expectClearOfPill(drawn, pill, shellTabs.indexWhere((ShellTab t) => t.label == page), where);
            expect(selected.center.dx, closeTo(pill.center.dx, 1), reason: where);
          }
        });
      }
    }
  });

  // Round 8 P3: on a 393-wide iPhone "Chat Archives" touched the bell. Every whole width a phone may have, because the
  // width where a title just fits depends on the font.
  testOnPhone('the title pill keeps 8 points from the buttons on every tab at every phone width', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    for (final ShellTab t in shellTabs) {
      await tester.tap(tab(t.label));
      await tester.pumpAndSettle();
      for (double width = 360; width <= 440; width++) {
        tester.view.physicalSize = Size(width, phoneSize.height) * phonePixelRatio;
        await tester.pumpAndSettle();
        final Rect pill = tester.getRect(find.byKey(const Key('title-pill')));
        final Rect bell = tester.getRect(find.byKey(const Key('shell-notifications')));
        final Rect account = tester.getRect(find.byKey(const Key('shell-account')));
        expect(bell.left - pill.right, greaterThanOrEqualTo(7.99), reason: '${t.title} at $width');
        expect(pill.left - account.right, greaterThanOrEqualTo(7.99), reason: '${t.title} at $width');
      }
    }
  });

  group('the glass package\'s own bar, words in Roboto', () {
    // Where the package (liquid_glass_widgets 1.8.0, read from its source) draws things in a bar B wide with n
    // tabs. The row of labels is cut into n equal slots, between the row's insets. The selected tab's coloured pill
    // is one of n equal pieces of the bar less 4 at each end: (B - 8) / n wide. The selected tab's label turns to
    // its selected colour only inside a narrower shape: tab i's own fifth of the bar, less 4 on each side. So the
    // pill of the first and last tabs reaches 6.4 further toward the middle than that shape, and the tight side of
    // a selected label is the outer one, where the two end together. (The simulator, 2026-12-16, 440 wide: the
    // pill of "Bookmarks" measured 337.6 to 415.6, which is what these sums give.)
    Rect pillOf(Rect bar, int i) {
      final double piece = (bar.width - 2 * AppMetrics.tabPillInset) / shellTabs.length;
      return Rect.fromLTWH(bar.left + AppMetrics.tabPillInset + i * piece, bar.top, piece, bar.height);
    }

    Rect litOf(Rect bar, int i) {
      final double fifth = bar.width / shellTabs.length;
      return Rect.fromLTRB(
        bar.left + i * fifth + AppMetrics.tabPillInset,
        bar.top,
        bar.left + (i + 1) * fifth - AppMetrics.tabPillInset,
        bar.bottom,
      );
    }

    // 2026-12-22, seen in Safari in Frosted: the foot of the "r" of "Looking For" was gone and the foot of the "B" of
    // "Bookmarks" was dark, because the package lights a label only inside a shape whose corners cut across it.
    testOnPhone('Frosted: at rest the selected tab is one colour, whichever copy of it shows; under a finger it is the '
        'package\'s again', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true, mode: GlassMode.frosted);
      await usePhone(tester, phones[1]);
      Set<Color?> colours(String label) => <Color?>{
            for (final Element copy in glassWords(label).evaluate()) (copy.widget as Text).style?.color,
          };
      for (final String page in pages) {
        await tester.tapAt(tester.getCenter(glassWords(page).first));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
        final bool board = page == 'Services' || page == 'Looking For';
        expect(glassWords(page).evaluate().length, greaterThan(1), reason: page);
        expect(colours(page), <Color>{board ? AppColors.brandBlue : AppColors.white}, reason: page);
        for (final ShellTab t in shellTabs) {
          if (t.label != page) expect(colours(t.label), contains(board ? AppColors.white : AppColors.ink));
        }
      }
      // A finger on the bar may drag the pill away: the word left behind must show on the bar.
      final TestGesture finger = await tester.startGesture(tester.getCenter(glassWords('Bookmarks').first));
      // (Frame by frame: the pill clears over the first few, and the colour follows it.)
      for (int i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(colours(pages.last), contains(AppColors.ink));
      // And the tab under the pill, which is clear glass while it moves, is in the pill's own blue: white could not be
      // read there (round 13 P1).
      expect(colours('Bookmarks'), contains(AppColors.brandBlue));
      expect(colours('Bookmarks'), isNot(contains(AppColors.white)));
      await finger.up();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(colours('Bookmarks'), hasLength(1));
    });

    for (final (Phone phone, double textSize) in <(Phone, double)>[
      for (final Phone phone in phones) ...<(Phone, double)>[(phone, 1), (phone, 1.15)],
    ]) {
      testOnPhone('${phone.name}, text x$textSize: every label whole and not squeezed, the selected one inside its pill '
          'and inside the shape it is lit in, the ends clear, no label at a neighbour\'s pill', (
        WidgetTester tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = textSize;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, signedIn: true, mode: GlassMode.frosted);
        await usePhone(tester, phone);
        final Set<double?> sizesSeen = <double?>{};
        for (final String page in pages) {
          // (tapAt, not tap: over the selected tab the plain copy of the label is clipped away, so a tap "on" it
          // lands on the selected copy that lies exactly over it, which is what a finger does too.)
          await tester.tapAt(tester.getCenter(glassWords(page).first));
          await tester.pumpAndSettle();
          final String where = '$page selected, ${phone.name}';
          expect(find.byKey(const Key('shell-post')), hasPost(page) ? findsOneWidget : findsNothing, reason: where);

          // The bar: the package's widget less the 20 it keeps clear on each side.
          final Rect whole = tester.getRect(find.byType(GlassTabBar));
          final Rect bar = Rect.fromLTRB(
            whole.left + AppMetrics.tabBarSideInset,
            whole.top + AppMetrics.tabBarBottomGap,
            whole.right - AppMetrics.tabBarSideInset,
            whole.bottom - AppMetrics.tabBarBottomGap,
          );
          expect(bar.left, AppMetrics.tabBarSideInset, reason: where);
          expect(
            bar.right,
            closeTo(
              phone.size.width -
                  AppMetrics.tabBarSideInset -
                  (hasPost(page) ? AppCards.postButton + AppCards.postButtonGap : 0),
              0.01,
            ),
            reason: where,
          );

          final List<Rect> drawn = <Rect>[];
          for (final ShellTab t in shellTabs) {
            final List<Element> copies = glassWords(t.label).evaluate().toList();
            expect(copies, isNotEmpty, reason: '"${t.label}" with $where');
            final Rect first = tester.getRect(find.byElementPredicate((Element e) => e == copies.first));
            for (final Element copy in copies) {
              final Finder words = find.byElementPredicate((Element e) => e == copy);
              expectWhole(tester, words, '"${t.label}" with $where');
              // Both copies of a label lie exactly on each other (apart, "Bookmarks" once read "3ookmarks").
              final Rect rect = tester.getRect(words);
              expect(rect.left, closeTo(first.left, 0.01), reason: 'the two copies of "${t.label}" with $where');
              expect(rect.right, closeTo(first.right, 0.01), reason: 'the two copies of "${t.label}" with $where');
              sizesSeen.add((copy.widget as Text).style?.fontSize);
            }
            drawn.add(first);
          }
          expectRowFits(drawn, bar.left, bar.right, where);

          final int at = shellTabs.indexWhere((ShellTab t) => t.label == page);
          final Rect selected = drawn[at];
          // The package's pill, or the wider one laid under "Looking For" (both copies of the tab carry it).
          final Finder wide = find.byKey(const Key('tab-pill-wide'), skipOffstage: false);
          expect(wide, page == 'Looking For' ? findsWidgets : findsNothing, reason: where);
          final Rect lit = wide.evaluate().isEmpty ? pillOf(bar, at) : tester.getRect(wide.first);
          expect(lit.center.dx, closeTo(pillOf(bar, at).center.dx, 0.01), reason: where);
          if (page == 'Looking For') {
            expect(lit.top, closeTo(bar.top + AppMetrics.tabPillInset, 0.01), reason: where);
            expect(lit.bottom, closeTo(bar.bottom - AppMetrics.tabPillInset, 0.01), reason: where);
          }
          // Its own air inside the pill; and inside the narrower shape it is lit in, where it stands up to 3.2 to one
          // side, at least 2 points, so no letter of it falls outside and keeps the other colour. (Not on Services and
          // Looking For: the narrowed bar has no room for that, and at rest both copies are one colour: see above.)
          for (final (Rect shape, double air) in <(Rect, double)>[
            (lit, AppMetrics.tabLabelPillAir - 0.01),
            if (!hasPost(page) || page == 'Home') (litOf(bar, at), 2),
          ]) {
            expect(selected.left - shape.left, greaterThanOrEqualTo(air),
                reason: '$where: ${selected.left - shape.left} on the left');
            expect(shape.right - selected.right, greaterThanOrEqualTo(air),
                reason: '$where: ${shape.right - selected.right} on the right');
          }
          expectClearOfPill(drawn, lit, at, where);
          // The selected label is in the middle of its pill ("Services" and "Bookmarks" were 3 points off: round 8).
          expect(selected.center.dx, closeTo(pillOf(bar, at).center.dx, 1), reason: where);
        }
        expect(sizesSeen, hasLength(1), reason: 'the labels change size between tabs on ${phone.name}: $sizesSeen');
      });
    }
  });

  group('the sums, with the iPhone font\'s own widths', () {
    // The five labels in the iPhone's system font (SF Pro, semibold), measured on the Mac with Core Text on
    // 2026-12-21 at sizes from 6 to 14.3 points (14.3 is 11 at the 130 % the bar's text stops at), with no letter
    // spacing. The font is NOT drawn in proportion: a point of size is worth 6.03 points of "Looking For" at 8 and
    // 5.62 at 14.3. These are the Mac's numbers; the bar measures the phone's own font as it runs.
    const List<double> measuredAt = <double>[6, 6.5, 7, 7.5, 8, 8.5, 9, 9.5, 10, 10.5, 11, 12, 14.3];
    const Map<String, List<double>> glyphs = <String, List<double>>{
      'Services': <double>[
        27.316, 29.390, 31.459, 33.501, 35.484, 37.470, 39.428, 41.358, 43.262, 45.179, 47.072, 50.789, 59.127, //
      ],
      'Looking For': <double>[
        37.161, 39.978, 42.790, 45.565, 48.259, 50.955, 53.614, 56.236, 58.820, 61.422, 63.993, 69.037, 80.349, //
      ],
      'Home': <double>[
        18.221, 19.637, 21.052, 22.454, 23.825, 25.198, 26.557, 27.903, 29.235, 30.574, 31.901, 34.519, 40.437, //
      ],
      'Chats': <double>[
        18.374, 19.778, 21.180, 22.565, 23.913, 25.262, 26.594, 27.910, 29.208, 30.514, 31.806, 34.346, 40.056, //
      ],
      'Bookmarks': <double>[
        35.090, 37.785, 40.477, 43.137, 45.732, 48.328, 50.894, 53.430, 55.934, 58.454, 60.948, 65.855, 76.907, //
      ],
    };
    const double base = 11;
    const int n = 5;

    /// How wide [label] is drawn at [size] points on the screen: between two measured sizes, in proportion; plus the
    /// tab label's 0.06 after each letter.
    double widthOf(String label, double size) {
      final double onScreen = size.clamp(measuredAt.first, measuredAt.last);
      int i = 0;
      while (i < measuredAt.length - 2 && measuredAt[i + 1] < onScreen) {
        i++;
      }
      final double along = (onScreen - measuredAt[i]) / (measuredAt[i + 1] - measuredAt[i]);
      final List<double> row = glyphs[label]!;
      return row[i] + (row[i + 1] - row[i]) * along + AppType.tabLabel.letterSpacing! * label.length;
    }

    /// What the shell works out as the widest a label may be on a screen [screen] wide (`_tabLabelRoom`).
    double roomOn(double screen) {
      final double bar = screen - 2 * AppMetrics.tabBarSideInset;
      final double inPill = bar / n - 2 * AppMetrics.tabPillInset - 2 * AppMetrics.tabLabelPillAir;
      final double narrowed = bar - AppCards.postButton - AppCards.postButtonGap;
      final double besideButton = (narrowed - 2 * AppMetrics.tabBarEndAir) / n;
      return math.min(inPill, besideButton);
    }

    /// The size the bar gives the labels on a screen [screen] wide (before the phone's text-size setting, [textScale],
    /// multiplies it), and how wide "Looking For" is then drawn.
    ({double size, double widest}) fitOn(double screen, {double textScale = 1}) => fitTabLabels(
          room: roomOn(screen),
          textScale: textScale,
          widestAt: (double onScreen) => widthOf('Looking For', onScreen),
        );

    test('every label is measured, and "Looking For" is the widest at every size', () {
      for (final ShellTab t in shellTabs) {
        expect(glyphs[t.label], hasLength(measuredAt.length), reason: 'measure "${t.label}" in the iPhone font');
      }
      expect(shellTabs.length, n);
      for (final double size in measuredAt) {
        for (final ShellTab t in shellTabs) {
          expect(widthOf(t.label, size), lessThanOrEqualTo(widthOf('Looking For', size)),
              reason: '${t.label} at $size');
        }
      }
      expect(widthOf('Looking For', base), closeTo(64.65, 0.01));
    });

    test('the size the labels share: 10.4 on the 440 phone, smaller and never under the floor on narrower ones', () {
      final Map<double, double> sizes = <double, double>{
        for (final Phone phone in phones) phone.size.width: fitOn(phone.size.width).size,
      };
      // What fits is 6.03, 8.02, 8.57, 8.69, 9.02, 10.10 and 10.48; each is taken down to a whole tenth of a point.
      expect(sizes[320], closeTo(6.0, 0.0001));
      expect(sizes[375], closeTo(8.0, 0.0001));
      expect(sizes[390], closeTo(8.5, 0.0001));
      expect(sizes[393], closeTo(8.6, 0.0001));
      expect(sizes[402], closeTo(9.0, 0.0001));
      expect(sizes[430], closeTo(10.1, 0.0001));
      expect(sizes[440], closeTo(10.4, 0.0001));
      for (final double size in sizes.values) {
        expect(size, greaterThanOrEqualTo(AppType.tabLabelSmallest));
      }
      // Too narrow even for the floor (no iPhone is): the size stops there and the room shrinks instead.
      expect(fitOn(300).size, AppType.tabLabelSmallest);
    });

    test('the size is measured, not only worked out: one proportion alone leaves "Looking For" too wide', () {
      for (final Phone phone in phones.where((Phone p) => p.size.width < 440)) {
        final double room = roomOn(phone.size.width);
        final double byProportion =
            tabLabelFontSize(widestScaled: widthOf('Looking For', base), room: room, textScale: 1);
        // (By 0.2 of a point on the 430 phone, by a whole point on the 375 one.)
        expect(widthOf('Looking For', byProportion), greaterThan(room + 0.1), reason: phone.name);
        final ({double size, double widest}) fit = fitOn(phone.size.width);
        expect(fit.size, lessThan(byProportion), reason: phone.name);
        expect(fit.widest, lessThanOrEqualTo(room + tabLabelFitWithin), reason: phone.name);
        // No smaller than it has to be: a tenth of a point of size, about 0.6 of a point of "Looking For", at most.
        expect(fit.widest, greaterThan(room - 0.6), reason: '${phone.name}: the labels could be larger');
      }
    });

    test('on every phone the longest label has its room: 5 inside the pill when selected, 8 from the bar\'s end on '
        'Home, and clear air before Home\'s pill', () {
      for (final Phone phone in phones) {
        final double screen = phone.size.width;
        final ({double size, double widest}) fit = fitOn(screen);
        final double drawn = fit.widest;
        final double fullBar = screen - 2 * AppMetrics.tabBarSideInset;
        final double homeBar = fullBar - AppCards.postButton - AppCards.postButtonGap;

        // Selected, full width: the label in the middle of its fifth, the pill 4 in from the fifth's edges.
        final double inPill = (fullBar / n - 2 * AppMetrics.tabPillInset - drawn) / 2;
        expect(inPill, greaterThanOrEqualTo(AppMetrics.tabLabelPillAir - tabLabelFitWithin), reason: phone.name);

        // On the three tabs with the "+": with the iPhone font's own widths, the selected label is in the middle of its
        // pill, and on each side of it the labels keep 8 from the bar's end and clear air between them and the pill.
        final List<double> widths = <double>[for (final ShellTab t in shellTabs) widthOf(t.label, fit.size)];
        for (final int at in shellPostDoors.keys) {
          final String where = '${phone.name}, ${shellTabs[at].label} selected';
          final double extra = narrowPillExtra(homeBar, n, widths[at]);
          final List<double> shifts = tabLabelShifts(
              barWidth: homeBar, widths: widths, endAir: AppMetrics.tabBarEndAir, selected: at, pillExtra: extra);
          Rect label(int i) {
            final double centre = homeBar / n * (i + 0.5) + shifts[i];
            return Rect.fromLTRB(centre - widths[i] / 2, 0, centre + widths[i] / 2, 1);
          }

          final double pill = narrowPillWidth(homeBar, n);
          final Rect lit = Rect.fromLTRB(AppMetrics.tabPillInset + at * pill - extra, 0, AppMetrics.tabPillInset + (at + 1) * pill + extra, 1);
          final List<Rect> row = <Rect>[for (int i = 0; i < n; i++) label(i)];
          expect(row[at].center.dx, closeTo(lit.center.dx, 0.01), reason: where);
          expect(row[at].left - lit.left, greaterThanOrEqualTo(AppMetrics.tabLabelPillAir - 0.0001), reason: where);
          expectRowFits(row, 0, homeBar, where);
          expectClearOfPill(row, lit, at, where);
        }
        // And no label is wider than its fifth, which would squeeze it.
        expect(homeBar / n, greaterThanOrEqualTo(drawn), reason: phone.name);
      }
    });

    test('the phone\'s text setting: a larger one changes nothing on a phone, where its whole step does not fit; in a '
        'wide window the labels follow it; a smaller one makes them smaller', () {
      const double big = AppType.chromeMaxTextScale;
      for (final Phone phone in phones) {
        final double room = roomOn(phone.size.width);
        final ({double size, double widest}) normal = fitOn(phone.size.width);
        final ({double size, double widest}) large = fitOn(phone.size.width, textScale: big);
        // The same size on the screen, so the same width, as at the normal setting.
        expect(large.size * big, closeTo(normal.size, 0.0001), reason: phone.name);
        expect(large.widest, closeTo(normal.widest, 0.0001), reason: phone.name);
        expect(large.widest, lessThanOrEqualTo(room + tabLabelFitWithin), reason: phone.name);
      }
      // The reference phone: 11 at 130 % would be 14.3 and "Looking For" 81 wide in 62 of room. It stays the 10.4 on
      // the screen it is at the normal setting.
      expect(fitOn(440, textScale: big).size * big, closeTo(10.4, 0.0001));
      // A 768-wide window (a tablet held upright uses the phone's bar): 127.6 of room, so the labels follow the
      // setting to 14.3 on the screen.
      expect(roomOn(768), closeTo(127.6, 0.01));
      expect(fitOn(768, textScale: big).size, base);
      // A smaller text setting (85 %): on the reference phone 9.35 on the screen; on the 393-wide one 9.35 would be
      // 56.1 wide in 52.6 of room, so it is the same 8.6 as at the normal setting.
      expect(fitOn(440, textScale: 0.85).size, base);
      expect(fitOn(393, textScale: 0.85).size * 0.85, closeTo(8.6, 0.0001));
      // And smaller still (75 %): 8.25 on the screen fits everywhere, so the labels are simply that small.
      expect(fitOn(393, textScale: 0.75).size, base);
    });

    test('the shifts: the air on each side is shared out, the end keeps its least, and odd cases move nothing', () {
      final List<double> even = tabLabelShifts(barWidth: 200, widths: <double>[30, 20, 30, 20, 30], endAir: 4);
      expect(even[2], 0);
      // The two sides mirror each other.
      expect(even[0], closeTo(-even[4], 0.0001));
      expect(even[1], closeTo(-even[3], 0.0001));
      // A larger least at the end is kept, and what is left is shared by the rest.
      final List<double> ends = tabLabelShifts(barWidth: 200, widths: <double>[30, 20, 30, 20, 30], endAir: 20);
      expect(20 + ends[0] - 15, closeTo(20, 0.0001), reason: 'the first label starts 20 in');
      // The first tab selected: its label in the middle of its pill (4 in, 38.4 wide), the others clear of it.
      final List<double> first =
          tabLabelShifts(barWidth: 200, widths: <double>[30, 20, 30, 20, 30], endAir: 4, selected: 0);
      expect(20 + first[0], closeTo(4 + 38.4 / 2, 0.0001));
      expect(60 + first[1] - 10, greaterThan(4 + 38.4));
      expect(tabLabelShifts(barWidth: 200, widths: <double>[50], endAir: 8), <double>[0]);
      expect(tabLabelShifts(barWidth: 200, widths: <double>[50, 50], endAir: 8), <double>[0, 0]);
    });
  });
}
