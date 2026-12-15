// Keeps a box to type in and what belongs under it (its count, a sheet's buttons) in view together while the
// on-screen keyboard is up: when the keyboard comes up while the box inside has it, and again as the box grows with
// what is typed, the page or sheet scrolls just far enough that the bottom of this part clears the keyboard and
// whatever else covers the bottom (a form's button bar and its fade). The amount comes from the drawn sizes, so it
// is the same every time, wherever the caret is in the box. (A text box's own scroll keeps only its caret in view,
// with a fixed margin, so it scrolled by a different amount on each line and could leave the count cut.)
import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

class KeepInView extends StatefulWidget {
  const KeepInView({
    required this.child,
    this.coveredBelow = 0,
    this.margin = 0,
    this.keyboardCoversIt = false,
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

  @override
  State<KeepInView> createState() => _KeepInViewState();
}

class _KeepInViewState extends State<KeepInView> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// This part's height when it was last looked at.
  double? _height;

  /// The keyboard came up, went down or changed height: once this frame is laid out, look again.
  @override
  void didChangeMetrics() => WidgetsBinding.instance.addPostFrameCallback((_) => _keepInView(always: true));

  /// Something was typed (the page rebuilt this part): if the box grew or shrank a line, look again. (Only then: a
  /// star pressed higher up after scrolling there leaves the sheet where it is.)
  @override
  void didUpdateWidget(KeepInView old) {
    super.didUpdateWidget(old);
    WidgetsBinding.instance.addPostFrameCallback((_) => _keepInView(always: false));
  }

  void _keepInView({required bool always}) {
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
    final double under = widget.coveredBelow + (widget.keyboardCoversIt ? keyboard : 0);
    // The least scroll that shows the part's bottom (and what covers it) above the keyboard, and the most that still
    // shows its top. With room for both, the scroll moves as little as it must; with room for the part but not its
    // margin, the margin goes; with room for neither, the part's top shows (the box being typed in), and the rest is
    // a scroll away.
    double bottomShows(double below) =>
        viewport.getOffsetToReveal(part, 1, rect: Offset.zero & Size(part.size.width, part.size.height + below)).offset;
    final double topShows = viewport.getOffsetToReveal(part, 0, rect: Offset.zero & part.size).offset;
    double least = bottomShows(under + widget.margin);
    if (least > topShows) least = bottomShows(under);
    final double target = least > topShows
        ? topShows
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
