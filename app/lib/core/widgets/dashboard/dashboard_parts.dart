// The small pieces every dashboard card is built from: the card itself, a line that says "loading", a quiet
// sentence, a fact, a word you can tap, a status chip, a box to type in, and the little bar chart. One place, so
// every dashboard's cards look and behave alike.
//
// Nothing here is glass: a card is a white panel on the page, like Account's and Settings' (spec 4.7).
//
// TWO LAYOUTS, ONE SET OF PIECES. On a phone each piece is drawn for a thumb, exactly as it always was. Inside the
// desktop layout (dashboard_layout.dart, DashDesktop) the same piece draws itself for a mouse: the card becomes a
// panel with its title inside, a fact row is shorter, a word you can tap becomes a button that shows the mouse and
// the keyboard, a box to type in is 40 tall. A card built from these pieces therefore shows the same facts and the
// same actions in both layouts without being written twice.
//
// These pieces know nothing about what a dashboard shows: the staff and developer dashboards (features/admin) and a
// student's business dashboard (features/businesses) are both built from them. The pieces that show a dashboard
// call's own answer (its problem, its toast) stay with the feature whose answer it is.
import 'package:flutter/cupertino.dart';

import '../../theme/app_tokens.dart';
import '../../util/words.dart';
import '../brand_spinner.dart';
import '../grouped_panel.dart';
import '../inset_chip.dart';
import '../toast.dart';
import 'dashboard_desktop_parts.dart';
import 'dashboard_layout.dart';

/// How many rows of a long list a card shows before "Show more", so one long list does not bury the cards after it.
const int dashRowsAtFirst = 8;

/// One card: a label in capitals, a white box of rows, and an optional quiet sentence under it.
///
/// On the desktop layout it is a panel with the label inside as its title, and the sentence at its foot.
class DashCard extends StatelessWidget {
  const DashCard({
    required this.label,
    required this.children,
    this.note,
    this.dividers = true,
    this.deskTitle,
    super.key,
  });

  final String label;
  final List<Widget> children;
  final String? note;
  final bool dividers;

  /// The title on the desktop layout, when [label] would repeat the page's own title there ("AWS · Database" on
  /// the AWS page is "Database"). Empty leaves the panel without a title, for a card alone on a page of its name.
  final String? deskTitle;

  @override
  Widget build(BuildContext context) => DashDesktop.of(context)
      ? DeskPanel(
          title: (deskTitle ?? label).isEmpty ? null : (deskTitle ?? label),
          note: note,
          dividers: dividers,
          children: children,
        )
      : GroupedPanel(
          label: label,
          note: note,
          dividers: dividers,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          children: children,
        );
}

/// A dashboard's cards one under the other, a group's gap apart: the phone's page, and any single column of panels.
class DashColumn extends StatelessWidget {
  const DashColumn({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      for (int i = 0; i < children.length; i++) ...<Widget>[
        if (i > 0) const SizedBox(height: AppSpace.groupGap),
        children[i],
      ],
    ],
  );
}

/// "Loading…" with a spinner: what a card shows until its answer arrives.
class DashLoading extends StatelessWidget {
  const DashLoading({this.words = 'Loading…', this.centred = false, super.key});

  final String words;

  /// True for a row that stands alone in the middle of a page: only as wide as its words, so it is the row that is in
  /// the middle and not the empty room after it. Otherwise it fills its card from the left.
  final bool centred;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: DashDesktop.of(context) ? AppDesk.tableRow : AppCards.formRow),
    child: Row(
      mainAxisSize: centred ? MainAxisSize.min : MainAxisSize.max,
      children: <Widget>[
        const BrandSpinner(),
        const SizedBox(width: AppSpace.s12),
        Flexible(
          fit: centred ? FlexFit.loose : FlexFit.tight,
          child: Text(words, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
        ),
      ],
    ),
  );
}

/// One quiet sentence filling a row: an empty list ("Nothing is waiting for review."), or a calm note.
class DashQuiet extends StatelessWidget {
  const DashQuiet(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final bool desktop = DashDesktop.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: desktop ? AppDesk.tableRow : AppCards.formRow),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: desktop ? AppSpace.s12 : AppSpace.s16),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(text, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
        ),
      ),
    );
  }
}

/// One fact of a card: a quiet label and its value. On a phone it is the app's usual fact row (52 tall, for a
/// thumb); on the desktop layout a shorter row in smaller type.
class DashFact extends StatelessWidget {
  const DashFact({required this.label, required this.value, this.phoneValue, super.key});

  final String label;
  final String value;

  /// The value as a phone shows it, when it differs: its lines split by "\n", each kept whole ([FactRow.wholeLines]).
  final String? phoneValue;

  @override
  Widget build(BuildContext context) {
    if (DashDesktop.of(context)) return DeskFact(label: label, value: value);
    final String? lines = phoneValue;
    return lines == null ? FactRow(label: label, value: value) : FactRow(label: label, value: lines, wholeLines: true);
  }
}

/// A name that is one unbreakable word: an email address, a server's or an alarm's name. On a phone it is plain
/// text, as wide as the card. In a desktop panel, which can be narrower than a phone, it keeps to one line and ends
/// in "…" when it does not fit (the whole of it then shows in a tooltip), instead of breaking in the middle of the
/// word.
class DashName extends StatelessWidget {
  const DashName(this.name, {required this.style, super.key});

  final String name;
  final TextStyle style;

  @override
  Widget build(BuildContext context) =>
      DashDesktop.of(context) ? DeskClip(name, style: style) : Text(name, style: style);
}

/// A word you can tap, with a 44-point tap area: Refresh, Approve, Close account. [onTap] null greys it out.
class DashAction extends StatelessWidget {
  const DashAction({
    required this.label,
    required this.onTap,
    this.colour = AppColors.brandBlueBright,
    this.icon,
    this.semantics,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final Color colour;
  final IconData? icon;

  /// What a screen reader says, when the label alone would not say what it acts on ("Approve Weekend Bike Repair").
  final String? semantics;

  @override
  Widget build(BuildContext context) {
    // On the desktop layout: a button that shows the mouse and the keyboard, in the same 44-point row, so the rows
    // of a card keep their rhythm.
    if (DashDesktop.of(context)) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          heightFactor: 1,
          child: DeskButton(
            label: label,
            icon: icon,
            colour: colour,
            semantics: semantics,
            height: AppDesk.rowControl,
            onTap: onTap,
          ),
        ),
      );
    }
    final Color shown = onTap == null ? AppColors.inkTertiary : colour;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: semantics ?? label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: AppMetrics.minTapTarget),
          // Centred up and down in its tap area, and starting at its left edge: a label narrower than the tap area
          // ("Unlist") then lines up with the words above it.
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: AppSpace.s16, color: shown),
                  const SizedBox(width: AppSpace.s4),
                ],
                Flexible(
                  child: Text(label, style: AppType.subheadStrong.copyWith(color: shown)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One thing that can be done to a row (close this account, unlist this listing), described ONCE for both layouts:
/// its key, its words, what a screen reader says, its colour, and what pressing it does. The phone draws it as a
/// word you can tap ([asAction]); the desktop layout draws it as a small button at the end of a table row, or as an
/// icon alone with the words in a tooltip. Writing it once is what keeps the two layouts offering the same actions.
@immutable
class DashDo {
  const DashDo({
    required this.key,
    required this.label,
    required this.onTap,
    this.semantics,
    this.colour = AppColors.brandBlueBright,
    this.icon,
    this.deskLabel,
  });

  final Key key;
  final String label;

  /// What a screen reader says, when the label alone would not say what it acts on ("Approve Weekend Bike Repair").
  final String? semantics;

  /// Null greys it out.
  final VoidCallback? onTap;
  final Color colour;
  final IconData? icon;

  /// Shorter words for a table row, when [label] is a whole phrase; the full phrase is then the button's tooltip.
  final String? deskLabel;

  /// The phone's drawing: a word you can tap.
  Widget asAction() =>
      DashAction(key: key, label: label, semantics: semantics, colour: colour, icon: icon, onTap: onTap);

  /// The phone's drawing of a dangerous one: on a line of its own, at the right, in red.
  Widget asDangerLine() =>
      DashDangerLine(actionKey: key, label: label, semantics: semantics, icon: icon, onTap: onTap ?? () {});

  /// The desktop's drawing: a small button. With [deskLabel], the full words show in a tooltip.
  Widget asButton() => DeskButton(
    key: key,
    label: deskLabel ?? label,
    semantics: semantics ?? label,
    tooltip: deskLabel == null ? null : label,
    colour: colour,
    icon: icon,
    height: AppDesk.rowControl,
    onTap: onTap,
  );

  /// The desktop's drawing of a small harmless one that repeats down a table (move up, move down): its icon alone,
  /// in grey, with the words in a tooltip.
  Widget asQuietIcon() =>
      DeskIconButton(key: key, icon: icon ?? AppIcons.chevron, label: semantics ?? label, tooltip: label, onTap: onTap);

  /// The desktop's drawing of a dangerous one: its icon alone, in red, with the words in a tooltip.
  Widget asIconButton() => DeskIconButton(
    key: key,
    icon: icon ?? AppIcons.delete,
    label: semantics ?? label,
    tooltip: label,
    colour: AppColors.danger,
    onTap: onTap,
  );
}

/// A row of [DashAction]s that wraps onto a second line when there is no room, 16 apart.
class DashActions extends StatelessWidget {
  const DashActions({required this.children, this.alignEnd = false, super.key});

  final List<Widget> children;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: alignEnd ? WrapAlignment.end : WrapAlignment.start,
      // Desktop buttons carry their own pill, so they sit closer than bare words do.
      spacing: DashDesktop.of(context) ? AppSpace.s8 : AppSpace.s16,
      children: children,
    ),
  );
}

/// A dangerous action, set apart from the soft ones beside it: on a line of its own, at the right, in red. Inside a
/// list row it is the row's last line; as a card's own row it gets the card's dividing line above it.
class DashDangerLine extends StatelessWidget {
  const DashDangerLine({
    required this.label,
    required this.onTap,
    required this.actionKey,
    this.semantics,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback onTap;

  /// The key of the words themselves, so a test taps the words and not the empty part of the line.
  final Key actionKey;
  final String? semantics;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => DashActions(
    alignEnd: true,
    children: <Widget>[
      DashAction(
        key: actionKey,
        label: label,
        semantics: semantics,
        colour: AppColors.danger,
        icon: icon,
        onTap: onTap,
      ),
    ],
  );
}

/// One choice among a few, described once for both layouts: which board, which kind of row, which stretch of time.
/// A phone draws it as the app's flat chips; the desktop layout as one pill of segments side by side. The chosen
/// one carries a tick in both, so the choice never depends on colour alone (spec 7).
class DashChoice<T> extends StatelessWidget {
  const DashChoice({required this.options, required this.selected, required this.onChanged, super.key});

  /// Each choice: its value, the key both layouts give it, and its words.
  final List<({T value, String key, String label})> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => DashDesktop.of(context)
      // In a row of its own so the pill is as wide as its words, wherever it is put (a dialog stretches its rows).
      ? Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DeskSegmented(
              segments: <DeskSegment>[
                for (final ({T value, String key, String label}) o in options)
                  DeskSegment(
                    key: Key(o.key),
                    label: o.label,
                    selected: o.value == selected,
                    onTap: () => onChanged(o.value),
                  ),
              ],
            ),
          ],
        )
      : InsetChipWrap(
          children: <Widget>[
            for (final ({T value, String key, String label}) o in options)
              InsetChip(
                key: Key(o.key),
                label: o.label,
                selected: o.value == selected,
                onTap: () => onChanged(o.value),
              ),
          ],
        );
}

/// The padding of one row of a list card (a student, a listing, a sign-in). A row that ends in a line of actions
/// has no padding under it: the actions' own 44-point tap area already leaves the same 12 points under their words.
const EdgeInsets dashRowPadding = EdgeInsets.symmetric(vertical: AppSpace.s12);
const EdgeInsets dashRowEndingInActions = EdgeInsets.only(top: AppSpace.s12);

/// How a status chip is coloured. Every chip also carries a WORD: colour is never the only signal (spec 7).
enum DashTone { good, waiting, bad, quiet }

/// A small word on a tinted tag: "Available", "In alarm", "Demo seller", "Closed".
class DashChip extends StatelessWidget {
  const DashChip(this.words, {this.tone = DashTone.quiet, super.key});

  final String words;
  final DashTone tone;

  @override
  Widget build(BuildContext context) {
    // On a table row the mouse tints, a pale fill would all but vanish: each tone has a deeper fill for that.
    final bool onTintedRow = DeskRowHover.of(context);
    final (Color text, Color fill) = switch (tone) {
      DashTone.good => (
          AppColors.statusActiveText,
          onTintedRow ? AppColors.statusActiveFillOnTint : AppColors.statusActiveFill,
        ),
      DashTone.waiting => (
          AppColors.statusPendingText,
          onTintedRow ? AppColors.statusPendingFillOnTint : AppColors.statusPendingFill,
        ),
      DashTone.bad => (AppColors.white, AppColors.danger),
      // The grey one darkens to the separator's grey.
      DashTone.quiet => (AppColors.statusSoldText, onTintedRow ? AppColors.separator : AppColors.statusSoldFill),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s2),
      decoration: ShapeDecoration(
        color: fill,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.tag))),
      ),
      child: Text(
        words,
        style: AppType.caption.copyWith(color: text, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// A box to type in: white with an outline, like every form box in LCM (core/widgets/form_parts.dart), plus the two
/// things the dashboards need that those do not have: the Return key runs something (a search), and [obscure] shows
/// dots (the status page's passphrase).
class DashTextBox extends StatelessWidget {
  const DashTextBox({
    required this.controller,
    required this.placeholder,
    this.onChanged,
    this.onSubmitted,
    this.obscure = false,
    this.error = false,
    this.keyboard,
    this.action,
    this.clearBelow = AppSpace.s20,
    this.deskAutofocus = false,
    this.deskLeading,
    this.lines = 1,
    this.deskFullHeight = false,
    this.semanticsLabel,
    super.key,
  });

  final TextEditingController controller;
  final String placeholder;

  /// What a screen reader calls the box (its label on the form, "Name"). Given, the grey example in the box is drawn
  /// but not read, so the box is not announced by its example (2026-12-20).
  final String? semanticsLabel;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool obscure;
  final bool error;
  final TextInputType? keyboard;
  final TextInputAction? action;

  /// More than 1 makes it a box for a sentence or two (the reason a service is turned down): that many lines tall,
  /// growing a little as more is typed, with the Return key starting a new line and the keyboard's spell-check and
  /// capitals on, because what goes in it is prose that someone will read.
  final int lines;

  /// On the desktop layout only: true puts the keyboard in this box as soon as it appears (a dialog's first box).
  /// A phone never does: it would throw the on-screen keyboard up over a sheet that has just opened.
  final bool deskAutofocus;

  /// On the desktop layout only: a small icon inside the box's left end.
  final IconData? deskLeading;

  /// On the desktop layout only, for a box of more than 1 line: true makes it as tall from the start as it would
  /// grow to (3 lines more than [lines]), so a dialog it is in keeps its size, and nothing in it moves, while it is
  /// typed in.
  final bool deskFullHeight;

  /// What must stay in view under the box while it is typed in, above the keyboard: its button, say. The keyboard's
  /// own height is added here, because the keyboard covers the bottom of the page (or the glass sheet) the box is on.
  final double clearBelow;

  @override
  Widget build(BuildContext context) => DashDesktop.of(context) ? _forDesktop() : _forPhone(context);

  Widget _forDesktop() => DeskTextBox(
    controller: controller,
    placeholder: placeholder,
    semanticsLabel: semanticsLabel,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    obscure: obscure,
    error: error,
    keyboard: keyboard,
    action: action,
    autofocus: deskAutofocus,
    leading: deskLeading,
    lines: deskFullHeight && lines > 1 ? lines + 3 : lines,
    grows: !(deskFullHeight && lines > 1),
  );

  // DecoratedBox and a fixed 1-point inset, not a Container: a Container moves its content in by the outline's width,
  // so the typed words would re-wrap when the outline thickens at the 301st character.
  Widget _forPhone(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: AppCards.formRow),
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: AppColors.surface,
        shape: RoundedSuperellipseBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.field)),
          side: BorderSide(
            color: error ? AppColors.danger : AppColors.fieldBorder,
            width: error ? AppGate.errorOutline : 1,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(1),
        child: NamedTextField(
          label: semanticsLabel,
          placeholder: placeholder,
          placeholderStyle: AppType.body.copyWith(color: AppColors.inkTertiary),
          padding: const EdgeInsets.all(AppSpace.s16),
          controller: controller,
          multiLine: lines > 1,
          field: (String? shown) => _field(context, shown),
        ),
      ),
    ),
  );

  Widget _field(BuildContext context, String? shown) => CupertinoTextField(
    controller: controller,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    placeholder: shown,
    placeholderStyle: AppType.body.copyWith(color: AppColors.inkTertiary),
    style: AppType.body,
    cursorColor: AppColors.brandBlue,
    keyboardType: lines > 1 ? TextInputType.multiline : keyboard,
    textInputAction: lines > 1 ? TextInputAction.newline : action,
    obscureText: obscure,
    minLines: lines > 1 ? lines : null,
    maxLines: lines > 1 ? lines + 3 : 1,
    // Nothing typed into a one-line dashboard box is prose: no spell-check, no suggestions, no capitals added.
    autocorrect: lines > 1,
    enableSuggestions: lines > 1,
    textCapitalization: lines > 1 ? TextCapitalization.sentences : TextCapitalization.none,
    padding: const EdgeInsets.all(AppSpace.s16),
    scrollPadding: EdgeInsets.fromLTRB(
      AppSpace.s20,
      AppSpace.s20,
      AppSpace.s20,
      MediaQuery.viewInsetsOf(context).bottom + clearBelow,
    ),
    // No box of its own: the white box around it is the box.
    decoration: null,
  );
}

/// A text box whose screen-reader name is [label]. With no [label] it is [field] with its grey example ([placeholder])
/// as usual. With one, the example is drawn over the box by this widget instead, left out of what a screen reader
/// reads, and the box is named [label]: a text field's own example would otherwise be its name.
class NamedTextField extends StatelessWidget {
  const NamedTextField({
    required this.label,
    required this.placeholder,
    required this.placeholderStyle,
    required this.padding,
    required this.controller,
    required this.multiLine,
    required this.field,
    super.key,
  });

  final String? label;
  final String placeholder;
  final TextStyle placeholderStyle;

  /// Where the field draws its words: the example is drawn at the same place.
  final EdgeInsetsGeometry padding;
  final TextEditingController controller;
  final bool multiLine;

  /// The field, handed the example it should draw itself (null: this widget draws it).
  final Widget Function(String? placeholder) field;

  @override
  Widget build(BuildContext context) {
    final String? name = label;
    if (name == null) return field(placeholder);
    return Semantics(
      label: name,
      child: Stack(
        children: <Widget>[
          field(null),
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Padding(
                  padding: padding,
                  child: Align(
                    alignment: multiLine ? Alignment.topLeft : Alignment.centerLeft,
                    child: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: controller,
                      builder: (BuildContext context, TextEditingValue value, Widget? _) => value.text.isEmpty
                          ? Text(placeholder, maxLines: 1, overflow: TextOverflow.ellipsis, style: placeholderStyle)
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A search box with its button: typing changes nothing until Return or "Search" is pressed, so the server is asked
/// once per search and not once per letter.
class DashSearch extends StatelessWidget {
  const DashSearch({
    required this.controller,
    required this.placeholder,
    required this.onSearch,
    required this.keyPrefix,
    super.key,
  });

  final TextEditingController controller;
  final String placeholder;
  final VoidCallback onSearch;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(
        child: DashTextBox(
          key: Key('$keyPrefix-search'),
          controller: controller,
          placeholder: placeholder,
          action: TextInputAction.search,
          onSubmitted: (_) => onSearch(),
        ),
      ),
      const SizedBox(width: AppSpace.s12),
      DashAction(key: Key('$keyPrefix-search-go'), label: 'Search', icon: AppIcons.search, onTap: onSearch),
    ],
  );
}

/// The top of a list card: its search box and, under it, the chips that narrow the list. ONE row of the card, so no
/// dividing line is drawn between the box and its chips, and the space above the box matches the space under them.
class DashFilters extends StatelessWidget {
  const DashFilters({required this.search, this.chips = const <Widget>[], super.key});

  final Widget search;

  /// Each a wrap of chips (which brings 4 points of its own space above and below).
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: AppSpace.s16, bottom: chips.isEmpty ? AppSpace.s16 : AppSpace.s8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        search,
        if (chips.isNotEmpty) const SizedBox(height: AppSpace.s8),
        ...chips,
      ],
    ),
  );
}

/// "Show 9 more" under a list cut to its first rows. A card adds it only while something is hidden (`if (hidden >
/// 0)`): an empty row would still get the card's dividing line above it.
class DashShowMore extends StatelessWidget {
  const DashShowMore({required this.hidden, required this.onTap, super.key});

  /// How many rows the press shows, or null to say only "Show more" (where a count beside it names a larger number,
  /// and "Show 42 more" next to "Showing 8 of 89" would read as a mistake).
  final int? hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => DashActions(
    alignEnd: true,
    children: <Widget>[DashAction(label: hidden == null ? 'Show more' : 'Show $hidden more', onTap: onTap)],
  );
}

/// What a screen reader is told in place of a bar chart, small or large: "New listings, last 14 days: 9 in total, 3
/// on the busiest day."
String dashBarsSummary(String title, List<int> values) {
  final int total = values.fold<int>(0, (int sum, int v) => sum + v);
  final int most = values.fold<int>(0, (int most, int v) => v > most ? v : most);
  return '$title, last ${values.length} days: ${countWords(total)} in total, ${countWords(most)} on the busiest day.';
}

/// A small bar chart of one number per day: the bars, and under them the first and last day and the total. Drawn
/// with plain boxes, no package. A screen reader gets the same facts as one sentence ([summary]).
class DashBars extends StatelessWidget {
  const DashBars({
    required this.title,
    required this.values,
    required this.firstLabel,
    required this.lastLabel,
    this.summaryInstead,
    super.key,
  });

  final String title;
  final List<int> values;
  final String firstLabel;
  final String lastLabel;

  /// What a screen reader is told, for a chart whose bars are not days (the all-time chart's weeks and months).
  final String? summaryInstead;

  static const double _height = 44;

  int get _total => values.fold<int>(0, (int sum, int v) => sum + v);

  int get _most => values.fold<int>(0, (int most, int v) => v > most ? v : most);

  /// "New listings, last 14 days: 9 in total, 3 on the busiest day."
  String get summary => summaryInstead ?? dashBarsSummary(title, values);

  @override
  Widget build(BuildContext context) {
    final int most = _most;
    return Semantics(
      label: summary,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(child: Text(title, style: AppType.subheadStrong)),
                Text('${countWords(_total)} in total', style: AppType.footnote),
              ],
            ),
            const SizedBox(height: AppSpace.s8),
            SizedBox(
              height: _height,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  for (int i = 0; i < values.length; i++) ...<Widget>[
                    // A chart of many bars (60 days) keeps a hair between them, so the bars keep some width.
                    if (i > 0) SizedBox(width: values.length > 31 ? 1 : AppSpace.s2),
                    Expanded(
                      // A day with nothing still gets a 2-point stub, so the row of days is always visible.
                      child: SizedBox(
                        height: most == 0 || values[i] == 0
                            ? AppSpace.s2
                            : AppSpace.s4 + (_height - AppSpace.s4) * values[i] / most,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: values[i] == 0 ? AppColors.separator : AppColors.brandBlue,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(AppSpace.s2)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s4),
            Row(
              children: <Widget>[
                Expanded(child: Text(firstLabel, style: AppType.caption)),
                Text(lastLabel, style: AppType.caption),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A dashboard's toast, in the shape its layout calls for. On a phone it is the app's own. On the desktop layout it
/// is a short pill in the middle of the window's foot, not one as wide as the window, and it has no tab bar to stay
/// clear of.
///
/// [onDesktop] says which, for a page that stands above its own desktop layout; left out, it is the layout [context]
/// is inside.
void showDashToast(
  BuildContext context, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
  bool? onDesktop,
}) {
  final bool desktop = onDesktop ?? DashDesktop.at(context);
  showLcmToast(
    context,
    message: message,
    actionLabel: actionLabel,
    onAction: onAction,
    maxWidth: desktop ? dashToastDeskWidth : null,
    // No dashboard has a tab bar under it: on a phone the toast sits low, not over the rows just acted on.
    bottomGap: desktop ? toastDeskGap : toastGapWithoutTabBar,
  );
}

/// The widest a toast grows on the desktop layout: every toast's in a laptop-width window ([toastDeskWidth]).
const double dashToastDeskWidth = toastDeskWidth;
