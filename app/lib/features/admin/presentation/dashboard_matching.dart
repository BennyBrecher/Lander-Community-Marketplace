// The developer dashboard's Matching card: whether LCM can compare what things mean, how many listings, services and
// Looking For posts have the numbers that comparing needs, and the button that fills in what is missing.
//
// WHAT IT IS ABOUT, in the words the card itself uses. "Is it already on LCM?" and the match alerts compare meaning,
// not only shared words. A small model, the EMBEDDER, turns the words of a listing, a service or a Looking For post
// into a list of numbers, its VECTOR; two things with close numbers mean alike. A vector is OUT OF DATE when the
// words it was made from, or the model, have changed since. LCM embeds new and changed things by itself; the button
// does it now for whatever is left (a thing posted while the embedder was down).
//
// One card for both layouts, built from the dashboards' shared pieces: on a phone it is a card of the Health
// section; in a laptop's window a panel of the Health page, with the embedder's state as a chip beside its title, as
// that page's other panels carry theirs. The same facts, the same button, under the same keys.
//
// The run is ONE call that the server answers when it has finished, so the card says "Embedding…" for as long as
// that takes, and then what the run did, in a sentence that stays until the next run.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import 'dashboard_parts.dart';

class MatchingCard extends ConsumerStatefulWidget {
  const MatchingCard({super.key});

  @override
  ConsumerState<MatchingCard> createState() => _MatchingCardState();
}

class _MatchingCardState extends DashLoadState<MatchingCard, MatchingStatus> {
  /// True from the button's press until the server answers.
  bool _running = false;

  /// What the last run answered; null until the button was pressed once.
  AdminAnswer<MatchingFill>? _ran;

  @override
  Future<AdminAnswer<MatchingStatus>> fetch() => ref.read(adminApiProvider).matchingStatus();

  Future<void> _fill() async {
    if (_running) return;
    playHaptic(ref, Haptic.selection);
    setState(() {
      _running = true;
      _ran = null;
    });
    final AdminAnswer<MatchingFill> ran = await ref.read(adminApiProvider).runMatchingFill();
    if (!mounted) return;
    final MatchingFill? fill = ran.valueOrNull;
    playHaptic(ref, fill != null && fill.ran && fill.failed == 0 ? Haptic.success : Haptic.error);
    setState(() {
      _running = false;
      _ran = ran;
    });
    // The counts as the run left them. (A run that did not get through changed nothing, and the counts on screen
    // stay.)
    if (ran is AdminGot<MatchingFill>) await reload();
  }

  /// What the last run did, or why it did not run.
  List<Widget> _result(AdminAnswer<MatchingFill> ran) => switch (ran) {
    AdminRefused<MatchingFill>(:final AdminProblem problem) => <Widget>[
      DashProblem(problem, keyPrefix: 'dash-matching-fill', onRetry: () => unawaited(_fill())),
    ],
    AdminGot<MatchingFill>(value: final MatchingFill fill) => <Widget>[
      Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // A screen reader hears it as it arrives.
            Semantics(
              liveRegion: true,
              child: Text(matchingFillWords(fill), key: const Key('dash-matching-result'), style: AppType.subhead),
            ),
            if (matchingFillFailedWords(fill) case final String failed) ...<Widget>[
              const SizedBox(height: AppSpace.s8),
              ErrorLine(failed, key: const Key('dash-matching-result-failed')),
            ],
          ],
        ),
      ),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final bool desktop = DashDesktop.of(context);
    final MatchingStatus? status = answer?.valueOrNull;
    final AdminAnswer<MatchingFill>? ran = _ran;
    // What the button is doing, or what its last run did.
    List<Widget> outcome() => <Widget>[
      if (_running)
        const DashLoading(key: Key('dash-matching-running'), words: matchingFillRunningWords)
      else if (ran != null)
        ..._result(ran),
    ];
    Widget actions(MatchingStatus m) => DashActions(
      children: <Widget>[
        DashAction(
          key: const Key('dash-matching-fill'),
          label: _running ? matchingFillRunningLabel : matchingFillLabel,
          // With no embedder there is nothing a run could do, and the card says so above.
          onTap: _running || !m.configured ? null : () => unawaited(_fill()),
        ),
        DashAction(
          key: const Key('dash-matching-refresh'),
          label: 'Check again',
          icon: AppIcons.retry,
          onTap: _running ? null : () => unawaited(reload()),
        ),
      ],
    );
    List<Widget> facts(MatchingStatus m) => <Widget>[
      DashFact(key: const Key('dash-matching-embedder'), label: 'Embedder', value: embedderStateWords(m)),
      DashFact(key: const Key('dash-matching-model'), label: 'Model', value: m.model),
      if (!m.configured)
        const DashQuiet(matchingNotSetUpWords, key: Key('dash-matching-off'))
      else if (!m.answering)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpace.s12),
          child: ErrorLine(matchingNotAnsweringWords, key: Key('dash-matching-silent')),
        ),
    ];
    if (!desktop) {
      return DashCard(
        key: const Key('dash-matching'),
        label: 'Matching',
        note: matchingNoteWords,
        children: <Widget>[
          const DashQuiet(matchingPurposeWords, key: Key('dash-matching-purpose')),
          ...rowsWhenLoaded(
            'dash-matching',
            (MatchingStatus m) => <Widget>[
              ...facts(m),
              ...matchingCountRows(context, m.kinds),
              ...outcome(),
              actions(m),
            ],
          ),
        ],
      );
    }
    // In a laptop's window (2026-12-17): what the two words mean comes first, under what the card is for, where it is
    // read before the table (it was the card's last line, below an 800-point window); what a run did comes under the
    // buttons, so they stay under the pointer; and the table says what it counts. In a panel as wide as the page
    // (the Health page's own row, from three columns up) the table stands beside the rest, one line to a row.
    return DeskPanel(
      key: const Key('dash-matching'),
      title: 'Matching',
      // In a word what the panel's first fact says: the same chip the Health page's other panels carry.
      trailing: status == null
          ? null
          : DashChip(
              embedderStateWords(status),
              key: const Key('dash-matching-chip'),
              tone: !status.configured ? DashTone.quiet : (status.answering ? DashTone.good : DashTone.bad),
            ),
      children: <Widget>[
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints room) {
            final bool wide = room.maxWidth >= matchingWidePanel;
            final List<Widget> words = <Widget>[
              const DashQuiet(matchingPurposeWords, key: Key('dash-matching-purpose')),
              const DashQuiet(matchingNoteWords, key: Key('dash-matching-note')),
            ];
            final List<Widget> loaded = rowsWhenLoaded('dash-matching', (MatchingStatus m) => <Widget>[
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: divided(<Widget>[...facts(m), actions(m), ...outcome()]),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s32),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: divided(<Widget>[
                          ...matchingCountRows(context, m.kinds, wide: true),
                          const DashQuiet(matchingCountedWords, key: Key('dash-matching-counted')),
                        ]),
                      ),
                    ),
                  ],
                )
              else ...<Widget>[
                ...facts(m),
                ...matchingCountRows(context, m.kinds),
                const DashQuiet(matchingCountedWords, key: Key('dash-matching-counted')),
                actions(m),
                ...outcome(),
              ],
            ]);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: divided(<Widget>[...words, ...loaded]),
            );
          },
        ),
      ],
    );
  }
}

/// [rows] with the panel's thin line between each two, as a panel draws its own rows.
List<Widget> divided(List<Widget> rows) => <Widget>[
  for (int i = 0; i < rows.length; i++) ...<Widget>[if (i > 0) const PanelDivider(), rows[i]],
];

/// What the counts count, said under the table in a laptop's window (2026-12-17: "12 listings" here beside the
/// Overview's "13 listings" looked like a mistake).
const String matchingCountedWords =
    'Counted: listings and services that are available, and Looking For posts that are open.';

/// From this wide the Matching panel sets its table beside its other rows.
const double matchingWidePanel = 720;

/// The counts as a small table, a row to a kind and a column to a state, each row a row of the card:
///
///     Vectors              Up to date   Out of date   Missing
///     Listings                     10             0         2
///     Services                     38             1         0
///     Looking For posts            11             0         1
///
/// The numbers end under their headings, in digits of one width. At large text sizes (above
/// [AppType.stackRowsAbove], where a fact row puts its value under its label) three columns no longer fit a phone:
/// each kind is then a fact whose value is the sentence a screen reader hears for the row.
List<Widget> matchingCountRows(BuildContext context, List<MatchingCount> kinds, {bool wide = false}) {
  if (!DashDesktop.of(context) && MediaQuery.textScalerOf(context).scale(1) > AppType.stackRowsAbove) {
    return <Widget>[
      for (final MatchingCount c in kinds)
        DashFact(key: Key('dash-matching-${c.kind.name}'), label: c.kind.label, value: matchingCountWords(c)),
    ];
  }
  return <Widget>[
    _CountsRow(
      key: const Key('dash-matching-head'),
      first: matchingCountsHeading,
      cells: const <String>[matchingCurrentHeading, matchingOutOfDateHeading, matchingMissingHeading],
      heading: true,
      wide: wide,
    ),
    for (final MatchingCount c in kinds)
      _CountsRow(
        key: Key('dash-matching-${c.kind.name}'),
        first: c.kind.label,
        cells: <String>[countWords(c.current), countWords(c.outOfDate), countWords(c.missing)],
        spoken: '${c.kind.label}: ${matchingCountWords(c)}',
        wide: wide,
      ),
  ];
}

/// One row of the counts: its name, then three cells ending on one line each. A heading row is set smaller and
/// quieter, and a screen reader skips it (each row below says its three numbers with their names).
class _CountsRow extends StatelessWidget {
  const _CountsRow({
    required this.first,
    required this.cells,
    this.heading = false,
    this.spoken,
    this.wide = false,
    super.key,
  });

  final String first;
  final List<String> cells;
  final bool heading;
  final String? spoken;

  /// True in a wide panel: each column of numbers gets room enough that two headings stand well apart.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final bool desktop = DashDesktop.of(context);
    // The fact rows' own type: a quiet name, a strong value; a mouse's rows are set smaller than a thumb's.
    final TextStyle name = heading
        ? (desktop ? AppType.caption : AppType.footnote)
        : (desktop ? AppType.footnote : AppType.subhead.copyWith(color: AppColors.inkSecondary));
    final TextStyle cell = heading
        ? name
        : (desktop ? AppType.footnoteStrong : AppType.subheadStrong).copyWith(
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          );
    final double least = desktop ? AppDesk.factRow : AppCards.factRow;
    final Widget row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: heading ? least - AppSpace.s8 : least),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: desktop || heading ? AppSpace.s8 : AppSpace.s12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: Text(first, style: name)),
            for (final String words in cells)
              SizedBox(
                width: wide
                    ? AppDesk.countColumn + AppSpace.s24
                    : (desktop ? AppDesk.countColumn : AppCards.countColumn),
                child: Padding(
                  // On a phone a heading keeps 12 points from the column before it, taking a second line if it must:
                  // "Up to date" and "Out of date" ran into one phrase.
                  padding: EdgeInsets.only(left: desktop ? 0 : AppSpace.s12),
                  child: Text(words, textAlign: TextAlign.end, style: cell),
                ),
              ),
          ],
        ),
      ),
    );
    if (heading) return ExcludeSemantics(child: row);
    return Semantics(label: spoken, excludeSemantics: true, child: row);
  }
}
