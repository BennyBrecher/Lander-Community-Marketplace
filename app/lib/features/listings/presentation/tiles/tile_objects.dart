// WHAT each listing's picture shows. A listing without a photograph gets a drawn picture (a "tile") of the thing
// being sold, as if cut from Lander-coloured paper. This file is the DATA: the hand-cut objects as lists of
// drawing steps, and the table that matches a listing's title to a picture. tile_painter.dart draws them.
//
// Source: docs/design/lcm-design-spec.md, section 5 ("Pictures for listings that have no photographs").
//
// Words: a "step" is one shape (a rounded rectangle, a line...). Every step names a colour ROLE, not a colour,
// so the same object can be cut from any of the four paper stocks in app_tokens.dart.
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../data/category_catalog.dart';

/// Which colour of the paper stock a step is cut from.
enum TileRole {
  /// A: the stock's main colour.
  main,

  /// B: its second colour.
  second,

  /// C: its light colour.
  light,

  /// D: its accent.
  accent,

  /// E: its dark colour.
  dark,

  /// The colour of the plain shape BEHIND the object. Used to "cut a hole" (the collar of a T-shirt).
  backdrop,

  /// Flame yellow whatever the stock: the gold lettering on a sefer (a Jewish religious book).
  flame,

  /// The accent, except on the flame stock, where the accent is dark blue and the main colour reads better.
  accentOrMain,

  /// Whatever reads ON the main colour: the light colour on the three pale papers (white on Lander blue), the
  /// dark colour on the ink paper (deep blue on white). For keys, handles and buttons on a main-coloured body.
  onMain,
}

/// One shape. All numbers are in a 100 x 100 box, x from the left and y from the top.
@immutable
sealed class TileStep {
  const TileStep(this.role);

  final TileRole role;
}

/// A rounded rectangle, by its corners: left, top, right, bottom, corner size.
class RRectStep extends TileStep {
  const RRectStep(this.left, this.top, this.right, this.bottom, this.radius, super.role);

  final double left;
  final double top;
  final double right;
  final double bottom;
  final double radius;
}

/// A closed shape through [points] (x, y, x, y, ...).
class PolyStep extends TileStep {
  const PolyStep(this.points, super.role);

  final List<double> points;
}

/// A filled disc.
class DiscStep extends TileStep {
  const DiscStep(this.cx, this.cy, this.radius, super.role);

  final double cx;
  final double cy;
  final double radius;
}

/// A circle outline [width] thick.
class RingStep extends TileStep {
  const RingStep(this.cx, this.cy, this.radius, this.width, super.role);

  final double cx;
  final double cy;
  final double radius;
  final double width;
}

/// Part of a circle outline. Angles are in degrees, clockwise from 3 o'clock.
class ArcStep extends TileStep {
  const ArcStep(this.cx, this.cy, this.radius, this.from, this.to, this.width, super.role);

  final double cx;
  final double cy;
  final double radius;
  final double from;
  final double to;
  final double width;
}

/// A slice of a disc, like a slice of pie. Angles are in degrees, clockwise from 3 o'clock.
/// From 0, 180 degrees wide, is the lower half of a disc.
class SliceStep extends TileStep {
  const SliceStep(this.cx, this.cy, this.radius, this.from, this.sweep, super.role);

  final double cx;
  final double cy;
  final double radius;
  final double from;
  final double sweep;
}

/// A round-ended line through [points] (x, y, x, y, ...), [width] thick.
class LineStep extends TileStep {
  const LineStep(this.points, this.width, super.role);

  final List<double> points;
  final double width;
}

/// A smooth round-ended line [width] thick (a cable, a graph). [points] starts with x, y; then every six numbers
/// are one smooth stretch: two "pull" points that bend it and the point where it ends (a cubic curve).
class CurveStep extends TileStep {
  const CurveStep(this.points, this.width, super.role);

  final List<double> points;
  final double width;
}

/// A closed shape with smooth sides (a shoe, a mouse), written the same way as [CurveStep]: a start point, then
/// six numbers per stretch. The last stretch should end where the first began.
class SmoothShapeStep extends TileStep {
  const SmoothShapeStep(this.points, super.role);

  final List<double> points;
}

/// A grid of small rounded rectangles (keys, windows, app icons): [columns] across and [rows] down, each
/// [cellWidth] x [cellHeight] with [gapX] and [gapY] between them, the first with its top-left at [left], [top].
class GridStep extends TileStep {
  const GridStep(
    this.left,
    this.top,
    this.columns,
    this.rows,
    this.cellWidth,
    this.cellHeight,
    this.gapX,
    this.gapY,
    this.radius,
    super.role,
  );

  final double left;
  final double top;
  final int columns;
  final int rows;
  final double cellWidth;
  final double cellHeight;
  final double gapX;
  final double gapY;
  final double radius;
}

/// The objects drawn by hand, shape by shape (spec 5.2: the first ten; review round 2 added the rest, so a
/// hub, a coat or a room is drawn as itself and not as a stock icon). Steps are listed bottom layer first.
enum TileObject {
  books('a stack of books', <TileStep>[
    RRectStep(18, 62, 82, 78, 3, TileRole.main),
    RRectStep(23, 65, 82, 75, 1, TileRole.light),
    RRectStep(24, 44, 78, 60, 3, TileRole.accent),
    RRectStep(29, 47, 78, 57, 1, TileRole.light),
    RRectStep(20, 26, 74, 42, 3, TileRole.second),
    RRectStep(25, 29, 74, 39, 1, TileRole.light),
    PolyStep(<double>[60, 42, 66, 42, 66, 54, 63, 51, 60, 54], TileRole.accentOrMain),
  ]),
  lamp('a desk lamp', <TileStep>[
    RRectStep(30, 80, 70, 86, 3, TileRole.main),
    RRectStep(47.5, 50, 52.5, 80, 1, TileRole.main),
    SliceStep(50, 50, 9, 0, 180, TileRole.light),
    PolyStep(<double>[34, 20, 66, 20, 78, 50, 22, 50], TileRole.accent),
    RRectStep(22, 47, 78, 52, 2, TileRole.dark),
  ]),
  headphones('a pair of headphones', <TileStep>[
    ArcStep(50, 52, 27, 180, 360, 6, TileRole.main),
    RRectStep(15, 50, 31, 80, 7, TileRole.second),
    RRectStep(69, 50, 85, 80, 7, TileRole.second),
    RRectStep(29, 55, 36, 75, 3, TileRole.dark),
    RRectStep(64, 55, 71, 75, 3, TileRole.dark),
    DiscStep(23, 65, 3, TileRole.accent),
    DiscStep(77, 65, 3, TileRole.accent),
  ]),
  tshirt('a shirt', <TileStep>[
    PolyStep(<double>[34, 24, 16, 38, 25, 52, 34, 46], TileRole.main),
    PolyStep(<double>[66, 24, 84, 38, 75, 52, 66, 46], TileRole.main),
    RRectStep(32, 24, 68, 84, 4, TileRole.second),
    SliceStep(50, 24, 9, 0, 180, TileRole.backdrop),
    RRectStep(54, 44, 63, 54, 1.5, TileRole.accent),
  ]),
  volume('a bound sefer', <TileStep>[
    RRectStep(28, 16, 72, 86, 3, TileRole.dark),
    RRectStep(28, 16, 35, 86, 3, TileRole.main),
    LineStep(<double>[41, 24, 66, 24, 66, 78, 41, 78, 41, 24], 1.5, TileRole.flame),
    PolyStep(<double>[53.5, 40, 61, 51, 53.5, 62, 46, 51], TileRole.flame),
    LineStep(<double>[45, 31, 62, 31], 1.5, TileRole.flame),
    LineStep(<double>[45, 71, 62, 71], 1.5, TileRole.flame),
  ]),
  bicycle('a bicycle', <TileStep>[
    RingStep(26, 64, 15, 4, TileRole.main),
    RingStep(74, 64, 15, 4, TileRole.main),
    LineStep(<double>[26, 64, 42, 40, 66, 40, 50, 64, 26, 64], 4, TileRole.second),
    LineStep(<double>[42, 40, 50, 64], 4, TileRole.second),
    LineStep(<double>[66, 40, 74, 64], 4, TileRole.second),
    LineStep(<double>[66, 40, 64, 30, 73, 30], 4, TileRole.dark),
    LineStep(<double>[37, 35, 47, 35], 4, TileRole.dark),
    LineStep(<double>[42, 40, 42, 35], 3, TileRole.dark),
    DiscStep(50, 64, 3.5, TileRole.accent),
  ]),
  key('a door key', <TileStep>[
    RingStep(32, 50, 13, 7, TileRole.accent),
    RRectStep(47, 46.5, 86, 53.5, 2, TileRole.accent),
    RRectStep(68, 52, 74, 63, 1.5, TileRole.accent),
    RRectStep(78, 52, 84, 60, 1.5, TileRole.accent),
  ]),
  box('a parcel', <TileStep>[
    RRectStep(20, 36, 80, 84, 4, TileRole.second),
    RRectStep(20, 36, 80, 50, 4, TileRole.main),
    RRectStep(45, 36, 55, 64, 1, TileRole.accent),
    RRectStep(56, 66, 74, 78, 2, TileRole.light),
    LineStep(<double>[59, 70, 71, 70], 1, TileRole.second),
    LineStep(<double>[59, 74, 67, 74], 1, TileRole.second),
  ]),
  fan('a standing fan', <TileStep>[
    RRectStep(32, 84, 68, 90, 3, TileRole.dark),
    RRectStep(47.5, 64, 52.5, 85, 1, TileRole.main),
    RingStep(50, 40, 26, 4, TileRole.main),
    SliceStep(50, 40, 20, 15, 52, TileRole.second),
    SliceStep(50, 40, 20, 105, 52, TileRole.second),
    SliceStep(50, 40, 20, 195, 52, TileRole.second),
    SliceStep(50, 40, 20, 285, 52, TileRole.second),
    DiscStep(50, 40, 5, TileRole.accent),
  ]),
  shoe('a shoe', <TileStep>[
    RRectStep(12, 76, 30, 86, 2, TileRole.dark),
    RRectStep(12, 72, 90, 80, 4, TileRole.dark),
    PolyStep(<double>[14, 73, 14, 46, 30, 42, 44, 56, 72, 62, 86, 66, 90, 73], TileRole.main),
    PolyStep(<double>[14, 46, 30, 42, 36, 50, 16, 56], TileRole.second),
    LineStep(<double>[44, 58, 51, 51], 2.5, TileRole.light),
    LineStep(<double>[53, 61, 60, 54], 2.5, TileRole.light),
    LineStep(<double>[62, 64, 69, 57], 2.5, TileRole.light),
    RRectStep(70, 68, 90, 73, 2, TileRole.accent),
  ]),

  // ─── Added in review round 2: real objects where a bare icon stood in ─────────────────────────────────────
  // (a USB symbol for a hub, one hanger for coats and suits, a key for every room). Same paper, same roles.

  hub('a USB-C hub with its cable', <TileStep>[
    // The cable, from under the hub, round to its plug.
    CurveStep(<double>[19, 56, 16, 78, 40, 84, 57, 77], 3.6, TileRole.dark),
    RRectStep(55, 72, 68, 81, 2.5, TileRole.main),
    RRectStep(67, 74.2, 73.5, 78.8, 1.4, TileRole.light), // the metal USB-C tip
    // The hub: its top face, then its front face with the ports.
    PolyStep(<double>[16, 26, 90, 26, 84, 36, 10, 36], TileRole.second),
    RRectStep(10, 36, 84, 58, 3, TileRole.main),
    // HDMI: a port with its two lower corners cut off.
    PolyStep(<double>[16, 41, 30, 41, 30, 47, 27.5, 51, 18.5, 51, 16, 47], TileRole.light),
    PolyStep(<double>[17.8, 42.8, 28.2, 42.8, 28.2, 46.4, 26.6, 49.2, 19.4, 49.2, 17.8, 46.4], TileRole.dark),
    // Two USB-A ports.
    RRectStep(34, 41.5, 46, 49.5, 1, TileRole.light),
    RRectStep(35.8, 43.4, 44.2, 46, 0.5, TileRole.dark),
    RRectStep(49.5, 41.5, 61.5, 49.5, 1, TileRole.light),
    RRectStep(51.3, 43.4, 59.7, 46, 0.5, TileRole.dark),
    // The SD card slot.
    RRectStep(65, 44, 79, 47.6, 1, TileRole.light),
    RRectStep(66.3, 45.1, 77.7, 46.5, 0.4, TileRole.dark),
    // Its light, on the top face.
    DiscStep(78, 31, 1.8, TileRole.accent),
  ]),
  coat('a winter coat with a scarf', <TileStep>[
    // Sleeves, behind the body.
    PolyStep(<double>[36, 17, 24, 23, 17, 74, 26, 76, 32, 42], TileRole.main),
    PolyStep(<double>[64, 17, 76, 23, 83, 74, 74, 76, 68, 42], TileRole.main),
    // The body, widening to a knee-length hem.
    PolyStep(<double>[34, 15, 66, 15, 72, 92, 28, 92], TileRole.second),
    // The wide lapels.
    PolyStep(<double>[34, 15, 42, 19, 49, 42, 42, 46, 35, 30], TileRole.main),
    PolyStep(<double>[66, 15, 58, 19, 51, 42, 58, 46, 65, 30], TileRole.main),
    // Two rows of buttons: a double-breasted front.
    DiscStep(43.5, 54, 1.8, TileRole.dark),
    DiscStep(56.5, 54, 1.8, TileRole.dark),
    DiscStep(43.5, 65, 1.8, TileRole.dark),
    DiscStep(56.5, 65, 1.8, TileRole.dark),
    DiscStep(43.5, 76, 1.8, TileRole.dark),
    DiscStep(56.5, 76, 1.8, TileRole.dark),
    // Pocket flaps.
    RRectStep(29.5, 70, 37.5, 72.6, 1, TileRole.main),
    RRectStep(62.5, 70, 70.5, 72.6, 1, TileRole.main),
    // A scarf round the neck, one end hanging down the front.
    PolyStep(<double>[39, 12, 61, 12, 58, 22, 50, 26, 42, 22], TileRole.accent),
    PolyStep(<double>[42, 21, 48.5, 22, 49.5, 46, 42.5, 45], TileRole.accent),
    LineStep(<double>[43, 42, 49, 42.8], 0.8, TileRole.backdrop),
  ]),
  suitJacket('a suit jacket on a hanger', <TileStep>[
    // The hanger: hook, neck and the bar that shows between the shoulders.
    ArcStep(50, 9.5, 3.6, 180, 400, 1.8, TileRole.dark),
    LineStep(<double>[50, 13, 50, 17], 1.8, TileRole.dark),
    LineStep(<double>[31, 24, 50, 16.5, 69, 24], 2.4, TileRole.dark),
    // Sleeves, behind the body.
    PolyStep(<double>[32, 21, 23, 27, 19, 76, 27, 78, 31, 44], TileRole.main),
    PolyStep(<double>[68, 21, 77, 27, 81, 76, 73, 78, 69, 44], TileRole.main),
    // The body: square shoulders, the front cut away below the button.
    PolyStep(<double>[30, 20, 70, 20, 74, 80, 57, 84, 50, 72, 43, 84, 26, 80], TileRole.main),
    // The shirt and the tie in the jacket's V.
    PolyStep(<double>[41, 20, 59, 20, 50, 52], TileRole.light),
    PolyStep(<double>[47.8, 20.5, 52.2, 20.5, 51.4, 24.5, 48.6, 24.5], TileRole.accent),
    PolyStep(<double>[48.6, 24.5, 51.4, 24.5, 53, 42, 50, 47, 47, 42], TileRole.accent),
    // The lapels.
    PolyStep(<double>[39, 20, 44, 20, 50, 53, 45, 48, 40, 34, 33, 29], TileRole.second),
    PolyStep(<double>[61, 20, 56, 20, 50, 53, 55, 48, 60, 34, 67, 29], TileRole.second),
    // One button; a folded square in the breast pocket; two pockets at the hips.
    DiscStep(50, 59, 1.9, TileRole.dark),
    PolyStep(<double>[59, 39, 61.2, 35.4, 63.4, 37.6, 65.8, 35, 67, 39], TileRole.light),
    RRectStep(58.4, 39, 67.6, 40.8, 0.6, TileRole.dark),
    RRectStep(30, 64, 40, 66, 0.8, TileRole.dark),
    RRectStep(60, 64, 70, 66, 0.8, TileRole.dark),
  ]),
  dressShirt('a folded dress shirt', <TileStep>[
    // A second shirt folded under it: the stack.
    RRectStep(27, 31, 81, 91, 3, TileRole.second),
    // The front shirt, folded square.
    RRectStep(21, 26, 75, 86, 3, TileRole.light),
    // The folds down each side, and the button line.
    LineStep(<double>[29, 42, 29, 82], 0.8, TileRole.second),
    LineStep(<double>[67, 42, 67, 82], 0.8, TileRole.second),
    LineStep(<double>[48, 36, 48, 86], 1, TileRole.second),
    DiscStep(48, 47, 1.4, TileRole.second),
    DiscStep(48, 58, 1.4, TileRole.second),
    DiscStep(48, 69, 1.4, TileRole.second),
    DiscStep(48, 80, 1.4, TileRole.second),
    // The collar: its inside, then its two points.
    PolyStep(<double>[42, 23, 54, 23, 48, 32], TileRole.second),
    PolyStep(<double>[35, 21, 47, 21, 48, 33, 42, 40, 34, 30], TileRole.light),
    PolyStep(<double>[61, 21, 49, 21, 48, 33, 54, 40, 62, 30], TileRole.light),
  ]),
  dressShoe('a leather dress shoe', <TileStep>[
    // The heel and the sole.
    RRectStep(14, 70, 27, 80.5, 1.5, TileRole.dark),
    RRectStep(12, 72.5, 89, 77.5, 2.5, TileRole.dark),
    // The upper: low round the heel, up over the laces, then a long slope down to a rounded toe.
    SmoothShapeStep(<double>[
      14, 73, //
      12, 66, 12, 58, 17, 55,
      24, 53, 31, 56, 37, 54,
      43, 50, 50, 48, 56, 51,
      66, 56, 80, 59, 87, 64,
      92, 67, 91, 72.5, 86, 73.5,
      60, 74.5, 30, 74.5, 14, 73,
    ], TileRole.main),
    // The laced part and its laces, the stitched toe cap, and the seam round the heel.
    PolyStep(<double>[38, 53.6, 55, 50.4, 61.5, 55.6, 45, 58.2], TileRole.second),
    LineStep(<double>[42, 54.8, 54, 52.4], 1.3, TileRole.light),
    LineStep(<double>[44.5, 57.2, 57.5, 54.6], 1.3, TileRole.light),
    CurveStep(<double>[72, 58.2, 76, 62, 76, 68, 73.5, 73.8], 1.1, TileRole.second),
    CurveStep(<double>[25, 54.2, 28.5, 60, 28.5, 67, 26.5, 73.8], 1.1, TileRole.second),
  ]),
  door('a front door', <TileStep>[
    // A light beside the door.
    RRectStep(80, 28, 87, 39, 2, TileRole.accent),
    RRectStep(82, 39, 85, 42, 0.8, TileRole.dark),
    // The frame and the door.
    RRectStep(22, 8, 78, 90, 3, TileRole.dark),
    RRectStep(27, 13, 73, 90, 2, TileRole.main),
    // Its window, with the bars across it.
    RRectStep(33, 19, 63, 43, 2, TileRole.light),
    LineStep(<double>[48, 19, 48, 43], 2, TileRole.main),
    LineStep(<double>[33, 31, 63, 31], 2, TileRole.main),
    // The letter slot, the panel below, the knob.
    RRectStep(40, 46.5, 56, 48.8, 0.8, TileRole.dark),
    RRectStep(33, 52, 63, 84, 2, TileRole.second),
    DiscStep(68, 63, 2.6, TileRole.accent),
    // The step, and a mat on it.
    RRectStep(16, 88, 84, 95, 2, TileRole.dark),
    RRectStep(33, 88.5, 67, 92, 1.5, TileRole.accent),
  ]),
  bedroom('a bedroom with a bed and a window', <TileStep>[
    // The window on the wall behind.
    RRectStep(54, 10, 90, 44, 3, TileRole.main),
    RRectStep(57.5, 13.5, 86.5, 40.5, 1.5, TileRole.light),
    LineStep(<double>[72, 13.5, 72, 40.5], 2, TileRole.main),
    LineStep(<double>[57.5, 27, 86.5, 27], 2, TileRole.main),
    // A picture over the bed.
    RRectStep(20, 20, 40, 36, 1.5, TileRole.accent),
    RRectStep(23, 23, 37, 33, 1, TileRole.light),
    // The bed: headboard, legs, frame, mattress, pillow, and a blanket with its sheet turned down.
    RRectStep(8, 40, 18, 86, 3, TileRole.dark),
    RRectStep(12, 84, 16, 92, 1, TileRole.dark),
    RRectStep(84, 80, 88, 92, 1, TileRole.dark),
    RRectStep(10, 72, 92, 82, 2.5, TileRole.main),
    RRectStep(16, 62, 92, 74, 3, TileRole.light),
    RRectStep(19, 54, 36, 64, 4.5, TileRole.light),
    RRectStep(40, 58, 92, 77, 4, TileRole.second),
    RRectStep(40, 58, 46.5, 77, 3, TileRole.light),
  ]),
  building('an apartment building', <TileStep>[
    // Its side, for depth, then its front.
    PolyStep(<double>[78, 14, 85, 18, 85, 89, 78, 92], TileRole.second),
    RRectStep(22, 14, 78, 92, 2, TileRole.main),
    RRectStep(18, 10, 82, 16, 1.5, TileRole.dark),
    // Twelve windows, one of them lit.
    GridStep(30, 22, 3, 4, 10, 9, 5, 5, 1, TileRole.light),
    RRectStep(45, 36, 55, 45, 1, TileRole.accent),
    // The awning, the front door, and the pavement.
    RRectStep(39, 75.5, 61, 79.5, 1.5, TileRole.accent),
    RRectStep(43, 79.5, 57, 92, 1.5, TileRole.second),
    RRectStep(12, 90, 90, 94, 2, TileRole.dark),
  ]),
  miniFridge('a mini fridge', <TileStep>[
    // Its side, for depth, then the body.
    PolyStep(<double>[70, 16, 78, 20, 78, 85, 70, 88], TileRole.second),
    RRectStep(26, 12, 72, 88, 5, TileRole.main),
    // The freezer door's edge, the two handles, the maker's badge, the feet.
    RRectStep(26, 34, 72, 36, 0, TileRole.dark),
    RRectStep(62, 18, 66, 29, 1.6, TileRole.onMain),
    RRectStep(62, 42, 66, 62, 1.6, TileRole.onMain),
    RRectStep(31, 80, 40, 82.6, 1, TileRole.accent),
    RRectStep(29, 88, 35, 92, 1, TileRole.dark),
    RRectStep(63, 88, 69, 92, 1, TileRole.dark),
  ]),
  monitor('a computer monitor', <TileStep>[
    // The stand, behind: neck and foot.
    RRectStep(44, 60, 56, 80, 1, TileRole.dark),
    RRectStep(32, 78, 68, 84, 3, TileRole.dark),
    // The frame, the screen, and a few lines of code on it.
    RRectStep(10, 16, 90, 66, 4, TileRole.main),
    RRectStep(14, 20, 86, 59, 2, TileRole.dark),
    LineStep(<double>[21, 28, 42, 28], 3, TileRole.light),
    LineStep(<double>[27, 35, 57, 35], 3, TileRole.light),
    LineStep(<double>[27, 42, 47, 42], 3, TileRole.flame),
    LineStep(<double>[53, 42, 62, 42], 3, TileRole.light),
    LineStep(<double>[21, 49, 36, 49], 3, TileRole.light),
    DiscStep(50, 62.5, 1.2, TileRole.onMain),
  ]),
  keyboard('a mechanical keyboard', <TileStep>[
    RRectStep(6, 30, 94, 72, 6, TileRole.main),
    // Three rows of ten keys, then the bottom row with the space bar.
    GridStep(10.5, 35, 10, 3, 6.2, 7, 1.85, 2, 1.3, TileRole.onMain),
    GridStep(10.5, 62, 3, 1, 6.2, 6.5, 1.85, 0, 1.3, TileRole.onMain),
    RRectStep(37, 62, 63, 68.5, 1.3, TileRole.onMain),
    GridStep(64.85, 62, 3, 1, 6.2, 6.5, 1.85, 0, 1.3, TileRole.onMain),
    // The escape key, in flame.
    RRectStep(10.5, 35, 16.7, 42, 1.3, TileRole.flame),
  ]),
  mouse('a computer mouse', <TileStep>[
    // The thumb rest, out to the left, then the body.
    RRectStep(21, 50, 36, 78, 7.5, TileRole.second),
    RRectStep(31, 11, 69, 89, 19, TileRole.main),
    // The split between the two buttons, the scroll wheel, the thumb wheel and a small light.
    LineStep(<double>[50, 11.5, 50, 21], 1.2, TileRole.second),
    LineStep(<double>[50, 37, 50, 46], 1.2, TileRole.second),
    RRectStep(47.2, 21.5, 52.8, 36, 2.8, TileRole.onMain),
    RRectStep(24, 58, 28.5, 67, 2, TileRole.onMain),
    DiscStep(50, 74, 1.5, TileRole.flame),
  ]),
  calculator('a graphing calculator', <TileStep>[
    RRectStep(28, 6, 72, 94, 6, TileRole.main),
    // The screen, with its axis and a curve drawn on it.
    RRectStep(33, 12, 67, 36, 2.5, TileRole.light),
    LineStep(<double>[36, 26, 64, 26], 0.6, TileRole.second),
    CurveStep(<double>[36, 31, 41, 14, 46, 14, 50, 23, 54, 32, 59, 32, 64, 17], 1.4, TileRole.dark),
    // Eight rows of five keys, the first one in flame (the "2nd" key).
    GridStep(33, 42, 5, 8, 5, 3.6, 2.25, 2.1, 1, TileRole.onMain),
    RRectStep(33, 42, 38, 45.6, 1, TileRole.flame),
  ]),
  tablet('a tablet in its case', <TileStep>[
    RRectStep(20, 8, 80, 92, 8.5, TileRole.second),
    RRectStep(23.5, 11.5, 76.5, 88.5, 6.5, TileRole.main),
    RRectStep(27, 15, 73, 85, 3, TileRole.dark),
    // App icons, one in flame, and the home bar.
    GridStep(32, 21, 4, 5, 6.5, 6.5, 3.33, 5, 1.8, TileRole.light),
    RRectStep(32, 21, 38.5, 27.5, 1.8, TileRole.flame),
    LineStep(<double>[44, 80.5, 56, 80.5], 1.2, TileRole.light),
  ]),
  printer('a printer printing a page', <TileStep>[
    // Paper waiting at the back.
    RRectStep(32, 12, 68, 34, 1, TileRole.light),
    // The body and its lid.
    RRectStep(14, 28, 86, 64, 6, TileRole.main),
    RRectStep(14, 28, 86, 36, 5, TileRole.second),
    // Its light and its buttons.
    DiscStep(22, 44, 1.7, TileRole.flame),
    RRectStep(64, 41, 78, 45.5, 1.2, TileRole.onMain),
    // The slot, and the page coming out with lines of print on it.
    RRectStep(24, 50, 76, 54, 1.5, TileRole.dark),
    PolyStep(<double>[28, 52, 72, 52, 74, 82, 26, 82], TileRole.light),
    LineStep(<double>[33, 61, 55, 61], 1.6, TileRole.dark),
    LineStep(<double>[33, 67, 65, 67], 1.6, TileRole.dark),
    LineStep(<double>[33, 73, 50, 73], 1.6, TileRole.dark),
  ]),
  safetyGlasses('a pair of safety glasses', <TileStep>[
    // The arms, reaching back.
    LineStep(<double>[15, 40, 7, 47], 3, TileRole.main),
    LineStep(<double>[85, 40, 93, 47], 3, TileRole.main),
    // The two wide lenses, the safety-yellow brow bar and the bridge.
    RRectStep(14, 40, 49, 65, 11, TileRole.second),
    RRectStep(51, 40, 86, 65, 11, TileRole.second),
    RRectStep(12, 34, 88, 42, 4, TileRole.flame),
    PolyStep(<double>[45, 41, 55, 41, 53.5, 50, 46.5, 50], TileRole.flame),
    // A glint on each lens.
    LineStep(<double>[21, 48, 29, 46], 2, TileRole.light),
    LineStep(<double>[58, 48, 66, 46], 2, TileRole.light),
  ]),
  airFryer('an air fryer', <TileStep>[
    RRectStep(22, 12, 78, 88, 16, TileRole.main),
    // The control panel: a display and two buttons.
    RRectStep(33, 20, 67, 34, 5, TileRole.dark),
    LineStep(<double>[39, 27, 48, 27], 2.6, TileRole.flame),
    DiscStep(55, 27, 2, TileRole.light),
    DiscStep(61, 27, 2, TileRole.light),
    // The basket drawer and its handle.
    RRectStep(26, 42, 74, 84, 11, TileRole.second),
    RRectStep(39, 56, 61, 66, 4, TileRole.dark),
    LineStep(<double>[34, 48, 66, 48], 1, TileRole.light),
  ]),
  coffeeMaker('a single-cup coffee maker', <TileStep>[
    RRectStep(30, 10, 70, 90, 6, TileRole.main),
    RRectStep(28, 8, 72, 22, 5, TileRole.second),
    DiscStep(50, 15, 2.6, TileRole.flame),
    // The space the mug stands in, with the spout above it.
    RRectStep(36, 30, 64, 78, 4, TileRole.dark),
    RRectStep(46.5, 30, 53.5, 36, 1.5, TileRole.second),
    // Steam, the mug and its handle.
    CurveStep(<double>[49, 50, 46, 46, 52, 44, 49, 39], 1.2, TileRole.light),
    ArcStep(62, 64, 4.5, 270, 450, 2.4, TileRole.light),
    RRectStep(42, 54, 61, 76, 3, TileRole.light),
    // The drip tray.
    RRectStep(33, 76, 67, 82, 2, TileRole.second),
  ]),
  scooter('an electric scooter', <TileStep>[
    // The stem and the handlebar with its grip.
    LineStep(<double>[66, 16, 77, 74], 4, TileRole.dark),
    LineStep(<double>[57, 16, 74, 16], 4, TileRole.dark),
    LineStep(<double>[57, 16, 61, 16], 4, TileRole.flame),
    DiscStep(69.6, 34, 2.4, TileRole.light),
    // The deck, then the two wheels.
    RRectStep(18, 68, 74, 75, 3, TileRole.second),
    RingStep(22, 78, 10, 4, TileRole.main),
    DiscStep(22, 78, 3, TileRole.accent),
    RingStep(78, 78, 10, 4, TileRole.main),
    DiscStep(78, 78, 3, TileRole.accent),
  ]),
  bookshelf('a bookshelf with books on it', <TileStep>[
    RRectStep(22, 8, 78, 92, 2, TileRole.main),
    // Its three shelves, seen as openings.
    RRectStep(26, 12, 74, 36, 1, TileRole.dark),
    RRectStep(26, 40, 74, 64, 1, TileRole.dark),
    RRectStep(26, 68, 74, 88, 1, TileRole.dark),
    // Top shelf: books standing, one leaning.
    RRectStep(29, 17, 34, 36, 0.8, TileRole.light),
    RRectStep(35, 20, 40, 36, 0.8, TileRole.second),
    RRectStep(41, 15, 45, 36, 0.8, TileRole.flame),
    RRectStep(46, 19, 51, 36, 0.8, TileRole.light),
    PolyStep(<double>[53, 36, 57.5, 36, 66, 20, 62, 18], TileRole.second),
    // Middle shelf: books standing, and a pile lying down.
    RRectStep(29, 46, 33, 64, 0.8, TileRole.flame),
    RRectStep(34, 44, 39, 64, 0.8, TileRole.light),
    RRectStep(40, 47, 44, 64, 0.8, TileRole.second),
    RRectStep(52, 59, 71, 64, 0.8, TileRole.light),
    RRectStep(54, 54, 69, 59, 0.8, TileRole.flame),
    // Bottom shelf: a plant and a box.
    DiscStep(35, 74, 5, TileRole.second),
    RRectStep(30, 77, 40, 88, 1.5, TileRole.flame),
    RRectStep(52, 76, 70, 88, 1, TileRole.light),
  ]),
  desk('a desk with a laptop and a chair', <TileStep>[
    // The desk: its top and legs.
    RRectStep(8, 46, 92, 52, 2, TileRole.main),
    RRectStep(12, 52, 17, 90, 1, TileRole.main),
    RRectStep(83, 52, 88, 90, 1, TileRole.main),
    // A laptop and a mug on it.
    RRectStep(22, 24, 50, 43, 2, TileRole.dark),
    RRectStep(25, 27, 47, 40.5, 1, TileRole.second),
    PolyStep(<double>[18, 42.5, 54, 42.5, 56.5, 46, 15.5, 46], TileRole.dark),
    ArcStep(72.5, 39, 3, 270, 450, 2, TileRole.light),
    RRectStep(63, 32, 72, 46, 2, TileRole.light),
    // The chair, pushed in: its back, its post and its feet.
    RRectStep(36, 56, 64, 74, 4.5, TileRole.second),
    LineStep(<double>[50, 74, 50, 84], 3, TileRole.dark),
    LineStep(<double>[39, 90, 50, 84, 61, 90], 3, TileRole.dark),
  ]),
  foldingChair('a folding chair', <TileStep>[
    // The back legs, then the crossed front legs.
    LineStep(<double>[34, 20, 30, 92], 3.5, TileRole.main),
    LineStep(<double>[66, 20, 70, 92], 3.5, TileRole.main),
    LineStep(<double>[36, 58, 64, 91], 3, TileRole.dark),
    LineStep(<double>[64, 58, 36, 91], 3, TileRole.dark),
    // The backrest with its hand slot, and the seat.
    RRectStep(30, 16, 70, 34, 4, TileRole.second),
    RRectStep(43, 22, 57, 27, 2.5, TileRole.backdrop),
    RRectStep(26, 54, 74, 61, 2.5, TileRole.second),
  ]),
  mattressTopper('a rolled-up mattress topper', <TileStep>[
    // The roll, lying on its side, with its end showing the spiral.
    RRectStep(30, 36, 88, 74, 5, TileRole.light),
    LineStep(<double>[36, 45, 84, 45], 0.8, TileRole.second),
    LineStep(<double>[36, 65, 84, 65], 0.8, TileRole.second),
    DiscStep(30, 55, 19, TileRole.light),
    RingStep(30, 55, 13, 2.2, TileRole.second),
    RingStep(30, 55, 7.5, 2.2, TileRole.second),
    DiscStep(30, 55, 2.5, TileRole.second),
    // The two straps holding it rolled.
    RRectStep(50, 34.5, 55, 75.5, 1, TileRole.flame),
    RRectStep(72, 34.5, 77, 75.5, 1, TileRole.flame),
  ]),
  tickets('two tickets', <TileStep>[
    // The ticket behind, turned.
    PolyStep(<double>[20, 30, 76, 18, 82, 50, 26, 62], TileRole.second),
    // The ticket in front, flame yellow on every paper, with a star, two lines of print and its tear-off line.
    RRectStep(14, 38, 86, 76, 3, TileRole.flame),
    PolyStep(<double>[
      36, 48, 38.2, 53.9, 44.6, 54.2, 39.6, 58.2, 41.3, 64.3, //
      36, 60.8, 30.7, 64.3, 32.4, 58.2, 27.4, 54.2, 33.8, 53.9,
    ], TileRole.dark),
    LineStep(<double>[50, 52, 60, 52], 2, TileRole.dark),
    LineStep(<double>[50, 60, 57, 60], 2, TileRole.dark),
    LineStep(<double>[68, 41, 68, 43.5], 1.2, TileRole.dark),
    LineStep(<double>[68, 47, 68, 49.5], 1.2, TileRole.dark),
    LineStep(<double>[68, 53, 68, 55.5], 1.2, TileRole.dark),
    LineStep(<double>[68, 59, 68, 61.5], 1.2, TileRole.dark),
    LineStep(<double>[68, 65, 68, 67.5], 1.2, TileRole.dark),
    LineStep(<double>[68, 71, 68, 73.5], 1.2, TileRole.dark),
  ]),
  networkSwitch('a network switch and its cable', <TileStep>[
    // The cable, from behind the switch, round to its plug.
    CurveStep(<double>[22, 56, 22, 80, 58, 86, 76, 66], 3.2, TileRole.second),
    RRectStep(74, 58, 88, 68, 2, TileRole.light),
    RRectStep(78, 55.5, 84, 58.5, 0.6, TileRole.light),
    // The switch: top face with its lights, front face with five ports.
    PolyStep(<double>[16, 32, 80, 32, 76, 40, 12, 40], TileRole.second),
    GridStep(21, 35, 5, 1, 2.4, 2.4, 9.6, 0, 1.2, TileRole.flame),
    RRectStep(12, 40, 76, 58, 2.5, TileRole.main),
    GridStep(17, 44, 5, 1, 9, 9, 3, 0, 1, TileRole.light),
    GridStep(18.5, 46.5, 5, 1, 6, 5, 6, 0, 0.5, TileRole.dark),
  ]);

  const TileObject(this.spoken, this.steps);

  /// What VoiceOver (the iPhone's screen reader) calls it: "Drawing of a desk lamp".
  final String spoken;
  final List<TileStep> steps;
}

/// What a tile shows: one of the ten hand-cut objects, an icon drawn as two-tone cut paper, or a book cover.
@immutable
sealed class TileSubject {
  const TileSubject(this.spoken);

  /// What VoiceOver calls the picture, without the words "Drawing of".
  final String spoken;
}

class HandCutSubject extends TileSubject {
  HandCutSubject(this.object) : super(object.spoken);

  final TileObject object;

  @override
  bool operator ==(Object other) => other is HandCutSubject && other.object == object;

  @override
  int get hashCode => object.hashCode;
}

/// A Material icon (one of the icons that come with Flutter) drawn as cut paper in two tones.
class SilhouetteSubject extends TileSubject {
  const SilhouetteSubject(this.icon, super.spoken);

  final IconData icon;

  @override
  bool operator ==(Object other) => other is SilhouetteSubject && other.icon == icon;

  @override
  int get hashCode => icon.hashCode;
}

/// A textbook's cover with its course code lettered on it.
class BookCoverSubject extends TileSubject {
  const BookCoverSubject({required this.code, required this.title}) : super('a textbook');

  /// The course code ("MCON 251"), or the first word of the title when the listing names no course.
  final String code;

  /// The title's words, lettered on the cover where it is drawn large enough to read.
  final String title;

  @override
  bool operator ==(Object other) => other is BookCoverSubject && other.code == code && other.title == title;

  @override
  int get hashCode => Object.hash(code, title);
}

/// One line of the keyword table: if the title has a word STARTING with any of [words], the picture is [subject].
typedef TileRule = ({List<String> words, TileSubject subject});

/// The keyword table (spec 5.3). It is checked top to bottom and the FIRST match wins, which is why "desk lamp"
/// is a lamp (lamp comes before desk) and "folding chairs" is a folding chair (folding comes before chair).
///
/// One rule is not in this list because it is about the category, not a word: a TEXTBOOK (anything under Textbooks
/// & course materials) gets a book cover. It is applied right after the first line below (see [tileSubjectFor]), so
/// a Gemara filed under Textbooks is still drawn as a sefer.
final List<TileRule> tileRules = <TileRule>[
  (words: <String>['gemara', 'shas', 'sefer'], subject: HandCutSubject(TileObject.volume)),
  (words: <String>['notebook', 'binder'], subject: HandCutSubject(TileObject.books)),
  (words: <String>['bookshelf', 'bookcase', 'shelf'], subject: HandCutSubject(TileObject.bookshelf)),
  (words: <String>['cart'], subject: const SilhouetteSubject(Icons.shelves, 'a set of shelves')),
  (words: <String>['lock', 'helmet'], subject: const SilhouetteSubject(Icons.lock_rounded, 'a lock')),
  (words: <String>['bike'], subject: HandCutSubject(TileObject.bicycle)),
  (words: <String>['scooter'], subject: HandCutSubject(TileObject.scooter)),
  // Housing: a whole flat in a building, a place with its own front door, or a room.
  (words: <String>['2br', '3br', '4br', 'building'], subject: HandCutSubject(TileObject.building)),
  (words: <String>['apartment', 'basement', 'studio', 'house'], subject: HandCutSubject(TileObject.door)),
  (words: <String>['sublet', 'room', 'roommate'], subject: HandCutSubject(TileObject.bedroom)),
  (words: <String>['lamp'], subject: HandCutSubject(TileObject.lamp)),
  (words: <String>['headphone'], subject: HandCutSubject(TileObject.headphones)),
  (words: <String>['calculator', 'ti-84'], subject: HandCutSubject(TileObject.calculator)),
  (words: <String>['monitor'], subject: HandCutSubject(TileObject.monitor)),
  (words: <String>['keyboard'], subject: HandCutSubject(TileObject.keyboard)),
  (words: <String>['ipad', 'tablet'], subject: HandCutSubject(TileObject.tablet)),
  (words: <String>['printer'], subject: HandCutSubject(TileObject.printer)),
  (words: <String>['usb', 'hub'], subject: HandCutSubject(TileObject.hub)),
  (words: <String>['ethernet', 'cable', 'router'], subject: HandCutSubject(TileObject.networkSwitch)),
  (words: <String>['mouse'], subject: HandCutSubject(TileObject.mouse)),
  // Clothes: a suit before a coat ("suit jacket"), a dress shirt before any shirt, a dress shoe before any shoe.
  (words: <String>['suit', 'blazer'], subject: HandCutSubject(TileObject.suitJacket)),
  (words: <String>['coat', 'parka', 'jacket'], subject: HandCutSubject(TileObject.coat)),
  (words: <String>['dress shirt', 'button-down'], subject: HandCutSubject(TileObject.dressShirt)),
  (words: <String>['shirt'], subject: HandCutSubject(TileObject.tshirt)),
  (words: <String>['dress shoe', 'oxford', 'loafer'], subject: HandCutSubject(TileObject.dressShoe)),
  (words: <String>['shoe', 'sneaker'], subject: HandCutSubject(TileObject.shoe)),
  (words: <String>['fridge', 'refrigerator'], subject: HandCutSubject(TileObject.miniFridge)),
  (words: <String>['fan'], subject: HandCutSubject(TileObject.fan)),
  (words: <String>['coffee', 'keurig'], subject: HandCutSubject(TileObject.coffeeMaker)),
  (words: <String>['air fryer'], subject: HandCutSubject(TileObject.airFryer)),
  (words: <String>['desk'], subject: HandCutSubject(TileObject.desk)),
  (words: <String>['folding'], subject: HandCutSubject(TileObject.foldingChair)),
  (words: <String>['chair'], subject: const SilhouetteSubject(Icons.chair_rounded, 'a chair')),
  (words: <String>['mattress', 'topper'], subject: HandCutSubject(TileObject.mattressTopper)),
  (words: <String>['ticket'], subject: HandCutSubject(TileObject.tickets)),
  (words: <String>['glasses', 'goggles'], subject: HandCutSubject(TileObject.safetyGlasses)),
];

/// True if [title] has a word that STARTS with [word], ignoring capitals. "bike" matches "Bikes", not "motorbike".
bool titleHasWord(String title, String word) =>
    RegExp('(^|[^a-z0-9])${RegExp.escape(word.toLowerCase())}').hasMatch(title.toLowerCase());

/// The first rule in [tileRules] that matches [title], or null.
TileRule? matchingRule(String title) {
  for (final TileRule rule in tileRules) {
    if (rule.words.any((String word) => titleHasWord(title, word))) return rule;
  }
  return null;
}

/// The longest a course code on a cover may be. A longer first word is not cut: the cover then shows no code.
const int coverCodeMaxLength = 8;

/// The picture for a listing (spec 5.3). [topSlug] is the top-level category the listing's category belongs to
/// ([CategoryCatalog.familyOf]).
///
/// The drawings are code, not data, so the last step's pictures are keyed by a top-level category's slug, which
/// never changes. A category with no picture of its own (one added on the dashboard, say) gets the generic box.
TileSubject tileSubjectFor({required String title, required String topSlug, String? course}) {
  // 1. Sefarim first, whatever the category.
  final TileRule sefer = tileRules.first;
  if (sefer.words.any((String word) => titleHasWord(title, word))) return sefer.subject;

  // 2. A textbook gets a cover with its course code lettered on it.
  if (topSlug == textbooksCategorySlug) return _cover(title, course);

  // 3. Then the table, top to bottom.
  final TileRule? rule = matchingRule(title);
  if (rule != null) return rule.subject;

  // 4. No match: the category's own picture, or the generic box.
  return switch (topSlug) {
    housingCategorySlug => HandCutSubject(TileObject.door),
    'clothing-shoes-accessories' => HandCutSubject(TileObject.tshirt),
    // Appliances sit under Home, furniture & kitchen; the lamp was their picture before.
    'home-furniture-kitchen' => HandCutSubject(TileObject.lamp),
    'electronics' => HandCutSubject(TileObject.headphones),
    _ => HandCutSubject(TileObject.box),
  };
}

BookCoverSubject _cover(String title, String? course) {
  final String named = (course ?? '').trim();
  if (named.isNotEmpty) return BookCoverSubject(code: named.toUpperCase(), title: _coverTitle(title));
  // No course: the first word of the title, if it is short enough to letter whole.
  final String first = title.trim().split(RegExp(r'\s+')).first.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
  final bool fits = first.isNotEmpty && first.length <= coverCodeMaxLength;
  return BookCoverSubject(code: fits ? first.toUpperCase() : '', title: _coverTitle(title));
}

/// The words lettered on a cover: the title up to " — " (where the demo titles put the course code) and with a
/// leading "Free: " removed, because the price is shown beside the cover.
String _coverTitle(String title) {
  String words = title.trim();
  final int dash = words.indexOf(' — ');
  if (dash > 0) words = words.substring(0, dash);
  if (words.toLowerCase().startsWith('free: ')) words = words.substring(6);
  return words;
}
