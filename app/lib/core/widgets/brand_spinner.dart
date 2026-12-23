// LCM's own loading sign: the logo's arrow cycle turning clockwise, the way its arrows point: one smooth full turn,
// then a short rest. It stands where a plain spinner stood (the sign-in card while LCM checks who is signed in, a
// dashboard card while it loads), at the same size. With "Reduce Motion" on it sits still. A screen reader calls it
// "Loading".
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import 'brand_logo.dart';

Animatable<double> _eased(double from, double to) =>
    Tween<double>(begin: from, end: to).chain(CurveTween(curve: AppMotion.spinCurve));

/// How far round the logo is (1 is a full turn) through one [AppMotion.spin]. web/index.html's "lcm-turn" is the
/// same movement.
final Animatable<double> brandSpinTurns = TweenSequence<double>(<TweenSequenceItem<double>>[
  TweenSequenceItem<double>(tween: _eased(0, 1), weight: 72),
  TweenSequenceItem<double>(tween: ConstantTween<double>(1), weight: 28),
]);

class BrandSpinner extends StatefulWidget {
  const BrandSpinner({this.size = AppMetrics.spinnerInline, this.onDark = false, super.key});

  /// How wide and tall it is.
  final double size;

  /// True on a dark surface: the picture with its blue parts in white, as the logo on the Bounty Board's rail.
  final bool onDark;

  @override
  State<BrandSpinner> createState() => _BrandSpinnerState();
}

class _BrandSpinnerState extends State<BrandSpinner> with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(vsync: this, duration: AppMotion.spin);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Turns only while motion is allowed; the setting can change while the spinner is on screen.
    if (MediaQuery.disableAnimationsOf(context)) {
      _turn.stop();
      _turn.value = 0;
    } else if (!_turn.isAnimating) {
      _turn.repeat();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    image: true,
    excludeSemantics: true,
    child: RotationTransition(
      turns: _turn.drive(brandSpinTurns),
      child: Image.asset(
        widget.onDark ? brandCycleLightAsset : brandCycleAsset,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    ),
  );
}
