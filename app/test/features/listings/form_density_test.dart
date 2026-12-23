// Widget tests for how much the post form and the filters sheet show at rest (review round 2, item 4, and round
// 3): the post form's preview is one line whatever is filled in, so Title and Category start on the first screen
// with or without a photo; and neither the form nor the filters sheet leaves a half-hidden row in the fade above its button.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/features/listings/data/listing_photo.dart';
import 'package:lcm/features/listings/data/photo_picker.dart';
import 'package:lcm/features/listings/presentation/filters_sheet.dart';

import '../../support/pump_app.dart';
import '../../support/real_font.dart';
import 'listing_photo_test.dart' show FakePhotoPicker, testPhotoBytes;
import 'post_listing_test.dart' show openForm;

/// The height of the post form's pinned bar (the missing-fields line and the button) above the home bar.
const double postBarHeight = AppCards.formRow + AppSpace.s12 + 18 + AppSpace.s8 + AppSpace.s8;

void main() {
  testOnPhone('at 440 x 956 the post form shows Title and the first Category chips whole without scrolling', (
    WidgetTester tester,
  ) async {
    await openForm(tester);
    // Where the fade above the pinned bar begins: anything below it is dimmed.
    const double clearBottom = 956 - phoneSafeBottom - postBarHeight - AppMetrics.chromeFade;
    // The test font draws every letter as a square, so its chips are far wider than the iPhone's and wrap onto
    // more rows (Category takes four rows here, two on the phone; Condition two, one on the phone). So the check
    // is on each heading's FIRST row, which is on the first screen even with the wide font; the phone's capture
    // (reports/captures/ios/fix-r2/10-post-form.png) shows every row.
    //
    // Condition was on the first screen too while the form offered six placeholder categories. Since the categories
    // are the server's eleven (2026-12-13) their chips take more rows, and Condition is one short scroll away.
    for (final Key key in const <Key>[
      Key('post-title'),
      Key('post-category-textbooks-course-materials'),
    ]) {
      final Rect rect = tester.getRect(find.byKey(key));
      expect(rect.top, greaterThan(phoneSafeTop + AppMetrics.headerHeight), reason: '$key under the header');
      expect(rect.bottom, lessThanOrEqualTo(clearBottom), reason: '$key reaches into the fade above the button');
    }
    // Their labels are on the first screen too (Title and Category carry "Required" since SRS slice 2).
    for (final String label in const <String>['Title  Required', 'Category  Required']) {
      expect(tester.getRect(find.text(label, findRichText: true)).bottom, lessThanOrEqualTo(clearBottom), reason: label);
    }
  });

  testOnPhone('the filters sheet rests with every heading on show above one whole row, and nothing half-hidden', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await tester.tap(find.byKey(const Key('home-filters')));
    await tester.pumpAndSettle();
    final Finder list = find.descendant(of: find.byType(FiltersSheet), matching: find.byType(Scrollable)).first;
    final double clearBottom = tester.getRect(list).bottom - AppMetrics.chromeFade;
    // Each heading with the first control under it.
    const Map<String, Key> firstControl = <String, Key>{
      'SORT BY': Key('sort-bestMatch'),
      'CATEGORY': Key('filter-category-textbooks-course-materials'),
      'PRICE': Key('filter-price-any'),
      'MAJOR': Key('filter-major-Accounting'),
      'CONDITION': Key('filter-condition-newItem'),
    };
    int headingsOnShow = 0;
    for (final MapEntry<String, Key> section in firstControl.entries) {
      final Finder heading = find.text(section.key);
      if (heading.evaluate().isEmpty || tester.getRect(heading).top >= tester.getRect(list).bottom) continue;
      headingsOnShow++;
      expect(tester.getRect(heading).bottom, lessThanOrEqualTo(clearBottom), reason: '${section.key} is in the fade');
      expect(
        tester.getRect(find.byKey(section.value)).bottom,
        lessThanOrEqualTo(clearBottom),
        reason: '${section.key} has no whole row of controls under it',
      );
    }
    // Sort by and Category are on show at rest. (Price was too until SRS slice 2 gave the sort list a fifth row,
    // Best match, and the price section its two boxes; the sheet now rests after the Category chips, and Price and
    // Format are one short scroll away.)
    expect(headingsOnShow, greaterThanOrEqualTo(2));
  });

  // Last, in Roboto (support/real_font.dart): which line the photo buttons take depends on how wide their words are,
  // and the stand-in letters are twice as wide as a phone's. (The tests above count rows in the stand-in font.)
  group('in a real font', () {
    setUpAll(loadRealFontOnPhone);

    testOnPhone('the preview stays one line once there is a title and a photo, so the first screen does not change', (
      WidgetTester tester,
    ) async {
      final FakePhotoPicker picker = FakePhotoPicker(ListingPhoto(testPhotoBytes, name: 'IMG_0007.png'));
      await pumpApp(tester, signedIn: true, overrides: [photoPickerProvider.overrideWithValue(picker)]);
      await tester.tap(find.byKey(const Key('shell-account')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account-post')));
      await tester.pumpAndSettle();
      final Finder preview = find.byKey(const Key('post-preview'));
      expect(tester.getSize(preview).height, lessThan(AppCards.standardTileHeight));
      expect(find.descendant(of: preview, matching: find.text('Your title')), findsOneWidget);
      // Where the Title box and the first Condition chip sit before anything is filled in.
      final double titleTop = tester.getRect(find.byKey(const Key('post-title'))).top;
      final double conditionTop = tester.getRect(find.byKey(const Key('post-condition-newItem'))).top;

      await tester.enterText(find.byKey(const Key('post-title')), 'Desk lamp');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('post-photo-add')));
      await tester.pumpAndSettle();
      // Still one line (review round 3: it used to grow into the full card and push Condition under the Post bar),
      // now with the title typed, the photo, and Change and Remove in place of Photo.
      expect(tester.getSize(preview).height, lessThan(AppCards.standardTileHeight));
      expect(find.descendant(of: preview, matching: find.text('Desk lamp')), findsOneWidget);
      expect(find.byKey(const Key('post-photo-change')), findsOneWidget);
      expect(find.byKey(const Key('post-photo-remove')), findsOneWidget);
      // Nothing below the preview moved: the form's first screen is the same with a photo as without one.
      expect(tester.getRect(find.byKey(const Key('post-title'))).top, titleTop);
      expect(tester.getRect(find.byKey(const Key('post-condition-newItem'))).top, conditionTop);
    });
  });
}
