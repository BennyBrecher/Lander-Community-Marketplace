// The bid sheet and the offer sheet: one panel with an amount between a minus and a plus button. "Place bid"
// opens it on an auction; "Make offer" opens it on a fixed-price listing. Spec 4.6.
//
// A BID IS REAL (the server build sends it to LCM's server; the practice copy keeps it in the phone's memory). It
// goes through ListingWrites.bid, which answers with an Outcome: the bid is placed and the listing's price goes up;
// or it is refused because someone else bid first and the amount no longer clears the new lowest bid (SRS 6.2; the
// sheet then moves the amount up to that lowest bid); or the request failed (the connection), and the button becomes
// "Try again". The amount steps by the auction's own minimum increase (SRS 3.2).
//
// AN OFFER IS A CHAT MESSAGE (slice 4; plan 2.7 and open question 7: "Make offer" is not in the SRS, so it is kept
// as a message). Pressing "Offer $40" sends "Offer: $40" to the seller in the conversation about this item, with the
// message rules of SRS 4.4: "Sending…" until LCM accepts it, a failure sentence and "Try again" if it does not, and
// on success "Open chat".
//
// In a laptop-width window it is a dialog in the middle of the window: as tall as what it holds, with "Cancel" and
// the amount button side by side at its foot. There the amount is a BOX TO TYPE IN ([_AmountBox]), with the minus
// and plus buttons beside it as extras: offering $700 on an $850 item is three keys and Enter, not thirty clicks.
// Typing is another way of choosing the same amount, under the same limits: an amount under the least LCM takes
// greys the button out and says the least in red, in the pretend server's own words ("Your bid must be at least
// $105."). And the line about the demo says "this computer", and that a reload forgets the bid, because both are
// true there.
//
// BIDDING ON THE SERVER (2026-12-27). The same sheet in both builds; the words are in data/auction_words.dart.
// - The line under the amount: in the server build the two rules of a bid ("A bid cannot be taken back. …"), on both
//   layouts; the practice copy keeps its two "Demo:" lines.
// - A bid above twice the lowest bid is asked about once more: the first press sends nothing and says so in red, the
//   button reads "Yes, bid $500", and a second press sends it. Changing the amount puts both back.
// - "Bid placed" says where the student stands by the auction as LCM answered it: the top bidder; outbid already (a
//   repeated request after a lost answer can say so); or, for a bid in the auction's last moment, that LCM is
//   recording the result. While it shows it FOLLOWS the auction in the store: a rival's bid turns "You are the top
//   bidder" into "Another student has bid more since", and the end into the result, with no press.
// - Someone bid first: the amount moves up to the new lowest bid and the button reads "Bid again $55".
// - A refusal that pressing again cannot change (the auction has ended, it is the student's own listing, they already
//   lead) is said in red and the button reads "Close". After "the auction has ended" the line under the amount says
//   how it ended.
// - A dot typed in the laptop's box is shown, not dropped: the box turns red, the line reads "Whole dollars only,
//   no cents." and the button sends nothing until the box holds digits alone. (An offer's box too.)
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoTextField;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_simulation.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/message_sheet.dart';
import '../../../core/widgets/price_tag.dart';
import '../../messages/data/messages_repository.dart';
import '../data/auction_words.dart';
import '../data/listing.dart';
import '../data/listing_chat.dart';
import '../data/listing_words.dart';
import '../data/listings_providers.dart';

/// What the sheet is for.
enum AmountKind {
  bid(title: 'Place a bid', verb: 'Bid', notice: 'Demo: the other bidders are made up. Your bid stays on this phone.'),
  offer(title: 'Make an offer', verb: 'Offer', notice: 'Your offer goes to the seller as a chat message.');

  const AmountKind({required this.title, required this.verb, required this.notice});

  final String title;

  /// The first word on the button: "Bid $100".
  final String verb;
  final String notice;
}

/// The bid dialog's line about the demo in a laptop-width window, where "this phone" would be false. A bid lives in
/// the page's memory, so it says so: reloading or closing the page forgets it.
const String bidNoticeOnLaptop =
    'Demo: the other bidders are made up. Your bid stays on this computer until the page is reloaded or closed.';

/// What the laptop's dialog says, in red, while the amount typed is under the least LCM takes ([least] dollars):
/// for a bid, the pretend server's own sentence for a bid that is too low.
String amountTooLowWords(AmountKind kind, int least) =>
    'Your ${kind == AmountKind.bid ? 'bid' : 'offer'} must be at least ${PriceTag.format(least.toDouble())}.';

/// What "Bid placed" says to the student who leads, and what "Offer sent" says: the longest sentences the sheet
/// holds, written here once so that [showAmountSheet] can measure them before the sheet opens.
String _topBidderWords(String amount, Listing listing) =>
    'You are the top bidder at $amount on "${displayTitle(listing)}". The listing shows your bid now.';
String _offerSentWords(String amount, Listing listing) =>
    'Your $amount offer on "${displayTitle(listing)}" is in your chat with ${listing.seller.name}, and they have '
    'been told.';

/// How tall the phone's sheet must be for its last page: "Bid placed" with "Done", or "Offer sent" with "Open chat"
/// and "Done". Measured with an amount one digit longer than the one the sheet opens at, so the sentence of a raised
/// bid fits too. "Bid placed" changes its sentence while it shows (a rival's bid, the end), and the sheet's height is
/// fixed as it opens, so every sentence it can come to hold is measured and the tallest counts.
double _confirmationHeight(BuildContext context, Listing listing) {
  final bool bid = listing.auction != null;
  final int dollars = 10 * (bid ? nextBidFloor(listing) : listing.price);
  final String amount = PriceTag.format(dollars.toDouble());
  double fitted(String message) => SheetConfirmation.fittedHeight(
        context,
        title: bid ? 'Bid placed' : 'Offer sent',
        message: message,
        withAction: !bid,
      );
  if (!bid) return fitted(_offerSentWords(amount, listing));
  return <String>[
    _topBidderWords(amount, listing),
    bidPlacedOutbidWords(dollars),
    bidPlacedRecordingWords(dollars),
    wonWords(dollars),
  ].map(fitted).reduce(math.max);
}

/// Opens the bid sheet for an auction, or the offer sheet for anything else.
Future<void> showAmountSheet(BuildContext context, {required Listing listing}) {
  if (isDesktopWidth(context)) {
    return showDeskDialog<void>(context, builder: (BuildContext context) => AmountSheet(listing: listing));
  }
  // Half the screen, as it always was, unless the sheet's last page needs more. In Safari on a small iPhone the
  // browser's own bars leave half the window too short for "Bid placed", and its "Done" button was cut off at the
  // sheet's lower edge (seen on an iPhone SE, 2026-12-27).
  final double needed = _confirmationHeight(context, listing);
  final bool halfHolds = needed <= 0.5 * MediaQuery.sizeOf(context).height - lcmSheetFloat;
  return showLcmGlassSheet<void>(
    context: context,
    halfHeight: 0.5,
    panelHeight: halfHolds ? null : needed,
    builder: (BuildContext context) => AmountSheet(listing: listing),
  );
}

class AmountSheet extends ConsumerStatefulWidget {
  const AmountSheet({required this.listing, super.key});

  /// The listing as it was when the sheet opened: the top bid the student is looking at.
  final Listing listing;

  @override
  ConsumerState<AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends ConsumerState<AmountSheet> {
  /// The listing the amount is chosen against. It starts as the one the sheet opened with, and is read again from
  /// the store when a bid is refused, so the next try is made against the real top bid.
  late Listing _seen = widget.listing;
  late int _amount = _start;

  /// The laptop's box to type the amount in, and the keyboard's place in it. The box always shows [_amount], except
  /// while it is empty ([_blank]).
  /// It opens with the amount picked out, so the first key typed replaces it.
  late final TextEditingController _box = TextEditingController.fromValue(
    TextEditingValue(text: '$_amount', selection: TextSelection(baseOffset: 0, extentOffset: '$_amount'.length)),
  );
  final FocusNode _boxFocus = FocusNode();

  /// True while the laptop's box holds no amount to send: nothing at all, or something that is not whole dollars.
  bool _blank = false;

  /// True while the laptop's box holds a dot. LCM takes whole dollars, so nothing is sent and the red line says so
  /// ([wholeDollarsWords]).
  bool _cents = false;

  /// The answer to the last press, once there is one.
  Outcome? _outcome;

  /// The made-up rival's bid, waiting to happen (Settings → Demo controls → Rival bidder).
  Timer? _rival;

  /// True from pressing "Offer" until LCM answers.
  bool _sending = false;

  /// The last offer sent, so "Try again" sends the same message again instead of a second one.
  SendAttempt? _offer;

  /// True from the press that was not sent, because the bid is above twice the lowest bid, until the student presses
  /// again or changes the amount.
  bool _asking = false;

  /// The amount the student has said yes to at that second ask: a "Try again" of the same bid does not ask a third
  /// time.
  int? _saidYesTo;

  /// The bid LCM accepted, in dollars: what "Bid placed" names, whatever the auction's top bid has become since.
  int? _placed;

  AmountKind get _kind => widget.listing.auction == null ? AmountKind.offer : AmountKind.bid;

  /// A bid starts at the lowest bid LCM will take. An offer starts at the asking price.
  int get _start => _kind == AmountKind.bid ? nextBidFloor(_seen) : _seen.price;

  /// How far one press of minus or plus moves the amount: the auction's own minimum increase, or $5 for an offer.
  int get _step => _seen.auction?.minIncrease ?? bidStep;

  /// The least the amount may be: a bid cannot go under the lowest bid; an offer cannot go under one step.
  int get _floor => _kind == AmountKind.bid ? nextBidFloor(_seen) : bidStep;

  @override
  void initState() {
    super.initState();
    final bool mine = widget.listing.seller.id == ref.read(currentStudentProvider).id;
    if (_kind == AmountKind.bid && !mine && ref.read(rivalBidderProvider)) {
      _rival = Timer(rivalBidDelay, () => ref.read(listingWritesProvider).rivalBid(widget.listing.id));
    }
  }

  @override
  void dispose() {
    _rival?.cancel();
    _box.dispose();
    _boxFocus.dispose();
    super.dispose();
  }

  /// The minus and plus buttons. On the phone the amount is never under the least, so this is one step either way.
  /// In the laptop's box it can be (typed, or emptied): there plus goes straight up to the least.
  void _change(int by) {
    int next = (_blank ? 0 : _amount) + by;
    if (by > 0 && next < _floor) next = _floor;
    if (next < _floor) return;
    playHaptic(ref, Haptic.selection);
    setState(() {
      _amount = next;
      _blank = false;
      _cents = false;
      _forgetAsk();
    });
    _showInBox();
  }

  /// The amount changed: what was asked about the amount before no longer counts.
  void _forgetAsk() {
    _asking = false;
    _saidYesTo = null;
  }

  /// Writes [_amount] into the laptop's box, with the cursor after it.
  void _showInBox() {
    final String digits = '$_amount';
    if (_box.text == digits) return;
    _box.value = TextEditingValue(text: digits, selection: TextSelection.collapsed(offset: digits.length));
  }

  /// The laptop's box was typed in: whole dollars only. The box takes digits, and a dot so that it is not dropped
  /// unseen ("7.5" used to become $75): with one in it there is no amount, and the sheet says why.
  void _typed(String text) {
    final bool cents = hasCents(text);
    final int? dollars = cents ? null : int.tryParse(text);
    setState(() {
      _cents = cents;
      _blank = dollars == null;
      if (dollars != null) _amount = dollars;
      // A new amount answers the last refusal: its sentence goes.
      if (_outcome is Invalid) _outcome = null;
      _forgetAsk();
    });
  }

  /// True when there is an amount to send. The least LCM takes is checked here only in the laptop's dialog, where
  /// the amount can be typed: the phone's sheet sends what its buttons chose, as it always did (an offer on an item
  /// priced under $5 opens at that price there, and is still sent).
  bool get _sendable => !_blank && (_amount >= _floor || !DashDesktop.at(context));

  /// Sends the offer as a chat message to the seller (or sends the failed one again, with the amount now chosen).
  Future<void> _sendOffer() async {
    final MessagesWrites writes = ref.read(messagesWritesProvider);
    final String text = offerMessage(PriceTag.format(_amount.toDouble()));
    final SendAttempt? before = _offer;
    final SendAttempt attempt = before?.conversationId != null && before?.messageId != null
        ? writes.retry(before!.conversationId!, before.messageId!, text: text)
        : writes.send(
            peerId: _seen.seller.id,
            peerName: _seen.seller.name,
            subject: listingChatSubject(_seen),
            text: text,
          );
    _offer = attempt;
    setState(() => _sending = true);
    final Outcome outcome = await attempt.outcome;
    if (!mounted) return;
    playHaptic(ref, outcome.succeeded ? Haptic.success : Haptic.error);
    setState(() {
      _sending = false;
      _outcome = outcome;
    });
  }

  Future<void> _confirm() async {
    // Enter in the laptop's box presses the button, and must not send what the button would refuse.
    if (!_sendable || _sending) return;
    if (_kind == AmountKind.offer) {
      unawaited(_sendOffer());
      return;
    }
    // LCM refused this bid for good, and the button reads "Close": Enter in the laptop's box closes too.
    if (_outcome is NotAllowed) {
      unawaited(Navigator.of(context).maybePop());
      return;
    }
    // A bid above twice the lowest bid is asked about once more before it is sent (a slip of the finger: $500 for
    // $50). The first press sends nothing.
    if (bidNeedsSecondAsk(floor: _floor, amount: _amount) && _saidYesTo != _amount) {
      if (!_asking) {
        playHaptic(ref, Haptic.selection);
        setState(() {
          _asking = true;
          _outcome = null;
        });
        return;
      }
      _saidYesTo = _amount;
    }
    setState(() {
      _asking = false;
      _sending = true;
    });
    final int sent = _amount;
    final Outcome outcome = await ref.read(listingWritesProvider).bid(_seen.id, sent, seenTopBid: _seen.currentPrice);
    if (!mounted) return;
    _sending = false;
    // Any answer of LCM's came with the auction as it is now (the store has it already): the sheet shows that, and
    // the next try is made against it. A request that did not get through changed nothing.
    final Listing? now = outcome is Failed ? null : ref.read(listingByIdProvider(_seen.id));
    if (now != null) {
      _seen = now;
      // Someone bid first: the amount moves up to the new lowest bid.
      if (outcome is Invalid) {
        if (_blank || _amount < _floor) _amount = _floor;
        _blank = false;
        _cents = false;
        _showInBox();
      }
    }
    if (outcome is Succeeded) _placed = sent;
    playHaptic(ref, outcome.succeeded ? Haptic.success : Haptic.error);
    setState(() => _outcome = outcome);
  }

  /// What "Bid placed" says after a bid of [sent] dollars, by the auction as [listing] has it: the store's copy,
  /// which LCM's answer was written into and which a rival's bid and the end change afterwards.
  /// It is not always "you are the top bidder": a repeated request after a lost answer is answered with the auction
  /// as it is NOW, a bid accepted in the last instant is read after the end, and another student can bid more while
  /// this page is still open.
  String _wordsAfterBid(int sent, Listing listing) {
    final String amount = PriceTag.format(sent.toDouble());
    final String leading = _topBidderWords(amount, listing);
    final Auction? auction = listing.auction;
    if (auction == null) return leading;
    final bool live = auction.isLiveAt(ref.read(listingsClockProvider)());
    if (live && auction.leading) return leading;
    if (auction.recorded && auction.wonByMe) return wonWords(auction.currentBid);
    // Between the deadline and the stored close LCM says neither "leading" nor "won": the student who is about to
    // win must not read that another student bid more.
    if (!live && !auction.recorded) return bidPlacedRecordingWords(sent);
    return bidPlacedOutbidWords(sent);
  }

  /// Closes the sheet and opens the conversation the offer went into.
  void _openChat(String conversationId) {
    final GoRouter router = GoRouter.of(context);
    Navigator.of(context).maybePop();
    unawaited(router.push(RoutePaths.chat(conversationId)));
  }

  @override
  Widget build(BuildContext context) {
    final Listing listing = _seen;
    final AmountKind kind = _kind;
    final String amount = PriceTag.format(_amount.toDouble());
    final Outcome? outcome = _outcome;
    // True in the laptop's dialog: as tall as its content (fixed gaps where the sheet has springs), buttons for a
    // mouse.
    final bool dialog = DashDesktop.of(context);
    final EdgeInsets margin = dialog
        ? const EdgeInsets.all(AppDesk.dialogPadding)
        : const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s32, AppSpace.s24, AppSpace.s24);
    final Widget spring = dialog ? const SizedBox(height: AppSpace.s24) : const Spacer();

    if (outcome is Succeeded) {
      // "Bid placed" is chosen again each time the store's copy of the auction changes, and at each tick of the
      // listings' clock (the end is a moment, not a change): it went on saying "You are the top bidder" after a
      // rival had bid more (seen in the practice copy with Rival bidder on, 2026-12-27). A listing that has left
      // the store keeps the sentence of the copy last seen.
      String placed = '';
      if (kind == AmountKind.bid) {
        ref.watch(listingsNowProvider);
        placed = _wordsAfterBid(_placed ?? _amount, ref.watch(listingByIdProvider(listing.id)) ?? listing);
      }
      return Padding(
        padding: margin,
        child: kind == AmountKind.bid
            ? SheetConfirmation(
                title: 'Bid placed',
                message: placed,
                onDone: () => Navigator.of(context).maybePop(),
              )
            : SheetConfirmation(
                title: 'Offer sent',
                message: _offerSentWords(amount, listing),
                onDone: () => Navigator.of(context).maybePop(),
                actionLabel: outcome.id == null ? null : 'Open chat',
                onAction: outcome.id == null ? null : () => _openChat(outcome.id!),
              ),
      );
    }

    final Auction? auction = listing.auction;
    // LCM refused the bid for good (the auction has ended, it is the student's own listing, they already lead):
    // pressing again would be refused again, so the button closes the sheet. An offer's sheet is as it was.
    final bool closes = kind == AmountKind.bid && outcome is NotAllowed;
    // After such a refusal the auction as LCM answered it may be over: the line under the amount then says how it
    // ended, in place of a next bid nobody can make.
    final bool over = closes && auction != null && !auction.isLiveAt(ref.read(listingsClockProvider)());
    final String helper = auction != null
        ? over
            ? (auction.bidCount == 0 ? nobodyBidWords : endedTopBidWords(auction.currentBid))
            : auction.bidCount == 0
                ? 'Starting bid ${PriceTag.format(listing.currentPrice.toDouble())} · no bids yet · steps of '
                    '${PriceTag.format(auction.minIncrease.toDouble())}'
                : 'Top bid ${PriceTag.format(listing.currentPrice.toDouble())} · next bid at least '
                    '${PriceTag.format(nextBidFloor(listing).toDouble())}'
        : 'Asking price ${PriceTag.format(listing.price.toDouble())} · ${listing.seller.name} can say yes or no';

    // What went wrong last time, in words, and whether pressing again makes sense.
    final (String? refused, bool canRetry) = switch (outcome) {
      Invalid(:final Map<String, String> problems) => (problems.values.first, true),
      NotAllowed(:final String reason) => (reason, false),
      final Failed failed => (failed.sentence(kind == AmountKind.bid ? 'Bid not placed' : 'Offer not sent'), true),
      Succeeded() || null => (null, true),
    };
    // The laptop's box can hold an amount under the least LCM takes (the phone's buttons never get there): it says
    // so at once, where a refusal would.
    final bool tooLow = dialog && !_blank && _amount < _floor;
    // It can also hold a dot: that is said the same way, before anything else.
    final bool cents = dialog && _cents;
    // The second ask of a bid above twice the lowest bid: in red, where a refusal would be.
    final bool asking = _asking && !_blank && !tooLow;
    final String? problem = cents
        ? wholeDollarsWords
        : tooLow
            ? amountTooLowWords(kind, _floor)
            : asking
                ? askAgainWords(_floor, _amount)
                : refused;
    final bool failed = outcome is Failed;
    // Someone bid first (the one refusal filed under "amount"): its sentence shows, and the button says to bid again.
    final bool bidAgain =
        kind == AmountKind.bid && outcome is Invalid && outcome.problems.containsKey('amount');
    final String confirmLabel = _sending
        ? 'Sending…'
        : closes
            ? 'Close'
            : failed
                ? 'Try again'
                // With no amount LCM would take, the greyed button names no amount.
                : _blank || tooLow
                    ? kind.verb
                    : asking
                        ? yesBidLabel(_amount)
                        : bidAgain
                            ? '$bidAgainLabel $amount'
                            : '${kind.verb} $amount';
    final VoidCallback? confirm = closes
        ? () => Navigator.of(context).maybePop()
        : canRetry && !_sending && _sendable
            ? _confirm
            : null;
    // The practice copy says its bidders are made up; a real bid gets the two rules it is placed under.
    final String notice = kind != AmountKind.bid
        ? kind.notice
        : usesServer
            ? bidRulesNotice
            : dialog
                ? bidNoticeOnLaptop
                : kind.notice;

    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: dialog ? MainAxisSize.min : MainAxisSize.max,
        children: <Widget>[
          Semantics(header: true, child: Text(kind.title, style: AppType.title3)),
          const SizedBox(height: AppSpace.s4),
          Text(displayTitle(listing), maxLines: 2, style: AppType.footnote),
          spring,
          if (dialog)
            // The laptop: the amount in a box to type in, the steps beside it for a mouse.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                DeskIconButton(
                  key: const Key('amount-minus'),
                  icon: AppIcons.minus,
                  label: 'Lower by \$$_step',
                  colour: AppColors.ink,
                  size: _AmountBox.height - AppSpace.s12,
                  onTap: _blank || _amount - _step < _floor ? null : () => _change(-_step),
                ),
                const SizedBox(width: AppSpace.s12),
                _AmountBox(
                  key: const Key('amount-box'),
                  controller: _box,
                  focusNode: _boxFocus,
                  spoken: kind == AmountKind.bid ? 'Your bid, in dollars' : 'Your offer, in dollars',
                  error: tooLow || cents,
                  onChanged: _typed,
                  onSubmitted: () => unawaited(_confirm()),
                ),
                const SizedBox(width: AppSpace.s12),
                DeskIconButton(
                  key: const Key('amount-plus'),
                  icon: AppIcons.add,
                  label: 'Raise by \$$_step',
                  colour: AppColors.ink,
                  size: _AmountBox.height - AppSpace.s12,
                  onTap: () => _change(_step),
                ),
              ],
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                _RoundStep(
                  key: const Key('amount-minus'),
                  icon: AppIcons.minus,
                  label: 'Lower by \$$_step',
                  onTap: _amount - _step < _floor ? null : () => _change(-_step),
                ),
                // A fixed width, so the buttons do not jump sideways as the number changes.
                SizedBox(
                  width: 176,
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      amount,
                      key: const Key('amount-value'),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: AppType.display.copyWith(fontFeatures: AppType.price.fontFeatures),
                    ),
                  ),
                ),
                _RoundStep(
                  key: const Key('amount-plus'),
                  icon: AppIcons.add,
                  label: 'Raise by \$$_step',
                  onTap: () => _change(_step),
                ),
              ],
            ),
          const SizedBox(height: AppSpace.s8),
          Text(helper, key: const Key('amount-helper'), textAlign: TextAlign.center, style: AppType.footnote),
          spring,
          if (problem != null) ...<Widget>[
            Center(child: ErrorLine(problem, key: const Key('amount-problem'), centred: true)),
            const SizedBox(height: AppSpace.s12),
          ] else ...<Widget>[
            Text(notice, key: const Key('amount-notice'), textAlign: TextAlign.center, style: AppType.footnoteStrong),
            const SizedBox(height: AppSpace.s12),
          ],
          if (dialog)
            SheetDialogButtons(
              mainKey: const Key('amount-confirm'),
              label: confirmLabel,
              onPressed: confirm,
              cancelKey: const Key('amount-cancel'),
              // "Close" beside "Cancel" would be two buttons for one thing.
              onCancel: closes ? null : () => Navigator.of(context).maybePop(),
            )
          else
            MainButton(key: const Key('amount-confirm'), label: confirmLabel, onPressed: confirm),
        ],
      ),
    );
  }
}

/// The laptop's box for the amount: a dollar sign and the digits, large, in the middle of a white box whose outline
/// is darker under the mouse, bright blue while it is typed in and red while the amount is under the least LCM takes
/// or is not whole dollars (the look of the dashboards' boxes). Six characters at most (the filters' price boxes
/// take the same): digits, and a dot, which the sheet answers in red rather than drop. Enter presses the dialog's
/// button. It opens holding the keyboard.
class _AmountBox extends StatefulWidget {
  const _AmountBox({
    required this.controller,
    required this.focusNode,
    required this.spoken,
    required this.error,
    required this.onChanged,
    required this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  /// What a screen reader calls the box.
  final String spoken;
  final bool error;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  /// As wide as the phone's sheet keeps for the amount, so six digits fit; as tall as a form's box.
  static const double width = 176;
  static const double height = AppCards.formRow;

  @override
  State<_AmountBox> createState() => _AmountBoxState();
}

class _AmountBoxState extends State<_AmountBox> {
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_redraw);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle digits = AppType.title1.copyWith(fontFeatures: AppType.price.fontFeatures);
    final BorderSide outline = widget.error
        ? const BorderSide(color: AppColors.danger, width: AppGate.errorOutline)
        : widget.focusNode.hasFocus
            ? const BorderSide(color: AppColors.brandBlueBright, width: AppDesk.focusRing)
            : BorderSide(color: _hovered ? AppColors.inkSecondary : AppColors.fieldBorder);
    return MouseRegion(
      cursor: SystemMouseCursors.text,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      // A click anywhere in the box, not only on the digits, puts the keyboard in it.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.focusNode.requestFocus,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: AppColors.surface,
            shape: RoundedSuperellipseBorder(
              borderRadius: const BorderRadius.all(Radius.circular(AppRadius.field)),
              side: outline,
            ),
          ),
          child: SizedBox(
            width: _AmountBox.width,
            height: _AmountBox.height,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ExcludeSemantics(child: Text('\$', style: digits.copyWith(color: AppColors.inkSecondary))),
                  // As wide as the digits typed, so the dollar sign and the amount sit together in the middle.
                  IntrinsicWidth(
                    // An entry of its own for a screen reader, named: the name joins the box's own entry.
                    child: Semantics(
                      container: true,
                      label: widget.spoken,
                      child: CupertinoTextField(
                        controller: widget.controller,
                        focusNode: widget.focusNode,
                        autofocus: true,
                        style: digits,
                        cursorColor: AppColors.brandBlue,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.allow(dollarKeys),
                          LengthLimitingTextInputFormatter(6),
                        ],
                        padding: EdgeInsets.zero,
                        // No box of its own: the white box around it is the box.
                        decoration: null,
                        onChanged: widget.onChanged,
                        onSubmitted: (_) => widget.onSubmitted(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A round minus or plus button, 56 across. Flat, not glass: it is inside a sheet.
class _RoundStep extends StatelessWidget {
  const _RoundStep({required this.icon, required this.label, required this.onTap, super.key});

  final IconData icon;
  final String label;

  /// Null greys the button out (the amount cannot go lower).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: AppCards.actionButton,
          child: DecoratedBox(
            decoration: const ShapeDecoration(color: AppColors.quietFill, shape: CircleBorder()),
            child: Icon(
              icon,
              size: AppMetrics.chromeIcon,
              color: enabled ? AppColors.ink : AppColors.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
