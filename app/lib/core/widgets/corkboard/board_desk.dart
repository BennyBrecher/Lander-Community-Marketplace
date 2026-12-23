// The LAPTOP pieces the two corkboards share (the Service Hub and the Bounty Board), for the students' laptop frame
// (core/router/student_frame.dart). They sit beside the other shared cork pieces and, like them, import no feature
// (AGENTS.md rule 7).
//
// - [BoardDeskChips] and [BoardDeskChip]: a board's filter chips drawn for a mouse on the blue wall. The phone has
//   one strip of glass that scrolls sideways under a thumb; a laptop shows every chip at once, on a line under the
//   page's name (a second line takes the rest when the window is too narrow for one). A chip is as wide chosen as
//   not, so choosing one moves nothing.
// - [BoardPairWidths]: a page opened over the dimmed board (a service's flyer, a Looking For post) is two pieces of
//   paper side by side on a laptop: the flyer or the note at a width it reads well at, and a smaller white sheet
//   beside it with who is behind it and what can be done. This works out the two widths from the room.
// - [BoardSidePaper]: that smaller white sheet.
// - [BoardSideActions] and [BoardPaperButton]: the buttons on such a sheet, each as wide as its words, side by
//   side at the start of the line (or one under the other, where a button's word changes), drawn for a mouse.
// - [BoardBeside]: two things side by side on a page that scrolls, the second of which STAYS PUT while the first
//   scrolls past it: the sheet beside a flyer, a form's preview beside its fields.
// - [ClosesOnEscape]: Escape closes a page opened over the dimmed board, as its close button does.
// - [CorkSwatch]: a small piece of framed cork with ONE piece of paper pinned to it: a form's preview of the note it
//   is about to put up.
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';

import '../../theme/app_tokens.dart';
import '../dashboard/dashboard_desktop_parts.dart';
import '../toast.dart';
import 'cork_painters.dart';
import 'cork_pieces.dart';

/// A board's filter chips on a laptop: every chip showing at once, on one line under the page's name. When the
/// window is too narrow for them all, the first line takes as many as fit and a second line the rest (never one chip
/// left alone on a line of its own). A chip is as wide chosen as not, so the lines do not depend on which chip is
/// chosen and choosing one never moves another. Text inside stops growing at 130 %, as in the phone's strip.
class BoardDeskChips extends StatelessWidget {
  const BoardDeskChips({required this.children, super.key});

  final List<BoardDeskChip> children;

  /// The gap between two chips, and between two lines of them.
  static const double gap = AppSpace.s8;

  /// How many chips go on the first line when the chips are [widths] wide and the line is [room] wide: all of them
  /// when they fit; otherwise as many as fit, so the line is full before it breaks (one fewer when that would leave
  /// a single chip alone on the second line). Null when the rest would not fit on a second line (a very narrow
  /// room): the chips then simply wrap.
  static int? firstLineCount(List<double> widths, double room) {
    double span(int from, int to) {
      double total = 0;
      for (int i = from; i < to; i++) {
        total += widths[i] + (i > from ? gap : 0);
      }
      return total;
    }

    final int n = widths.length;
    int first = 0;
    while (first < n && span(0, first + 1) <= room) {
      first++;
    }
    if (first == n) return n;
    if (first == 0) return null;
    // One chip alone on the second line reads as a leftover: the last chip of the first line keeps it company.
    if (n - first == 1 && first > 1) first -= 1;
    return span(first, n) <= room ? first : null;
  }

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppType.chromeMaxTextScale,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) {
            final List<double> widths = <double>[
              for (final BoardDeskChip chip in children) BoardDeskChip.widthFor(chip.label, context),
            ];
            final int? first = firstLineCount(widths, box.maxWidth);
            Widget line(List<Widget> chips) => Wrap(spacing: gap, runSpacing: gap, children: chips);
            return Align(
              alignment: Alignment.centerLeft,
              child: first == null || first == children.length
                  ? line(children)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        line(children.sublist(0, first)),
                        const SizedBox(height: gap),
                        line(children.sublist(first)),
                      ],
                    ),
            );
          },
        ),
      );
}

/// One chip of a board's filter bar on a laptop. Off: white words in a deep-blue pill with a thin outline (the
/// colours of the rail beside it on a board page). On: a solid white pill, Lander-blue words and a tick, so the
/// choice never depends on colour alone. It is [widthFor] its word wide in both states (the tick comes into room the
/// chip already has), so choosing a chip moves no other chip. It shows when the mouse is over it, and Tab reaches it
/// (the ring is flame: the bright blue would not show on the wall).
class BoardDeskChip extends StatelessWidget {
  const BoardDeskChip({required this.label, required this.selected, required this.onTap, this.icon, super.key});

  final String label;

  /// A small icon before the word, while the chip is off (on, the tick takes its place).
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  /// The margin inside the chip, each side of its word; the small icon or tick; and the gap after an icon.
  static const double sidePadding = AppSpace.s12 + AppSpace.s2;
  static const double markSize = AppSpace.s12 + AppSpace.s2;
  static const double markGap = AppSpace.s4 + AppSpace.s2;

  /// How wide a chip with [label] is, whether it is chosen or not: its word, its margins, and room for an icon or
  /// the tick. The bar sets its lines by it too.
  static double widthFor(String label, BuildContext context) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: label, style: DefaultTextStyle.of(context).style.merge(AppType.footnoteStrong)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final double words = painter.width;
    painter.dispose();
    return (2 * sidePadding + markSize + markGap + words).ceilToDouble();
  }

  @override
  Widget build(BuildContext context) => DeskPressable(
        onTap: onTap,
        semantics: label,
        selected: selected,
        ringColour: AppColors.brandFlame,
        builder: (BuildContext context, DeskStates s) {
          final Color words = selected ? AppColors.brandBlue : AppColors.white;
          final Color fill = selected
              ? AppColors.white
              : s.hovered || s.pressed
                  ? Color.alphaBlend(AppColors.railHoverOnBoard, AppGlassTints.solidBoard)
                  : AppGlassTints.solidBoard;
          return Container(
            // One width in both states: what is inside sits in its middle.
            width: widthFor(label, context),
            height: AppDesk.control,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: fill,
              shape: StadiumBorder(
                side: BorderSide(color: selected ? AppColors.white : AppGlassTints.solidOutlineBoard),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (selected) ...<Widget>[
                  Icon(AppIcons.tick, size: markSize, color: words),
                  const SizedBox(width: AppSpace.s4),
                ] else if (icon != null) ...<Widget>[
                  Icon(icon, size: markSize, color: words),
                  const SizedBox(width: markGap),
                ],
                Text(label, maxLines: 1, style: AppType.footnoteStrong.copyWith(color: words)),
              ],
            ),
          );
        },
      );
}

/// The widths of the two pieces of paper of a page opened over the dimmed board, on a laptop: the [main] one (the
/// flyer, the note) and the [side] sheet beside it, [gap] apart.
@immutable
class BoardPairWidths {
  const BoardPairWidths._(this.main, this.side);

  /// Works them out for a room [room] points wide. Both are at their best size when the room has it: the main paper
  /// [mainMost] wide and the side sheet [sideMost]. In a narrower room the side sheet gives way first, down to
  /// [sideLeast]; then the main paper takes what is left.
  factory BoardPairWidths.forRoom(double room, {required double mainMost}) {
    final double side = (room - gap - mainMost).clamp(sideLeast, sideMost).toDouble();
    return BoardPairWidths._(math.max(0, math.min(mainMost, room - gap - side)), side);
  }

  final double main;
  final double side;

  /// Both pieces and the gap between them.
  double get total => main + gap + side;

  /// The room between the two pieces of paper.
  static const double gap = AppSpace.s24;

  /// The side sheet: wide enough for a name and a button of several words, never so wide that its few words are
  /// lost on it.
  static const double sideLeast = 320;
  static const double sideMost = 380;
}

/// The smaller white sheet beside a flyer or a note on a laptop: paper like the piece beside it (cut corners, the
/// same lifted shadow), with no tape of its own, so the flyer stays the thing the eye goes to.
class BoardSidePaper extends StatelessWidget {
  const BoardSidePaper({required this.child, super.key});

  final Widget child;

  /// The margin inside the sheet, all round.
  static const double padding = AppSpace.s24;

  // A toast keeps clear of the sheet (toast.dart).
  @override
  Widget build(BuildContext context) => ToastKeepsClear(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppBoard.paperWhite,
            borderRadius: BorderRadius.all(Radius.circular(AppSpace.s4)),
            boxShadow: AppShadows.lift,
          ),
          child: Padding(padding: const EdgeInsets.all(padding), child: child),
        ),
      );
}

/// The buttons of a [BoardSidePaper], side by side at the start of the line, each as wide as its words (they go
/// onto a second line when the sheet is too narrow for them all). With [stacked] they are one under the other from
/// the start: for a sheet with a button whose word changes when pressed ("Bookmark", then "Bookmarked"), which
/// would otherwise jump to a second line under the mouse, and sit differently from one service's name to the next.
class BoardSideActions extends StatelessWidget {
  const BoardSideActions({required this.children, this.stacked = false, super.key});

  final List<Widget> children;
  final bool stacked;

  /// The room between two buttons one under the other.
  static const double lineGap = AppSpace.s8;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: stacked
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (int i = 0; i < children.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(height: lineGap),
                    children[i],
                  ],
                ],
              )
            : Wrap(spacing: AppSpace.s12, runSpacing: lineGap, children: children),
      );
}

/// A button on a [BoardSidePaper], as wide as its words: the one main thing to do there ([filled], a solid blue
/// pill) or a quieter one beside it. A mouse's button: it shows when the mouse is over it, and Tab reaches it.
class BoardPaperButton extends StatelessWidget {
  const BoardPaperButton({
    required this.label,
    required this.onTap,
    this.filled = true,
    this.icon,
    this.semantics,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final bool filled;
  final IconData? icon;

  /// What a screen reader says, when it should say more than the word on the button.
  final String? semantics;

  @override
  Widget build(BuildContext context) => DeskButton(
        label: label,
        semantics: semantics,
        icon: icon,
        kind: filled ? DeskButtonKind.filled : DeskButtonKind.soft,
        colour: filled ? AppColors.brandBlueBright : AppColors.ink,
        height: DeskButton.dialogHeight,
        onTap: onTap,
      );
}

/// Escape closes a page opened over the dimmed board (a service's flyer, a Looking For post), as its close button
/// does: [onClose] is what that button does. The page keeps the keyboard's place while nothing on it has it, so the
/// key reaches it as soon as the page opens; a dialog opened over the page takes the key for itself and closes
/// alone. (Such a page is not a dialog to Flutter, so Escape did nothing on it.)
class ClosesOnEscape extends StatelessWidget {
  const ClosesOnEscape({required this.onClose, required this.child, super.key});

  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) => Shortcuts(
        shortcuts: const <ShortcutActivator, Intent>{SingleActivator(LogicalKeyboardKey.escape): DismissIntent()},
        child: Actions(
          actions: <Type, Action<Intent>>{
            DismissIntent: CallbackAction<DismissIntent>(onInvoke: (DismissIntent _) => onClose()),
          },
          child: Focus(autofocus: true, child: child),
        ),
      );
}

/// Two things side by side on a page that scrolls: [main], and [side] beside it, [gap] apart, their tops level.
/// [side] STAYS PUT while the page scrolls and [main] goes past it: the sheet beside a flyer keeps its buttons in
/// reach however far the flyer's ratings run, and a form's preview stays beside whichever field is being typed in.
///
/// It stays inside the row: once [main]'s end comes up to it, [side] leaves with it. And a [side] too tall to show
/// whole in the scrolling window does not stay at all (its own end could never be reached): it scrolls as ordinary
/// content does. Where nothing scrolls, the two are simply side by side.
///
/// Nothing is laid out again while the page scrolls: [side] is only drawn (and pressed) further down the row.
class BoardBeside extends StatelessWidget {
  const BoardBeside({
    required this.main,
    required this.side,
    required this.sideWidth,
    this.mainWidth,
    this.gap = 0,
    this.restAt,
    super.key,
  });

  final Widget main;
  final Widget side;
  final double sideWidth;

  /// How wide [main] is, or null for all the room [side] and [gap] leave.
  final double? mainWidth;
  final double gap;

  /// How far under the top of the scrolling window [side] comes to rest: it goes up with the page until it is there.
  /// Null = where it is while the page is at its top, so it never moves at all.
  final double? restAt;

  @override
  Widget build(BuildContext context) => _Beside(
        sideWidth: sideWidth,
        mainWidth: mainWidth,
        gap: gap,
        restAt: restAt,
        position: Scrollable.maybeOf(context)?.position,
        children: <Widget>[main, side],
      );
}

class _Beside extends MultiChildRenderObjectWidget {
  const _Beside({
    required this.sideWidth,
    required this.mainWidth,
    required this.gap,
    required this.restAt,
    required this.position,
    required super.children,
  });

  final double sideWidth;
  final double? mainWidth;
  final double gap;
  final double? restAt;
  final ScrollPosition? position;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBeside()
    ..sideWidth = sideWidth
    ..mainWidth = mainWidth
    ..gap = gap
    ..restAt = restAt
    ..position = position;

  @override
  void updateRenderObject(BuildContext context, _RenderBeside renderObject) => renderObject
    ..sideWidth = sideWidth
    ..mainWidth = mainWidth
    ..gap = gap
    ..restAt = restAt
    ..position = position;
}

class _BesideParentData extends ContainerBoxParentData<RenderBox> {}

/// Lays [BoardBeside]'s two children out side by side, and draws the second as far down the row as the page has
/// scrolled past it.
class _RenderBeside extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _BesideParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _BesideParentData> {
  double _sideWidth = 0;
  set sideWidth(double value) {
    if (value == _sideWidth) return;
    _sideWidth = value;
    markNeedsLayout();
  }

  double? _mainWidth;
  set mainWidth(double? value) {
    if (value == _mainWidth) return;
    _mainWidth = value;
    markNeedsLayout();
  }

  double _gap = 0;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  double? _restAt;
  set restAt(double? value) {
    if (value == _restAt) return;
    _restAt = value;
    markNeedsPaint();
  }

  /// The scrolling the row sits in, or null when nothing around it scrolls. Each move of it draws the row again.
  ScrollPosition? _position;
  set position(ScrollPosition? value) {
    if (value == _position) return;
    if (attached) _position?.removeListener(markNeedsPaint);
    _position = value;
    if (attached) value?.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _position?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _position?.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _BesideParentData) child.parentData = _BesideParentData();
  }

  RenderBox get _main => firstChild!;
  RenderBox get _side => lastChild!;

  @override
  void performLayout() {
    final double mainWidth = _mainWidth ?? math.max(0, constraints.maxWidth - _gap - _sideWidth);
    _main.layout(BoxConstraints.tightFor(width: mainWidth), parentUsesSize: true);
    _side.layout(BoxConstraints.tightFor(width: _sideWidth), parentUsesSize: true);
    (_main.parentData! as _BesideParentData).offset = Offset.zero;
    (_side.parentData! as _BesideParentData).offset = Offset(mainWidth + _gap, 0);
    size = constraints.constrain(
      Size(mainWidth + _gap + _sideWidth, math.max(_main.size.height, _side.size.height)),
    );
  }

  /// How far down the row [_side] is drawn right now: as far as the page has scrolled past its resting place, and
  /// never past the row's end.
  double get _travel {
    final ScrollPosition? position = _position;
    if (position == null || !position.hasPixels || !attached || !hasSize) return 0;
    final double room = size.height - _side.size.height;
    final RenderAbstractViewport? viewport = RenderAbstractViewport.maybeOf(this);
    // The scrolling window itself, for its height (every viewport is a box).
    final RenderObject? window = viewport;
    if (room <= 0 || viewport == null || window is! RenderBox) return 0;
    // How far the page must scroll to bring this row's top edge to the top of the scrolling window.
    final double atTop = viewport.getOffsetToReveal(this, 0).offset;
    final double rest = _restAt ?? atTop;
    // Too tall to show whole from its resting place: it scrolls as the rest does.
    if (rest + _side.size.height > window.size.height) return 0;
    return (position.pixels - (atTop - rest)).clamp(0, room).toDouble();
  }

  Offset _placeOf(RenderBox child) =>
      (child.parentData! as _BesideParentData).offset + (identical(child, _side) ? Offset(0, _travel) : Offset.zero);

  @override
  void paint(PaintingContext context, Offset offset) {
    context.paintChild(_main, offset + _placeOf(_main));
    context.paintChild(_side, offset + _placeOf(_side));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final RenderBox child in <RenderBox>[_side, _main]) {
      final bool hit = result.addWithPaintOffset(
        offset: _placeOf(child),
        position: position,
        hitTest: (BoxHitTestResult result, Offset transformed) => child.hitTest(result, position: transformed),
      );
      if (hit) return true;
    }
    return false;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final Offset place = _placeOf(child);
    transform.translateByDouble(place.dx, place.dy, 0, 1);
  }
}

/// A small piece of framed cork with one piece of paper pinned to it: the boards' own frame, cork and pushpin
/// (cork_painters.dart), so a form's preview shows the note as it will hang. It is as wide as the room it is given
/// and as tall as [paper] comes to at that width: the note is laid out first, and the frame and the cork are drawn
/// round it. The note's one pin goes through the middle of its top edge, in [pin]'s colour.
class CorkSwatch extends StatelessWidget {
  const CorkSwatch({required this.paper, this.pin = PinKind.blue, super.key});

  final Widget paper;
  final PinKind pin;

  /// The frame and the bare cork between it and the paper, on every side.
  static const double margin = CorkMetrics.frame + CorkMetrics.corkPadding;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _SwatchPainter(corkTile: CorkTexture.tile()),
        foregroundPainter: _SwatchPinPainter(pin),
        child: Padding(
          padding: const EdgeInsets.all(margin),
          child: SizedBox(width: double.infinity, child: paper),
        ),
      );
}

/// The swatch's ground: the boards' own surface (shadow, white frame, cork) at whatever size the note made it.
class _SwatchPainter extends CustomPainter {
  const _SwatchPainter({required this.corkTile});

  /// The cork's texture, once it has been made (null for the first frame: the cork is then its plain colour).
  final Object? corkTile;

  @override
  void paint(Canvas canvas, Size size) => BoardSurfacePainter(
        corkRect: (Offset.zero & size).deflate(CorkMetrics.frame),
        corkTile: CorkTexture.tile(),
      ).paint(canvas, size);

  @override
  bool shouldRepaint(_SwatchPainter old) => old.corkTile != corkTile;
}

/// The note's one pin, through the middle of its clear band.
class _SwatchPinPainter extends CustomPainter {
  const _SwatchPinPainter(this.kind);

  final PinKind kind;

  @override
  void paint(Canvas canvas, Size size) => PinPainter.paintPin(
        canvas,
        BoardPin(at: Offset(size.width / 2, CorkSwatch.margin + CorkMetrics.pinInset), kind: kind, piece: 'swatch'),
      );

  @override
  bool shouldRepaint(_SwatchPinPainter old) => old.kind != kind;
}
