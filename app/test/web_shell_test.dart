// The page a browser loads before the app is up (web/index.html): its tab says "LCM", not the project's folder name,
// and the icon request a browser makes by itself (/favicon.ico) is answered with the app's own icon. The page's
// description and the web app's manifest (web/manifest.json) name LCM and use its own colours, not Flutter's
// defaults ("A new Flutter project.", "lcm", Flutter's blue; 2026-12-17).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';

/// A colour as a page writes it: "#002F87".
String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

void main() {
  test('the tab says "LCM" while the app loads', () {
    final String page = File('web/index.html').readAsStringSync();
    expect(RegExp('<title>([^<]*)</title>').firstMatch(page)!.group(1), 'LCM');
    expect(page, contains('href="favicon.png?v=2"'));
  });

  // A browser keeps an icon by its address, so after Flutter's icon was replaced a browser that had it still showed
  // it (2026-12-20). Every icon's address carries "?v=2"; favicon.ico, which browsers ask for on their own, is as it
  // was. The two Android-shaped ("maskable") pictures carry "?v=3": their note was made smaller on 2026-12-21, so
  // that Android's round icon no longer trims its corners.
  test('every icon has a new address, so a browser fetches the new picture', () {
    final String page = File('web/index.html').readAsStringSync();
    expect(page, contains('<link rel="icon" type="image/png" sizes="64x64" href="favicon.png?v=2"/>'));
    expect(page, contains('<link rel="apple-touch-icon" sizes="192x192" href="icons/Icon-192.png?v=2">'));
    final Map<String, Object?> manifest =
        jsonDecode(File('web/manifest.json').readAsStringSync()) as Map<String, Object?>;
    final List<String> sources = <String>[
      for (final Object? icon in manifest['icons']! as List<Object?>) (icon! as Map<String, Object?>)['src']! as String,
    ];
    expect(sources, <String>[
      'icons/Icon-192.png?v=2',
      'icons/Icon-512.png?v=2',
      'icons/Icon-maskable-192.png?v=3',
      'icons/Icon-maskable-512.png?v=3',
    ]);
    for (final String source in sources) {
      expect(File('web/${source.split('?').first}').existsSync(), isTrue, reason: source);
    }
  });

  test('favicon.ico is the existing icon, whole, in an .ico wrapper of one picture', () {
    final Uint8List ico = File('web/favicon.ico').readAsBytesSync();
    final Uint8List png = File('web/favicon.png').readAsBytesSync();
    final ByteData head = ByteData.sublistView(ico, 0, 22);
    expect(head.getUint16(0, Endian.little), 0, reason: 'reserved');
    expect(head.getUint16(2, Endian.little), 1, reason: 'an icon');
    expect(head.getUint16(4, Endian.little), 1, reason: 'one picture');
    // The picture's size as its own header gives it (a PNG keeps width and height at bytes 16 to 23).
    final ByteData inside = ByteData.sublistView(png, 16, 24);
    expect(ico[6], inside.getUint32(0));
    expect(ico[7], inside.getUint32(4));
    expect(head.getUint32(14, Endian.little), png.length, reason: 'as long as favicon.png');
    expect(head.getUint32(18, Endian.little), 22, reason: 'straight after the table of contents');
    expect(ico.sublist(22), png, reason: 'the same bytes: no new image');
  });

  // What the bands do in a browser is checked in a browser; here only that the page's light colour is the app's.
  test('the script that colours the browser\'s strips knows the light page colour', () {
    final String page = File('web/index.html').readAsStringSync();
    expect(page, contains("var light = '${_hex(AppColors.canvas)}';"));
    expect(page, contains('html, body { margin: 0; background: ${_hex(AppColors.canvas)}; }'));
  });

  test('the page and the manifest name LCM and use its colours', () {
    const String description =
        'LCM, the Lander Community Marketplace: buy, sell and find '
        'student-run services, all from within your own college.';
    final String page = File('web/index.html').readAsStringSync();
    expect(page, contains('<meta name="description" content="$description">'));
    expect(page, contains('<meta name="apple-mobile-web-app-title" content="LCM">'));
    expect(page, isNot(contains('Flutter project')));
    final Map<String, Object?> manifest =
        jsonDecode(File('web/manifest.json').readAsStringSync()) as Map<String, Object?>;
    expect(manifest['name'], 'Lander Community Marketplace');
    expect(manifest['short_name'], 'LCM');
    expect(manifest['description'], description);
    expect(manifest['theme_color'], _hex(AppColors.brandBlue));
    // The opening splash on Android draws the icon on this colour, so it is the icon files' own navy, not the app's
    // brand blue: with the brand blue a darker square showed behind the note (seen on the emulator, 2026-12-21).
    expect(manifest['background_color'], '#00266B');
  });

  // While the app downloads and starts, the page shows the logo turning, not an empty page (2026-12-22: the owner
  // chose the eased turn, everywhere). It uses the app's own size, speed and background, draws the mark as two
  // outlines inside the page so it shows at once and stays sharp, is light whatever the device's setting (the app
  // is), sits still under "Reduce Motion", and goes away when Flutter draws its first frame.
  test('the page shows the turning logo until the app draws', () {
    final String page = File('web/index.html').readAsStringSync();
    expect(
      page,
      contains(
        '<div id="lcm-loading" role="progressbar" aria-label="Loading">'
        '<svg viewBox="0 0 512 512" aria-hidden="true"><path fill="#002D89" d="M305,60 ',
      ),
    );
    expect(page, contains('<path fill="#F8B601" d="M417,141 '));
    expect(page, contains('width: ${AppMetrics.spinnerPage.toInt()}px; height: ${AppMetrics.spinnerPage.toInt()}px;'));
    expect(
      page,
      contains('animation: lcm-turn ${AppMotion.spin.inMilliseconds}ms cubic-bezier(.6, 0, .3, 1) infinite;'),
    );
    expect(
      page,
      contains(
        '@keyframes lcm-turn { 0% { transform: rotate(0); } '
        '72%, 100% { transform: rotate(360deg); } }',
      ),
    );
    expect(page, contains('background: ${_hex(AppColors.canvas)};'));
    expect(page, isNot(contains('prefers-color-scheme')));
    expect(page, isNot(contains('data:image/png')));
    expect(page, contains('transition: opacity ${AppMotion.fade.inMilliseconds}ms ease-in-out;'));
    expect(page, contains('@media (prefers-reduced-motion: reduce) {\n      #lcm-loading svg { animation: none; }'));
    // The page is the screen's width before Flutter starts, or a phone draws the sign at a third of its size and
    // it jumps when Flutter sets the width (seen on the iPhone simulator, 2026-12-22). Flutter's own words, so
    // nothing moves when it takes over; and before the sign's style, so the first drawing is already right.
    const String width = '<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=5.0">';
    expect(page, contains(width));
    expect(page.indexOf(width), lessThan(page.indexOf('#lcm-loading {')));
    expect(page, contains("window.addEventListener('flutter-first-frame'"));
    // The sign is drawn before the app's script is asked for, so nothing comes before it.
    expect(page.indexOf('id="lcm-loading"'), lessThan(page.indexOf('flutter_bootstrap.js" async')));
  });
}
