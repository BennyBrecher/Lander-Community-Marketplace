// The Bounty Board's "Looking for something?" card at large text on small phones (round 7, 2026-12-21): at 200 % the
// button ran 8 points past the card and the sentence had no room at all. The card is now as tall as its words.
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/pump_app.dart';
import '../../support/real_font.dart';

void main() {
  setUpAll(loadRealFontOnPhone);

  // The first paper on the board, whose sentence lost its last word on a 375-wide iPhone (round 8 P2, 2026-12-22). The
  // sizes between the steps stand in for the iPhone's font, whose lines run a little longer than the test font's.
  for (final double width in <double>[320, 360, 375, 390, 393, 430]) {
    testOnPhone('at ${width.toInt()} wide the first card shows all its words at every text size', (
      WidgetTester tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, signedIn: true);
      tester.view.physicalSize = Size(width, 667) * phonePixelRatio;
      await tester.pumpAndSettle();
      await tester.tap(tab('Looking For'));
      await tester.pumpAndSettle();
      for (final double scale in <double>[1, 1.05, 1.1, 1.15, 1.2, 1.3, 1.6, 2]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpAndSettle();
        final Finder card = find.byKey(const Key('bounty-masthead'));
        final RenderBox paper = tester.renderObject<RenderBox>(card);
        final List<String> said = <String>[];
        for (final Element e in find.descendant(of: card, matching: find.byType(RichText)).evaluate()) {
          final RenderParagraph p = e.renderObject! as RenderParagraph;
          said.add(p.text.toPlainText().replaceAll('\u00A0', ' '));
          expect(p.didExceedMaxLines, isFalse, reason: '$scale ${said.last}');
          // (Its padding is 20; the paper hangs tilted, which moves a corner by up to 2.)
          final double end = p.localToGlobal(Offset(0, p.size.height), ancestor: paper).dy;
          expect(end, lessThanOrEqualTo(paper.size.height - 17), reason: '$scale ${said.last}');
        }
        expect(said, <String>[
          'THE BOUNTY BOARD',
          "Can't find it? Ask for it.",
          'Each note is something a student is looking for. Tap one you can help with.',
        ]);
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final double width in <double>[320, 375, 390]) {
    for (final double scale in <double>[1, 1.15, 1.3, 2]) {
      testOnPhone('at ${width.toInt()} wide and text x$scale the card shows all its words and its whole button', (
        WidgetTester tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, signedIn: true);
        tester.view.physicalSize = Size(width, 667) * phonePixelRatio;
        await tester.pumpAndSettle();
        await tester.tap(tab('Looking For'));
        await tester.pumpAndSettle();
        final Finder card = find.byKey(const Key('bounty-post-card'));
        final Finder words = find.descendant(of: card, matching: find.byType(RichText));
        final List<String> said = <String>[];
        for (final Element e in words.evaluate()) {
          final RenderParagraph p = e.renderObject! as RenderParagraph;
          said.add(p.text.toPlainText());
          expect(p.didExceedMaxLines, isFalse, reason: said.last);
          expect(said.last, isNot(contains('…')));
        }
        expect(said, contains('Looking for something?'));
        expect(said.where((String s) => s.startsWith('Post what you need')), hasLength(1));
        // In the card's own points (it hangs tilted): the button ends inside the card, above its margin.
        final RenderBox paper = tester.renderObject<RenderBox>(card);
        final RenderBox button = tester.renderObject<RenderBox>(find.byKey(const Key('bounty-post')));
        final double end = button.localToGlobal(Offset(0, button.size.height), ancestor: paper).dy;
        expect(end, lessThanOrEqualTo(paper.size.height - 16));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
