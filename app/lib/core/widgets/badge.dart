// Small labels that sit on or beside a card: a status word, a time left, "Live", "SOLD". Spec 2.1, 4.3, 4.4.
//
// Every badge carries a WORD. Colour is never the only signal (spec 7), so "Active" is green AND says Active.
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

enum BadgeTone {
  /// Green text on pale green: a listing that is up.
  active,

  /// Dark yellow text on pale yellow: waiting on something.
  pending,

  /// Grey text on pale grey: gone.
  sold,

  /// White text on the darkest blue with a small flame dot, square-cornered: time left on an auction ("2h 14m").
  timed,

  /// The "Live" chip beside a row title: the same colours as a pill, with a larger flame dot that breathes.
  live,

  /// White text on ink: the "SOLD" tag across a picture.
  solid,
}

class LcmBadge extends StatelessWidget {
  const LcmBadge({required this.label, required this.tone, this.pulse = true, super.key});

  final String label;
  final BadgeTone tone;

  /// Only for [BadgeTone.live]: whether its flame dot breathes (every 1.6 seconds). It never does while the
  /// iPhone's Reduce Motion is on.
  ///
  /// Worth knowing: anything that never stops moving makes the phone redraw the whole screen, glass included,
  /// sixty times a second. Let the dot breathe only while its row is on screen.
  final bool pulse;

  static const double height = 22;

  @override
  Widget build(BuildContext context) {
    final (Color text, Color fill) = switch (tone) {
      BadgeTone.active => (AppColors.statusActiveText, AppColors.statusActiveFill),
      BadgeTone.pending => (AppColors.statusPendingText, AppColors.statusPendingFill),
      BadgeTone.sold => (AppColors.statusSoldText, AppColors.statusSoldFill),
      BadgeTone.timed || BadgeTone.live => (AppColors.white, AppColors.brandBlueDeep),
      BadgeTone.solid => (AppColors.white, AppColors.ink),
    };
    final bool live = tone == BadgeTone.live;
    return Container(
      constraints: const BoxConstraints(minHeight: height),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s2),
      decoration: ShapeDecoration(
        color: fill,
        shape: live
            ? const StadiumBorder()
            : const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.tag))),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (tone == BadgeTone.timed || live) ...<Widget>[
            _FlameDot(large: live, pulse: live && pulse),
            const SizedBox(width: AppSpace.s4 + AppSpace.s2),
          ],
          // Flexible: in a tight spot (a narrow row at a large text size) the word is cut with "…" rather than
          // spilling past the badge's edge.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.caption.copyWith(color: text, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// The small yellow dot that means "time is running out". It breathes only when asked to, and never when the
/// iPhone's Reduce Motion is on.
class _FlameDot extends StatefulWidget {
  const _FlameDot({required this.large, required this.pulse});

  /// 8 points across on the Live chip, 6 on an auction tag.
  final bool large;
  final bool pulse;

  @override
  State<_FlameDot> createState() => _FlameDotState();
}

class _FlameDotState extends State<_FlameDot> with SingleTickerProviderStateMixin {
  // An AnimationController counts from 0 to 1 over its duration; `repeat(reverse: true)` runs it back and forth.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_FlameDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final bool run = widget.pulse && !MediaQuery.disableAnimationsOf(context);
    if (run && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!run && _controller.isAnimating) {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double size = widget.large ? AppSpace.s8 : AppSpace.s4 + AppSpace.s2;
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.45).animate(_controller),
      child: SizedBox.square(
        dimension: size,
        child: const DecoratedBox(decoration: ShapeDecoration(color: AppColors.brandFlame, shape: CircleBorder())),
      ),
    );
  }
}
