// The suggestions step of posting a Looking For request (SRS 2.2: after "pressing the confirm checkmark ... show them
// the top 5 items/services already in our database that they may have missed ... as to reduce redundant posts").
//
// A sheet with up to five things already on LCM that may be what the student needs, each saying whether it is an
// item or a service, with one line of detail. Tapping one closes the sheet and opens it (the form keeps everything
// typed); "Post anyway" posts the request; "Keep editing" goes back to the form. Nothing on the sheet is glass (it
// sits ON glass, spec 3.4). It shows plain values only, never a listing or a service.
//
// In a laptop-width window it is a dialog in the middle of the window (the dashboards' dialog): the same title, the
// same rows (each shows when the mouse is over it, and Tab reaches it), and "Keep editing" and "Post anyway" side by
// side at its foot, each as wide as its words. Escape, or a click outside it, is "Keep editing".
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/message_sheet.dart';
import '../../../core/widgets/sheet_measure.dart';
import '../data/bounty.dart';
import '../data/bounty_suggestions.dart';
import 'bounty_note.dart';

/// What the student chose on the sheet: post the request anyway, or open one of the suggestions at [route].
@immutable
class SuggestionChoice {
  const SuggestionChoice.postAnyway()
      : postAnyway = true,
        route = '';

  const SuggestionChoice.open(this.route) : postAnyway = false;

  final bool postAnyway;
  final String route;
}

/// Opens the sheet with [suggestions] (at most five). Completes with the student's choice, or null for "Keep
/// editing" (or the sheet closed).
Future<SuggestionChoice?> showSuggestionsSheet(BuildContext context, {required List<KindedSuggestion> suggestions}) {
  Widget sheet(BuildContext sheetContext) => SuggestionsSheet(
        suggestions: suggestions,
        onChoose: (SuggestionChoice choice) => Navigator.of(sheetContext).pop(choice),
        onKeepEditing: () => Navigator.of(sheetContext).pop(),
      );
  // In a laptop-width window: a dialog in the middle of it.
  if (isDesktopWidth(context)) return showDeskDialog<SuggestionChoice>(context, builder: sheet);
  // As tall as what it holds at this phone's width and text size, ending one margin under "Keep editing"; with more
  // rows than fit, most of the screen, and the rows scroll. (It was 80 % of the screen whatever it held, which left
  // up to 366 points of empty panel under one suggestion.)
  return showLcmGlassSheet<SuggestionChoice>(
    context: context,
    panelHeight: SuggestionsSheet.fittedHeight(context, suggestions),
    builder: sheet,
  );
}

class SuggestionsSheet extends StatelessWidget {
  const SuggestionsSheet({
    required this.suggestions,
    required this.onChoose,
    required this.onKeepEditing,
    super.key,
  });

  final List<KindedSuggestion> suggestions;
  final ValueChanged<SuggestionChoice> onChoose;
  final VoidCallback onKeepEditing;

  /// The sentence under the title, for [n] suggestions.
  static String sentence(int n) => n == 1
      ? 'This one looks close to what you need. Open it, or post your request anyway.'
      : 'These $n look close to what you need. Open one, or post your request anyway.';

  /// The phone sheet's panel height for [suggestions]: everything it holds, added up the way it is laid out below,
  /// ending with the sheet's own 24-point bottom margin under "Keep editing" (sheet_measure.dart).
  static double fittedHeight(BuildContext context, List<KindedSuggestion> suggestions) {
    final SheetMeasure m = SheetMeasure(context);
    // A row's words run between the disc and the chevron.
    final double wordsWidth = m.width - _SuggestionRow.textInset - AppSpace.s24 - AppSpace.s16;
    double rows = 0;
    for (int i = 0; i < suggestions.length; i++) {
      final MatchSuggestion s = suggestions[i].match;
      final double words = m.line(AppType.kicker) +
          AppSpace.s2 +
          math.min(m.text(s.title, AppType.subheadStrong, width: wordsWidth), 2 * m.line(AppType.subheadStrong)) +
          m.line(AppType.footnote);
      rows += (i > 0 ? 1 : 0) +
          math.max(AppCards.formRow, 2 * AppSpace.s12 + math.max(40, words));
    }
    final double content = AppSpace.s20 +
        AppSpace.s16 +
        m.text('Is it already on LCM?', AppType.title3) +
        AppSpace.s8 +
        m.text(sentence(suggestions.length), AppType.subhead) +
        AppSpace.s16 +
        rows +
        AppSpace.s24 +
        m.buttons +
        AppSpace.s24;
    return m.fittedHeight(content);
  }

  @override
  Widget build(BuildContext context) {
    final int n = suggestions.length;
    // True in the laptop's dialog: no drag handle to stay clear of, rows and buttons for a mouse.
    final bool dialog = DashDesktop.of(context);
    final Widget rows = Column(
      children: <Widget>[
        for (int i = 0; i < n; i++) ...<Widget>[
          if (i > 0)
            const Padding(
              padding: EdgeInsets.only(left: _SuggestionRow.textInset),
              child: SizedBox(height: 1, width: double.infinity, child: ColoredBox(color: AppColors.separator)),
            ),
          _SuggestionRow(
            suggestion: suggestions[i],
            forMouse: dialog,
            onTap: () => onChoose(SuggestionChoice.open(suggestions[i].match.route)),
          ),
        ],
      ],
    );
    // What scrolls: the title, the sentence and the rows. The buttons under it never do.
    final Widget top = SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: const Text('Is it already on LCM?', style: AppType.title3)),
          const SizedBox(height: AppSpace.s8),
          Text(
            sentence(n),
            key: const Key('bounty-suggestions-words'),
            style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
          ),
          const SizedBox(height: AppSpace.s16),
          if (dialog)
            // The dialog is white itself, so there the rows sit on the page's pale colour; clipped to the box's
            // corners, so the tint of the row under the mouse stays inside them.
            ClipRSuperellipse(
              borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
              child: ColoredBox(color: AppColors.canvas, child: rows),
            )
          else
            DecoratedBox(
              decoration: const ShapeDecoration(
                color: AppColors.surface,
                shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
              ),
              child: rows,
            ),
        ],
      ),
    );
    return Padding(
      key: const Key('bounty-suggestions'),
      // The top 20 points of a sheet hold its drag handle.
      padding: dialog
          ? const EdgeInsets.all(AppDesk.dialogPadding)
          : const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // As tall as what it holds while that fits; all the room above the buttons, and scrolling, when it does not.
          Flexible(child: top),
          const SizedBox(height: AppSpace.s24),
          if (dialog)
            SheetDialogButtons(
              mainKey: const Key('bounty-post-anyway'),
              label: 'Post anyway',
              onPressed: () => onChoose(const SuggestionChoice.postAnyway()),
              cancelKey: const Key('bounty-keep-editing'),
              cancelLabel: 'Keep editing',
              onCancel: onKeepEditing,
            )
          else ...<Widget>[
            MainButton(
              key: const Key('bounty-post-anyway'),
              label: 'Post anyway',
              onPressed: () => onChoose(const SuggestionChoice.postAnyway()),
            ),
            const SizedBox(height: AppSpace.s8),
            Semantics(
              button: true,
              label: 'Keep editing',
              excludeSemantics: true,
              child: GestureDetector(
                key: const Key('bounty-keep-editing'),
                behavior: HitTestBehavior.opaque,
                onTap: onKeepEditing,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                  child: Center(
                    child: Text(
                      'Keep editing',
                      style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One suggestion: the item or service icon in a pale disc, "ITEM" or "SERVICE", its title, one line of detail, and
/// a chevron saying it opens.
class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({required this.suggestion, required this.onTap, this.forMouse = false});

  final KindedSuggestion suggestion;
  final VoidCallback onTap;

  /// True in the laptop's dialog: the row shows when the mouse is over it, and Tab reaches it.
  final bool forMouse;

  /// Where the row's words start: the row's margin, the disc and the gap after it. The line between two rows starts
  /// there too.
  static const double textInset = AppSpace.s16 + 40 + AppSpace.s12;

  @override
  Widget build(BuildContext context) {
    final MatchSuggestion m = suggestion.match;
    final BountyKind kind = suggestion.kind;
    final String said = '${kind.label}: ${m.title}. ${m.detail}. Opens it.';
    return forMouse
        ? DeskPressable(
            key: Key('suggestion-${kind.name}-${m.id}'),
            onTap: onTap,
            semantics: said,
            // Inside the row: the rows fill a box clipped at its corners, which cut a ring outside away to a line.
            ringInside: true,
            ringRadius: AppRadius.panel,
            builder: (BuildContext context, DeskStates s) => ColoredBox(
              color: s.hovered || s.pressed ? AppColors.rowHover : AppColors.transparent,
              child: _words(m, kind),
            ),
          )
        : Semantics(
            button: true,
            label: said,
            excludeSemantics: true,
            child: GestureDetector(
              key: Key('suggestion-${kind.name}-${m.id}'),
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: _words(m, kind),
            ),
          );
  }

  Widget _words(MatchSuggestion m, BountyKind kind) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppCards.formRow),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
          child: Row(
            children: <Widget>[
              SizedBox.square(
                dimension: 40,
                child: DecoratedBox(
                  decoration: const ShapeDecoration(color: AppColors.emblemFill, shape: CircleBorder()),
                  child: Icon(bountyKindIcon(kind), size: AppMetrics.discIcon, color: AppColors.brandBlue),
                ),
              ),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(kind.label.toUpperCase(), style: AppType.kicker.copyWith(color: AppColors.brandBlue)),
                    const SizedBox(height: AppSpace.s2),
                    Text(m.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppType.subheadStrong),
                    Text(m.detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.footnote),
                  ],
                ),
              ),
              const Icon(AppIcons.chevron, size: AppSpace.s24, color: AppColors.inkTertiary),
            ],
          ),
        ),
      );
}
