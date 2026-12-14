// A glass sheet: a panel that slides up from the bottom over a dimmed page (filters, a message box). Tier
// `sheet`, the most tinted glass, because whole paragraphs sit on it. It has a solid fallback.
//
// Words: a "sheet" is a panel that slides up; a "detent" is a height it rests at (half-way up, or nearly full).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import 'glass.dart';
import 'lcm_glass.dart';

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
/// What goes INSIDE a sheet is never glass (spec 3.4): use flat widgets there.
Future<T?> showLcmGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  GlassScheme? scheme,
  double halfHeight = 0.64,
  GlassMorphAnchor? morphFrom,
  double? maxWidth,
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
        halfHeight: halfHeight,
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
      child: _ClearOfTheScreenEdge(controller: controller, sink: sink, child: builder(sheetContext)),
    ),
    controller: controller,
    useRootNavigator: true, // above the tab bar: see the note on the solid sheet above
    detents: const <GlassSheetDetent>{GlassSheetDetent.medium, GlassSheetDetent.large},
    halfSize: halfHeight,
    topBorderRadius: AppRadius.sheet,
    bottomBorderRadius: AppRadius.sheet,
    horizontalMargin: sideMargin,
    bottomMargin: AppSpace.s8,
    barrierColor: AppColors.scrim,
    settings: lcmGlass(GlassTier.sheet, room, mode),
    quality: lcmGlassQuality(mode),
    morphFrom: morphFrom,
  );
}

/// Lifts a glass sheet's content by as much as the sheet has sunk below the bottom of the screen: nothing at the
/// half-way resting height, [sink] points when it is pulled all the way up, and smoothly in between while it is
/// dragged.
class _ClearOfTheScreenEdge extends StatefulWidget {
  const _ClearOfTheScreenEdge({required this.controller, required this.sink, required this.child});

  final GlassModalSheetController controller;
  final double sink;
  final Widget child;

  @override
  State<_ClearOfTheScreenEdge> createState() => _ClearOfTheScreenEdgeState();
}

class _ClearOfTheScreenEdgeState extends State<_ClearOfTheScreenEdge> {
  /// Stands in until the sheet is on the screen and its controller can report where it is.
  final ValueNotifier<int> _notYet = ValueNotifier<int>(0);

  @override
  void dispose() {
    _notYet.dispose();
    super.dispose();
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
      builder: (BuildContext context, Widget? content) => Padding(
        padding: EdgeInsets.only(bottom: widget.sink * widget.controller.progress),
        child: content,
      ),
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
