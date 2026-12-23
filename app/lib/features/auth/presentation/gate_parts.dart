// The small pieces the login screen and the create-an-account wizard share: a field label, the solid white text
// field, the error line under a field, and a text link. One place, so the two screens always look alike.
import 'package:flutter/cupertino.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/error_line.dart';

/// The words above a field ("Username"). [required] adds "Required" after them, so a student knows before
/// pressing Continue which fields must be filled (SRS 4.1.1, form feedback).
class GateLabel extends StatelessWidget {
  const GateLabel(this.text, {this.required = false, super.key});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: text,
        style: AppType.footnoteStrong,
        children: <InlineSpan>[
          if (required) TextSpan(text: '  Required', style: AppType.footnote.copyWith(color: AppColors.inkSecondary)),
        ],
      ),
    );
  }
}

/// A solid white text field (typing never happens on glass, spec 3.4) with a hairline outline that turns into a
/// 2-point red one while [error] is true. In a laptop-width window the outline is the chat box's two points of bright
/// blue while the field is typed in (2026-12-17: only the caret showed which box had the keyboard); a phone's field is
/// as it was.
class GateField extends StatefulWidget {
  const GateField({
    required this.controller,
    this.focus,
    this.error = false,
    this.placeholder,
    this.obscure = false,
    this.keyboardType = TextInputType.text,
    this.action = TextInputAction.next,
    this.autofill,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode? focus;
  final bool error;
  final String? placeholder;

  /// True for a password: the letters show as dots.
  final bool obscure;
  final TextInputType keyboardType;

  /// The keyboard's return key: "next" moves to the next field, "done" submits.
  final TextInputAction action;

  /// What the iPhone's password manager may offer to fill in (a username, a new password).
  final Iterable<String>? autofill;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  @override
  State<GateField> createState() => _GateFieldState();
}

class _GateFieldState extends State<GateField> {
  /// True while the field has the keyboard.
  bool _typing = false;

  @override
  Widget build(BuildContext context) {
    final GateField widget = this.widget;
    final bool error = widget.error;
    final VoidCallback? onSubmitted = widget.onSubmitted;
    // VoiceOver reads the field's label from the GateLabel just above it, and its placeholder as a hint.
    final Widget field = CupertinoTextField(
        controller: widget.controller,
        focusNode: widget.focus,
        placeholder: widget.placeholder,
        placeholderStyle: AppType.body.copyWith(color: AppColors.inkTertiary),
        style: AppType.body,
        cursorColor: AppColors.brandBlue,
        keyboardType: widget.keyboardType,
        textInputAction: widget.action,
        obscureText: widget.obscure,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: widget.autofill,
        textCapitalization: TextCapitalization.none,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.field),
          border: Border.all(
            color: error ? AppColors.danger : AppColors.fieldBorder,
            width: error ? AppGate.errorOutline : 1,
          ),
        ),
        onChanged: widget.onChanged,
        onSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
    );
    final bool ring = _typing && !error && isDesktopWidth(context);
    // Hears the field take and give up the keyboard; it is no stop of its own. The ring is drawn over the hairline,
    // inside the field, so the words do not move when it comes.
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (bool on) => setState(() => _typing = on),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: ring
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.field),
                border: Border.all(color: AppColors.brandBlueBright, width: AppDesk.focusRing),
              )
            : const BoxDecoration(),
        child: field,
      ),
    );
  }
}

/// The line under a field that says what is wrong: an error icon AND a sentence in red, never colour alone
/// (spec 7). It is the app's one error line (core/widgets/error_line.dart), under the name the login screen and the
/// wizard already use; the post form uses the same line since SRS slice 2.
class GateError extends ErrorLine {
  const GateError(super.message, {super.key});
}

/// A text link ("Create an account") with a 44-point tap area. Link blue on a light card; pass [onBlue] for the
/// soft white used on the blue backdrop.
///
/// A stop for the Tab key, pressed by Enter and Space, with the app's focus ring around its tap area while the
/// keyboard is on it (2026-12-17: it answered taps only, so "Create an account" and "Is LCM up?" could not be reached
/// without a mouse). The ring is the bright blue on a card and the flame on the blue backdrop, as the rail's is on
/// the board. A tap is as it was.
class GateLink extends StatelessWidget {
  const GateLink({required this.label, required this.onTap, this.onBlue = false, super.key});

  final String label;
  final VoidCallback onTap;
  final bool onBlue;

  @override
  Widget build(BuildContext context) {
    return DeskPressable(
      onTap: onTap,
      semantics: label,
      focusOnPress: false,
      // The ring goes round the words, not round the 44-point tap area, whose ring touched "Sign in" just above
      // (2026-12-17).
      ownRing: true,
      builder: (BuildContext context, DeskStates s) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: AppMetrics.minTapTarget),
        child: Align(
          widthFactor: 1,
          child: CustomPaint(
            foregroundPainter: DeskFocusRing(
              show: s.focused,
              radius: AppRadius.tag,
              colour: onBlue ? AppColors.brandFlame : AppColors.brandBlueBright,
            ),
            child: Text(
              label,
              style: AppType.subheadStrong.copyWith(color: onBlue ? AppColors.whiteSoft : AppColors.brandBlueBright),
            ),
          ),
        ),
      ),
    );
  }
}
