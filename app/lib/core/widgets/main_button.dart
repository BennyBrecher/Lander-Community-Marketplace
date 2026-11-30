// The main button: the ONE solid Lander-blue pill a screen or sheet may have. It is never glass (spec 3.4).
//
// Blue is an event in this design: solid blue marks where you are and what you do, so there is one per screen.
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

class MainButton extends StatefulWidget {
  const MainButton({
    required this.label,
    required this.onPressed,
    this.height = 56,
    this.expand = true,
    this.flame = false,
    this.danger = false,
    super.key,
  });

  final String label;

  /// Null greys the button out. It stays readable (spec 4.13).
  final VoidCallback? onPressed;

  final double height;

  /// True fills the width it is given; false hugs the label.
  final bool expand;

  /// True paints it flame yellow with deep-blue text. Sign-in's "Continue" is the only one (spec 4.1).
  final bool flame;

  /// True paints it the error red with white text (9.49 to 1): the button that confirms "Sign out".
  final bool danger;

  @override
  State<MainButton> createState() => _MainButtonState();
}

class _MainButtonState extends State<MainButton> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.onPressed != null;
    final bool still = MediaQuery.disableAnimationsOf(context);
    final Color fill = !enabled
        ? AppColors.disabledFill
        : widget.flame
            ? AppColors.brandFlame
            : widget.danger
                ? AppColors.danger
                : AppColors.brandBlue;
    final Color text = !enabled
        ? AppColors.inkSecondary
        : widget.flame
            ? AppColors.brandBlueDeep
            : AppColors.white;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapUp: enabled ? (_) => _set(false) : null,
        onTapCancel: enabled ? () => _set(false) : null,
        child: AnimatedScale(
          scale: _down && !still ? 0.97 : 1,
          duration: AppMotion.press,
          curve: AppMotion.pressCurve,
          child: Container(
            // At large text sizes the label may need more room, so this is a least height, not a fixed one.
            constraints: BoxConstraints(minHeight: widget.height),
            width: widget.expand ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s24, vertical: AppSpace.s12),
            alignment: widget.expand ? Alignment.center : null,
            decoration: ShapeDecoration(
              color: fill,
              shape: const StadiumBorder(),
              shadows: enabled && !widget.flame && !widget.danger ? AppShadows.button : null,
            ),
            child: Text(
              widget.label,
              textAlign: TextAlign.center,
              style: AppType.headline.copyWith(color: text),
            ),
          ),
        ),
      ),
    );
  }
}
