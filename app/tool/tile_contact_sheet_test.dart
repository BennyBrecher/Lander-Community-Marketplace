// A drawing-review tool, not a test of behaviour: it paints every listing picture LCM can draw onto one contact
// sheet (each object on all four paper stocks, plus every demo listing's own tile) and saves it as a PNG, so the
// art can be looked at side by side without a phone. It lives in tool/, so a plain `flutter test` skips it.
//
// Run it from app/:   flutter test tool/tile_contact_sheet_test.dart
// It writes build/tile_sheet.png (or the path in the TILE_SHEET_OUT environment variable).
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/features/listings/data/demo_listings.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/presentation/tiles/listing_tile.dart';
import 'package:lcm/features/listings/presentation/tiles/tile_look.dart';
import 'package:lcm/features/listings/presentation/tiles/tile_objects.dart';
import 'package:lcm/features/listings/presentation/tiles/tile_painter.dart';

/// One tile the size of a card's picture.
const Size cell = Size(172, 142);

Widget _tile(TileSubject subject, int stock, TileBackdrop backdrop) => SizedBox.fromSize(
      size: cell,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.tile),
        child: CustomPaint(
          painter: TilePainter(
            look: TileLook(
              stockIndex: stock,
              backdrop: backdrop,
              turnDegrees: 0,
              cover: AppCovers.all.first,
              coverLayout: CoverLayout.band,
            ),
            subject: subject,
          ),
        ),
      ),
    );

void main() {
  testWidgets('paints the contact sheet', (WidgetTester tester) async {
    final List<Listing> listings = buildDemoListings(DateTime(2026, 9, 30));
    final List<Widget> rows = <Widget>[
      for (final TileObject object in TileObject.values)
        Row(
          children: <Widget>[
            SizedBox(width: 90, child: Text(object.name, style: const TextStyle(fontSize: 10))),
            for (int stock = 0; stock < AppStocks.all.length; stock++)
              Padding(
                padding: const EdgeInsets.all(4),
                child: _tile(HandCutSubject(object), stock, TileBackdrop.values[stock % TileBackdrop.values.length]),
              ),
          ],
        ),
    ];
    final List<Widget> demo = <Widget>[
      for (final Listing l in listings)
        Padding(
          padding: const EdgeInsets.all(4),
          child: SizedBox.fromSize(size: cell, child: ListingTile(listing: l)),
        ),
    ];
    const double width = 90 + 4 * (172 + 8);
    final double height = rows.length * 150.0 + (demo.length / 4).ceil() * 150.0 + 40;
    await tester.binding.setSurfaceSize(Size(width, height));
    tester.view.devicePixelRatio = 1;
    final GlobalKey sheet = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: sheet,
          child: ColoredBox(
            color: AppColors.canvas,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ...rows,
                const SizedBox(height: 20),
                Padding(padding: const EdgeInsets.only(left: 90), child: Wrap(children: demo)),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final RenderRepaintBoundary boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(sheet));
      final ui.Image image = await boundary.toImage(pixelRatio: 2);
      final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
      final String out = Platform.environment['TILE_SHEET_OUT'] ?? 'build/tile_sheet.png';
      File(out)
        ..createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
