// A photo the seller chose for a listing, kept as its bytes in the phone's memory (no server yet).
import 'package:flutter/foundation.dart';

/// One photo, as the bytes of a JPEG or PNG file.
///
/// THE PHOTO STAYS ON THE PHONE. Uploading it (to Amazon S3, the AWS file store) comes with the backend; until
/// then a posted listing and its photo live in memory and are gone when the app is closed, like the rest of it.
@immutable
class ListingPhoto {
  const ListingPhoto(this.bytes, {this.name = ''});

  /// The picture file itself, byte by byte.
  final Uint8List bytes;

  /// The file's name on the phone, e.g. "IMG_0004.jpg". Only for telling photos apart; never shown.
  final String name;

  // Two photos are equal when they hold the very SAME bytes (not a copy of them). Comparing a few million bytes one
  // by one on every redraw would be slow, and a new pick from the library always brings new bytes, so this is
  // enough to tell "the same photo" from "a different photo".
  @override
  bool operator ==(Object other) => other is ListingPhoto && identical(other.bytes, bytes) && other.name == name;

  @override
  int get hashCode => Object.hash(identityHashCode(bytes), name);

  @override
  String toString() => 'ListingPhoto($name, ${bytes.length} bytes)';
}
