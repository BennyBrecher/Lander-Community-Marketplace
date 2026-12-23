// The pieces every LCM form is built from (spec 4.7; SRS 4.1.1, form feedback): the word above a box with its
// "Required" mark, the white box to type in (its outline turns red when the field is wrong), and the solid bar at
// the bottom with one line of what is still needed (or, in red, what failed) and the form's one main button.
//
// Moved here from the post-a-listing form in slice 3, unchanged, so the service form (and later the Looking For
// form) behave the same way without importing the listings world.
//
// In the students' laptop frame the bar at the bottom is one line: the sentence at the left and the button at the
// right, as wide as its words ([FormSubmitBar] draws itself that way there; a form hands it to
// StudentDeskPage.foot).
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../theme/app_tokens.dart';
import 'dashboard/dashboard_desktop_parts.dart';
import 'dashboard/dashboard_layout.dart';
import 'error_line.dart';
import 'main_button.dart';
import 'student_desk.dart';

/// The small word above a box or a set of chips. [required] adds "Required" after it, so the student knows
/// before pressing the button which fields must be filled (SRS 4.1.1).
class FormFieldLabel extends StatelessWidget {
  const FormFieldLabel(this.text, {this.required = false, super.key});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.s8),
        child: Text.rich(
          TextSpan(
            text: text,
            style: AppType.subheadStrong,
            children: <InlineSpan>[
              if (required)
                TextSpan(text: '  Required', style: AppType.footnote.copyWith(color: AppColors.inkSecondary)),
            ],
          ),
        ),
      );
}

/// A box to type in: solid white with an outline, 56 tall (taller when it holds several lines). The outline turns
/// red and thicker while [error] is true; the words inside stay where they are (they do not re-wrap). In a laptop-width
/// window the outline is the chat box's two points of bright blue while the box is being typed in (2026-12-17: only
/// the caret showed which box had the keyboard); a phone's box is as it was.
class FormTextBox extends StatefulWidget {
  const FormTextBox({
    required this.controller,
    required this.placeholder,
    required this.onChanged,
    this.prefix,
    this.lines = 1,
    this.growTo,
    this.maxLength,
    this.keyboard,
    this.formatters,
    this.capitalization = TextCapitalization.none,
    this.error = false,
    this.roomUnderCaret,
    super.key,
  });

  final TextEditingController controller;
  final String placeholder;
  final ValueChanged<String> onChanged;

  /// Something fixed in front of the typed text, such as the dollar sign.
  final String? prefix;
  final int lines;

  /// The most lines the box grows to as more is typed (past that it scrolls inside), or null to stay [lines] tall.
  final int? growTo;
  final int? maxLength;
  final TextInputType? keyboard;
  final List<TextInputFormatter>? formatters;
  final TextCapitalization capitalization;
  final bool error;

  /// How much of the page the box's own scroll keeps in view under the line being typed on, or null for the room a
  /// form's button bar needs. A page that keeps what is under the box in view as well passes what that takes, so
  /// the two never pull the page to different places.
  final double? roomUnderCaret;

  /// The room inside the box under its last line of words: its 16-point padding and the 1-point outline inset.
  static const double insideBelowText = AppSpace.s16 + 1;

  @override
  State<FormTextBox> createState() => _FormTextBoxState();
}

class _FormTextBoxState extends State<FormTextBox> {
  /// True while the box has the keyboard.
  bool _typing = false;

  @override
  Widget build(BuildContext context) {
    final bool error = widget.error;
    final bool ring = _typing && !error && isDesktopWidth(context);
    // DecoratedBox and a fixed 1-point inset, not a Container: a Container moves its content in by the outline's
    // width, so the typed words would re-wrap when the outline thickens.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppCards.formRow),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: AppColors.surface,
          shape: RoundedSuperellipseBorder(
            borderRadius: const BorderRadius.all(Radius.circular(AppRadius.field)),
            side: error
                ? const BorderSide(color: AppColors.danger, width: AppGate.errorOutline)
                : ring
                ? const BorderSide(color: AppColors.brandBlueBright, width: AppDesk.focusRing)
                : const BorderSide(color: AppColors.fieldBorder),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(1),
          // Hears the box take and give up the keyboard; it is no stop of its own.
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onFocusChange: (bool on) => setState(() => _typing = on),
            child: _field(),
          ),
        ),
      ),
    );
  }

  Widget _field() {
    final FormTextBox widget = this.widget;
    final String? prefix = widget.prefix;
    final int lines = widget.lines;
    return CupertinoTextField(
      controller: widget.controller,
      onChanged: widget.onChanged,
      placeholder: widget.placeholder,
      placeholderStyle: AppType.body.copyWith(color: AppColors.inkTertiary),
      style: AppType.body,
      cursorColor: AppColors.brandBlue,
      keyboardType: widget.keyboard,
      inputFormatters: widget.formatters,
      textCapitalization: widget.capitalization,
      maxLength: widget.maxLength,
      minLines: lines,
      maxLines: widget.growTo ?? lines,
      textAlignVertical: lines > 1 ? TextAlignVertical.top : TextAlignVertical.center,
      // Keeps the box being typed in clear of the button pinned at the bottom of the page.
      scrollPadding: EdgeInsets.only(bottom: widget.roomUnderCaret ?? FormSubmitBar.baseHeight + AppSpace.s40),
      prefix: prefix == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: AppSpace.s16),
              child: Text(prefix, style: AppType.body.copyWith(color: AppColors.inkSecondary)),
            ),
      padding: EdgeInsets.fromLTRB(
        prefix == null ? AppSpace.s16 : AppSpace.s4,
        AppSpace.s16,
        AppSpace.s16,
        AppSpace.s16,
      ),
      // No box of its own: the white box around it is the box.
      decoration: null,
    );
  }
}

/// The line above an edit form's button while nothing differs from what is saved (the listing, service and Looking
/// For edit forms).
const String nothingChangedYetWords = 'Nothing changed yet.';

/// The bottom of a form: one line (what is still needed, what to fix, or in red what failed) and the one main
/// button. It is solid, not glass, and it stays put while the form scrolls under it.
class FormSubmitBar extends StatelessWidget implements PreferredSizeWidget {
  const FormSubmitBar({
    required this.height,
    required this.line,
    required this.failure,
    required this.label,
    required this.onPost,
    required this.keyPrefix,
    super.key,
  });

  /// The start of the keys on the bar's line and button, for tests: "post" gives `post-missing`, `post-failure`
  /// and `post-submit`; the service form uses "service".
  final String keyPrefix;

  final double height;

  /// The grey line above the button, or null while [failure] shows instead.
  final String? line;

  /// The red sentence after a request did not go through, or null.
  final String? failure;
  final String label;

  /// Null greys the button out (only after "not allowed": pressing again would fail the same way).
  final VoidCallback? onPost;

  /// The button (56), the line above it (18), and the gaps around them: 12 above the line, 8 between, 8 under
  /// the button. The home bar's strip comes on top of this. (It counted 12 under the button until round 2,
  /// four more than the bar draws, so the soft backing stopped 4 points short of the bar.)
  static const double baseHeight = AppCards.formRow + AppSpace.s12 + 18 + AppSpace.s8 + AppSpace.s8;

  /// The bar's height: one more 18-point line when its sentence (the grey [line], or the red [failure] after its
  /// error icon) takes two lines at the phone's width and text size. [maxWidth] is the bar's own width where a page
  /// keeps it narrower than the window.
  static double heightFor(
    BuildContext context, {
    required String? line,
    required String? failure,
    double? maxWidth,
  }) {
    final String text = failure ?? line ?? '';
    final double barWidth = math.min(MediaQuery.sizeOf(context).width, maxWidth ?? double.infinity);
    // The failure line starts with a 16-point icon and a 6-point gap.
    final double width = barWidth - 2 * AppSpace.gutter - (failure != null ? 22 : 0);
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(AppType.footnote)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 2,
    )..layout(maxWidth: width);
    final bool twoLines = painter.computeLineMetrics().length > 1;
    painter.dispose();
    return baseHeight + (twoLines ? 18 : 0);
  }

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final double safeBottom = MediaQuery.paddingOf(context).bottom;
    final String? problem = failure;
    // The laptop's foot: the sentence, then the button at the right, as wide as its words. The same keys.
    if (StudentDesk.of(context)) {
      return Row(
        children: <Widget>[
          Expanded(
            child: problem != null
                ? ErrorLine(problem, key: Key('$keyPrefix-failure'))
                : Text(line ?? '', key: Key('$keyPrefix-missing'), maxLines: 2, style: AppType.footnote),
          ),
          const SizedBox(width: AppSpace.s16),
          DeskButton(
            key: Key('$keyPrefix-submit'),
            label: label,
            kind: DeskButtonKind.filled,
            height: DeskButton.dialogHeight,
            onTap: onPost,
          ),
        ],
      );
    }
    // No line along the top: the form dissolves into this bar through the soft backing above it.
    return ColoredBox(
      color: AppColors.canvas,
      child: Padding(
        padding: EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s12, AppSpace.gutter, safeBottom + AppSpace.s8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (problem != null)
              Center(child: ErrorLine(problem, key: Key('$keyPrefix-failure'), centred: true))
            else
              Text(
                line ?? '',
                key: Key('$keyPrefix-missing'),
                textAlign: TextAlign.center,
                maxLines: 2,
                style: AppType.footnote,
              ),
            const SizedBox(height: AppSpace.s8),
            MainButton(key: Key('$keyPrefix-submit'), label: label, onPressed: onPost),
          ],
        ),
      ),
    );
  }
}
