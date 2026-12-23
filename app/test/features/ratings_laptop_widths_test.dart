// The three laptop layouts the ratings work redesigned, pumped at every width a reviewer checks them at (1024, 1200,
// 1280, 1320, 1360 and 1440): the staff's and the developer's ratings table, "Ratings about you", and the business
// dashboard's Overview (its figure tiles, its services table and its ratings table). Each must lay out with no
// overflow, and the words decided to show whole must not be cut: a service's name in the Overview's services table
// and in its ratings table, a service's name in the staff's table, a request's title in the For column, and every
// tile's label, figure and words.
//
// The words are drawn in Roboto, the browser build's font (support/real_font.dart): the test's stand-in font draws
// each letter about twice as wide as a browser does, so "cut" there would not be what a reader sees.
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/auth/data/people.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

/// The widths, each in a window 900 tall.
const List<double> widths = <double>[1024, 1200, 1280, 1320, 1360, 1440];

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Every finder's text that ends cut ("…" or lines left out), as "where: words".
List<String> cutIn(Finder where, String label) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines)
          '$label: ${(e.widget as RichText).text.toPlainText()}',
    ];

/// The keys in the tree that start with [prefix] and do not hold any of [without].
List<String> keysStarting(String prefix, {List<String> without = const <String>[]}) => <String>{
      for (final Element e in find.byWidgetPredicate((Widget w) => w.key is ValueKey<String>).evaluate())
        if ((e.widget.key! as ValueKey<String>).value case final String k
            when k.startsWith(prefix) && !without.any(k.contains))
          k,
    }.toList();

/// The cut words in the staff's (or the developer's) ratings table: what a rating is about, which holds a service's
/// whole name on up to two lines.
List<String> cutInStaffTable() => <String>[
      for (final String row in keysStarting(
        'dash-rating-',
        without: <String>['state', 'keep', 'restore', 'remove', 'for-'],
      ))
        ...cutIn(
          find.descendant(of: keyed(row), matching: find.textContaining('Service: ', findRichText: true)),
          row,
        ),
    ];

void main() {
  setUpAll(loadRealFont);
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  testOnDesktop('the words are drawn in a real font, not the stand-in', (WidgetTester tester) async {
    await openStaffDesktop(tester, size: const Size(1440, 900));
    await go(tester, DeskSection.ratings);
    // In the stand-in font every letter is as wide as the text is tall: these 13 letters would be 11 × 13 + spacing.
    expect(tester.getSize(find.text('WHAT IT SAYS')).width, lessThan(11 * 12 * 0.8));
  });

  for (final double width in widths) {
    final Size size = Size(width, 900);

    testOnDesktop('at $width wide the staff\'s ratings table lays out, a service\'s name whole', (
      WidgetTester tester,
    ) async {
      await openStaffDesktop(tester, size: size);
      await go(tester, DeskSection.ratings);
      expect(tester.takeException(), isNull);
      expect(keysStarting('dash-rating-rating-'), isNotEmpty);
      expect(cutInStaffTable(), isEmpty);
    });

    testOnDesktop('at $width wide the developer\'s ratings table lays out, its college on the quiet line', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester, size: size);
      await go(tester, DeskSection.ratings);
      expect(tester.takeException(), isNull);
      expect(cutInStaffTable(), isEmpty);
      // Below the split the college goes on the quiet line with "From ...", never on the bold one.
      expect(find.textContaining('Service: Calc Clinic · ', skipOffstage: false), findsNothing);
      // (It is a quiet line of its own since the ratings review: the words "Lander College" alone. This line used to
      // look for " · Lander College", which the practice admin page left under the dashboard drew; since
      // 2026-12-17 the developer opens the dashboard from Account, so nothing else draws it.)
      if (width < 1360) expect(find.text('Lander College', skipOffstage: false), findsWidgets);
    });

    testOnDesktop('at $width wide "Ratings about you" lays out, each request\'s title whole in For', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
      await useWindow(tester, size);
      await openAddress(tester, RoutePaths.myRatings);
      expect(tester.takeException(), isNull);
      final List<String> fors = keysStarting('my-rating-for-');
      expect(fors, hasLength(5));
      for (final String key in fors) {
        expect(cutIn(keyed(key), key), isEmpty);
        // And it has the room to be read: two lines at most, not a narrow column of one or two words a line.
        final RenderParagraph title = tester.renderObject<RenderParagraph>(
          find.descendant(of: keyed(key), matching: find.byType(RichText)),
        );
        final double line = title.getFullHeightForCaret(const TextPosition(offset: 0));
        expect(title.size.height, lessThanOrEqualTo(2 * line + 1), reason: key);
      }
      expect(cutIn(keyed('my-ratings-table'), 'table'), isEmpty, reason: 'its headings, dates and stars');
      // The panel sits beside the table only where both have room; above it in a narrower window.
      final Rect panel = tester.getRect(keyed('my-ratings-summary'));
      final Rect table = tester.getRect(keyed('my-ratings-table'));
      if (width >= 1360) {
        expect(panel.right, lessThan(table.left));
      } else {
        expect(panel.bottom, lessThan(table.top));
      }
    });

    testOnDesktop('at $width wide the business Overview lays out: the tiles, the services table and the ratings '
        'table, each service\'s name whole', (WidgetTester tester) async {
      await openBusinessDesktop(tester, size: size);
      expect(tester.takeException(), isNull);
      expect(cutIn(keyed('biz-tiles'), 'tiles'), isEmpty);
      // The table beside "Needs you" or under it, a service's name whole on up to two lines either way.
      for (final String row in keysStarting('biz-services-list-', without: <String>['status', 'rating', 'open'])) {
        expect(cutIn(keyed(row), row), isEmpty);
      }
      expect(keysStarting('biz-services-list-p'), isNotEmpty);
      // The ratings of every service, each with its service named.
      final List<String> ratings = keysStarting('biz-rating-', without: <String>['report', 'reported', 'when']);
      expect(ratings, isNotEmpty);
      for (final String row in ratings) {
        expect(cutIn(keyed(row), row), isEmpty);
      }
    });
  }

  testOnDesktop('the Overview\'s five tiles share one row from 1280 up, and go three to a row at 1024', (
    WidgetTester tester,
  ) async {
    await openBusinessDesktop(tester, size: const Size(1280, 900));
    final double top = tester.getTopLeft(keyed('biz-tile-views')).dy;
    for (final String tile in <String>['bookmarks', 'chats', 'waiting', 'rating']) {
      expect(tester.getTopLeft(keyed('biz-tile-$tile')).dy, top, reason: tile);
    }
    await useWindow(tester, const Size(1024, 900));
    final double narrowTop = tester.getTopLeft(keyed('biz-tile-views')).dy;
    expect(tester.getTopLeft(keyed('biz-tile-chats')).dy, narrowTop);
    expect(tester.getTopLeft(keyed('biz-tile-waiting')).dy, greaterThan(narrowTop));
    expect(tester.takeException(), isNull);
  });

  testOnDesktop('a row the mouse is over is tinted until it leaves, and its grey "Removed" chip stays visible', (
    WidgetTester tester,
  ) async {
    await openStaffDesktop(tester, size: const Size(1440, 900));
    await go(tester, DeskSection.ratings);
    await click(tester, 'dash-ratings-removed');
    final String row = keysStarting('dash-rating-rating-').single;
    final String id = row.substring('dash-rating-'.length);
    Color rowTint() => tester
        .widget<ColoredBox>(find.descendant(of: keyed(row), matching: find.byType(ColoredBox)).first)
        .color;
    Color chipFill() {
      final Finder chip = find.descendant(of: keyed('dash-rating-state-$id'), matching: find.byType(Container));
      return (tester.widget<Container>(chip.first).decoration! as ShapeDecoration).color!;
    }

    expect(tester.widget<DashChip>(keyed('dash-rating-state-$id')).words, 'Removed');
    final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(keyed('dash-rating-state-$id')));
    await tester.pumpAndSettle();
    expect(rowTint(), AppColors.rowHover);
    expect(chipFill(), AppColors.separator, reason: 'darker than the tint, so the chip does not vanish into it');
    await mouse.moveTo(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(rowTint(), AppColors.transparent);
    expect(chipFill(), AppColors.statusSoldFill);
  });
}
