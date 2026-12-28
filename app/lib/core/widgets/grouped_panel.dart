// A "grouped panel": a small label in capitals, then a white rounded box holding related rows. It is how every
// form and settings-style page in LCM is laid out (the post form, Account, Settings). Spec 4.7.
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import 'email_text.dart';

class GroupedPanel extends StatelessWidget {
  const GroupedPanel({
    required this.children,
    this.label,
    this.note,
    this.padding = const EdgeInsets.all(AppSpace.s16),
    this.dividers = false,
    super.key,
  });

  /// The small capitals above the box ("WHAT IS IT"). It is turned into capitals here.
  final String? label;

  /// The rows, top to bottom.
  final List<Widget> children;

  /// A quiet sentence under the box.
  final String? note;

  final EdgeInsetsGeometry padding;

  /// True draws a one-point line between rows.
  final bool dividers;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.chromeInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (label != null)
            Padding(
              padding: const EdgeInsets.only(left: AppSpace.s4, bottom: AppSpace.s8),
              child: Semantics(header: true, child: Text(label!.toUpperCase(), style: AppType.kicker)),
            ),
          DecoratedBox(
            decoration: const ShapeDecoration(
              color: AppColors.surface,
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel)),
              ),
            ),
            child: Padding(
              padding: padding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (int i = 0; i < children.length; i++) ...<Widget>[
                    if (i > 0 && dividers) const PanelDivider(),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s4, AppSpace.s8, AppSpace.s4, 0),
              child: Text(note!, style: AppType.footnote),
            ),
        ],
      ),
    );
  }
}

/// The one-point line between two rows of a panel.
class PanelDivider extends StatelessWidget {
  const PanelDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 1, child: ColoredBox(color: AppColors.separator));
}

/// One fact on a panel: a quiet label on the left, its value on the right ("Pickup spot ... Lander lobby").
///
/// At large text sizes (above [AppType.stackRowsAbove]) the value moves under its label, so a long value such as
/// an email address gets the row's whole width instead of being broken into short pieces down one side.
///
/// With [wholeLines] each line of the value (its lines are split by "\n"; a no-break space holds a line's words
/// together) keeps to one line: the label gives way, down to the room the value's widest line leaves it.
///
/// With [email] the value is an email address, broken after its "@" when it needs two lines ([EmailText]).
class FactRow extends StatelessWidget {
  const FactRow({
    required this.label,
    required this.value,
    this.icon,
    this.wholeLines = false,
    this.email = false,
    super.key,
  });

  final String label;
  final String value;
  final IconData? icon;
  final bool wholeLines;
  final bool email;

  /// How wide the widest line of [value] is drawn.
  double _widestLine(BuildContext context) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: value, style: DefaultTextStyle.of(context).style.merge(AppType.subheadStrong)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final double widest = painter.width.ceilToDouble();
    painter.dispose();
    return widest;
  }

  @override
  Widget build(BuildContext context) {
    final bool stacked = MediaQuery.textScalerOf(context).scale(1) > AppType.stackRowsAbove;
    final Widget labelText = Text(label, style: AppType.subhead.copyWith(color: AppColors.inkSecondary));
    Widget valueText({TextAlign? align}) => email
        ? EmailText(value, style: AppType.subheadStrong, textAlign: align)
        : Text(value, textAlign: align, style: AppType.subheadStrong);
    final Widget words = stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              labelText,
              const SizedBox(height: AppSpace.s2),
              valueText(),
            ],
          )
        : LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // The label keeps its own width, but never more than half the row, so the value always has room.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: wholeLines
                        ? math.max(0, math.min(box.maxWidth / 2, box.maxWidth - AppSpace.s16 - _widestLine(context)))
                        : box.maxWidth / 2,
                  ),
                  child: labelText,
                ),
                const SizedBox(width: AppSpace.s16),
                Expanded(child: valueText(align: TextAlign.end)),
              ],
            ),
          );
    // MergeSemantics: a screen reader says the label and its value as one line.
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppCards.factRow),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: AppMetrics.discIcon, color: AppColors.inkSecondary),
                const SizedBox(width: AppSpace.s8),
              ],
              Expanded(child: words),
            ],
          ),
        ),
      ),
    );
  }
}

/// The two panel labels over a laptop form's two columns ("WHAT YOU NEED" over the fields, "PREVIEW" over the preview),
/// set as a line that stays put above the scrolling area, so the two are level and neither scrolls away (round 4,
/// 2026-12-21). Each sits where a [GroupedPanel]'s own label would: 4 points in from its box's left edge. [sideWidth]
/// is the preview column's width, as given to the row beside it; [edge] is how far the boxes are set in from this
/// line's ends.
class PanelHeadings extends StatelessWidget {
  const PanelHeadings({required this.main, required this.side, required this.sideWidth, this.edge = 0, super.key});

  final String main;
  final String side;
  final double sideWidth;
  final double edge;

  @override
  Widget build(BuildContext context) {
    // No room under them: the page keeps 8 points under its line.
    Widget label(String words, Key key) => Padding(
          padding: const EdgeInsets.only(left: AppSpace.s4),
          child: Semantics(header: true, child: Text(words.toUpperCase(), key: key, style: AppType.kicker)),
        );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(child: label(main, const Key('form-heading-main'))),
          SizedBox(
            width: sideWidth - AppSpace.chromeInset,
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpace.chromeInset),
              child: label(side, const Key('form-heading-side')),
            ),
          ),
        ],
      ),
    );
  }
}
