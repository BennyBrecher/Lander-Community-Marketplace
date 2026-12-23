// Tests for the shared pieces every screen uses: prices, initials, the section header, badges, the main button,
// the empty state, the toast, the soft backing behind the bars, and the fade at the ends of a scrolling list.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/glass/glass.dart' show ProgressiveBlur;
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/account_avatar.dart';
import 'package:lcm/core/widgets/badge.dart';
import 'package:lcm/core/widgets/chrome_backing.dart';
import 'package:lcm/core/widgets/empty_state.dart';
import 'package:lcm/core/widgets/fade_mask.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/core/widgets/price_tag.dart';
import 'package:lcm/core/widgets/section_header.dart';
import 'package:lcm/core/widgets/toast.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Puts [child] on a pretend screen with everything a shared widget expects around it.
Future<void> pumpPiece(WidgetTester tester, Widget child, {GlassMode mode = GlassMode.solid}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs), glassModeProvider.overrideWithValue(mode)],
      child: MaterialApp(
        home: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

void main() {
  group('PriceTag.format', () {
    test('whole dollars have no cents; cents show two places', () {
      expect(PriceTag.format(12), r'$12');
      expect(PriceTag.format(12.5), r'$12.50');
    });
    test('thousands get a comma', () {
      expect(PriceTag.format(1200), r'$1,200');
      expect(PriceTag.format(1234567), r'$1,234,567');
    });
    test('nothing to pay is written Free, and housing is per month', () {
      expect(PriceTag.format(0), 'Free');
      expect(PriceTag.format(850, perMonth: true), r'$850/mo');
    });
  });

  group('initialsFromName', () {
    test('the first letters of the first and the last word of the NAME, in capitals', () {
      expect(initialsFromName('Yoni Adler'), 'YA');
      expect(initialsFromName('Rivka bat Sarah Levi'), 'RL');
      expect(initialsFromName('  ari   tennenbaum '), 'AT');
    });
    test('one word gives one letter; a blank name gives a question mark', () {
      expect(initialsFromName('Ari'), 'A');
      expect(initialsFromName('   '), '?');
    });
  });
  group('SectionHeader', () {
    testWidgets('shows the kicker in capitals, the title as a heading, and See all', (WidgetTester tester) async {
      int taps = 0;
      await pumpPiece(
        tester,
        SectionHeader(kicker: '03 · 6 live auctions', title: 'Bids ending soon', onSeeAll: () => taps++),
      );
      expect(find.text('03 · 6 LIVE AUCTIONS'), findsOneWidget);
      expect(find.text('Bids ending soon'), findsOneWidget);
      await tester.tap(find.text('See all'));
      expect(taps, 1);
      // The tap area is at least 44 tall and 72 wide, though the words are small.
      final Size area = tester.getSize(find.bySemanticsLabel('See all'));
      expect(area.height, greaterThanOrEqualTo(44));
      expect(area.width, greaterThanOrEqualTo(72));
    });

    testWidgets('a kicker longer than 34 characters is refused, not cut', (WidgetTester tester) async {
      await pumpPiece(tester, const SectionHeader(kicker: '01 · this kicker is much too long to fit', title: 'x'));
      expect(tester.takeException(), isAssertionError);
    });
  });

  group('LcmBadge', () {
    testWidgets('every tone carries its word', (WidgetTester tester) async {
      await pumpPiece(
        tester,
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            LcmBadge(label: 'Active', tone: BadgeTone.active),
            LcmBadge(label: 'Pending', tone: BadgeTone.pending),
            LcmBadge(label: 'Sold', tone: BadgeTone.sold),
            LcmBadge(label: '2h 14m', tone: BadgeTone.timed),
            LcmBadge(label: 'Live', tone: BadgeTone.live, pulse: false),
            LcmBadge(label: 'SOLD', tone: BadgeTone.solid),
          ],
        ),
      );
      for (final String word in <String>['Active', 'Pending', 'Sold', '2h 14m', 'Live', 'SOLD']) {
        expect(find.text(word), findsOneWidget);
      }
    });

    testWidgets('the Live dot holds still when Reduce Motion is on', (WidgetTester tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpPiece(tester, const LcmBadge(label: 'Live', tone: BadgeTone.live));
      // If anything were still animating, this would never finish.
      await tester.pumpAndSettle();
      expect(find.text('Live'), findsOneWidget);
    });
  });

  group('MainButton', () {
    testWidgets('runs its action when tapped, and is at least 44 tall', (WidgetTester tester) async {
      int taps = 0;
      await pumpPiece(tester, MainButton(label: 'Post a listing', onPressed: () => taps++, height: 52));
      await tester.tap(find.text('Post a listing'));
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(tester.getSize(find.byType(MainButton)).height, greaterThanOrEqualTo(44));
    });

    testWidgets('with no action it is greyed out but still readable', (WidgetTester tester) async {
      await pumpPiece(tester, const MainButton(label: 'No matches', onPressed: null));
      final Text label = tester.widget<Text>(find.text('No matches'));
      expect(label.style?.color, AppColors.inkSecondary);
    });
  });

  testWidgets('EmptyState shows a title, one sentence and one button', (WidgetTester tester) async {
    int taps = 0;
    await pumpPiece(
      tester,
      EmptyState(
        icon: AppIcons.savedOff,
        title: 'Nothing saved yet',
        message: 'Tap the bookmark on any listing to keep it here.',
        actionLabel: 'Browse listings',
        onAction: () => taps++,
      ),
    );
    expect(find.text('Nothing saved yet'), findsOneWidget);
    expect(find.text('Tap the bookmark on any listing to keep it here.'), findsOneWidget);
    await tester.tap(find.text('Browse listings'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  group('toast', () {
    testWidgets('appears with its words and button, runs the action, and leaves', (WidgetTester tester) async {
      int undone = 0;
      await pumpPiece(
        tester,
        Builder(
          builder: (BuildContext context) => MainButton(
            label: 'Remove',
            onPressed: () =>
                showLcmToast(context, message: 'Removed from Saved', actionLabel: 'Undo', onAction: () => undone++),
          ),
        ),
      );
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(find.text('Removed from Saved'), findsOneWidget);
      // The button's tap area is at least 44 x 44.
      final Size area = tester.getSize(find.byKey(const Key('toast-action')));
      expect(area.height, greaterThanOrEqualTo(44));
      expect(area.width, greaterThanOrEqualTo(44));

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.text('Removed from Saved'), findsNothing);
    });

    testWidgets('stays for four seconds, then leaves by itself', (WidgetTester tester) async {
      await pumpPiece(
        tester,
        Builder(
          builder: (BuildContext context) => MainButton(
            label: 'Save',
            onPressed: () => showLcmToast(context, message: 'Saved'),
          ),
        ),
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 3900));
      expect(find.text('Saved'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsNothing);
    });

    testWidgets('handed a place that has left the screen, it shows nothing and throws nothing',
        (WidgetTester tester) async {
      late BuildContext gone;
      await pumpPiece(
        tester,
        Builder(
          builder: (BuildContext context) {
            gone = context;
            return const Text('Here');
          },
        ),
      );
      await pumpPiece(tester, const Text('Elsewhere'));
      expect(gone.mounted, isFalse);
      showLcmToast(gone, message: 'Saved');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Saved'), findsNothing);
    });
  });

  group('ChromeBacking', () {
    test('solid from the screen\'s edge to the bar\'s edge, still solid for the first quarter of the fade, nothing at '
        'the end, never stronger on the way', () {
      final ({List<Color> colors, List<double> stops}) wash =
          ChromeBacking.edgeWash(AppColors.canvas, cover: 168, fade: AppMetrics.chromeFade);
      expect(wash.colors.length, wash.stops.length);
      expect(wash.stops.first, 0);
      expect(wash.stops.last, 1);
      expect(wash.colors.last.a, 0);
      const double total = 168 + AppMetrics.chromeFade;
      for (int i = 0; i < wash.colors.length; i++) {
        // Nothing shows behind the controls: every stop up to 4 points past the bar's edge is fully solid.
        if (wash.stops[i] * total <= 168 + AppMetrics.chromeFade * ChromeBacking.holdShare + 1e-9) {
          expect(wash.colors[i].a, 1, reason: 'at ${wash.stops[i] * total}');
        }
        if (i > 0) {
          expect(wash.colors[i].a, lessThanOrEqualTo(wash.colors[i - 1].a));
          expect(wash.stops[i], greaterThanOrEqualTo(wash.stops[i - 1]));
        }
      }
    });

    testWidgets('no blur anywhere in it (review round 3: the blur smeared words and the board\'s frame)', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(padding: EdgeInsets.only(top: 62, bottom: 34)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ChromeBacking(topCover: 168, bottomCover: 84, boardAmount: 1, edges: 24),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.byType(ImageFiltered), findsNothing);
      expect(find.byType(ProgressiveBlur), findsNothing);
      // The middle and the two side columns at each edge: six plain gradients.
      expect(find.byType(DecoratedBox), findsNWidgets(6));
    });
  });

  group('FadeMask.gradient', () {
    test('clear at a faded end, solid in the middle, and the two fades never overlap', () {
      final ({List<Color> colors, List<double> stops}) g =
          FadeMask.gradient(extent: 400, start: true, end: true, length: 36, clearEdge: 10);
      expect(g.colors.first.a, 0);
      expect(g.colors.last.a, 0);
      expect(g.stops, <double>[0, 10 / 400, 46 / 400, 1 - 46 / 400, 1 - 10 / 400, 1]);
      // An end that is not faded stays solid right to the edge.
      final ({List<Color> colors, List<double> stops}) oneEnd =
          FadeMask.gradient(extent: 400, start: false, end: true, length: 24);
      expect(oneEnd.colors.first.a, 1);
      expect(oneEnd.colors.last.a, 0);
      // On a short strip each fade stops at the middle.
      final ({List<Color> colors, List<double> stops}) short =
          FadeMask.gradient(extent: 40, start: true, end: true, length: 36);
      expect(short.stops[2], lessThanOrEqualTo(0.5));
      expect(short.stops[3], greaterThanOrEqualTo(0.5));
    });
  });
}
