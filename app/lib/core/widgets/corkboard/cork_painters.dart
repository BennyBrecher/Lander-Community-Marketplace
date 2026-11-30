// The drawn parts of a corkboard: the framed cork, the strings, the pushpins and the tape. Drawn with
// CustomPainter (Flutter's "paint it yourself" widget) from the positions a board's layout worked out (the Service
// Hub's board_layout.dart, the Bounty Board's bounty_board_layout.dart).
//
// Shared by both boards, so it lives in core and imports no feature (moved here from features/businesses in SRS
// slice 5, unchanged except that the board's surface now takes the cork's rectangle instead of the Service Hub's
// whole layout).
//
// Words used here: a "shader" is a rule that gives every pixel its colour (a gradient is one; a repeating
// picture is another). "Sigma" is how wide a blur spreads. Design spec 4.8 gives every size; the colours all
// come from AppBoard in app_tokens.dart. The cork is the original Goal Billboard's warm cork; the frame is white;
// the pins, string and tape are Lander blue, white and flame.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../theme/app_tokens.dart';
import 'cork_pieces.dart';

/// The cork: one 256 x 256 tile, drawn ONCE and then repeated across the whole board like wallpaper. Drawing
/// thousands of crumbs straight onto a board thousands of points tall would be slow; one tile and a repeating
/// shader is a single draw.
///
/// Real cork is pressed from crumbs of bark in slightly different browns, so the tile is built the same way, in
/// four passes: soft patches a little lighter or darker than the base, thousands of tiny crumbs in three tones,
/// a few dark pits where a crumb fell out, and short strands of fibre.
///
/// The tile is drawn with three pixels to every point (the iPhone's screen has three), so a crumb half a point
/// wide stays a sharp crumb instead of being blown up into a blur.
class CorkTexture {
  CorkTexture._();

  static const double tileSize = 256;

  /// Pixels drawn for every point of the tile.
  static const double pixelsPerPoint = 3;

  static ui.Image? _tile;

  /// The tile, drawn on first use. Null only if the platform cannot make an image (nothing in the app relies on
  /// it: the cork then paints as its flat base colour).
  static ui.Image? tile() {
    if (_tile != null) return _tile;
    try {
      _tile = _draw();
    } on Object {
      return null;
    }
    return _tile;
  }

  /// The paint for a cork whose top-left corner is [origin]: the tile, shrunk from pixels back to points and
  /// repeated from that corner. Without a tile it is the plain base colour.
  static Paint paintFrom(Offset origin, ui.Image? tile) {
    final Paint paint = Paint()..color = AppBoard.cork;
    if (tile == null) return paint;
    final Matrix4 placement = Matrix4.translationValues(origin.dx, origin.dy, 0)
      ..scaleByDouble(1 / pixelsPerPoint, 1 / pixelsPerPoint, 1, 1);
    return paint
      ..shader = ImageShader(tile, TileMode.repeated, TileMode.repeated, placement.storage)
      ..filterQuality = FilterQuality.medium;
  }

  static ui.Image _draw() {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    canvas.scale(pixelsPerPoint);
    const double size = tileSize;
    canvas.drawRect(const Rect.fromLTWH(0, 0, size, size), Paint()..color = AppBoard.cork);

    // A fixed seed, so the cork looks the same on every launch.
    final math.Random random = math.Random(20260930);
    Offset anywhere() => Offset(random.nextDouble() * size, random.nextDouble() * size);

    // Draws one mark, and draws it again on the far side of any edge it spills over, so the tiles join without
    // a seam. [reach] is how far the mark spreads from its middle.
    void wrapped(Offset at, double reach, void Function(Offset at) draw) {
      for (final double dx in const <double>[-size, 0, size]) {
        for (final double dy in const <double>[-size, 0, size]) {
          final Offset copy = at.translate(dx, dy);
          final bool touchesTile =
              copy.dx > -reach && copy.dx < size + reach && copy.dy > -reach && copy.dy < size + reach;
          if (touchesTile) draw(copy);
        }
      }
    }

    // 1. Patches: 18 soft blobs, half a little lighter and half a little darker, blurred out to nothing.
    for (int i = 0; i < 18; i++) {
      final double radius = 12 + random.nextDouble() * 20;
      final Paint patch = Paint()
        ..color = i.isEven ? AppBoard.corkPatchLight : AppBoard.corkPatchDark
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.6);
      wrapped(anywhere(), radius * 2.5, (Offset at) => canvas.drawCircle(at, radius, patch));
    }

    // 2. Crumbs: 6,000 of them, a third each dark, mid and pale, 0.5 to 1.7 points across.
    final List<Paint> crumbs = <Paint>[
      Paint()..color = AppBoard.corkFleckDark,
      Paint()..color = AppBoard.corkFleckMid,
      Paint()..color = AppBoard.corkFleckLight,
    ];
    for (int i = 0; i < 6000; i++) {
      final double radius = 0.25 + random.nextDouble() * 0.6;
      final Paint crumb = crumbs[i % crumbs.length];
      wrapped(anywhere(), radius, (Offset at) => canvas.drawCircle(at, radius, crumb));
    }

    // 3. Pits: 140 darker holes where a crumb fell out.
    final Paint pit = Paint()..color = AppBoard.corkPit;
    for (int i = 0; i < 140; i++) {
      final double radius = 0.5 + random.nextDouble() * 0.7;
      wrapped(anywhere(), radius, (Offset at) => canvas.drawCircle(at, radius, pit));
    }

    // 4. Fibres: 50 short strands, 2 to 5 points long, at any angle.
    final Paint fibre = Paint()
      ..color = AppBoard.corkFibre
      ..strokeWidth = 0.6
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 50; i++) {
      final double length = 2 + random.nextDouble() * 3;
      final double angle = random.nextDouble() * math.pi;
      final Offset along = Offset(math.cos(angle), math.sin(angle)) * length;
      wrapped(anywhere(), length, (Offset at) => canvas.drawLine(at, at + along, fibre));
    }

    final int pixels = (tileSize * pixelsPerPoint).round();
    return recorder.endRecording().toImageSync(pixels, pixels);
  }
}

/// The board itself: its shadow on the wall, the white frame with mitred corners, the cork, the frame's shadow on
/// the cork, a soft darkening along the cork's edges, and the routed lip where the cork meets the frame.
class BoardSurfacePainter extends CustomPainter {
  const BoardSurfacePainter({required this.corkRect, required this.corkTile});

  /// The cork inside the frame, measured from the board's top-left corner. The frame fills the rest.
  final Rect corkRect;
  final ui.Image? corkTile;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect outer = Offset.zero & size;
    final RRect outerRounded = RRect.fromRectAndRadius(outer, const Radius.circular(CorkMetrics.outerRadius));
    final Rect cork = corkRect;

    // 1. The board's shadow on the wall (spec 2.6, `frame`: 0,18 / 40 / -12).
    final BoxShadow frameShadow = AppShadows.frame.first;
    canvas.drawRRect(
      outerRounded.shift(frameShadow.offset).deflate(-frameShadow.spreadRadius),
      Paint()
        ..color = frameShadow.color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, frameShadow.blurSigma),
    );

    // 2. The frame: four rails, each shaded across its width and lightest on its outer edge. Each rail is a
    //    trapezoid so the corners meet at 45 degrees, like a picture frame.
    canvas.save();
    canvas.clipRRect(outerRounded);
    _rail(canvas, <Offset>[outer.topLeft, outer.topRight, cork.topRight, cork.topLeft], Alignment.topCenter,
        Alignment.bottomCenter);
    _rail(canvas, <Offset>[outer.bottomLeft, cork.bottomLeft, cork.bottomRight, outer.bottomRight],
        Alignment.bottomCenter, Alignment.topCenter);
    _rail(canvas, <Offset>[outer.topLeft, cork.topLeft, cork.bottomLeft, outer.bottomLeft], Alignment.centerLeft,
        Alignment.centerRight);
    _rail(canvas, <Offset>[outer.topRight, outer.bottomRight, cork.bottomRight, cork.topRight],
        Alignment.centerRight, Alignment.centerLeft);
    // The corner joints: a hairline from each outer corner to its inner corner.
    final Paint joint = Paint()
      ..color = AppBoard.frameEdge
      ..strokeWidth = 0.5;
    canvas.drawLine(outer.topLeft, cork.topLeft, joint);
    canvas.drawLine(outer.topRight, cork.topRight, joint);
    canvas.drawLine(outer.bottomLeft, cork.bottomLeft, joint);
    canvas.drawLine(outer.bottomRight, cork.bottomRight, joint);
    canvas.restore();

    // 3. The cork.
    canvas.drawRect(cork, CorkTexture.paintFrom(cork.topLeft, corkTile));

    // 4. The vignette: the cork darkens a little towards its edges, so the middle reads brighter. A radial
    //    gradient would be all corner on a board this tall, so it is four soft bands along the edges instead.
    const double band = 48;
    _shade(canvas, Rect.fromLTWH(cork.left, cork.top, cork.width, band), Alignment.topCenter, AppBoard.vignette);
    _shade(canvas, Rect.fromLTWH(cork.left, cork.bottom - band, cork.width, band), Alignment.bottomCenter,
        AppBoard.vignette);
    _shade(canvas, Rect.fromLTWH(cork.left, cork.top, band, cork.height), Alignment.centerLeft, AppBoard.vignette);
    _shade(canvas, Rect.fromLTWH(cork.right - band, cork.top, band, cork.height), Alignment.centerRight,
        AppBoard.vignette);

    // 5. The frame's shadow on the cork: the light comes from above, so it is deepest along the top (14 deep) and
    //    shallower down the sides (6).
    _shade(canvas, Rect.fromLTWH(cork.left, cork.top, cork.width, 14), Alignment.topCenter, AppBoard.corkFrameShade);
    _shade(canvas, Rect.fromLTWH(cork.left, cork.top, 6, cork.height), Alignment.centerLeft, AppBoard.corkFrameShade);
    _shade(canvas, Rect.fromLTWH(cork.right - 6, cork.top, 6, cork.height), Alignment.centerRight,
        AppBoard.corkFrameShade);

    // 6. The routed lip: the cork sits in a groove cut into the frame, so a dark 2-point ring runs round its edge
    //    (the groove's shadow) with a faint light line just inside it (the light catching the groove's edge).
    canvas.drawRect(
      cork.deflate(1),
      Paint()
        ..color = AppBoard.corkLipShade
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawRect(
      cork.deflate(2.5),
      Paint()
        ..color = AppBoard.corkLipLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  void _rail(Canvas canvas, List<Offset> corners, Alignment lightEdge, Alignment darkEdge) {
    final Path path = Path()..addPolygon(corners, true);
    final Rect bounds = path.getBounds();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: lightEdge,
          end: darkEdge,
          colors: const <Color>[AppBoard.frameLight, AppBoard.frameDark],
        ).createShader(bounds),
    );
  }

  /// A band of shade: [colour] at the [from] edge of [rect], fading to nothing at the opposite edge.
  void _shade(Canvas canvas, Rect rect, Alignment from, Color colour) {
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: from,
          end: Alignment(-from.x, -from.y),
          colors: <Color>[colour, AppBoard.corkShadowClear],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(BoardSurfacePainter old) => old.corkRect != corkRect || old.corkTile != corkTile;
}

/// The strings tied between pins. Painted in two passes: the shadow each casts on the paper and cork below it,
/// then the string itself. Both passes go over every piece of paper and every strip of tape (a string is tied on
/// after the paper is pinned up), and under the pins (it is tied round a pin, under its head).
class ThreadPainter extends CustomPainter {
  const ThreadPainter({required this.threads, required this.shadow});

  final List<ThreadSpan> threads;

  /// True paints only the cast shadow.
  final bool shadow;

  @override
  void paint(Canvas canvas, Size size) {
    if (threads.isEmpty) return;
    final Path path = Path();
    for (final ThreadSpan span in threads) {
      path.moveTo(span.from.at.dx, span.from.at.dy);
      path.quadraticBezierTo(span.control.dx, span.control.dy, span.to.at.dx, span.to.at.dy);
    }

    if (shadow) {
      canvas.drawPath(
        path.shift(const Offset(1.5, 3)),
        Paint()
          ..color = AppBoard.threadShadow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
      );
      return;
    }

    // The body (deep blue, the string's full width) and a thinner Lander-blue core along its upper half, so the
    // string looks round, lit from above like everything else in LCM.
    canvas.drawPath(
      path,
      Paint()
        ..color = AppBoard.threadBody
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path.shift(const Offset(0, -0.4)),
      Paint()
        ..color = AppBoard.threadCore
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(ThreadPainter old) => old.threads != threads || old.shadow != shadow;
}

/// The pushpins: a softly shaded ball, lit from the upper left like everything else in LCM, a thin rim in its own
/// darkest shade, and a shadow cast down and to the right. It follows the original board's brass pins (a radial
/// gradient lit at 35 % across and 30 % down, nothing else): no white shine and no outline in another colour, so
/// the pins sit on the board as quietly as the paper does (review round 3).
class PinPainter extends CustomPainter {
  const PinPainter({required this.pins});

  final List<BoardPin> pins;

  @override
  void paint(Canvas canvas, Size size) {
    for (final BoardPin pin in pins) {
      paintPin(canvas, pin);
    }
  }

  /// Draws one pin.
  static void paintPin(Canvas canvas, BoardPin pin) {
    final double r = pin.size / 2;
    final BoxShadow shadow = AppShadows.pin.first;
    canvas.drawCircle(
      pin.at + shadow.offset * (pin.size / CorkMetrics.pinSize),
      r,
      Paint()
        ..color = shadow.color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadow.blurSigma),
    );
    final Rect ball = Rect.fromCircle(center: pin.at, radius: r);
    canvas.drawCircle(
      pin.at,
      r,
      Paint()
        ..shader = RadialGradient(
          // The bright spot sits 35 % across and 30 % down: up and to the left of centre.
          center: const Alignment(-0.3, -0.4),
          radius: 0.85,
          colors: switch (pin.kind) {
            PinKind.blue => const <Color>[AppBoard.pinBlueHighlight, AppBoard.pinBlue, AppBoard.pinBlueShade],
            PinKind.flame => const <Color>[AppBoard.pinFlameHighlight, AppBoard.pinFlame, AppBoard.pinFlameShade],
          },
          stops: const <double>[0, 0.55, 1],
        ).createShader(ball),
    );
    canvas.drawCircle(
      pin.at,
      r - 0.35,
      Paint()
        ..color = switch (pin.kind) {
          PinKind.blue => AppBoard.pinBlueRim,
          PinKind.flame => AppBoard.pinFlameRim,
        }
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );
  }

  @override
  bool shouldRepaint(PinPainter old) => old.pins != pins;
}

/// One strip of tape, drawn straight; the widget that holds it turns it. Its short ends are cut in a zig-zag
/// (four teeth, three deep), and a faint stripe along its upper third catches the light.
class TapePainter extends CustomPainter {
  const TapePainter({required this.kind});

  final TapeKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    const int teeth = 4;
    const double depth = 3;
    final double step = size.height / teeth;
    final Path path = Path()..moveTo(depth, 0);
    path.lineTo(size.width - depth, 0);
    // Down the right end, in and out.
    for (int i = 0; i < teeth; i++) {
      path.lineTo(size.width, step * (i + 0.5));
      path.lineTo(size.width - depth, step * (i + 1));
    }
    path.lineTo(depth, size.height);
    // Up the left end.
    for (int i = teeth - 1; i >= 0; i--) {
      path.lineTo(0, step * (i + 0.5));
      path.lineTo(depth, step * i);
    }
    path.close();

    canvas.drawPath(
      path.shift(const Offset(0, 1)),
      Paint()
        ..color = AppBoard.tapeShadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1),
    );
    canvas.drawPath(path, Paint()..color = kind == TapeKind.flame ? AppBoard.tapeFlame : AppBoard.tapeWhite);
    canvas.save();
    canvas.clipPath(path);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.2, size.width, 4),
      Paint()..color = AppBoard.tapeStripe,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(TapePainter old) => old.kind != kind;
}

/// A strip of tape at an angle, placed by its middle.
class TapeStrip extends StatelessWidget {
  const TapeStrip({required this.tape, super.key});

  final BoardTape tape;

  @override
  Widget build(BuildContext context) {
    final Size size = tape.size;
    return Positioned(
      left: tape.centre.dx - size.width / 2,
      top: tape.centre.dy - size.height / 2,
      width: size.width,
      height: size.height,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Transform.rotate(
            angle: tape.angle,
            child: CustomPaint(painter: TapePainter(kind: tape.kind)),
          ),
        ),
      ),
    );
  }
}

/// A dotted rule across a card: one point tall, a 2-point dash every 6 points, ink at 30 %.
class DottedRule extends StatelessWidget {
  const DottedRule({super.key});

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: SizedBox(height: 1, width: double.infinity, child: CustomPaint(painter: _DottedRulePainter())),
    );
  }
}

class _DottedRulePainter extends CustomPainter {
  const _DottedRulePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppColors.dottedRule
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, 0.5), Offset(math.min(x + 2, size.width), 0.5), paint);
    }
  }

  @override
  bool shouldRepaint(_DottedRulePainter old) => false;
}
