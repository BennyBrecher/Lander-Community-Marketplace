// A paper ticket in two parts: the ticket itself and, under a tear line, its stub. Where the two meet, a half-round
// notch is cut out of each side of the paper and a dashed line runs between the notches, the way a real ticket is
// perforated. Whatever lies behind the ticket shows through the notches, so it reads as a cut piece of paper, not as
// a box.
//
// The dashed line is the one on a business flyer's tear-off strip (a 4-point dash every 8 points, ink at 35 %).
// The ticket knows nothing about what is printed on it: the meal pass (features/listings/meals) is the first to use
// it. Like the rest of core/widgets it imports no feature.
//
// HOW IT IS DRAWN. One box lays its two children out, [top] over [stub], each as tall as it needs, and so knows
// where the tear is without anyone measuring it. It paints the paper as one shape (round corners, the two notches),
// then its children clipped to that shape, so a coloured band at the top of the ticket follows the paper's corners.
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

class TicketPaper extends MultiChildRenderObjectWidget {
  TicketPaper({
    required Widget top,
    required Widget stub,
    this.color = AppColors.surface,
    this.corner = AppRadius.panel,
    this.notch = 11,
    super.key,
  }) : super(children: <Widget>[top, stub]);

  /// The paper's colour.
  final Color color;

  /// The radius of the paper's four corners.
  final double corner;

  /// The radius of the two notches at the tear.
  final double notch;

  @override
  RenderTicketPaper createRenderObject(BuildContext context) => RenderTicketPaper(color, corner, notch);

  @override
  void updateRenderObject(BuildContext context, RenderTicketPaper renderObject) {
    renderObject
      ..color = color
      ..corner = corner
      ..notch = notch;
  }
}

class _TicketPart extends ContainerBoxParentData<RenderBox> {}

/// The box behind [TicketPaper]. Its first child is the ticket, its second the stub.
class RenderTicketPaper extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _TicketPart>, RenderBoxContainerDefaultsMixin<RenderBox, _TicketPart> {
  RenderTicketPaper(this._color, this._corner, this._notch);

  Color _color;
  Color get color => _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  double _corner;
  double get corner => _corner;
  set corner(double value) {
    if (value == _corner) return;
    _corner = value;
    markNeedsPaint();
  }

  double _notch;
  double get notch => _notch;
  set notch(double value) {
    if (value == _notch) return;
    _notch = value;
    markNeedsPaint();
  }

  /// How far down the paper the tear is: the height of the ticket above it. Known once laid out.
  double get tearAt => firstChild?.size.height ?? 0;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _TicketPart) child.parentData = _TicketPart();
  }

  @override
  double computeMinIntrinsicWidth(double height) => _widest((RenderBox c) => c.getMinIntrinsicWidth(double.infinity));

  @override
  double computeMaxIntrinsicWidth(double height) => _widest((RenderBox c) => c.getMaxIntrinsicWidth(double.infinity));

  @override
  double computeMinIntrinsicHeight(double width) => _summed((RenderBox c) => c.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) => _summed((RenderBox c) => c.getMaxIntrinsicHeight(width));

  double _widest(double Function(RenderBox child) of) {
    double widest = 0;
    for (RenderBox? child = firstChild; child != null; child = childAfter(child)) {
      widest = math.max(widest, of(child));
    }
    return widest;
  }

  double _summed(double Function(RenderBox child) of) {
    double sum = 0;
    for (RenderBox? child = firstChild; child != null; child = childAfter(child)) {
      sum += of(child);
    }
    return sum;
  }

  /// Both parts are as wide as the paper and as tall as they need, one under the other.
  Size _layout(BoxConstraints constraints, {required bool dry}) {
    final double width = constraints.hasBoundedWidth ? constraints.maxWidth : computeMaxIntrinsicWidth(double.infinity);
    final BoxConstraints part = BoxConstraints.tightFor(width: width);
    double height = 0;
    for (RenderBox? child = firstChild; child != null; child = childAfter(child)) {
      if (dry) {
        height += child.getDryLayout(part).height;
      } else {
        child.layout(part, parentUsesSize: true);
        (child.parentData! as _TicketPart).offset = Offset(0, height);
        height += child.size.height;
      }
    }
    return constraints.constrain(Size(width, height));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => _layout(constraints, dry: true);

  @override
  void performLayout() => size = _layout(constraints, dry: false);

  /// The paper: a rectangle with round corners, less a circle centred on each side's edge at the tear.
  Path _paper(Offset offset) {
    final Path sheet = Path()
      ..addRRect(RRect.fromRectAndRadius(offset & size, Radius.circular(math.min(corner, size.shortestSide / 2))));
    final double y = offset.dy + tearAt;
    final Path notches = Path()
      ..addOval(Rect.fromCircle(center: Offset(offset.dx, y), radius: notch))
      ..addOval(Rect.fromCircle(center: Offset(offset.dx + size.width, y), radius: notch));
    return Path.combine(PathOperation.difference, sheet, notches);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final Path paper = _paper(offset);
    context.canvas.drawPath(paper, Paint()..color = color);
    // The children, cut to the paper: a band of colour at the top keeps the paper's corners.
    context.pushClipPath(
      needsCompositing,
      Offset.zero,
      offset & size,
      paper,
      (PaintingContext inner, Offset _) => defaultPaint(inner, offset),
    );
    // The perforation, between the notches.
    const double dash = 4;
    const double gap = 4;
    final Paint cut = Paint()
      ..color = AppBoard.tearOffDash
      ..strokeWidth = 1;
    final double y = offset.dy + tearAt;
    final double from = offset.dx + notch + AppSpace.s8;
    final double to = offset.dx + size.width - notch - AppSpace.s8;
    for (double x = from; x < to; x += dash + gap) {
      context.canvas.drawLine(Offset(x, y), Offset(math.min(x + dash, to), y), cut);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
