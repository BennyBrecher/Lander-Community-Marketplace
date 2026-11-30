// The suggestions step of posting a Looking For request (SRS 2.2: after "pressing the confirm checkmark ... show them
// the top 5 items/services already in our database that they may have missed ... as to reduce redundant posts").
//
// A sheet with up to five things already on LCM that may be what the student needs, each saying whether it is an
// item or a service, with one line of detail. Tapping one closes the sheet and opens it (the form keeps everything
// typed); "Post anyway" posts the request; "Keep editing" goes back to the form. Nothing on the sheet is glass (it
// sits ON glass, spec 3.4). It shows plain values only, never a listing or a service.
import 'package:flutter/widgets.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/main_button.dart';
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
Future<SuggestionChoice?> showSuggestionsSheet(BuildContext context, {required List<KindedSuggestion> suggestions}) =>
    showLcmGlassSheet<SuggestionChoice>(
      context: context,
      halfHeight: 0.8,
      builder: (BuildContext sheetContext) => SuggestionsSheet(
        suggestions: suggestions,
        onChoose: (SuggestionChoice choice) => Navigator.of(sheetContext).pop(choice),
        onKeepEditing: () => Navigator.of(sheetContext).pop(),
      ),
    );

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

  @override
  Widget build(BuildContext context) {
    final int n = suggestions.length;
    return SingleChildScrollView(
      key: const Key('bounty-suggestions'),
      // The top 20 points of a sheet hold its drag handle.
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: const Text('Is it already on LCM?', style: AppType.title3)),
          const SizedBox(height: AppSpace.s8),
          Text(
            n == 1
                ? 'This one looks close to what you need. Open it, or post your request anyway.'
                : 'These $n look close to what you need. Open one, or post your request anyway.',
            style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
          ),
          const SizedBox(height: AppSpace.s16),
          DecoratedBox(
            decoration: const ShapeDecoration(
              color: AppColors.surface,
              shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
            ),
            child: Column(
              children: <Widget>[
                for (int i = 0; i < n; i++) ...<Widget>[
                  if (i > 0)
                    const Padding(
                      padding: EdgeInsets.only(left: AppSpace.s16 + 40 + AppSpace.s12),
                      child: SizedBox(height: 1, width: double.infinity, child: ColoredBox(color: AppColors.separator)),
                    ),
                  _SuggestionRow(
                    suggestion: suggestions[i],
                    onTap: () => onChoose(SuggestionChoice.open(suggestions[i].match.route)),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s24),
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
      ),
    );
  }
}

/// One suggestion: the item or service icon in a pale disc, "ITEM" or "SERVICE", its title, one line of detail, and
/// a chevron saying it opens.
class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({required this.suggestion, required this.onTap});

  final KindedSuggestion suggestion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final MatchSuggestion m = suggestion.match;
    final BountyKind kind = suggestion.kind;
    return Semantics(
      button: true,
      label: '${kind.label}: ${m.title}. ${m.detail}. Opens it.',
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('suggestion-${kind.name}-${m.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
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
        ),
      ),
    );
  }
}
