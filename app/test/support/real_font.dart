// Test helper: draws the app's words in a real font for one test file, so a test can tell whether words are cut.
//
// A widget test draws every letter in a stand-in font whose letters are each a square as wide as the text is tall,
// about twice as wide as a browser draws them, so "this name is cut" there says little about what a reader sees.
// The browser build draws with Roboto, and the Flutter SDK keeps a copy of Roboto for its own use; this loads that
// copy under the family name the app's text asks for in a laptop's window (a test run as a Mac asks for Apple's
// system font, which a test does not have), and, for a phone test that asks, under the iPhone's family names too.
// It changes nothing outside the test file that calls it.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The family the app's text asks for when a test runs as a Mac ([TargetPlatform.macOS]).
const String _macFamily = '.AppleSystemUIFont';

/// The families the app's text asks for when a test runs as an iPhone ([TargetPlatform.iOS]).
const List<String> _phoneFamilies = <String>['CupertinoSystemText', 'CupertinoSystemDisplay'];

/// Loads Roboto (regular, medium and bold) under the Mac's family name. Call it from `setUpAll`.
Future<void> loadRealFont() => _loadRobotoAs(<String>[_macFamily]);

/// The same for a test run as an iPhone as well, so a phone test can tell whether words are cut. (Roboto is close to
/// the iPhone's own font in width, much closer than the stand-in.) Call it from `setUpAll`.
Future<void> loadRealFontOnPhone() => _loadRobotoAs(<String>[_macFamily, ..._phoneFamilies]);

Future<void> _loadRobotoAs(List<String> families) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final String root = Platform.environment['FLUTTER_ROOT'] ?? '';
  for (final String family in families) {
    final FontLoader loader = FontLoader(family);
    for (final String weight in <String>['Regular', 'Medium', 'Bold']) {
      final File file = File('$root/bin/cache/artifacts/material_fonts/Roboto-$weight.ttf');
      if (!file.existsSync()) throw StateError('No Roboto in the Flutter SDK at ${file.path}');
      final Uint8List bytes = file.readAsBytesSync();
      loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }
}
