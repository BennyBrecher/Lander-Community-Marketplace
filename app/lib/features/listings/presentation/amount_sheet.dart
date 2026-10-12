// The bid sheet and the offer sheet: one panel with an amount between a minus and a plus button. "Place bid"
// opens it on an auction; "Make offer" opens it on a fixed-price listing. Spec 4.6.
//
// THERE IS NO BACKEND YET. Pressing the button does not place a bid or send an offer: nothing leaves the phone
// and the listing's price does not change. The sheet says so before the button is pressed and again after. When
// the AWS backend arrives, `_confirm` is where the real call goes.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/message_sheet.dart';
import '../../../core/widgets/price_tag.dart';
import '../data/listing.dart';
import '../data/listing_words.dart';

/// What the sheet is for.
enum AmountKind {
  bid(
    title: 'Place a bid',
    verb: 'Bid',
    notice: 'Demo build — bids are not placed yet.',
    doneTitle: 'Bid written down',
    doneWhat: 'bid',
  ),
  offer(
    title: 'Make an offer',
    verb: 'Offer',
    notice: 'Demo build — offers are not sent yet.',
    doneTitle: 'Offer written down',
    doneWhat: 'offer',
  );

  const AmountKind({
    required this.title,
    required this.verb,
    required this.notice,
    required this.doneTitle,
    required this.doneWhat,
  });

  final String title;

  /// The first word on the button: "Bid $100".
  final String verb;
  final String notice;
  final String doneTitle;
  final String doneWhat;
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

  final Listing listing;

  @override
  ConsumerState<AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends ConsumerState<AmountSheet> {
  late int _amount = _start;
  bool _confirmed = false;

  AmountKind get _kind => widget.listing.auction == null ? AmountKind.offer : AmountKind.bid;

  /// A bid starts one step above the top bid. An offer starts at the asking price.
  int get _start => _kind == AmountKind.bid ? nextBidFloor(widget.listing) : widget.listing.price;

  /// The least the amount may be: a bid cannot go under the next step; an offer cannot go under one step.
  int get _floor => _kind == AmountKind.bid ? nextBidFloor(widget.listing) : bidStep;

  void _step(int by) {
    final int next = _amount + by;
    if (next < _floor) return;
    playHaptic(ref, Haptic.selection);
    setState(() => _amount = next);
  }

  void _confirm() {
    playHaptic(ref, Haptic.success);
    // No backend yet: nothing is sent and the listing does not change. The sheet says so.
    setState(() => _confirmed = true);
  }

  @override
  Widget build(BuildContext context) {
    final Listing listing = widget.listing;
    final AmountKind kind = _kind;
    final String amount = PriceTag.format(_amount.toDouble());

    if (_confirmed) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s32, AppSpace.s24, AppSpace.s24),
        child: SheetConfirmation(
          title: kind.doneTitle,
          message: 'Your $amount ${kind.doneWhat} on "${displayTitle(listing)}" was not sent: this demo does '
              'not send bids or offers yet.',
          onDone: () => Navigator.of(context).maybePop(),
        ),
      );
    }

    final String helper = kind == AmountKind.bid
        ? 'Top bid ${PriceTag.format(listing.currentPrice.toDouble())} · next bid at least '
            '${PriceTag.format(nextBidFloor(listing).toDouble())}'
        : 'Asking price ${PriceTag.format(listing.price.toDouble())} · ${listing.seller.name} can say yes or no';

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
                label: 'Lower by \$$bidStep',
                onTap: _amount - bidStep < _floor ? null : () => _step(-bidStep),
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
                label: 'Raise by \$$bidStep',
                onTap: () => _step(bidStep),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s8),
          Text(helper, textAlign: TextAlign.center, style: AppType.footnote),
          const Spacer(),
          Text(kind.notice, textAlign: TextAlign.center, style: AppType.footnoteStrong),
          const SizedBox(height: AppSpace.s12),
          MainButton(key: const Key('amount-confirm'), label: '${kind.verb} $amount', onPressed: _confirm),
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
