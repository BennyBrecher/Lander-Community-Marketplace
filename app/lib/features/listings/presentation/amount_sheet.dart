// The bid sheet and the offer sheet: one panel with an amount between a minus and a plus button. "Place bid"
// opens it on an auction; "Make offer" opens it on a fixed-price listing. Spec 4.6.
//
// A BID IS REAL (in the phone's memory; there is no backend yet). It goes through ListingWrites.bid, which answers
// with an Outcome: the bid is placed and the listing's price goes up; or it is refused because someone else bid
// first and the amount no longer clears the new lowest bid (SRS 6.2; the sheet then moves the amount up to that
// lowest bid); or the request failed (the demo connection), and the button becomes "Try again". The amount steps
// by the auction's own minimum increase (SRS 3.2).
//
// AN OFFER IS A CHAT MESSAGE (slice 4; plan 2.7 and open question 7: "Make offer" is not in the SRS, so it is kept
// as a message). Pressing "Offer $40" sends "Offer: $40" to the seller in the conversation about this item, with the
// message rules of SRS 4.4: "Sending…" until LCM accepts it, a failure sentence and "Try again" if it does not, and
// on success "Open chat".
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/demo/demo_simulation.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/message_sheet.dart';
import '../../../core/widgets/price_tag.dart';
import '../../messages/data/messages_repository.dart';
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

/// Opens the bid sheet for an auction, or the offer sheet for anything else.
Future<void> showAmountSheet(BuildContext context, {required Listing listing}) {
  return showLcmGlassSheet<void>(
    context: context,
    halfHeight: 0.5,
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

  /// The answer to the last press, once there is one.
  Outcome? _outcome;

  /// The made-up rival's bid, waiting to happen (Settings → Demo controls → Rival bidder).
  Timer? _rival;

  /// True from pressing "Offer" until LCM answers.
  bool _sending = false;

  /// The last offer sent, so "Try again" sends the same message again instead of a second one.
  SendAttempt? _offer;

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
    super.dispose();
  }

  void _change(int by) {
    final int next = _amount + by;
    if (next < _floor) return;
    playHaptic(ref, Haptic.selection);
    setState(() => _amount = next);
  }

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
    if (_kind == AmountKind.offer) {
      unawaited(_sendOffer());
      return;
    }
    if (_sending) return;
    setState(() => _sending = true);
    final Outcome outcome =
        await ref.read(listingWritesProvider).bid(_seen.id, _amount, seenTopBid: _seen.currentPrice);
    if (!mounted) return;
    _sending = false;
    if (outcome is Invalid) {
      // Someone bid first. Show the listing as it is now, and move the amount up to the new lowest bid.
      final Listing? now = ref.read(listingByIdProvider(_seen.id));
      if (now != null) {
        _seen = now;
        if (_amount < _floor) _amount = _floor;
      }
    }
    playHaptic(ref, outcome.succeeded ? Haptic.success : Haptic.error);
    setState(() => _outcome = outcome);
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

    if (outcome is Succeeded) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s32, AppSpace.s24, AppSpace.s24),
        child: kind == AmountKind.bid
            ? SheetConfirmation(
                title: 'Bid placed',
                message: 'You are the top bidder at $amount on "${displayTitle(listing)}". The listing shows your bid '
                    'now.',
                onDone: () => Navigator.of(context).maybePop(),
              )
            : SheetConfirmation(
                title: 'Offer sent',
                message: 'Your $amount offer on "${displayTitle(listing)}" is in your chat with '
                    '${listing.seller.name}, and they have been told.',
                onDone: () => Navigator.of(context).maybePop(),
                actionLabel: outcome.id == null ? null : 'Open chat',
                onAction: outcome.id == null ? null : () => _openChat(outcome.id!),
              ),
      );
    }

    final Auction? auction = listing.auction;
    final String helper = auction != null
        ? auction.bidCount == 0
            ? 'Starting bid ${PriceTag.format(listing.currentPrice.toDouble())} · no bids yet · steps of '
                '${PriceTag.format(auction.minIncrease.toDouble())}'
            : 'Top bid ${PriceTag.format(listing.currentPrice.toDouble())} · next bid at least '
                '${PriceTag.format(nextBidFloor(listing).toDouble())}'
        : 'Asking price ${PriceTag.format(listing.price.toDouble())} · ${listing.seller.name} can say yes or no';

    // What went wrong last time, in words, and whether pressing again makes sense.
    final (String? problem, bool canRetry) = switch (outcome) {
      Invalid(:final Map<String, String> problems) => (problems.values.first, true),
      NotAllowed(:final String reason) => (reason, false),
      final Failed failed => (failed.sentence(kind == AmountKind.bid ? 'Bid not placed' : 'Offer not sent'), true),
      Succeeded() || null => (null, true),
    };
    final bool failed = outcome is Failed;

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s32, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(header: true, child: Text(kind.title, style: AppType.title3)),
          const SizedBox(height: AppSpace.s4),
          Text(displayTitle(listing), maxLines: 2, style: AppType.footnote),
          const Spacer(),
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
          const Spacer(),
          if (problem != null) ...<Widget>[
            Center(child: ErrorLine(problem, key: const Key('amount-problem'), centred: true)),
            const SizedBox(height: AppSpace.s12),
          ] else ...<Widget>[
            Text(kind.notice, textAlign: TextAlign.center, style: AppType.footnoteStrong),
            const SizedBox(height: AppSpace.s12),
          ],
          MainButton(
            key: const Key('amount-confirm'),
            label: _sending
                ? 'Sending…'
                : failed
                    ? 'Try again'
                    : '${kind.verb} $amount',
            onPressed: canRetry && !_sending ? _confirm : null,
          ),
        ],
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
