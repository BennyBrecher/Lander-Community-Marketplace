// "Did it sell?": what the seller is asked right after taking a listing down, and again from My listings (Change, or
// the quiet "Did it sell?" under a taken-down listing) until the buyer rates them (rules approved by Benny).
//
// A plain listing: one choice per student who chatted with the seller about it where both wrote (by username), then
// "Someone else" and "It did not sell"; Save, or "Not now" to say nothing. With nobody to name, it says so and asks
// only whether it sold ("It sold", "It did not sell"). An auction: its result names the buyer, so
// the only thing to say is that it was handed over to the winner; with no winner there is nothing to ask. The
// listing's title is quoted under the question, so the seller knows which listing it is about. On a phone it is a
// sheet at its content's height (measured before it opens); on a laptop-width window a dialog. Each choice can be
// reached with Tab and picked with Space or Enter, like the buttons under them.
// What LCM says back lands in plain words under the button: a refusal ("Your buyer has rated you for this sale, so it
// can no longer be changed."), or a failure with "Try again" and the choice kept.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_sheets.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/quote_box.dart';
import '../../../core/widgets/sheet_measure.dart';
import '../data/listing.dart';
import '../data/listing_sales.dart';
import '../data/listing_words.dart';
import '../data/server_listings.dart';

/// What came of asking.
enum DidItSellResult {
  /// The seller said, and LCM saved it.
  saved,

  /// The seller closed it or pressed "Not now": nothing was said.
  skipped,

  /// An auction nobody won: there is no buyer to name, so nothing was asked.
  nothingToAsk,

  /// The students to name could not be read, so nothing was asked.
  couldNotAsk,
}

/// The sheet's words.
const String didItSellTitle = 'Did it sell?';
const String didItSellIntro =
    'Pick who bought it. A student you pick is asked to rate you, and you can change this until they do.';

/// The words instead when nobody chatted with the seller about the listing: there is no one to name.
const String didItSellNobodyIntro =
    'Nobody chatted with you about this listing on LCM, so there is no one to name. Just say whether it\u00A0sold.';
const String itSoldWords = 'It sold';
const String handedOverTitle = 'Did you hand it over?';
String handedOverIntro(String winner) =>
    '$winner won the auction. Once you have handed it over, say so, and they are asked to rate you.';
const String someoneElseWords = 'Someone else';
const String didNotSellWords = 'It did not sell';

/// The seller's one choice in the sheet: a student, someone else, or that it did not sell.
typedef SaleChoice = ({SaleOutcome outcome, String? buyerId});

/// Asks the seller what became of their taken-down [listing]: reads who may be named, then opens the sheet with
/// [current] chosen (the sale as it stands). [problem] is told why when the students could not be read.
///
/// It reads LCM through the app's providers found from [context], not through a page's own ref, so it can be asked
/// from a page that is already leaving (the Edit page, right after a delete, hands in its navigator's place).
Future<DidItSellResult> askDidItSell(
  BuildContext context, {
  required Listing listing,
  ListingSale? current,
  void Function(String why)? problem,
}) async {
  final ProviderContainer providers = ProviderScope.containerOf(context, listen: false);
  final SaleCandidatesAnswer answer = await providers.read(listingSalesApiProvider).candidates(listing.id);
  if (!context.mounted) return DidItSellResult.skipped;
  final Outcome? refused = answer.problem;
  if (refused != null) {
    problem?.call(saleProblemWords(refused, notDone: 'Not loaded'));
    return DidItSellResult.couldNotAsk;
  }
  final bool auction = listing.auction != null;
  if (auction && answer.candidates.isEmpty) return DidItSellResult.nothingToAsk;
  final SaleChoice? chosen = current?.outcome == null
      ? null
      : (outcome: current!.outcome!, buyerId: current.buyerId);
  Widget sheet(BuildContext _) => DidItSellSheet(
        listingId: listing.id,
        listingTitle: displayTitle(listing),
        candidates: answer.candidates,
        auction: auction,
        chosen: chosen,
      );
  final bool? saved = isDesktopWidth(context)
      ? await showDeskDialog<bool>(context, builder: sheet)
      : await showLcmGlassSheet<bool>(
          context: context,
          halfHeight: DidItSellSheet.restingHeight(
            context,
            listingTitle: displayTitle(listing),
            candidates: answer.candidates,
            auction: auction,
          ),
          maxWidth: dashSheetMaxOuterWidth,
          builder: sheet,
        );
  if (!(saved ?? false)) return DidItSellResult.skipped;
  // Server build: My listings' taken-down rows carry their sales, so they are fetched again with the new one.
  if (usesServer) unawaited(providers.read(serverListingsProvider.notifier).refreshTakenDown());
  return DidItSellResult.saved;
}

class DidItSellSheet extends ConsumerStatefulWidget {
  const DidItSellSheet({
    required this.listingId,
    required this.listingTitle,
    required this.candidates,
    required this.auction,
    this.chosen,
    super.key,
  });

  final String listingId;

  /// The listing's title, quoted under the question so the seller knows which listing it is about.
  final String listingTitle;

  /// Who may be named: the students who chatted about it, or an auction's winner.
  final List<SaleCandidate> candidates;

  /// True for an auction: the one thing to say is the hand-over to [candidates]' only one, the winner.
  final bool auction;

  /// What the seller said before, chosen as the sheet opens.
  final SaleChoice? chosen;

  /// The choices a plain listing offers, top to bottom: each student by username, someone else, did not sell. With
  /// no student to name, "someone else" is just "It sold".
  static List<({String key, String words, SaleChoice choice})> choicesFor(List<SaleCandidate> candidates) =>
      <({String key, String words, SaleChoice choice})>[
        for (final SaleCandidate c in candidates)
          (
            key: 'sale-choice-${c.studentId}',
            words: c.username,
            choice: (outcome: SaleOutcome.soldToStudent, buyerId: c.studentId),
          ),
        (
          key: 'sale-choice-someone-else',
          words: candidates.isEmpty ? itSoldWords : someoneElseWords,
          choice: (outcome: SaleOutcome.soldToSomeoneElse, buyerId: null),
        ),
        (key: 'sale-choice-not-sold', words: didNotSellWords, choice: (outcome: SaleOutcome.didNotSell, buyerId: null)),
      ];

  /// The sentence under a plain listing's title: pick who bought it, or, with nobody to name, just whether it sold.
  static String introFor(List<SaleCandidate> candidates) =>
      candidates.isEmpty ? didItSellNobodyIntro : didItSellIntro;

  /// How far a choice's words sit from its row's start: the round mark and the gap after it.
  static const double _markRoom = AppMetrics.discIcon + AppSpace.s12;

  /// The height of one choice's row for [words]: at least a tap target, more for words on two lines.
  static double _rowHeight(SheetMeasure m, String words) =>
      math.max(AppMetrics.minTapTarget, m.text(words, AppType.body, width: m.width - _markRoom) + 2 * AppSpace.s4);

  /// The height the sheet rests at on a phone: its content's height, part by part ([SheetMeasure]), as [build] lays
  /// it out, with the room other sheets leave under their buttons.
  static double restingHeight(
    BuildContext context, {
    required String listingTitle,
    required List<SaleCandidate> candidates,
    required bool auction,
  }) {
    final SheetMeasure m =
        SheetMeasure(context, maxOuterWidth: dashSheetMaxOuterWidth, maxWordsWidth: dashSheetMaxWidth);
    final String winner = candidates.isEmpty ? '' : candidates.first.username;
    double rows = 0;
    if (!auction) {
      for (final ({String key, String words, SaleChoice choice}) c in choicesFor(candidates)) {
        rows += _rowHeight(m, c.words);
      }
      rows += AppSpace.s16;
    }
    final double content = AppSpace.s20 +
        AppSpace.s16 +
        m.text(auction ? handedOverTitle : didItSellTitle, AppType.title3) +
        AppSpace.s8 +
        QuoteBox.heightIn(m, line: listingTitle) +
        AppSpace.s8 +
        m.text(auction ? handedOverIntro(winner) : introFor(candidates), AppType.subhead) +
        AppSpace.s16 +
        rows +
        m.buttons +
        AppSpace.s24;
    return m.restingHeight(content);
  }

  @override
  ConsumerState<DidItSellSheet> createState() => _DidItSellSheetState();
}

class _DidItSellSheetState extends ConsumerState<DidItSellSheet> {
  late SaleChoice? _chosen = widget.auction
      ? (outcome: SaleOutcome.soldToStudent, buyerId: widget.candidates.first.studentId)
      : widget.chosen;

  /// A refusal or a failure, said under the button.
  String? _problem;

  /// False once LCM said no for good: trying again would only fail the same way.
  bool _canRetry = true;
  bool _waiting = false;

  bool get _ready => _chosen != null && !_waiting && _canRetry;

  Future<void> _save() async {
    final SaleChoice? chosen = _chosen;
    if (chosen == null || !_ready) return;
    setState(() {
      _waiting = true;
      _problem = null;
    });
    final Outcome outcome = await ref
        .read(listingSalesApiProvider)
        .setSale(widget.listingId, chosen.outcome, buyerId: chosen.buyerId);
    if (!mounted) return;
    switch (outcome) {
      case Succeeded():
        playHaptic(ref, Haptic.success);
        Navigator.of(context).pop(true);
        return;
      case Invalid():
        playHaptic(ref, Haptic.error);
        setState(() => _problem = saleProblemWords(outcome));
      case NotAllowed():
        playHaptic(ref, Haptic.error);
        setState(() {
          _problem = saleProblemWords(outcome);
          _canRetry = false;
        });
      case Failed():
        playHaptic(ref, Haptic.error);
        setState(() => _problem = saleProblemWords(outcome));
    }
    if (mounted) setState(() => _waiting = false);
  }

  @override
  Widget build(BuildContext context) {
    final bool desktop = DashDesktop.of(context);
    final String? problem = _problem;
    final String winner = widget.candidates.isEmpty ? '' : widget.candidates.first.username;
    final String main = widget.auction ? 'Handed over' : 'Save';
    return DashSheetBody(
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            widget.auction ? handedOverTitle : didItSellTitle,
            key: const Key('sale-title'),
            style: AppType.title3,
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        QuoteBox(key: const Key('sale-listing'), line: widget.listingTitle),
        const SizedBox(height: AppSpace.s8),
        Text(
          widget.auction ? handedOverIntro(winner) : DidItSellSheet.introFor(widget.candidates),
          key: const Key('sale-intro'),
          style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
        ),
        const SizedBox(height: AppSpace.s16),
        if (!widget.auction) ...<Widget>[
          for (final ({String key, String words, SaleChoice choice}) c in DidItSellSheet.choicesFor(widget.candidates))
            _ChoiceRow(
              key: Key(c.key),
              words: c.words,
              chosen: _chosen == c.choice,
              onTap: () {
                playHaptic(ref, Haptic.selection);
                setState(() {
                  _chosen = c.choice;
                  if (_canRetry) _problem = null;
                });
              },
            ),
          const SizedBox(height: AppSpace.s16),
        ],
        if (problem != null) ...<Widget>[
          if (desktop)
            ErrorLine(problem, key: const Key('sale-problem'))
          else
            Center(child: ErrorLine(problem, key: const Key('sale-problem'), centred: true)),
          const SizedBox(height: AppSpace.s12),
        ],
        DashSheetButtons(
          mainKey: const Key('sale-save'),
          label: _waiting ? 'Saving…' : (problem != null && _canRetry ? 'Try again' : main),
          onPressed: _ready ? () => unawaited(_save()) : null,
          cancelKey: const Key('sale-not-now'),
          cancelLabel: widget.auction ? 'Not yet' : 'Not now',
          onCancel: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}

/// One choice: a round mark (filled when chosen) and its words, the whole row a 44-point tap target. Tab reaches it
/// and Space or Enter picks it, with the focus ring the buttons show while the keyboard is in use.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.words, required this.chosen, required this.onTap, super.key});

  final String words;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DeskPressable(
      semantics: words,
      selected: chosen,
      ringRadius: AppRadius.field,
      onTap: onTap,
      builder: (BuildContext context, DeskStates _) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
          child: Row(
            children: <Widget>[
              Icon(
                chosen ? AppIcons.done : AppIcons.choiceOff,
                size: AppMetrics.discIcon,
                color: chosen ? AppColors.brandBlueBright : AppColors.inkTertiary,
              ),
              const SizedBox(width: AppSpace.s12),
              Expanded(child: Text(words, style: AppType.body)),
            ],
          ),
        ),
      ),
    );
  }
}
