// "Did it sell?": what the seller is asked right after taking a listing down, and again from My listings (Change, or
// the quiet "Did it sell?" under a taken-down listing) until the buyer rates them (rules approved by Benny).
//
// A plain listing: one choice per student who chatted with the seller about it where both wrote (by username), then
// "Someone else" and "It did not sell"; Save, or "Not now" to say nothing. With nobody to name, it says so and asks
// only whether it sold ("It sold", "It did not sell"). An auction: its result names the buyer, so
// the only thing to say is that it was handed over to the winner; with no winner there is nothing to ask. Once three
// days have passed and the winner has not answered, the seller may also say "It did not sell" (a quiet button under
// a sentence that says what it does); until then a footnote says from which day. The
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
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_sheets.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/quote_box.dart';
import '../../../core/widgets/sheet_measure.dart';
import '../../../core/widgets/toast.dart';
import '../data/auction_words.dart';
import '../data/listing.dart';
import '../data/listing_sales.dart';
import '../data/listing_words.dart';
import '../data/listings_providers.dart';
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
        unsoldAllowed: answer.unsoldAllowed,
        unsoldFrom: answer.unsoldFrom,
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
            unsoldAllowed: answer.unsoldAllowed,
            unsoldFrom: answer.unsoldFrom,
          ),
          maxWidth: dashSheetMaxOuterWidth,
          builder: sheet,
        );
  if (!(saved ?? false)) return DidItSellResult.skipped;
  // Server build: My listings' taken-down rows carry their sales, so they are fetched again with the new one.
  if (usesServer) unawaited(providers.read(serverListingsProvider.notifier).refreshTakenDown());
  return DidItSellResult.saved;
}

/// For the seller of an ended auction with a winner: asks once, takes the listing down, then asks
/// "Did you hand it over?". The steps of Delete (my_items_section.dart, `_delete`), in words that fit.
///
/// It takes no ref, as [askDidItSell] takes none: the button that calls it sits in the listing page's action bar, and
/// that bar leaves the page the moment the listing is down. So, before anything is asked, it keeps the navigator's
/// own place and the app's providers.
Future<void> takeDownAndAsk(BuildContext context, Listing listing) async {
  final BuildContext stays = Navigator.of(context).context;
  final ProviderContainer providers = ProviderScope.containerOf(context, listen: false);
  final bool takenDown = await showConfirmSheet(
    context,
    title: takeDownTitle,
    message: takeDownLine,
    confirmLabel: takeDownLabel,
    cancelLabel: 'Keep it',
    notDone: 'Not taken down',
    onConfirm: () => providers.read(listingWritesProvider).remove(listing.id),
    confirmKey: const Key('takedown-confirm'),
    cancelKey: const Key('takedown-cancel'),
    asDialog: isDesktopWidth(context),
  );
  if (!takenDown || !stays.mounted) return;
  // The server records a sale only on a listing that is down, so the question comes second. "Not now" leaves the
  // listing down with nothing said; My listings then offers "Did it sell?" on its row.
  String? why;
  final DidItSellResult result = await askDidItSell(stays, listing: listing, problem: (String said) => why = said);
  if (!stays.mounted) return;
  // What the row of My listings says after the same question (my_items_section.dart, `_ask`).
  final String? toast = switch (result) {
    DidItSellResult.saved => 'Saved.',
    DidItSellResult.nothingToAsk => 'Nobody won this auction, so there is no buyer to name.',
    DidItSellResult.couldNotAsk => why,
    DidItSellResult.skipped => null,
  };
  if (toast != null) showLcmToast(stays, message: toast, bottomGap: toastGapWithoutTabBar);
}

/// Delete, for the student who posted [listing] (SRS 3.2): asks once more, takes the listing down, asks "Did it
/// sell?", and says in one sentence what happened. "Delete listing" on the edit form runs it, and so does "Take it
/// down" on the page of the seller's own auction that ended with no bid: one set of steps and words, wherever it is
/// pressed. (My listings' table keeps its own copy of them: my_items_section.dart, `_delete`.)
///
/// It takes no ref, as [takeDownAndAsk] takes none: what follows the take-down is asked from the navigator's own
/// place, which stays when the page the button was on has gone. [onDeleted] runs the moment the listing is down,
/// before anything else is asked (the edit form leaves then). [phoneToastGap] is how far up the last sentence floats
/// on a phone. Left out, it floats above the tab bar: the edit form goes back to Account, which has one. A pushed
/// page, which has none, hands in [toastGapWithoutTabBar].
Future<void> deleteAndAsk(
  BuildContext context,
  Listing listing, {
  VoidCallback? onDeleted,
  double? phoneToastGap,
}) async {
  final BuildContext stays = Navigator.of(context).context;
  final ProviderContainer providers = ProviderScope.containerOf(context, listen: false);
  final bool deleted = await showConfirmSheet(
    context,
    title: 'Delete this listing?',
    message: 'It leaves Home and search at once. Anyone who bookmarked it sees "Item No Longer Available" for 30 '
        'days; after that it is gone for good.',
    confirmLabel: 'Delete',
    cancelLabel: 'Keep it',
    notDone: 'Not deleted',
    onConfirm: () => providers.read(listingWritesProvider).remove(listing.id),
    confirmKey: const Key('delete-confirm'),
    cancelKey: const Key('delete-cancel'),
    // In a laptop-width window a dialog in the middle of it, as "Did it sell?" after it is.
    asDialog: isDesktopWidth(context),
  );
  if (!deleted || !stays.mounted) return;
  onDeleted?.call();
  // Then "Did it sell?" (rules approved by Benny): the seller may name the buyer, say someone else or that it did
  // not sell, or say nothing. It is asked after the take-down, so the take-down never waits on it. An auction nobody
  // won has no buyer to name, so nothing is asked about it.
  String? notAsked;
  await askDidItSell(stays, listing: listing, problem: (String why) => notAsked = why);
  if (!stays.mounted) return;
  // The toast lives above every page. In a laptop-width window no page has a tab bar, so it sits low.
  showLcmToast(
    stays,
    message: notAsked == null
        ? 'Listing deleted. Bookmarks show it as no longer available for 30 days.'
        : 'Listing deleted. $notAsked You can say who bought it under My listings.',
    bottomGap: isDesktopWidth(stays) ? toastGapWithoutTabBar : phoneToastGap,
  );
}

class DidItSellSheet extends ConsumerStatefulWidget {
  const DidItSellSheet({
    required this.listingId,
    required this.listingTitle,
    required this.candidates,
    required this.auction,
    this.chosen,
    this.unsoldAllowed = false,
    this.unsoldFrom,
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

  /// A won auction: true when LCM would accept "It did not sell" now (three days have passed and the winner has not
  /// answered). Then the sheet offers it.
  final bool unsoldAllowed;

  /// A won auction: the day from which it can be marked as not sold, while it cannot be yet. Null once the winner
  /// has answered.
  final DateTime? unsoldFrom;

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
    bool unsoldAllowed = false,
    DateTime? unsoldFrom,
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
    } else if (unsoldAllowed) {
      // The sentence about marking it as not sold, and the quiet button under it.
      rows += AppSpace.s8 +
          m.text(unsoldNote(winner), AppType.subhead) +
          math.max(AppMetrics.minTapTarget, m.line(AppType.subheadStrong));
    } else if (unsoldFrom != null) {
      rows += AppSpace.s8 + m.text(unsoldFromWords(winner, unsoldFrom), AppType.footnote);
    }
    final double content = AppSpace.s20 +
        AppSpace.s16 +
        m.text(auction ? handedOverTitle : didItSellTitle, AppType.title3) +
        AppSpace.s8 +
        QuoteBox.heightIn(m, line: listingTitle) +
        AppSpace.s8 +
        m.text(auction ? handedOverIntro(winner) : introFor(candidates), AppType.subhead) +
        rows +
        AppSpace.s16 +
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

  /// True when [_problem] came back for "It did not sell" on a won auction: the main button then keeps its own
  /// words, because "Try again" on it would say "Handed over".
  bool _problemOnUnsold = false;

  /// True once LCM refused "It did not sell" for good (the winner answered meanwhile): it is no longer offered, and
  /// "Handed over" still is.
  bool _unsoldRefused = false;

  bool get _ready => _chosen != null && !_waiting && _canRetry;

  /// True while a won auction's "It did not sell" is offered.
  bool get _offersUnsold => widget.auction && widget.unsoldAllowed && !_unsoldRefused;

  /// Saves the choice made; with [unsold], that a won auction did not sell (the quiet button).
  Future<void> _save({bool unsold = false}) async {
    final SaleChoice? chosen = unsold ? (outcome: SaleOutcome.didNotSell, buyerId: null) : _chosen;
    if (chosen == null || _waiting || !_canRetry || (unsold && !_offersUnsold)) return;
    setState(() {
      _waiting = true;
      _problem = null;
      _problemOnUnsold = unsold;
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
          // Refused as not sold, it can still be handed over.
          if (unsold) {
            _unsoldRefused = true;
          } else {
            _canRetry = false;
          }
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
        // A won auction whose winner never answered: after three days the seller may say it did not sell.
        if (_offersUnsold) ...<Widget>[
          const SizedBox(height: AppSpace.s8),
          Text(
            unsoldNote(winner),
            key: const Key('sale-unsold-note'),
            style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
          ),
          if (desktop)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpace.s8),
                child: DeskButton(
                  key: const Key('sale-unsold'),
                  label: didNotSellWords,
                  onTap: _waiting || !_canRetry ? null : () => unawaited(_save(unsold: true)),
                ),
              ),
            )
          else
            DashSheetLink(
              key: const Key('sale-unsold'),
              label: didNotSellWords,
              onTap: () => unawaited(_save(unsold: true)),
            ),
        ] else if (widget.auction && !widget.unsoldAllowed && widget.unsoldFrom != null) ...<Widget>[
          const SizedBox(height: AppSpace.s8),
          Text(
            unsoldFromWords(winner, widget.unsoldFrom!),
            key: const Key('sale-unsold-from'),
            style: AppType.footnote,
          ),
        ],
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
          label: _waiting ? 'Saving…' : (problem != null && _canRetry && !_problemOnUnsold ? 'Try again' : main),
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
