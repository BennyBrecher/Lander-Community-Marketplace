// The widgets that show a listing's picture: the seller's own photo when there is one, otherwise the drawn tile
// (a picture on coloured paper) or, on the textbook shelf, a standing book cover. The drawing itself is in
// tile_painter.dart; what is drawn is decided in tile_objects.dart; the colours and the turn come from
// tile_look.dart.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../data/category_catalog.dart';
import '../../data/category_providers.dart';
import '../../data/listing.dart';
import '../../data/listing_photo.dart';
import 'tile_look.dart';
import 'tile_objects.dart';
import 'tile_painter.dart';

/// The name a picture travels under when it flies from a card to the listing's page (a "hero" is a picture that
/// travels between two screens; both ends must carry the same tag).
///
/// [source] says which card: the same listing can sit in two rows of Home at once, and two pictures on one
/// screen must not share a tag.
String tileHeroTag(String listingId, String source) => 'listing-tile:$source:$listingId';

/// Draws the picture while it is in flight between a card and the listing's page, bending its corners from
/// the card's round ones to the page's square ones on the way (and back). Pass it as a Hero's
/// `flightShuttleBuilder` at both ends.
Widget tileFlightShuttle(
  BuildContext flightContext,
  Animation<double> animation,
  HeroFlightDirection direction,
  BuildContext fromHeroContext,
  BuildContext toHeroContext,
) {
  final Widget from = (fromHeroContext.widget as Hero).child;
  final Widget to = (toHeroContext.widget as Hero).child;
  BorderRadius cornersOf(Widget picture) =>
      picture is ListingTile ? picture.corners : const BorderRadius.all(Radius.circular(AppRadius.tag));
  final BorderRadius start = cornersOf(from);
  final BorderRadius end = cornersOf(to);
  // The animation runs 0 to 1 from where the picture takes off to where it lands, on the way in and out.
  return AnimatedBuilder(
    animation: animation,
    child: to,
    builder: (BuildContext context, Widget? picture) => ClipRSuperellipse(
      borderRadius: BorderRadius.lerp(start, end, animation.value)!,
      child: picture,
    ),
  );
}

/// What the picture of [listing] shows. [catalog] says which top-level category its category belongs to.
TileSubject subjectOf(Listing listing, CategoryCatalog catalog) =>
    tileSubjectFor(title: listing.title, topSlug: catalog.familyOf(listing.categorySlug), course: listing.course);

/// The picture of a listing: the seller's photo when they chose one, otherwise the drawing on its coloured paper.
///
/// It fills the space it is given. [corners] is how round its corners are (a squircle: Apple's smooth corner).
class ListingTile extends ConsumerWidget {
  const ListingTile({
    required this.listing,
    this.stockIndex,
    this.corners = const BorderRadius.all(Radius.circular(AppRadius.tile)),
    super.key,
  });

  final Listing listing;

  /// Which of the four papers to use. Null = the one the listing's id picks.
  final int? stockIndex;

  final BorderRadius corners;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ListingPhoto? photo = listing.photo;
    if (photo != null) {
      return ClipRSuperellipse(
        borderRadius: corners,
        child: ListingPhotoView(photo: photo, label: 'Photo of ${listing.title}'),
      );
    }
    final TileSubject subject = subjectOf(listing, ref.watch(categoryCatalogProvider));
    final TileLook look = TileLook.forId(listing.id, stockIndex: stockIndex);
    return Semantics(
      image: true,
      label: 'Drawing of ${subject.spoken}',
      // RepaintBoundary: "draw this once and keep the result". Scrolling a row then moves finished pictures
      // around instead of drawing every shape again.
      child: RepaintBoundary(
        child: ClipRSuperellipse(
          borderRadius: corners,
          child: CustomPaint(
            painter: TilePainter(look: look, subject: subject),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

/// A book cover standing on its own, with a soft shadow under it and no paper behind: the shelf row.
class StandingCover extends ConsumerWidget {
  const StandingCover({required this.listing, super.key});

  final Listing listing;

  /// The words lettered on a sefer's cover: the title up to its first comma or long dash.
  static String seferWords(String title) => title.split(RegExp(r'\s—\s|,')).first.trim();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ListingPhoto? photo = listing.photo;
    final TileSubject subject = subjectOf(listing, ref.watch(categoryCatalogProvider));
    final TileLook look = TileLook.forId(listing.id);
    final bool courseBook = subject is BookCoverSubject;
    return Semantics(
      image: true,
      label: 'Drawing of ${subject.spoken}',
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Size size = constraints.biggest;
            final double scale = StandingCoverPainter.scaleFor(size);
            // The shadow sits under the cover itself (58 x 82 of the box), not under the pages beside it.
            return Stack(
              children: <Widget>[
                Positioned(
                  left: (size.width - coverBox.width * scale) / 2,
                  top: (size.height - coverBox.height * scale) / 2,
                  width: 58 * scale,
                  height: 82 * scale,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: courseBook ? look.cover.cover : AppCovers.sefer.cover,
                      borderRadius: BorderRadius.circular(3 * scale),
                      boxShadow: AppShadows.book,
                    ),
                  ),
                ),
                if (photo != null)
                  // The seller's photo of the book stands where the drawn cover would, the same size and shadow.
                  Positioned(
                    left: (size.width - coverBox.width * scale) / 2,
                    top: (size.height - coverBox.height * scale) / 2,
                    width: 58 * scale,
                    height: 82 * scale,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3 * scale),
                      child: ListingPhotoView(photo: photo, label: 'Photo of ${listing.title}'),
                    ),
                  )
                else
                  Positioned.fill(
                    child: CustomPaint(
                      painter: StandingCoverPainter(
                        look: look,
                        subject: subject,
                        title: seferWords(listing.title),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A seller's photo, filling the space it is given (cropped to fit, never stretched), on a pale grey ground that
/// shows for the moment before the photo is ready.
class ListingPhotoView extends StatelessWidget {
  const ListingPhotoView({required this.photo, required this.label, super.key});

  final ListingPhoto photo;

  /// What a screen reader says for it: "Photo of Desk lamp".
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: label,
      child: ColoredBox(
        color: AppColors.surfaceSunken,
        child: Image.memory(
          photo.bytes,
          key: const Key('listing-photo'),
          // "cover": fill the whole box and trim what spills over, the way the Photos app fills its squares.
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          // Keep showing the old photo while a new one is read, instead of flashing empty.
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
