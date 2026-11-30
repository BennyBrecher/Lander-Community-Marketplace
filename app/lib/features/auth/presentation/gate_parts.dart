// The small pieces the login screen and the create-an-account wizard share: a field label, the solid white text
// field, the error line under a field, and a text link. One place, so the two screens always look alike.
import 'package:flutter/cupertino.dart';

import '../../../core/theme/app_tokens.dart';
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
/// 2-point red one while [error] is true.
class GateField extends StatelessWidget {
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
  Widget build(BuildContext context) {
    // VoiceOver reads the field's label from the GateLabel just above it, and its placeholder as a hint.
    return CupertinoTextField(
        controller: controller,
        focusNode: focus,
        placeholder: placeholder,
        placeholderStyle: AppType.body.copyWith(color: AppColors.inkTertiary),
        style: AppType.body,
        cursorColor: AppColors.brandBlue,
        keyboardType: keyboardType,
        textInputAction: action,
        obscureText: obscure,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: autofill,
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
        onChanged: onChanged,
        onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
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
class GateLink extends StatelessWidget {
  const GateLink({required this.label, required this.onTap, this.onBlue = false, super.key});

  final String label;
  final VoidCallback onTap;
  final bool onBlue;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: AppMetrics.minTapTarget),
          child: Align(
            widthFactor: 1,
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
