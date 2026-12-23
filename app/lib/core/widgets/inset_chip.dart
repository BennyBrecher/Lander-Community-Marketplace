// An "inset chip": the flat chip used INSIDE sheets and forms, where glass is not allowed (glass on glass turns
// to mud, spec 3.4). Off = a quiet grey pill. On = a solid Lander-blue pill with white words AND a tick, so the
// choice never depends on colour alone (spec 7).
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import 'dashboard/dashboard_desktop_parts.dart';
import 'dashboard/dashboard_layout.dart';
import 'student_desk.dart';

class InsetChip extends StatelessWidget {
  const InsetChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.onRemove = false,
    this.oneOf = false,
    this.dense = false,
    this.stretch = false,
    super.key,
  });

  /// True makes the chip as wide as the room it is given, its words in its middle: the chips of [EvenChipRow], which
  /// keep one width ticked or not and equal gaps between them (2026-12-21).
  final bool stretch;

  /// True sets the words in by 8 each side instead of 14: for a row of seven short chips (the days of the week) that
  /// must fit one line of a laptop's dialog.
  final bool dense;

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// True draws a small "x" after the label and reads "Remove ..." to a screen reader: a chip that stands for a
  /// filter that is on, and takes it off when tapped.
  final bool onRemove;

  /// True for one chip of a set of which one is chosen (a category, the condition): a screen reader hears a radio
  /// button. False: a box that is ticked or not. Either way a chosen chip is heard as chosen; a browser reads a
  /// button's "selected" alone as "current" (2026-12-17).
  final bool oneOf;

  @override
  Widget build(BuildContext context) {
    // In a laptop's layout (the students' frame, a dialog) a chip is as wide chosen as not: its room for the tick is
    // kept, so choosing it never pushes the chips after it along (the phone's chips are as they were).
    final bool laptop = StudentDesk.of(context) || DashDesktop.of(context);
    final Color fill = selected ? AppColors.brandBlue : AppColors.insetChipFill;
    final Color words = selected ? AppColors.white : AppColors.ink;
    final Widget chip = Semantics(
      button: true,
      selected: selected,
      checked: onRemove ? null : selected,
      inMutuallyExclusiveGroup: oneOf && !onRemove ? true : null,
      label: onRemove ? 'Remove $label' : label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // What is drawn is 36 tall; the tap area around it is 44.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
          child: Center(
            widthFactor: stretch ? null : 1,
            // A stop for the Tab key, pressed by Enter and Space, with the ring round the pill while the keyboard is
            // on it (2026-12-17: the forms' chips answered taps only). Nothing shows without a keyboard.
            child: KeyboardReach(
              onPressed: onTap,
              child: AnimatedContainer(
                duration: AppMotion.press,
                width: stretch ? double.infinity : null,
                alignment: stretch ? Alignment.center : null,
                constraints: const BoxConstraints(minHeight: AppCards.insetChipHeight),
                padding: EdgeInsets.symmetric(
                  horizontal: dense ? AppSpace.s8 : AppCards.insetChipPadding,
                  vertical: AppSpace.s8,
                ),
                decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
                child: laptop && !onRemove
                    ? SameWidthChosen(
                        chosen: selected,
                        tick: Icon(AppIcons.tick, size: AppSpace.s16, color: words),
                        gap: AppSpace.s4,
                        label: Text(label, maxLines: 1, style: AppType.subhead.copyWith(color: words)),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (selected && !onRemove) ...<Widget>[
                            Icon(AppIcons.tick, size: AppSpace.s16, color: words),
                            const SizedBox(width: AppSpace.s4),
                          ],
                          Flexible(child: Text(label, style: AppType.subhead.copyWith(color: words))),
                          if (onRemove) ...<Widget>[
                            const SizedBox(width: AppSpace.s4),
                            Icon(AppIcons.close, size: AppSpace.s16, color: words),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
    // In a laptop's layout the mouse shows the pointing hand over a chip.
    final bool forMouse = onTap != null && laptop;
    return forMouse ? MouseRegion(cursor: SystemMouseCursors.click, child: chip) : chip;
  }
}

/// A set of inset chips that wraps onto as many lines as it needs, 8 apart.
class InsetChipWrap extends StatelessWidget {
  const InsetChipWrap({required this.children, super.key});

  final List<Widget> children;

  /// How tall a wrap of chips with these [labels] is when [maxWidth] wide, worked out before it is drawn (a
  /// sheet uses it to choose a resting height that ends between two rows, not through one). [ticked] are the
  /// labels of chosen chips, whose tick makes them a little wider. [base] is the text style the page draws in.
  static double heightFor(
    List<String> labels, {
    required double maxWidth,
    required TextScaler scaler,
    required TextStyle base,
    Set<String> ticked = const <String>{},
  }) {
    if (labels.isEmpty) return 0;
    final TextStyle style = base.merge(AppType.subhead);
    // One row: the 44 tap row, or the chip itself when large text makes it taller than that.
    final double chipHeight = AppSpace.s8 * 2 + scaler.scale(style.fontSize!) * style.height!;
    final double row = [AppMetrics.minTapTarget, AppCards.insetChipHeight, chipHeight].reduce((a, b) => a > b ? a : b);
    int rows = 1;
    double used = 0;
    for (final String label in labels) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final double tick = ticked.contains(label) ? AppSpace.s16 + AppSpace.s4 : 0;
      final double width = painter.width + 2 * AppCards.insetChipPadding + tick;
      painter.dispose();
      // Start a new row when this chip (and the 8 before it) would not fit on the current one.
      final double needed = used == 0 ? width : used + AppSpace.s8 + width;
      if (needed > maxWidth && used > 0) {
        rows++;
        used = width;
      } else {
        used = needed;
      }
    }
    return rows * row;
  }

  @override
  Widget build(BuildContext context) => Wrap(spacing: AppSpace.s8, children: children);
}


/// A row of short chips of one width with equal gaps (the seven days of the week): on one line when they all fit, else
/// four to a line (four and three), never six and one. Each chip should be made with `stretch: true` and `dense: true`;
/// [labels] are their words, to measure the widest. Used by the dish form and by Demo controls' Time of day.
class EvenChipRow extends StatelessWidget {
  const EvenChipRow({required this.chips, required this.labels, super.key});

  final List<Widget> chips;
  final List<String> labels;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (BuildContext context, BoxConstraints room) {
          final TextStyle style = DefaultTextStyle.of(context).style.merge(AppType.subhead);
          final TextScaler scaler = MediaQuery.textScalerOf(context);
          double widest = 0;
          for (final String label in labels) {
            final TextPainter painter = TextPainter(
              text: TextSpan(text: label, style: style),
              textDirection: TextDirection.ltr,
              textScaler: scaler,
              maxLines: 1,
            )..layout();
            if (painter.width > widest) widest = painter.width;
            painter.dispose();
          }
          // A chip: its words, its padding each side, and room for the tick a chosen one shows.
          final double chip = widest + 2 * AppSpace.s8 + AppSpace.s16 + AppSpace.s4;
          const double gap = AppSpace.s8;
          final int perLine = chip * chips.length + gap * (chips.length - 1) <= room.maxWidth ? chips.length : 4;
          final double cell = (room.maxWidth - gap * (perLine - 1)) / perLine;
          return Wrap(
            spacing: gap,
            children: <Widget>[
              for (final Widget c in chips) SizedBox(width: cell, child: c),
            ],
          );
        },
      );
}
