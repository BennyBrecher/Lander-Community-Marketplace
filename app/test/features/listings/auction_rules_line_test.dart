// The rules line of an auction's page on a small iPhone (375 points wide, an iPhone SE). The line is too long for one
// row there. It must break after the dot, so that "ends Sun 27 Dec at 7:41 PM" goes down whole; before 2026-12-27 it
// broke at the last space and left "PM" alone on the second line.
//
// Drawn in a real font (test/support/real_font.dart): the stand-in font's letters are about twice as wide, so where
// it breaks a line says little about a phone. The test also lays the same words out with ordinary spaces, to show
// that at this width it is the ties that keep the end time whole.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';

import '../../support/dashboard_driver.dart' show openAddress;
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

/// Noon on 25 December 2026, so that an end two days on reads "Sun 27 Dec at 7:41 PM": the line the fault was seen on.
final DateTime _now = DateTime(2026, 12, 25, 12);
final DateTime _end = DateTime(2026, 12, 27, 19, 41);

const String _tie = '\u00A0';

/// The lines of the Text found by [text] as the screen breaks them, top to bottom, without the spaces at their ends.
List<String> _linesOf(WidgetTester tester, Finder text) {
  final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(text);
  final String words = paragraph.text.toPlainText();
  final List<StringBuffer> lines = <StringBuffer>[];
  double? top;
  for (int i = 0; i < words.length; i++) {
    final List<TextBox> boxes = paragraph.getBoxesForSelection(TextSelection(baseOffset: i, extentOffset: i + 1));
    // A letter drawn lower than the line so far starts the next line. (A space at a line's end may have no box.)
    if (boxes.isNotEmpty && (top == null || boxes.first.top > top + 1)) {
      lines.add(StringBuffer());
      top = boxes.first.top;
    }
    if (lines.isNotEmpty) lines.last.write(words[i]);
  }
  return <String>[for (final StringBuffer line in lines) line.toString().trim()];
}

void main() {
  setUpAll(loadRealFontOnPhone);

  testOnPhone('on a 375-point phone the line breaks after the dot, and "ends Sun 27 Dec at 7:41 PM" stays whole', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, now: _now);
    // An iPhone SE: 375 by 667 points, 20 kept clear at the top.
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(375, 667) * 2;
    tester.view.padding = const FakeViewPadding(top: 40);
    tester.view.viewPadding = tester.view.padding;
    // The test's real font (Roboto) is a little narrower than the iPhone's own, in which the line was too long for
    // this phone; here it would just fit. With the phone's text one step larger (115 %) it is too long here as well.
    tester.platformDispatcher.textScaleFactorTestValue = 1.15;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    containerOf(tester).read(postedListingsProvider.notifier).add(
          Listing(
            id: 'lot',
            title: 'Oak desk',
            price: 15,
            categorySlug: 'other',
            condition: ListingCondition.good,
            description: 'Solid oak.',
            seller: const Seller(id: 'covy', name: 'Covy Stuhl', major: 'Finance', classYear: 2027, verified: true),
            pickupSpot: 'Lander lobby',
            postedAt: _now.subtract(const Duration(hours: 3)),
            photoCount: 1,
            auction: Auction(currentBid: 15, bidCount: 0, endsAt: _end, minIncrease: 5),
          ),
        );
    await tester.pump();
    await openAddress(tester, RoutePaths.listing('lot'));

    final Finder rules = find.byKey(const Key('detail-auction-rules'));
    const String tail = 'ends${_tie}Sun${_tie}27${_tie}Dec${_tie}at${_tie}7:41${_tie}PM';
    expect(tester.widget<Text>(rules).data, 'Bids go up by at least \$5 · $tail');
    // Two lines: everything up to the dot, then the end time, whole.
    expect(_linesOf(tester, rules), <String>['Bids go up by at least \$5 ·', tail]);

    // The ties are what keep it whole. The same words with ordinary spaces, drawn at the same width in the same
    // letters, fill the first line as far as it goes and leave less than the end time on the second.
    final RenderParagraph drawn = tester.renderObject<RenderParagraph>(rules);
    final String loose = drawn.text.toPlainText().replaceAll(_tie, ' ');
    final TextPainter painter = TextPainter(
      text: TextSpan(text: loose, style: drawn.text.style),
      textDirection: TextDirection.ltr,
      textScaler: drawn.textScaler,
    )..layout(maxWidth: drawn.constraints.maxWidth);
    addTearDown(painter.dispose);
    expect(painter.computeLineMetrics(), hasLength(2));
    final TextRange lastLine = painter.getLineBoundary(TextPosition(offset: loose.length - 1));
    final String left = loose.substring(lastLine.start, lastLine.end).trim();
    expect(left.length, lessThan(tail.length), reason: 'with ordinary spaces the second line is "$left"');
    expect(left, endsWith('PM'));
    expect(tester.takeException(), isNull);
  });
}
