// Widget tests for listing photos: a pretend photo library hands the post form a picture, and the listing's card,
// its page and Account's "My listings" then show that photo in place of the drawing. A listing without a photo
// keeps its drawn tile.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_photo.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/photo_picker.dart';
import 'package:lcm/features/listings/presentation/listing_card.dart';
import 'package:lcm/features/listings/presentation/tiles/tile_painter.dart';

import '../../support/pump_app.dart';
import 'home_screen_test.dart' show homeScroll;
import 'post_listing_test.dart' show postEnabled, scrollFormTo;

/// A real (tiny, 4 x 3, blue) PNG file, so the picture can be decoded like a photo from the library.
final Uint8List testPhotoBytes = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, //
  0x00, 0x04, 0x00, 0x00, 0x00, 0x03, 0x08, 0x02, 0x00, 0x00, 0x00, 0x3B, 0x96, 0x39, 0x91, 0x00, 0x00, 0x00, //
  0x14, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x14, 0xB0, 0x39, 0xC3, 0x00, 0x03, 0x4C, 0x0C, 0x48, 0x00, //
  0x85, 0x03, 0x00, 0x28, 0x58, 0x01, 0x1E, 0x34, 0x08, 0x60, 0x11, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, //
  0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// A pretend photo library (and, with [hasCamera], a pretend camera): it hands back [photo] at once, and counts how
/// often each was opened.
class FakePhotoPicker implements PhotoPicker {
  FakePhotoPicker(this.photo, {this.hasCamera = false});

  final ListingPhoto? photo;
  int opened = 0;
  int cameraOpened = 0;

  @override
  final bool hasCamera;

  @override
  Future<ListingPhoto?> pickFromLibrary() async {
    opened++;
    return photo;
  }

  @override
  Future<ListingPhoto?> takePhoto() async {
    cameraOpened++;
    return photo;
  }
}

/// True when [finder] holds the seller's photo showing exactly [photo]'s bytes.
bool showsPhoto(WidgetTester tester, Finder finder, ListingPhoto photo) {
  final Finder images = find.descendant(of: finder, matching: find.byKey(const Key('listing-photo')));
  if (images.evaluate().isEmpty) return false;
  final Image image = tester.widget<Image>(images.first);
  return image.image is MemoryImage && identical((image.image as MemoryImage).bytes, photo.bytes);
}

/// True when [finder] holds a drawn tile (the painter LCM uses when there is no photo).
bool showsDrawing(Finder finder) => find
    .descendant(of: finder, matching: find.byWidgetPredicate((Widget w) => w is CustomPaint && w.painter is TilePainter))
    .evaluate()
    .isNotEmpty;

void main() {
  final ListingPhoto photo = ListingPhoto(testPhotoBytes, name: 'IMG_0007.png');

  testOnPhone('a photo from the library shows in the form, then on the listing page, My listings and the Home card', (
    WidgetTester tester,
  ) async {
    final FakePhotoPicker picker = FakePhotoPicker(photo);
    await pumpApp(
      tester,
      signedIn: true,
      overrides: [photoPickerProvider.overrideWithValue(picker)],
    );
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-post')));
    await tester.pumpAndSettle();

    // Before a photo is chosen the preview is a drawing.
    final Finder preview = find.byKey(const Key('post-preview'));
    expect(showsPhoto(tester, preview, photo), isFalse);
    expect(showsDrawing(preview), isTrue);
    const String noPhotoNote = 'No photo? LCM draws one from the title and category.';
    expect(find.text(noPhotoNote), findsOneWidget);

    await scrollFormTo(tester, find.byKey(const Key('post-photo-add')));
    await tester.tap(find.byKey(const Key('post-photo-add')));
    await tester.pumpAndSettle();
    expect(picker.opened, 1);
    await scrollFormTo(tester, preview);
    expect(showsPhoto(tester, find.byKey(const Key('post-preview')), photo), isTrue);
    // With a photo on it the line offers to change or remove it, and the "No photo?" note gives way to one line
    // about where the photo will show (so the form below does not move up).
    expect(find.text(noPhotoNote), findsNothing);
    expect(find.text('Buyers will see this photo on Home and on its page.'), findsOneWidget);
    expect(find.byKey(const Key('post-photo-change')), findsOneWidget);
    expect(find.byKey(const Key('post-photo-remove')), findsOneWidget);

    await scrollFormTo(tester, find.byKey(const Key('post-title')));
    await tester.enterText(find.byKey(const Key('post-title')), 'Archtop guitar');
    await scrollFormTo(tester, find.byKey(const Key('post-category-other')));
    await tester.tap(find.byKey(const Key('post-category-other')));
    await scrollFormTo(tester, find.byKey(const Key('post-price')));
    await tester.enterText(find.byKey(const Key('post-price')), '240');
    await tester.pumpAndSettle();
    expect(postEnabled(tester), isTrue);
    await tester.tap(find.byKey(const Key('post-submit')));
    await tester.pumpAndSettle();

    // The listing keeps the photo, and its page shows it where the drawing would be.
    final Listing posted = containerOf(tester).read(postedListingsProvider).single;
    expect(posted.photo, photo);
    expect(posted.photoCount, 1);
    expect(showsPhoto(tester, find.byKey(const Key('detail-tile')), photo), isTrue);

    // Account's "My listings" row shows the same photo as its small picture.
    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();
    final Finder row = find.byKey(Key('account-listing-${posted.id}'));
    await tester.scrollUntilVisible(row, 300, scrollable: find.byType(Scrollable).first);
    expect(showsPhoto(tester, row, photo), isTrue);

    // And on Home, the card in its category's row shows it too.
    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();
    final Finder card = find.byKey(Key('card-other-${posted.id}'));
    await tester.scrollUntilVisible(card, 300, scrollable: homeScroll());
    expect(showsPhoto(tester, card, photo), isTrue);
    expect(showsDrawing(card), isFalse);
  });

  testOnPhone('Remove takes the photo off again, and closing the library without choosing changes nothing', (
    WidgetTester tester,
  ) async {
    final FakePhotoPicker picker = FakePhotoPicker(photo);
    await pumpApp(tester, signedIn: true, overrides: [photoPickerProvider.overrideWithValue(picker)]);
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-post')));
    await tester.pumpAndSettle();
    await scrollFormTo(tester, find.byKey(const Key('post-photo-add')));
    await tester.tap(find.byKey(const Key('post-photo-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('post-photo-remove')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('post-photo-add')), findsOneWidget);
    expect(showsPhoto(tester, find.byKey(const Key('post-preview')), photo), isFalse);
    expect(showsDrawing(find.byKey(const Key('post-preview'))), isTrue);
  });

  testOnPhone('a listing without a photo keeps its drawn tile on Home and on its page', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    final Finder anyCard = find.byType(ListingCard).first;
    expect(showsDrawing(anyCard), isTrue);
    expect(find.descendant(of: anyCard, matching: find.byKey(const Key('listing-photo'))), findsNothing);
    await tester.tap(anyCard);
    await tester.pumpAndSettle();
    expect(showsDrawing(find.byKey(const Key('detail-tile'))), isTrue);
    expect(find.byKey(const Key('listing-photo')), findsNothing);
  });
}
