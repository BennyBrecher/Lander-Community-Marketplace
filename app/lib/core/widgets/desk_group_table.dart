// A small TABLE inside a desk page's group (student_desk.dart, [DeskGroup]): a line of headings, then rows of cells
// in columns, each row tinted while the mouse is on it. It is what the Account page's sections draw a student's own
// things with in the students' laptop frame (My services, My Looking For posts), in a column that may be only some
// six hundred points wide: the first column takes the room the others leave, the others are as wide as their
// contents need, and the row's buttons sit at its end, in the middle of its height.
//
// A row can say more UNDER its first line, across the columns (what a status means), so a sentence stays a line and
// is not squeezed into a narrow column.
//
// Two things a table may ask for (both off unless asked): a row that OPENS what it is about wherever it is clicked
// ([DeskGroupTableRow.onOpen]; its buttons still do their own thing), so the tint under the mouse marks one target
// and not only the few words that could be clicked; and cells set against the row's TOP edge
// ([DeskGroupTableRow.top]), for a table whose cells run to several lines (what a student wrote).
//
// It knows no feature: whoever shows it hands it the cells. The two worlds that use it never meet here (AGENTS.md
// rule 7).
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import 'dashboard/dashboard_desktop_parts.dart';

/// One column of a [DeskGroupTableHead] and of its rows: its heading, and its width in points (null for the first
/// column, which takes the room the others leave).
@immutable
class DeskGroupColumn {
  const DeskGroupColumn(this.heading, {this.width});

  final String heading;
  final double? width;
}

/// The line of headings of a table inside a [DeskGroup]. [actionsWidth] is the room kept at the row's end for its
/// buttons, which need no heading: each says what it does.
class DeskGroupTableHead extends StatelessWidget {
  const DeskGroupTableHead({required this.columns, required this.actionsWidth, super.key});

  final List<DeskGroupColumn> columns;
  final double actionsWidth;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: AppDesk.tableHead,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDesk.tableSide),
          child: Row(
            children: <Widget>[
              for (int i = 0; i < columns.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: AppDesk.tableGap),
                _placed(
                  columns[i],
                  Text(
                    columns[i].heading.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.kicker,
                  ),
                ),
              ],
              SizedBox(width: AppDesk.tableGap + actionsWidth),
            ],
          ),
        ),
      );
}

/// A cell (or a heading) at its column's width, against the column's left edge.
Widget _placed(DeskGroupColumn column, Widget child) {
  final double? width = column.width;
  final Widget aligned = Align(alignment: Alignment.centerLeft, child: child);
  return width == null ? Expanded(child: aligned) : SizedBox(width: width, child: aligned);
}

/// One row of a table inside a [DeskGroup]: its [cells] at the [columns]' widths, whatever it says [under] them
/// (set in by [underInset], to start in line with the first cell's words), and its [actions] at its end. The whole
/// row is tinted while the mouse is on it.
class DeskGroupTableRow extends StatefulWidget {
  const DeskGroupTableRow({
    required this.columns,
    required this.cells,
    required this.actionsWidth,
    this.actions,
    this.under = const <Widget>[],
    this.underInset = 0,
    this.onOpen,
    this.top = false,
    super.key,
  }) : assert(cells.length == columns.length, 'one cell a column');

  final List<DeskGroupColumn> columns;
  final List<Widget> cells;

  /// The row's buttons, or null for a row with nothing left to do.
  final Widget? actions;
  final double actionsWidth;
  final List<Widget> under;
  final double underInset;

  /// Opens what the row is about. When given, the WHOLE row is the mouse's target for it: the pointing hand shows
  /// anywhere on the row, and a click anywhere that is not one of its buttons opens it. (The keyboard and a screen
  /// reader reach the same thing through the row's first cell, which is a button of its own; this adds no second
  /// one.) Null: the row is only read, and only what is inside it can be clicked.
  final VoidCallback? onOpen;

  /// True sets the cells against the row's top edge, for a table whose cells run to several lines. The buttons stay
  /// in the middle of the row's height.
  final bool top;

  @override
  State<DeskGroupTableRow> createState() => _DeskGroupTableRowState();
}

class _DeskGroupTableRowState extends State<DeskGroupTableRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? onOpen = widget.onOpen;
    final Widget row = ColoredBox(
      color: _hovered ? AppColors.rowHover : AppColors.transparent,
      // A grey chip in the row darkens its own fill while the row is tinted (DeskRowHover, as in the dashboards'
      // tables).
      child: DeskRowHover(
        hovered: _hovered,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppDesk.tableRow),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDesk.tableSide, vertical: AppSpace.s8 + AppSpace.s2),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: widget.top ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                        children: <Widget>[
                          for (int i = 0; i < widget.cells.length; i++) ...<Widget>[
                            if (i > 0) const SizedBox(width: AppDesk.tableGap),
                            _placed(widget.columns[i], widget.cells[i]),
                          ],
                        ],
                      ),
                      if (widget.under.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.only(left: widget.underInset, top: AppSpace.s2),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: widget.under,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppDesk.tableGap),
                // The row's buttons, in the middle of the row's height however many lines the row has.
                SizedBox(
                  width: widget.actionsWidth,
                  child: Align(alignment: Alignment.centerRight, child: widget.actions),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return MouseRegion(
      // A row that opens something takes the pointing hand wherever the mouse is on it.
      cursor: onOpen == null ? MouseCursor.defer : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: onOpen == null
          ? row
          // A button inside the row is pressed first (it is the deeper target), so only a click on the row itself
          // opens it. Left out of what a screen reader hears: the first cell's own button says it.
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: onOpen,
              child: row,
            ),
    );
  }
}

/// The first cell of a row: a small picture (an emblem, an icon in a disc) and the row's name on at most two lines.
/// Both open the thing, as tapping the phone's row does: the name is underlined while the mouse is on either, as a
/// link is, and the picture is the keyboard's stop for it.
class DeskGroupNameCell extends StatefulWidget {
  const DeskGroupNameCell({
    required this.picture,
    required this.name,
    required this.spoken,
    required this.onOpen,
    super.key,
  });

  final Widget picture;
  final String name;

  /// What a screen reader says for it.
  final String spoken;
  final VoidCallback onOpen;

  /// The picture's size, and the gap before the name: what [DeskGroupTableRow.underInset] is for these rows.
  static const double pictureSize = 32;
  static const double gap = AppSpace.s12;
  static const double inset = pictureSize + gap;

  @override
  State<DeskGroupNameCell> createState() => _DeskGroupNameCellState();
}

class _DeskGroupNameCellState extends State<DeskGroupNameCell> {
  bool _over = false;

  void _hover(bool over) {
    if (mounted && over != _over) setState(() => _over = over);
  }

  @override
  Widget build(BuildContext context) => Row(
        children: <Widget>[
          MouseRegion(
            onEnter: (_) => _hover(true),
            onExit: (_) => _hover(false),
            child: DeskPressable(
              onTap: widget.onOpen,
              semantics: widget.spoken,
              builder: (BuildContext context, DeskStates s) =>
                  SizedBox.square(dimension: DeskGroupNameCell.pictureSize, child: widget.picture),
            ),
          ),
          const SizedBox(width: DeskGroupNameCell.gap),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                onEnter: (_) => _hover(true),
                onExit: (_) => _hover(false),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onOpen,
                  child: ExcludeSemantics(
                    child: DeskClip(
                      widget.name,
                      maxLines: 2,
                      style: AppType.subheadStrong.copyWith(
                        decoration: _over ? TextDecoration.underline : TextDecoration.none,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
}
