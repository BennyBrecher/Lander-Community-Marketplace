// A toast: a short message that floats up from the bottom, stays a few seconds, and leaves ("Removed from Bookmarks").
// It is glass (tier `field`), and solid when glass must not be see-through.
//
// Two rules from the spec: a toast is never the ONLY result of pressing a main button (4.13), and nothing
// vanishes faster than 4 seconds (7).
//
// Why LCM draws its own and does not use the glass package's toast: that one sits where the tab bar is, puts a
// stock icon in front of the words, and greys its button. This one floats above the tab bar, carries words only,
// and colours its one button the way every text button on glass is coloured.
import 'dart:async';

import 'package:flutter/widgets.dart';

import '../glass/lcm_glass.dart';
import '../theme/app_tokens.dart';

/// The shortest time a toast may stay.
const Duration toastMinimum = Duration(seconds: 4);

/// Shows [message]. [actionLabel] and [onAction] add one text button, such as "Undo". Returns a function that
/// takes the toast away early.
///
/// On a phone the toast is as wide as the screen less a margin, and floats above the tab bar. A page laid out for a
/// desktop window (the dashboards' desktop layout) passes [maxWidth], which keeps the toast that narrow in the
/// middle of the window, and [bottomGap], how far above the window's bottom edge it floats where there is no tab
/// bar to clear.
VoidCallback showLcmToast(
  BuildContext context, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = toastMinimum,
  GlassScheme? scheme,
  double? maxWidth,
  double? bottomGap,
}) {
  assert(duration >= toastMinimum, 'A toast stays at least ${toastMinimum.inSeconds} seconds.');
  final GlassScheme room = scheme ?? GlassSchemeScope.of(context);
  // An "overlay" is the layer above every page; an OverlayEntry is one thing placed on it.
  final OverlayState overlay = Overlay.of(context, rootOverlay: true);
  final GlobalKey<_ToastState> key = GlobalKey<_ToastState>();
  late final OverlayEntry entry;
  bool gone = false;

  void remove() {
    if (gone) return;
    gone = true;
    entry.remove();
  }

  entry = OverlayEntry(
    builder: (_) => _Toast(
      key: key,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
      scheme: room,
      maxWidth: maxWidth,
      bottomGap: bottomGap,
      onGone: remove,
    ),
  );
  overlay.insert(entry);
  // Leaving early still fades out first, when the toast is on screen to do it.
  return () {
    final _ToastState? toast = key.currentState;
    if (toast == null) {
      remove();
    } else {
      toast.leave();
    }
  };
}

class _Toast extends StatefulWidget {
  const _Toast({
    required this.message,
    required this.duration,
    required this.scheme,
    required this.onGone,
    this.actionLabel,
    this.onAction,
    this.maxWidth,
    this.bottomGap,
    super.key,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final GlassScheme scheme;
  final double? maxWidth;
  final double? bottomGap;
  final VoidCallback onGone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  // Counts 0 to 1 as the toast arrives, and back to 0 as it leaves.
  late final AnimationController _controller = AnimationController(vsync: this, duration: AppMotion.move);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _timer = Timer(widget.duration, leave);
  }

  /// Fades the toast out, then takes it off the overlay.
  void leave() {
    _timer?.cancel();
    if (!mounted) return widget.onGone();
    _controller.reverse().whenComplete(widget.onGone);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    final Animation<double> eased = CurvedAnimation(parent: _controller, curve: AppMotion.moveCurve);
    final bool hasAction = widget.actionLabel != null && widget.onAction != null;

    // A width limit turns into a wider margin each side, which keeps the toast in the middle of the window.
    final double? widest = widget.maxWidth;
    final double spare = widest == null ? 0 : (MediaQuery.sizeOf(context).width - widest) / 2;
    final double side = spare > AppSpace.chromeInset ? spare : AppSpace.chromeInset;
    return Positioned(
      left: side,
      right: side,
      // Above the tab bar, never over it.
      bottom: MediaQuery.paddingOf(context).bottom + (widget.bottomGap ?? AppMetrics.contentBottomAllowance),
      child: AnimatedBuilder(
        animation: eased,
        builder: (BuildContext context, Widget? toast) => Opacity(
          opacity: eased.value,
          // It rises 12 points as it arrives; with Reduce Motion on it only fades.
          child: Transform.translate(offset: Offset(0, still ? 0 : 12 * (1 - eased.value)), child: toast),
        ),
        child: GlassSchemeScope(
          scheme: widget.scheme,
          child: Semantics(
            liveRegion: true, // VoiceOver reads it out when it appears
            child: LcmGlassSurface(
              key: const Key('toast'),
              tier: GlassTier.field,
              radius: lcmPillRadius,
              padding: EdgeInsets.only(
                left: AppSpace.s20,
                right: hasAction ? AppSpace.s8 : AppSpace.s20,
                top: AppSpace.s4,
                bottom: AppSpace.s4,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
                      child: Text(
                        widget.message,
                        style: AppType.subheadStrong.copyWith(color: lcmOnGlass(widget.scheme)),
                      ),
                    ),
                  ),
                  if (hasAction)
                    Semantics(
                      button: true,
                      child: GestureDetector(
                        key: const Key('toast-action'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          widget.onAction!();
                          leave();
                        },
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: AppMetrics.minTapTarget,
                            minWidth: AppMetrics.minTapTarget + AppSpace.s16,
                          ),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              widget.actionLabel!,
                              style: AppType.subheadStrong.copyWith(color: lcmToastAction(widget.scheme)),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The colour of a toast's button. A toast is `field` glass, where the brighter blue is allowed on light glass
/// (5.15 at worst, spec 3.5) and flame on board glass.
Color lcmToastAction(GlassScheme scheme) =>
    scheme == GlassScheme.light ? AppColors.brandBlueBright : AppColors.brandFlame;
