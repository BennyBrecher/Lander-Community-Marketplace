// Keeps a box to type in and what belongs under it (its count, a sheet's buttons) in view together while the
// on-screen keyboard is up: when the keyboard comes up while the box inside has it, and again as the box grows with
// what is typed, the page or sheet scrolls just far enough that the bottom of this part clears the keyboard and
// whatever else covers the bottom (a form's button bar and its fade). The amount comes from the drawn sizes, so it
// is the same every time, wherever the caret is in the box. (A text box's own scroll keeps only its caret in view,
// with a fixed margin, so it scrolled by a different amount on each line and could leave the count cut.)
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

class KeepInView extends StatefulWidget {
  const KeepInView({
    required this.child,
    this.coveredBelow = 0,
    this.margin = 0,
    this.keyboardCoversIt = false,
    this.onFocus = false,
    this.grownShowsEnd = false,
    super.key,
  });

  final Widget child;

  /// Room wanted under this part when there is room for it (a sheet's own bottom margin under its last button).
  final double margin;

  /// How much of the bottom of the scrolling area something stays over (a form's button bar and its fade), so this
  /// part is brought up above it.
  final double coveredBelow;

  /// True when the keyboard covers the bottom of the scrolling area instead of the area shrinking above it (a glass
  /// sheet stays where it is when the keyboard comes up).
  final bool keyboardCoversIt;

  /// True: also when a box inside takes the keyboard while it is already up (moving from one box of a form to the
  /// next), not only when the keyboard comes up or changes height.
  final bool onFocus;

  /// True: when the box grew with what is typed and this part no longer fits, its end shows and not its top. For a
  /// part that is a box and the line under it, nothing more: the words are being typed in the box's last line.
  final bool grownShowsEnd;

  /// Looks again, once this frame is laid out, at every part kept in view: for a sheet that has just finished going up
  /// for the keyboard (core/glass/glass_sheet.dart). The keyboard's own report came while the sheet was still on its
  /// way up, and the scroll worked out then would leave an empty band above the keyboard once it got there.
  static void lookAgain() {
    for (final _KeepInViewState part in List<_KeepInViewState>.of(_KeepInViewState._showing)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => part._keepInView(always: true, afresh: true));
    }
  }

  /// The drawn part kept in view nearest around [context] (a box inside it), or null: a laptop page brings it into view
  /// with the box Tab reaches (core/widgets/student_desk.dart), so what belongs under the box shows too.
  static RenderBox? around(BuildContext context) {
    final RenderObject? part = context.findAncestorStateOfType<_KeepInViewState>()?.context.findRenderObject();
    return part is RenderBox && part.attached && part.hasSize ? part : null;
  }

  @override
  State<KeepInView> createState() => _KeepInViewState();
}

class _KeepInViewState extends State<KeepInView> with WidgetsBindingObserver {
  /// Every part kept in view that is on the screen now ([KeepInView.lookAgain]).
  static final Set<_KeepInViewState> _showing = <_KeepInViewState>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _showing.add(this);
    if (widget.onFocus) FocusManager.instance.addListener(_focusMoved);
  }

  @override
  void dispose() {
    if (widget.onFocus) FocusManager.instance.removeListener(_focusMoved);
    _showing.remove(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// True while the keyboard is in this part, as last seen.
  bool _held = false;

  /// The keyboard moved: when it has just come into this part, look again once this frame is laid out.
  void _focusMoved() {
    final bool held = _holdsTheKeyboard();
    if (held && !_held) WidgetsBinding.instance.addPostFrameCallback((_) => _keepInView(always: true));
    _held = held;
  }

  /// This part's height when it was last looked at.
  double? _height;

  /// The keyboard came up, went down or changed height: once this frame is laid out, look again. Not at once, but
  /// after everything else that waits for the same frame: the text box jumps to its caret there, and a jump stops a
  /// scroll that has begun. (Seen on an iPhone SE on 2026-12-28: the sheet stopped at the caret, with the box's lower
  /// edge and everything under it out of sight.)
  @override
  void didChangeMetrics() => WidgetsBinding.instance
      .addPostFrameCallback((_) => scheduleMicrotask(() => _keepInView(always: true)));

  /// Something was typed (the page rebuilt this part): if the box grew or shrank a line, look again. (Only then: a
  /// star pressed higher up after scrolling there leaves the sheet where it is.)
  @override
  void didUpdateWidget(KeepInView old) {
    super.didUpdateWidget(old);
    WidgetsBinding.instance.addPostFrameCallback((_) => _keepInView(always: false));
  }

  /// [afresh]: the place is worked out again from the top of the scroll, not kept from the last one (it was worked out
  /// while the sheet was still moving), so as much shows above this part as fits.
  void _keepInView({required bool always, bool afresh = false}) {
    if (!mounted) return;
    final RenderObject? part = context.findRenderObject();
    if (part is! RenderBox || !part.attached || !part.hasSize) return;
    final double? before = _height;
    _height = part.size.height;
    if (!always && before == part.size.height) return;
    // Read from the screen itself: a page that shrinks above the keyboard takes its height out of the page's own
    // view of the screen.
    final double keyboard = MediaQueryData.fromView(View.of(context)).viewInsets.bottom;
    if (keyboard <= 0 || !_holdsTheKeyboard()) return;
    final ScrollableState? scrollable = Scrollable.maybeOf(context);
    if (scrollable == null) return;
    final ScrollPosition position = scrollable.position;
    final RenderAbstractViewport viewport = RenderAbstractViewport.of(part);
    // A keyboard that covers the scrolling area covers only the part of it that reaches below the keyboard's top: a
    // sheet whose area ends above the screen's bottom edge (lifted clear of the home bar) is covered by less.
    double covered = 0;
    if (widget.keyboardCoversIt) {
      final RenderObject? area = scrollable.context.findRenderObject();
      final double screen = MediaQueryData.fromView(View.of(context)).size.height;
      final double areaBottom =
          area is RenderBox && area.hasSize ? area.localToGlobal(Offset(0, area.size.height)).dy : screen;
      covered = math.max(0, areaBottom - (screen - keyboard));
    }
    final double under = widget.coveredBelow + covered;
    // The least scroll that shows the part's bottom (and what covers it) above the keyboard, and the most that still
    // shows its top. With room for both, the scroll moves as little as it must; with room for the part but not its
    // margin, the margin goes; with room for neither, the part's top shows (the box being typed in), and the rest is
    // a scroll away (or, once the box has grown, its end: [KeepInView.grownShowsEnd]).
    double bottomShows(double below) =>
        viewport.getOffsetToReveal(part, 1, rect: Offset.zero & Size(part.size.width, part.size.height + below)).offset;
    final double topShows = viewport.getOffsetToReveal(part, 0, rect: Offset.zero & part.size).offset;
    double least = bottomShows(under + widget.margin);
    if (least > topShows) least = bottomShows(under);
    final double target = least > topShows
        ? (widget.grownShowsEnd && !always ? least : topShows)
        : afresh
            ? least
            : position.pixels.clamp(least, topShows).toDouble();
    final double to = target.clamp(position.minScrollExtent, position.maxScrollExtent).toDouble();
    if ((to - position.pixels).abs() < 0.5) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      position.jumpTo(to);
    } else {
      unawaited(position.animateTo(to, duration: AppMotion.press, curve: AppMotion.moveCurve));
    }
  }

  /// True while the thing that has the keyboard is inside this part.
  bool _holdsTheKeyboard() {
    final BuildContext? focused = FocusManager.instance.primaryFocus?.context;
    if (focused == null) return false;
    if (identical(focused, context)) return true;
    bool inside = false;
    focused.visitAncestorElements((Element e) {
      inside = identical(e, context);
      return !inside;
    });
    return inside;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
