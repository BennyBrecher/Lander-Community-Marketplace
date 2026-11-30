// Choosing a photo from the phone's photo library, or taking one with its camera, behind a small provider so a
// widget test can hand in a pretend photo without opening a real library or camera.
//
// SRS 4.2 (hardware): LCM never NEEDS a camera; a stored photo is always enough. On a phone that has a camera, LCM
// may offer "Take photo" as well; if the student says no to the camera, the photo library still works.
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'listing_photo.dart';

/// Something that can ask the student for one photo. Null back means they closed the library (or the camera)
/// without choosing.
abstract interface class PhotoPicker {
  Future<ListingPhoto?> pickFromLibrary();

  /// True when this phone has a camera to offer "Take photo" with. The iPhone Simulator has none.
  bool get hasCamera;

  /// Opens the camera. Only called when [hasCamera] is true.
  Future<ListingPhoto?> takePhoto();
}

/// The real one: the iPhone's own photo library screen and camera, through the image_picker package.
///
/// The create-an-account wizard uses it too, for the profile picture, with a smaller [longestSide]: there is one
/// photo picker in the app, and it lives here because listings needed it first.
class LibraryPhotoPicker implements PhotoPicker {
  LibraryPhotoPicker([ImagePicker? picker, this.longestSide = listingLongestSide]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// The longest side a chosen photo is shrunk to, in pixels.
  final double longestSide;

  /// A listing's photo: a phone photo is about 4000 across; the biggest place LCM shows one (the listing's page,
  /// 440 points at 3 pixels each) needs about 1320, so 1600 is plenty and keeps the photo small in memory.
  static const double listingLongestSide = 1600;

  /// True inside the iPhone Simulator, which has no camera. Every app the Simulator runs is given the setting
  /// SIMULATOR_DEVICE_NAME; a real iPhone has no such setting.
  static bool get _onSimulator => Platform.isIOS && Platform.environment.containsKey('SIMULATOR_DEVICE_NAME');

  @override
  bool get hasCamera => !kIsWeb && _picker.supportsImageSource(ImageSource.camera) && !_onSimulator;

  @override
  Future<ListingPhoto?> pickFromLibrary() => _pick(ImageSource.gallery);

  @override
  Future<ListingPhoto?> takePhoto() => _pick(ImageSource.camera);

  Future<ListingPhoto?> _pick(ImageSource source) async {
    final XFile? file = await _picker.pickImage(
      source: source,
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
