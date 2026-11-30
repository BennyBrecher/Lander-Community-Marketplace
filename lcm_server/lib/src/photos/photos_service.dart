// The Photos module, as far as it is built: attaching finished uploads to a listing. It owns the photo table.
// NOT built yet: beginPhotoUpload and finishPhotoUpload (presigned S3 links), so no photo row can exist yet and
// every listing is created without photos. Listings already call this service, so photos work the day those
// two methods land.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../shared/rule_failure.dart';

/// A listing shows at most five photos, cover first (SDD table T-tbmethods, createListing).
const maxListingPhotos = 5;

class PhotosService {
  const PhotosService();

  /// Makes [photoIds], in order, the photos of a listing; position 0 is the cover. Each photo must be the
  /// owner's own finished listing upload, attached to nothing else. Photos the listing had before and that are
  /// no longer in the list are detached; the retention sweep removes detached photos.
  Future<void> setListingPhotos(
    Session session,
    Transaction tx, {
    required int ownerId,
    required int listingId,
    required List<int> photoIds,
  }) async {
    if (photoIds.length > maxListingPhotos) {
      throw RuleFailure.invalid(
        'photoIds',
        'A listing has at most $maxListingPhotos photos.',
      );
    }
    if (photoIds.toSet().length != photoIds.length) {
      throw RuleFailure.invalid('photoIds', 'A photo is in the list twice.');
    }

    final current = await Photo.db.find(
      session,
      where: (t) => t.listingId.equals(listingId),
      transaction: tx,
    );
    if (current.isEmpty && photoIds.isEmpty) return;

    final wanted = photoIds.isEmpty
        ? <Photo>[]
        : await Photo.db.find(
            session,
            where: (t) => t.id.inSet(photoIds.toSet()),
            transaction: tx,
            lockMode: LockMode.forUpdate,
          );
    final byId = {for (final photo in wanted) photo.id!: photo};
    for (final id in photoIds) {
      final photo = byId[id];
      final usable =
          photo != null &&
          photo.ownerId == ownerId &&
          photo.purpose == PhotoPurpose.listing &&
          photo.status == PhotoStatus.ready &&
          (photo.listingId == null || photo.listingId == listingId);
      if (!usable) {
        throw RuleFailure.invalid(
          'photoIds',
          'A photo is no longer available. Add it again.',
        );
      }
    }

    // Detach everything first, so no two rows ever share a position while the new order is written.
    for (final photo in current) {
      await Photo.db.updateRow(
        session,
        photo.copyWith(listingId: null, position: null),
        transaction: tx,
      );
    }
    for (var position = 0; position < photoIds.length; position++) {
      await Photo.db.updateRow(
        session,
        byId[photoIds[position]]!.copyWith(
          listingId: listingId,
          position: position,
        ),
        transaction: tx,
      );
    }
  }
}
