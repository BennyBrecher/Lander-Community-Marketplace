// The listing form's preview shows its small line of capitals whole on a phone (features/listings/presentation/
// post_listing_screen.dart, _PreviewKicker). The line used to be held to one line and faded at the column's edge, so
// editing a listing in Electronics read "ELECTRONICS · LIKE" on an iPhone 17 Pro Max, with "NEW" gone.
//
// On phones 375, 393 and 440 wide, for every top-level category with every condition: every word of the line is
// drawn, none is broken across two lines, nothing runs past the column, and the words still sit beside the picture.
// Where the line fits on one line (a short category) it stays on one line, with its dot. The words are drawn in
// Roboto (support/real_font.dart).
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/category_providers.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_photo.dart';
import 'package:lcm/features/listings/data/photo_picker.dart';
import 'package:lcm/features/listings/data/listing_words.dart';

import '../../support/dashboard_driver.dart' show openAddress;
import '../../support/pump_app.dart';
import '../../support/real_font.dart';
import '../large_text_fit_test.dart' show brokenWords;
import 'listing_photo_test.dart' show FakePhotoPicker, testPhotoBytes;

const List<({Size size, double top, double bottom})> _phones = <({Size size, double top, double bottom})>[
  (size: Size(375, 667), top: 20, bottom: 0),
  (size: Size(393, 852), top: 59, bottom: 34),
  (size: Size(440, 956), top: 62, bottom: 34),
];

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

Future<void> _open(WidgetTester tester, ({Size size, double top, double bottom}) phone, String address) async {
  await pumpApp(tester, signedIn: true);
  tester.view.physicalSize = phone.size * phonePixelRatio;
  tester.view.padding = FakeViewPadding(top: phone.top * phonePixelRatio, bottom: phone.bottom * phonePixelRatio);
  tester.view.viewPadding = tester.view.padding;
  await tester.pumpAndSettle();
  await openAddress(tester, address);
}

Future<void> _tap(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key).last);
  await tester.pumpAndSettle();
}

/// The small line as drawn: its paragraphs, top to bottom.
List<RenderParagraph> _lines(WidgetTester tester) => <RenderParagraph>[
      for (final Element e in find
          .descendant(
            of: _keyed('post-preview-kicker'),
            matching: find.byType(RichText, skipOffstage: false),
            matchRoot: true,
            skipOffstage: false,
          )
          .evaluate())
        e.renderObject! as RenderParagraph,
    ];

/// Checks the small line reads [whole] ("ELECTRONICS · LIKE NEW"): every word of it drawn and none broken. A
/// category too long for three lines of a narrow column may end early, after a whole word, with "…"; [mayEndEarly]
/// says whether this one may.
void _expectWhole(WidgetTester tester, String whole, String at, {bool mayEndEarly = false}) {
  final List<RenderParagraph> lines = _lines(tester);
  expect(lines, isNotEmpty, reason: at);
  final List<String> parts = whole.split(' · ');
  final List<String> drawn = <String>[for (final RenderParagraph p in lines) p.text.toPlainText()];
  if (drawn.length == 1 && parts.length > 1) {
    // On one line, with its dot.
    expect(drawn.single, whole, reason: at);
  } else {
    // A line each, without the dot.
    expect(drawn.length, parts.length, reason: at);
    for (int i = 0; i < parts.length; i++) {
      if (drawn[i] == parts[i]) continue;
      expect(mayEndEarly && i == 0, isTrue, reason: '"${drawn[i]}" is not "${parts[i]}" $at');
      // Ends with "…" straight after a whole word of the category.
      expect(drawn[i], endsWith('…'), reason: at);
      final String kept = drawn[i].substring(0, drawn[i].length - 1);
      expect(parts[i], startsWith(kept), reason: at);
      expect(
        parts[i].substring(kept.length),
        matches(RegExp('^[ ,]')),
        reason: '"${drawn[i]}" ends after a whole word $at',
      );
    }
  }
  final Rect column = tester.getRect(_keyed('post-preview-kicker'));
  for (final RenderParagraph line in lines) {
    final String words = line.text.toPlainText();
    expect(line.didExceedMaxLines, isFalse, reason: '"$words" is not cut $at');
    expect(brokenWords(line), isEmpty, reason: '"$words" has no word in two pieces $at');
    // No word runs past the room the line was given: nothing fades or is clipped at the edge. (A letter's box
    // carries the gap that follows it, under a point.)
    for (final RegExpMatch word in RegExp(r'\S+').allMatches(words)) {
      for (final TextBox box
          in line.getBoxesForSelection(TextSelection(baseOffset: word.start, extentOffset: word.end))) {
        expect(box.right, lessThanOrEqualTo(line.size.width + 1), reason: '"${word.group(0)}" $at');
      }
    }
    expect(line.size.width, lessThanOrEqualTo(column.width + 0.01), reason: '"$words" $at');
    // Never smaller than the tab bar's labels.
    expect(line.textScaler.scale(11), greaterThanOrEqualTo(8), reason: '"$words" $at');
  }
  // Still beside the picture, inside the preview.
  final Rect preview = tester.getRect(_keyed('post-preview'));
  expect(column.left, greaterThan(preview.left + 120), reason: at);
  expect(column.right, lessThanOrEqualTo(preview.right + 0.01), reason: at);
}

void main() {
  setUpAll(loadRealFontOnPhone);

  for (final ({Size size, double top, double bottom}) phone in _phones) {
    final int wide = phone.size.width.round();

    testOnPhone('$wide wide: editing a listing in Electronics shows "ELECTRONICS · LIKE NEW" whole', (
      WidgetTester tester,
    ) async {
      await _open(tester, phone, RoutePaths.editListing('e8'));
      _expectWhole(tester, 'ELECTRONICS · LIKE NEW', 'at $wide wide');
      expect(tester.takeException(), isNull);
    });

    testOnPhone('$wide wide: every category with every condition is whole, and the preview stays a short line', (
      WidgetTester tester,
    ) async {
      await _open(tester, phone, RoutePaths.postListing);
      final CategoryCatalog catalog = containerOf(tester).read(categoryCatalogProvider);
      final List<CatalogCategory> tops = catalog.offeredTopLevel;
      expect(tops.length, greaterThanOrEqualTo(6));
      for (final CatalogCategory category in tops) {
        await _tap(tester, 'post-category-${category.slug}');
        for (final ListingCondition condition in ListingCondition.values) {
          await _tap(tester, 'post-condition-${condition.name}');
          final String at = '${category.name}, ${condition.label}, at $wide wide';
          final String name = catalog.shownNameOf(category.slug).toUpperCase();
          // A room has no condition worth printing (the card's own rule).
          final String whole =
              pricedPerMonth(catalog, category.slug) ? name : '$name · ${condition.label.toUpperCase()}';
          // Only the longest name ("Sports, hobbies & personal care") can be too long for three lines of a narrow
          // column.
          _expectWhole(tester, whole, at, mayEndEarly: name.split(' ').length >= 5);
          // The preview is still one short line of the form: its picture, with the words beside it.
          expect(tester.getSize(_keyed('post-preview')).height, lessThan(142), reason: at);
          expect(tester.takeException(), isNull, reason: at);
        }
      }
    });
  }

  testOnPhone('where the whole line fits on one line it stays on one line, with its dot', (WidgetTester tester) async {
    await _open(tester, _phones.last, RoutePaths.postListing);
    await _tap(tester, 'post-category-electronics');
    await _tap(tester, 'post-condition-good');
    expect(_lines(tester).map((RenderParagraph p) => p.text.toPlainText()).toList(), <String>['ELECTRONICS · GOOD']);
  });

  testOnPhone('at 130 % text the line is whole too', (WidgetTester tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final ({Size size, double top, double bottom}) phone in _phones) {
      await _open(tester, phone, RoutePaths.editListing('e8'));
      _expectWhole(tester, 'ELECTRONICS · LIKE NEW', 'at 130 %, ${phone.size.width.round()} wide');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });

  testOnPhone('with a photo chosen ("Change" and "Remove" stand where "Photo" did) the line is whole too; where '
      'the words would be left too narrow the buttons go under the line', (WidgetTester tester) async {
    for (final ({Size size, double top, double bottom}) phone in _phones) {
      final int wide = phone.size.width.round();
      final FakePhotoPicker picker = FakePhotoPicker(ListingPhoto(testPhotoBytes, name: 'IMG_0007.png'));
      await pumpApp(tester, signedIn: true, overrides: <Override>[photoPickerProvider.overrideWithValue(picker)]);
      tester.view.physicalSize = phone.size * phonePixelRatio;
      tester.view.padding = FakeViewPadding(top: phone.top * phonePixelRatio, bottom: phone.bottom * phonePixelRatio);
      tester.view.viewPadding = tester.view.padding;
      await tester.pumpAndSettle();
      await openAddress(tester, RoutePaths.editListing('e8'));
      await _tap(tester, 'post-photo-add');
      expect(_keyed('post-photo-change'), findsOneWidget);
      await Scrollable.ensureVisible(tester.element(_keyed('post-preview')), alignment: 0.5);
      await tester.pumpAndSettle();
      _expectWhole(tester, 'ELECTRONICS · LIKE NEW', 'with a photo at $wide wide');
      // The words keep at least the room their longest word needs.
      final double words = tester.getSize(_keyed('post-preview-kicker')).width;
      final Rect preview = tester.getRect(_keyed('post-preview'));
      final Rect change = tester.getRect(_keyed('post-photo-change'));
      final bool under = change.top >= preview.bottom;
      expect(under || change.left >= preview.right, isTrue, reason: 'beside the line or under it at $wide wide');
      if (!under) expect(preview.right - (preview.left + 120 + 16), greaterThanOrEqualTo(64), reason: '$wide wide');
      expect(words, greaterThan(0));
      expect(tester.takeException(), isNull, reason: 'with a photo at $wide wide');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });
}
