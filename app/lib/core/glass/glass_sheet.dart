// A glass sheet: a panel that slides up from the bottom over a dimmed page (filters, a message box). Tier
// `sheet`, the most tinted glass, because whole paragraphs sit on it. It has a solid fallback.
//
// Words: a "sheet" is a panel that slides up; a "detent" is a height it rests at (half-way up, or nearly full).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import '../widgets/keep_in_view.dart';
import 'glass.dart';
import 'lcm_glass.dart';

/// How far above the bottom of the screen a sheet floats.
const double lcmSheetFloat = AppSpace.s8;

/// The place a sheet grows out of. A screen never makes one: [LcmGlassSheetOrigin] hands it to its builder.
typedef LcmSheetOrigin = GlassMorphAnchor;

/// Wraps the button that opens a sheet, so the sheet can grow out of that button and shrink back into it.
///
/// ```dart
/// LcmGlassSheetOrigin(
///   builder: (context, origin) => LcmGlassIconButton(
///     onPressed: () => showLcmGlassSheet(context: context, morphFrom: origin, builder: ...),
///   ),
/// )
/// ```
///
/// While the sheet is open the button is hidden (the sheet IS the button, grown). In `frosted` and `solid`
/// modes there is no growing: the sheet slides up and the button stays where it is.
class LcmGlassSheetOrigin extends StatelessWidget {
  const LcmGlassSheetOrigin({required this.builder, super.key});

  final Widget Function(BuildContext context, LcmSheetOrigin origin) builder;

  @override
  Widget build(BuildContext context) => GlassMorphTrigger(builder: builder);
}

/// Opens a sheet showing what [builder] returns, and completes with whatever the sheet was closed with.
///
/// [halfHeight] is the resting height: a share of the screen when it is 1 or less (0.64 = 64 %), or a height in
/// points when it is more than 1 (the glass package reads it the same way). [morphFrom] makes the sheet grow
/// out of the button that opened it: wrap that button in [LcmGlassSheetOrigin] and pass the origin it gives you.
///
/// The top 20 points of a sheet hold its drag handle, so start the sheet's own content below that.
///
/// [maxWidth] keeps the sheet from growing wider than that, in the middle of a wide window (a laptop browser), where
/// a sheet as wide as the window would be a slab with its few words lost in it. Null = 8 in from each side, as on a
/// phone.
///
/// [riseWithKeyboard] is for a sheet that rests at its content's height and holds a box to type in: a glass sheet
/// stays where it is when the keyboard comes up, so the keyboard would cover most of a short one. With it, the sheet
/// goes up to its full height while the keyboard is up, and back down to its resting height when the keyboard goes.
/// Dragged back down while the keyboard is up, it closes the keyboard, so it rests with everything in view. (A solid
/// sheet always rides above the keyboard.)
///
/// [panelHeight] is for a sheet that ends right under its last button (a question with two buttons): the height of
/// the panel itself, in points, used in place of [halfHeight]. A glass sheet counts its resting height from the
/// bottom of the screen and floats [lcmSheetFloat] above it, so its panel is that much shorter than the height it is
/// given: the float is added for it here, and the panel is [panelHeight] tall drawn either way.
///
/// What goes INSIDE a sheet is never glass (spec 3.4): use flat widgets there.
Future<T?> showLcmGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  GlassScheme? scheme,
  double halfHeight = 0.64,
  double? panelHeight,
  GlassMorphAnchor? morphFrom,
  double? maxWidth,
  bool riseWithKeyboard = false,
}) {
  // A function cannot "watch" a provider the way a widget does, so it reads the current mode once, here.
  final GlassMode mode = ProviderScope.containerOf(context, listen: false).read(glassModeProvider);
  final GlassScheme room = scheme ?? GlassSchemeScope.of(context);

  if (mode == GlassMode.solid) {
    return showModalBottomSheet<T>(
      context: context,
      // The ROOT navigator is the one above the tabs, so the sheet covers the tab bar. Without this a sheet
      // opened from a tab page slides up BEHIND the tab bar, which then hides the sheet's own button.
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      // Flutter keeps a bottom sheet this narrow in the middle of the window, at the bottom.
      constraints: maxWidth == null ? null : BoxConstraints(maxWidth: maxWidth),
      backgroundColor: AppColors.transparent,
      barrierColor: AppColors.scrim,
      elevation: 0,
      builder: (BuildContext sheetContext) => _SolidSheet(
        scheme: room,
        halfHeight: panelHeight ?? halfHeight,
        child: GlassSchemeScope(scheme: room, child: builder(sheetContext)),
      ),
    );
  }

  // Pulled all the way up, the package's sheet sinks its bottom edge below the screen (by the home bar's strip
  // and its corner radius) so its lower corners disappear, the way an iPhone's full-height sheet does. The
  // controller reports how far up the sheet is, so the content can rise by the same amount and its button at
  // the bottom never goes under the edge of the screen.
  final GlassModalSheetController controller = GlassModalSheetController();
  final double sink = MediaQuery.paddingOf(context).bottom + AppRadius.sheet;
  // The glass sheet is as wide as the window less a margin each side, so a width limit becomes a wider margin.
  final double spare = maxWidth == null ? 0 : (MediaQuery.sizeOf(context).width - maxWidth) / 2;
  final double sideMargin = spare > AppSpace.s8 ? spare : AppSpace.s8;

  return GlassModalSheet.show<T>(
    context: context,
    builder: (BuildContext sheetContext) => GlassSchemeScope(
      scheme: room,
      child: _ClearOfTheScreenEdge(
        controller: controller,
        sink: sink,
        riseWithKeyboard: riseWithKeyboard,
        child: builder(sheetContext),
      ),
    ),
    controller: controller,
    useRootNavigator: true, // above the tab bar: see the note on the solid sheet above
    detents: const <GlassSheetDetent>{GlassSheetDetent.medium, GlassSheetDetent.large},
    halfSize: panelHeight == null ? halfHeight : panelHeight + lcmSheetFloat,
    topBorderRadius: AppRadius.sheet,
    bottomBorderRadius: AppRadius.sheet,
    horizontalMargin: sideMargin,
    bottomMargin: lcmSheetFloat,
    barrierColor: AppColors.scrim,
    settings: lcmGlass(GlassTier.sheet, room, mode),
    quality: lcmGlassQuality(mode),
    morphFrom: morphFrom,
  );
}

/// Lifts a glass sheet's content by as much as the sheet has sunk below the bottom of the screen: nothing at the
/// half-way resting height, [sink] points when it is pulled all the way up, and smoothly in between while it is
/// dragged. With [riseWithKeyboard] it also takes the sheet up to its full height while the keyboard is up, and back
/// to its resting height once the keyboard goes (if it was this that took it up); dragged down to its resting height
/// while the keyboard is up, it closes the keyboard.
class _ClearOfTheScreenEdge extends StatefulWidget {
  const _ClearOfTheScreenEdge({
    required this.controller,
    required this.sink,
    required this.riseWithKeyboard,
    required this.child,
  });

  final GlassModalSheetController controller;
  final double sink;
  final bool riseWithKeyboard;
  final Widget child;

  @override
  State<_ClearOfTheScreenEdge> createState() => _ClearOfTheScreenEdgeState();
}

class _ClearOfTheScreenEdgeState extends State<_ClearOfTheScreenEdge> with WidgetsBindingObserver {
  /// Stands in until the sheet is on the screen and its controller can report where it is.
  final ValueNotifier<int> _notYet = ValueNotifier<int>(0);

  /// True while the sheet is up at its full height because the keyboard came up.
  bool _raised = false;

  /// Where the sheet rested the last time it moved with the keyboard down (it opens at its resting height).
  GlassSheetState _restedAt = GlassSheetState.half;

  /// True once the sheet the keyboard took up has got all the way there: from then on, a sheet that comes back
  /// down to its resting height was dragged there.
  bool _upForTheKeyboard = false;

  @override
  void initState() {
    super.initState();
    if (widget.riseWithKeyboard) WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    if (widget.riseWithKeyboard) WidgetsBinding.instance.removeObserver(this);
    _notYet.dispose();
    super.dispose();
  }

  /// True while the on-screen keyboard is up (read from the screen itself).
  bool _keyboardUp() => MediaQueryData.fromView(View.of(context)).viewInsets.bottom > 0;

  @override
  void didChangeMetrics() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final bool keyboard = _keyboardUp();
        final GlassSheetState at = widget.controller.currentState;
        // Up from its resting height (the box's own scroll may already have pulled it up).
        if (keyboard && !_raised && _restedAt == GlassSheetState.half) {
          _raised = true;
          if (at != GlassSheetState.full) widget.controller.snapToState(GlassSheetState.full);
        } else if (!keyboard && _raised) {
          _raised = false;
          _upForTheKeyboard = false;
          if (at == GlassSheetState.full) widget.controller.snapToState(GlassSheetState.half);
        }
      });

  /// True once the sheet has got all the way up to its full height (it goes there for the keyboard, or when a box
  /// inside it takes the keyboard's place).
  bool _arrived = false;

  /// Up at last with the keyboard up: what is kept in view above the keyboard ([KeepInView]) is placed again, from
  /// where the sheet now is. The keyboard's own report came while the sheet was still on its way up.
  void _placeAgainOnArrival() {
    final bool up = widget.controller.currentState == GlassSheetState.full && widget.controller.progress >= 1;
    if (up && !_arrived && _keyboardUp()) KeepInView.lookAgain();
    _arrived = up;
  }

  /// A sheet the keyboard took up, dragged back down to its resting height while the keyboard is still up, would
  /// rest there cramped (its buttons under the keyboard): the keyboard goes too, so it rests with everything in view.
  void _closeTheKeyboardIfDraggedDown() {
    if (!_raised || !_keyboardUp()) return;
    final GlassSheetState at = widget.controller.currentState;
    if (at == GlassSheetState.full && widget.controller.progress >= 1) _upForTheKeyboard = true;
    if (!_upForTheKeyboard || at != GlassSheetState.half || widget.controller.progress > 0) return;
    _upForTheKeyboard = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) FocusManager.instance.primaryFocus?.unfocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final Listenable? moving = widget.controller.progressListenable;
    if (moving == null) {
      // The sheet attaches its controller as it is built; look again after this frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
    // Always the same widgets around the content (only what they listen to changes), so a text box inside keeps
    // its typing and its keyboard.
    return ListenableBuilder(
      listenable: moving ?? _notYet,
      builder: (BuildContext context, Widget? content) {
        // Remembers where it rests while no keyboard is up, so the keyboard going takes it back there.
        if (widget.riseWithKeyboard && !_raised && !_keyboardUp()) _restedAt = widget.controller.currentState;
        if (widget.riseWithKeyboard) _closeTheKeyboardIfDraggedDown();
        if (moving != null) _placeAgainOnArrival();
        return Padding(
          padding: EdgeInsets.only(bottom: widget.sink * widget.controller.progress),
          child: content,
        );
      },
      child: widget.child,
    );
  }
}

/// The opaque stand-in for a glass sheet: a floating panel 8 in from the left, right and bottom.
class _SolidSheet extends StatelessWidget {
  const _SolidSheet({required this.scheme, required this.halfHeight, required this.child});

  final GlassScheme scheme;
  final double halfHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final double wanted = halfHeight > 1 ? halfHeight : MediaQuery.sizeOf(context).height * halfHeight;
    // The keyboard's height, when it is up: the sheet rides above it so its button is never covered.
    final double keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // Riding above the keyboard, a tall sheet (the filters, with a price box in use) is made shorter rather than
    // pushed off the top of the screen: never taller than the room left above the keyboard.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints space) {
        final double room = space.maxHeight - keyboard - 2 * AppSpace.s8;
        final double height = wanted < room ? wanted : room;
        return Padding(
          padding: EdgeInsets.fromLTRB(AppSpace.s8, AppSpace.s8, AppSpace.s8, AppSpace.s8 + keyboard),
          child: SizedBox(
            height: height < 0 ? 0 : height,
            width: double.infinity,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: lcmSolidColor(scheme),
                shadows: AppShadows.lift,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sheet),
                  side: BorderSide(color: lcmSolidOutline(scheme)),
                ),
              ),
              child: ClipRSuperellipse(
                borderRadius: BorderRadius.circular(AppRadius.sheet),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
