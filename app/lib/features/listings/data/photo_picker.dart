// Choosing a photo from the phone's photo library, behind a small provider so a widget test can hand in a
// pretend photo without opening a real library.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'listing_photo.dart';

/// Something that can ask the student for one photo. Null back means they closed the library without choosing.
abstract interface class PhotoPicker {
  Future<ListingPhoto?> pickFromLibrary();
}

/// The real one: iPhone's own photo library screen, through the image_picker package.
class LibraryPhotoPicker implements PhotoPicker {
  LibraryPhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// The longest side a chosen photo is shrunk to, in pixels. A phone photo is about 4000 across; the biggest
  /// place LCM shows one (the listing's page, 440 points at 3 pixels each) needs about 1320, so 1600 is plenty
  /// and keeps the photo small in memory.
  static const double longestSide = 1600;

  @override
  Future<ListingPhoto?> pickFromLibrary() async {
    final XFile? file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: longestSide,
      maxHeight: longestSide,
      // 85 % JPEG quality: no visible loss, a much smaller file.
      imageQuality: 85,
    );
    if (file == null) return null;
    return ListingPhoto(await file.readAsBytes(), name: file.name);
  }
}

/// The picker the post form uses. Tests replace it with one that returns a picture straight away.
final Provider<PhotoPicker> photoPickerProvider = Provider<PhotoPicker>((Ref ref) => LibraryPhotoPicker());
