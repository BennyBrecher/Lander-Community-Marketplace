// DRAWS a listing's picture (a "tile"): a flat ground, one plain shape behind, and the object on top, as if cut
// from layers of Lander-coloured paper. Built entirely in code: no image files, no emoji, no gradients. Spec 5.
//
// Words: a CustomPainter is Flutter's "give me a canvas and I will draw on it" class. A Canvas is the drawing
// surface; `save` and `restore` remember and bring back its position, so a turn or a move only affects what is
// drawn between them.
//
// THE PAPER LOOK comes from one trick: every shape is drawn twice. First a soft shadow of it, moved a little down
// and to the right, then the shape itself. Layer after layer, that reads as paper lying on paper.
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../../core/theme/app_tokens.dart';
import 'tile_look.dart';
import 'tile_objects.dart';

/// A tile is designed 160 units wide and 132 tall. One unit is whatever makes that fit the space it is given.
const Size tileDesignSize = Size(160, 132);

/// Where the middle of the object sits on the tile, in units.
const Offset tileObjectCentre = Offset(80, 62);

/// Objects are drawn in a 100 x 100 box, then shown 96 units wide.
const double tileObjectScale = 0.96;

/// How far the paper shadow is moved, and how soft it is, in the object's own 100 x 100 box.
const Offset reliefOffset = Offset(0.8, 1.2);
const double reliefBlur = 0.6;

/// A book cover is lettered with the title's words only when it is drawn large enough for them to be read:
/// the words must come out at 11 points or more (nothing in LCM is smaller than 11).
const double coverTitleSize = 6.6; // in the 100 x 100 box
const double coverTitleLine = 8.1;
const double smallestReadableText = 11;

/// The part of the 100 x 100 box a book cover fills (the cover plus the pages showing at its right and bottom).
const Rect coverBox = Rect.fromLTRB(20, 8, 83, 92);

double _radians(double degrees) => degrees * math.pi / 180;

class TilePainter extends CustomPainter {
  const TilePainter({required this.look, required this.subject});

  final TileLook look;
  final TileSubject subject;

  /// One design unit, in points, for a tile of [size].
  static double unitFor(Size size) =>
      math.min(size.width / tileDesignSize.width, size.height / tileDesignSize.height);

  @override
  void paint(Canvas canvas, Size size) {
    final PaperStock stock = look.stock;
    final double unit = unitFor(size);
    // The design is centred; the ground fills whatever is left (as on a square ticket tile).
    final Offset origin = Offset(
      (size.width - tileDesignSize.width * unit) / 2,
      (size.height - tileDesignSize.height * unit) / 2,
    );

    // 1. The ground.
    canvas.drawRect(Offset.zero & size, Paint()..color = stock.ground);

    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(unit);

    // 2. The plain shape behind the object.
    final Paint shapePaint = Paint()..color = stock.shape;
    switch (look.backdrop) {
      case TileBackdrop.circle:
        canvas.drawCircle(tileObjectCentre, 46, shapePaint);
      case TileBackdrop.arch:
        // 80 wide with a fully rounded top, running off the bottom edge of the tile.
        final double bottom = (size.height - origin.dy) / unit + 40;
        canvas.drawRRect(
          RRect.fromLTRBR(
            tileObjectCentre.dx - 40,
            tileObjectCentre.dy - 50,
            tileObjectCentre.dx + 40,
            bottom,
            const Radius.circular(40),
          ),
          shapePaint,
        );
      case TileBackdrop.tiltedSquare:
        canvas.save();
        canvas.translate(tileObjectCentre.dx, tileObjectCentre.dy);
        canvas.rotate(_radians(12));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: 80, height: 80),
            const Radius.circular(12),
          ),
          shapePaint,
        );
        canvas.restore();
    }

    // 3. The object, in its own 100 x 100 box, turned a little.
    final TileSubject what = subject;
    canvas.translate(tileObjectCentre.dx, tileObjectCentre.dy);
    canvas.rotate(_radians(what is BookCoverSubject ? TileLook.coverTurnDegrees : look.turnDegrees));
    canvas.scale(tileObjectScale);
    canvas.translate(-50, -50);
    switch (what) {
      case HandCutSubject():
        paintHandCut(canvas, what.object, stock);
      case SilhouetteSubject():
        paintSilhouette(canvas, what.icon, stock);
      case BookCoverSubject():
        paintBookCover(
          canvas,
          colours: look.cover,
          layout: look.coverLayout,
          code: what.code,
          title: what.title,
          pages: stock.light,
          shadow: stock.reliefShadow,
          lettered: unit * tileObjectScale * coverTitleSize >= smallestReadableText,
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(TilePainter oldDelegate) => oldDelegate.look != look || oldDelegate.subject != subject;
}

/// The colour a step is cut from.
Color _colourFor(TileRole role, PaperStock stock) => switch (role) {
      TileRole.main => stock.main,
      TileRole.second => stock.second,
      TileRole.light => stock.light,
      TileRole.accent => stock.accent,
      TileRole.dark => stock.dark,
      TileRole.backdrop => stock.shape,
      TileRole.flame => AppColors.brandFlame,
      TileRole.accentOrMain => identical(stock, AppStocks.flame) ? stock.main : stock.accent,
      TileRole.onMain => identical(stock, AppStocks.ink) ? stock.dark : stock.light,
    };

/// Draws one of the ten hand-cut objects.
void paintHandCut(Canvas canvas, TileObject object, PaperStock stock) {
  for (final TileStep step in object.steps) {
    _paintStep(canvas, step, _colourFor(step.role, stock), stock.reliefShadow);
  }
}

/// A smooth path from the first point through cubic stretches (six numbers each: two pull points, then the end).
Path _curveThrough(List<double> points, {required bool close}) {
  final Path path = Path()..moveTo(points[0], points[1]);
  for (int i = 2; i + 5 < points.length; i += 6) {
    path.cubicTo(points[i], points[i + 1], points[i + 2], points[i + 3], points[i + 4], points[i + 5]);
  }
  if (close) path.close();
  return path;
}

/// A path through [points] (x, y, x, y, ...).
Path _pathThrough(List<double> points, {required bool close}) {
  final Path path = Path()..moveTo(points[0], points[1]);
  for (int i = 2; i + 1 < points.length; i += 2) {
    path.lineTo(points[i], points[i + 1]);
  }
  if (close) path.close();
  return path;
}

/// Draws [draw] twice: as a soft shadow moved down and right, then for real. [base] carries everything about
/// the paint but its colour (filled or outlined, how thick, how the ends are shaped).
void _twice(Canvas canvas, Paint Function() base, Color colour, Color shadow, void Function(Paint paint) draw) {
  canvas.save();
  canvas.translate(reliefOffset.dx, reliefOffset.dy);
  draw(
    base()
      ..color = shadow
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, reliefBlur),
  );
  canvas.restore();
  draw(base()..color = colour);
}

void _paintStep(Canvas canvas, TileStep step, Color colour, Color shadow) {
  Paint fill() => Paint()..isAntiAlias = true;
  Paint outline(double width, {StrokeCap cap = StrokeCap.butt}) => Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = cap
    ..strokeJoin = StrokeJoin.round;

  switch (step) {
    case RRectStep():
      final RRect shape = RRect.fromLTRBR(
        step.left,
        step.top,
        step.right,
        step.bottom,
        Radius.circular(step.radius),
      );
      _twice(canvas, fill, colour, shadow, (Paint p) => canvas.drawRRect(shape, p));
    case PolyStep():
      final Path shape = _pathThrough(step.points, close: true);
      _twice(canvas, fill, colour, shadow, (Paint p) => canvas.drawPath(shape, p));
    case DiscStep():
      _twice(
        canvas,
        fill,
        colour,
        shadow,
        (Paint p) => canvas.drawCircle(Offset(step.cx, step.cy), step.radius, p),
      );
    case RingStep():
      _twice(
        canvas,
        () => outline(step.width),
        colour,
        shadow,
        (Paint p) => canvas.drawCircle(Offset(step.cx, step.cy), step.radius, p),
      );
    case ArcStep():
      final Rect circle = Rect.fromCircle(center: Offset(step.cx, step.cy), radius: step.radius);
      _twice(
        canvas,
        () => outline(step.width),
        colour,
        shadow,
        (Paint p) => canvas.drawArc(circle, _radians(step.from), _radians(step.to - step.from), false, p),
      );
    case SliceStep():
      final Rect circle = Rect.fromCircle(center: Offset(step.cx, step.cy), radius: step.radius);
      _twice(
        canvas,
        fill,
        colour,
        shadow,
        (Paint p) => canvas.drawArc(circle, _radians(step.from), _radians(step.sweep), true, p),
      );
    case LineStep():
      final Path line = _pathThrough(step.points, close: false);
      _twice(
        canvas,
        () => outline(step.width, cap: StrokeCap.round),
        colour,
        shadow,
        (Paint p) => canvas.drawPath(line, p),
      );
    case CurveStep():
      final Path curve = _curveThrough(step.points, close: false);
      _twice(
        canvas,
        () => outline(step.width, cap: StrokeCap.round),
        colour,
        shadow,
        (Paint p) => canvas.drawPath(curve, p),
      );
    case SmoothShapeStep():
      final Path shape = _curveThrough(step.points, close: true);
      _twice(canvas, fill, colour, shadow, (Paint p) => canvas.drawPath(shape, p));
    case GridStep():
      // Every cell in one path, so the whole grid casts its paper shadow in one go.
      final Path cells = Path();
      for (int row = 0; row < step.rows; row++) {
        for (int column = 0; column < step.columns; column++) {
          final double left = step.left + column * (step.cellWidth + step.gapX);
          final double top = step.top + row * (step.cellHeight + step.gapY);
          cells.addRRect(
            RRect.fromLTRBR(left, top, left + step.cellWidth, top + step.cellHeight, Radius.circular(step.radius)),
          );
        }
      }
      _twice(canvas, fill, colour, shadow, (Paint p) => canvas.drawPath(cells, p));
  }
}

/// Lays out one piece of text for drawing on a canvas. The caller paints it and then disposes of it.
TextPainter _letter(
  String text,
  TextStyle style, {
  double maxWidth = double.infinity,
  int? maxLines,
  TextAlign align = TextAlign.left,
}) =>
    TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: align,
      maxLines: maxLines,
      ellipsis: maxLines == null ? null : '…',
    )..layout(maxWidth: maxWidth);

/// Draws an icon as two-tone cut paper (spec 5.3): the whole icon in the main colour with its paper shadow,
/// then the same icon in the second colour, kept only to the right of a line leaning 20 degrees.
///
/// An icon is a letter in a special font, so it is drawn the way text is drawn.
void paintSilhouette(Canvas canvas, IconData icon, PaperStock stock) {
  const double height = 72;
  const Offset centre = Offset(50, 52);
  TextStyle style(Color colour, {List<Shadow>? shadows}) => TextStyle(
        inherit: false,
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: height,
        height: 1,
        color: colour,
        shadows: shadows,
      );
  final String glyph = String.fromCharCode(icon.codePoint);

  final TextPainter whole = _letter(
    glyph,
    style(
      stock.main,
      shadows: <Shadow>[Shadow(color: stock.reliefShadow, offset: reliefOffset, blurRadius: reliefBlur * 2)],
    ),
  );
  final Offset at = centre - Offset(whole.width / 2, whole.height / 2);
  whole.paint(canvas, at);
  whole.dispose();

  // Everything to the right of a line through the centre that leans 20 degrees.
  final double lean = math.tan(_radians(20));
  const double reach = 80; // far enough above and below to cover the whole icon
  final Path rightSide = Path()
    ..moveTo(centre.dx + reach * lean, centre.dy - reach)
    ..lineTo(centre.dx + reach * 2, centre.dy - reach)
    ..lineTo(centre.dx + reach * 2, centre.dy + reach)
    ..lineTo(centre.dx - reach * lean, centre.dy + reach)
    ..close();
  canvas.save();
  canvas.clipPath(rightSide);
  final TextPainter tone = _letter(glyph, style(stock.second));
  tone.paint(canvas, at);
  tone.dispose();
  canvas.restore();
}

/// Draws a book cover in the 100 x 100 box (spec 5.4): the pages, the cover, its darker spine, one of three
/// layouts in the accent colour, the course code, and then either three bars standing for the title or, when
/// [lettered], the title's own words.
void paintBookCover(
  Canvas canvas, {
  required CoverColours colours,
  required CoverLayout layout,
  required String code,
  required String title,
  required Color pages,
  required Color shadow,
  required bool lettered,
}) {
  const RRectStep pagesShape = RRectStep(25, 10, 83, 92, 3, TileRole.light);
  const RRectStep coverShape = RRectStep(20, 8, 78, 90, 3, TileRole.main);
  const RRectStep spineShape = RRectStep(20, 8, 28, 90, 3, TileRole.dark);
  final RRect coverEdge = RRect.fromLTRBR(20, 8, 78, 90, const Radius.circular(3));

  _paintStep(canvas, pagesShape, pages, shadow);
  // Two hairlines down the right edge: the pages seen from the side.
  final Paint hairline = Paint()
    ..color = AppColors.bookHairline
    ..strokeWidth = 0.6;
  canvas.drawLine(const Offset(80, 14), const Offset(80, 90), hairline);
  canvas.drawLine(const Offset(82, 14), const Offset(82, 90), hairline);

  _paintStep(canvas, coverShape, colours.cover, shadow);

  // The accent shape, kept inside the cover's rounded corners.
  final Paint accent = Paint()..color = colours.accent;
  canvas.save();
  canvas.clipRRect(coverEdge);
  final double codeY;
  Color codeColour = colours.text;
  switch (layout) {
    case CoverLayout.band:
      canvas.drawRect(const Rect.fromLTRB(20, 8, 78, 30), accent);
      codeY = 19;
      // On the band the code takes whichever of deep blue or white can be read on the accent.
      codeColour = colours.accent == AppColors.brandFlame ? AppColors.brandBlueDeep : AppColors.white;
    case CoverLayout.corner:
      // A quarter-disc on the bottom-right corner. It is smaller under lettering, so no word lands on it.
      canvas.drawCircle(const Offset(78, 90), lettered ? 26 : 34, accent);
      codeY = 24;
    case CoverLayout.rules:
      canvas.drawRect(const Rect.fromLTRB(32, 18, 74, 19.5), accent);
      canvas.drawRect(const Rect.fromLTRB(32, 78, 74, 79.5), accent);
      codeY = 32;
  }
  canvas.restore();

  // The spine is the cover's colour made 18 % darker.
  _paintStep(
    canvas,
    spineShape,
    Color.lerp(colours.cover, AppColors.black, AppCovers.spineDarken)!,
    AppColors.transparent,
  );

  if (code.isNotEmpty) {
    final TextPainter label = _letter(
      code,
      TextStyle(
        inherit: false,
        fontSize: 8.2,
        height: 1,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: codeColour,
      ),
    );
    label.paint(canvas, Offset(53 - label.width / 2, codeY - label.height / 2));
    label.dispose();
  }

  if (lettered) {
    _paintCoverTitle(
      canvas,
      title,
      colours.text,
      top: layout == CoverLayout.rules ? 42 : 40,
      maxLines: layout == CoverLayout.corner ? 3 : 4,
    );
  } else {
    // Three bars standing for the title. The corner layout keeps two, clear of its quarter-disc.
    const List<double> widths = <double>[30, 22, 26];
    final int count = layout == CoverLayout.corner ? 2 : 3;
    final Paint bar = Paint()..color = colours.text;
    for (int i = 0; i < count; i++) {
      canvas.drawRRect(
        RRect.fromLTRBR(34, 44.0 + i * 8, 34 + widths[i], 47.0 + i * 8, const Radius.circular(1.5)),
        bar,
      );
    }
  }
}

/// Letters [title] on a cover, shrinking the letters a step at a time until the words fit without being cut.
void _paintCoverTitle(Canvas canvas, String title, Color colour, {required double top, required int maxLines}) {
  const double left = 34;
  const double width = 40;
  const List<double> shrinks = <double>[1, 0.92, 0.84, 0.76, 0.68, 0.6];
  for (final double shrink in shrinks) {
    final TextStyle style = TextStyle(
      inherit: false,
      fontSize: coverTitleSize * shrink,
      height: coverTitleLine / coverTitleSize,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.05,
      color: colour,
    );
    final TextPainter words = _letter(title, style, maxWidth: width, maxLines: maxLines);
    // It fits when every line is there AND no single word is wider than the cover (a word that is too wide
    // would be broken in two: "Microeco-nomics").
    final bool fits = !words.didExceedMaxLines && _widestWord(title, style) <= width;
    if (fits || shrink == shrinks.last) {
      words.paint(canvas, Offset(left, top));
      words.dispose();
      return;
    }
    words.dispose();
  }
}

/// The width of the longest word in [text] when drawn in [style].
double _widestWord(String text, TextStyle style) {
  double widest = 0;
  for (final String word in text.split(RegExp(r'\s+'))) {
    final TextPainter one = _letter(word, style, maxLines: 1);
    if (one.width > widest) widest = one.width;
    one.dispose();
  }
  return widest;
}

/// Draws a sefer's cover in the 100 x 100 box: deep blue, a gold frame, a gold diamond, and the title in gold.
/// Sefarim filed under Textbooks stand on the shelf row beside the course books, in their own binding.
void paintSeferCover(Canvas canvas, {required String title, required Color pages, required Color shadow}) {
  const CoverColours colours = AppCovers.sefer;
  _paintStep(canvas, const RRectStep(25, 10, 83, 92, 3, TileRole.light), pages, shadow);
  final Paint hairline = Paint()
    ..color = AppColors.bookHairline
    ..strokeWidth = 0.6;
  canvas.drawLine(const Offset(80, 14), const Offset(80, 90), hairline);
  canvas.drawLine(const Offset(82, 14), const Offset(82, 90), hairline);
  _paintStep(canvas, const RRectStep(20, 8, 78, 90, 3, TileRole.main), colours.cover, shadow);
  _paintStep(canvas, const RRectStep(20, 8, 28, 90, 3, TileRole.dark), AppColors.brandBlue, AppColors.transparent);

  final Paint gold = Paint()
    ..color = colours.accent
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.1
    ..strokeJoin = StrokeJoin.round;
  canvas.drawRect(const Rect.fromLTRB(33, 14, 73, 84), gold);
  canvas.drawPath(
    _pathThrough(const <double>[53, 21, 58.5, 29, 53, 37, 47.5, 29], close: true),
    Paint()..color = colours.accent,
  );

  final TextPainter words = _letter(
    title,
    TextStyle(
      inherit: false,
      fontSize: 5.8,
      height: 7.2 / 5.8,
      fontWeight: FontWeight.w700,
      color: colours.text,
    ),
    maxWidth: 34,
    maxLines: 4,
    align: TextAlign.center,
  );
  words.paint(canvas, Offset(36 + (34 - words.width) / 2, 43));
  words.dispose();
}

/// A book cover standing on its own, with no tile behind it: the shelf row (spec 4.3, shape "Shelf").
/// It fills the space it is given with [coverBox], the part of the 100 x 100 box a cover takes up.
class StandingCoverPainter extends CustomPainter {
  const StandingCoverPainter({required this.look, required this.subject, required this.title});

  final TileLook look;

  /// A [BookCoverSubject] draws a course book. Anything else draws a sefer's gold-lettered binding.
  final TileSubject subject;

  /// The words lettered on a sefer. (A course book carries its own words in [subject].)
  final String title;

  /// How many points one unit of the 100 x 100 box takes in a cover of [size].
  static double scaleFor(Size size) => math.min(size.width / coverBox.width, size.height / coverBox.height);

  @override
  void paint(Canvas canvas, Size size) {
    final double scale = scaleFor(size);
    canvas.save();
    canvas.translate(
      (size.width - coverBox.width * scale) / 2,
      (size.height - coverBox.height * scale) / 2,
    );
    canvas.scale(scale);
    canvas.translate(-coverBox.left, -coverBox.top);
    final TileSubject what = subject;
    if (what is BookCoverSubject) {
      paintBookCover(
        canvas,
        colours: look.cover,
        layout: look.coverLayout,
        code: what.code,
        title: what.title,
        pages: AppColors.white,
        shadow: AppStocks.sky.reliefShadow,
        lettered: true,
      );
    } else {
      paintSeferCover(canvas, title: title, pages: AppColors.white, shadow: AppStocks.sky.reliefShadow);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(StandingCoverPainter oldDelegate) =>
      oldDelegate.look != look || oldDelegate.subject != subject || oldDelegate.title != title;
}
