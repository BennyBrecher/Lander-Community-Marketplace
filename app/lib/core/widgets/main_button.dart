// The main button: the ONE solid Lander-blue pill a screen or sheet may have. It is never glass (spec 3.4).
//
// Blue is an event in this design: solid blue marks where you are and what you do, so there is one per screen.
//
// THE KEYBOARD (2026-12-17). It is a stop for the Tab key, Enter and Space press it, and the app's focus ring shows
// around it while the keyboard is on it, at every width: it is built on the desk's pressable
// (dashboard/dashboard_desktop_parts.dart, DeskPressable), as the laptop's own buttons are. Until then it answered
// taps only, so the sign-in page could not be used without a mouse. A finger finds it as it was: the same pill, the
// same press, and a tap still leaves the keyboard where it is (in the box being typed in, on a phone).
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import 'dashboard/dashboard_desktop_parts.dart';

class MainButton extends StatefulWidget {
  const MainButton({
    required this.label,
    required this.onPressed,
    this.height = 56,
    this.expand = true,
    this.flame = false,
    this.danger = false,
    this.ringColour = AppColors.brandBlueBright,
    this.sidePadding = AppSpace.s24,
    super.key,
  });

  final String label;

  /// The room left and right of the words, inside the pill.
  final double sidePadding;

  /// Null greys the button out. It stays readable (spec 4.13).
  final VoidCallback? onPressed;

  final double height;

  /// True fills the width it is given; false hugs the label.
  final bool expand;

  /// True paints it flame yellow with deep-blue text. Sign-in's "Continue" is the only one (spec 4.1).
  final bool flame;

  /// True paints it the error red with white text (9.49 to 1): the button that confirms "Sign out".
  final bool danger;

  /// The colour of the ring drawn around it while the keyboard is on it: the bright blue, which shows on a white
  /// card and on the page colour. A button that stands on the sign-in pages' blue passes the flame, as the rail does
  /// on the board.
  final Color ringColour;

  @override
  State<MainButton> createState() => _MainButtonState();
}

class _MainButtonState extends State<MainButton> {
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

    // The pressable says the label once, as a button, to a screen reader; takes the tap and the press; and gives the
    // keyboard its stop, its Enter and Space, and the ring. A tap does not take the keyboard from a box being typed in.
    return DeskPressable(
      onTap: widget.onPressed,
      semantics: widget.label,
      focusOnPress: false,
      ringColour: widget.ringColour,
      builder: (BuildContext context, DeskStates s) => AnimatedScale(
        scale: s.pressed && !still ? 0.97 : 1,
        duration: AppMotion.press,
        curve: AppMotion.pressCurve,
        child: Container(
          // At large text sizes the label may need more room, so this is a least height, not a fixed one.
          constraints: BoxConstraints(minHeight: widget.height),
          width: widget.expand ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: widget.sidePadding, vertical: AppSpace.s12),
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
    );
  }
}
