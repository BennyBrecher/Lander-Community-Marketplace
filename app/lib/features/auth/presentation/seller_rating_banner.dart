// The buyer's quiet banner (rules approved by Benny): in their chat about a listing, under the header, and on the
// listing's own page under the seller, when the signed-in student is the buyer the seller named (or the auction's
// winner). Nothing at all for anyone else.
//
//   may rate, has not          "You bought this. Rate <seller>."                         Rate   → the rating sheet
//   rated this seller          "You bought this. Your rating of <seller>: 4 stars, …"    Change → the rating sheet
//   staff removed that rating  "Staff removed your rating of <seller>: <reason> …"        (nothing to press)
//   not both written yet       "You bought this. You can rate <seller> once …"           (nothing to press)
//
// It knows a listing only by its id (seller_ratings.dart), so the chat page, which may not import listings, can show
// it. [openRating] opens the sheet by itself once the status says the student may rate: where the ask leads.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/toast.dart';
import '../data/ratings.dart';
import '../data/seller_ratings.dart';
import 'rate_seller_sheet.dart';

/// What the toast says once a rating of a seller is saved (the service sheet's words).
const String sellerRatingSavedWords = 'Rating saved.';

/// The banner's words for [status], or null when there is no banner (the student is not the buyer). The seller's name
/// is kept on one line ("Your rating of Chaim" / "Weinberg: …" split it).
String? sellerBannerWords(SellerRatingStatus status) {
  final String seller = unbroken(status.sellerName);
  final MyRatingOfSeller? mine = status.mine;
  if (status.mayRate) {
    return mine == null
        ? 'You bought this. Rate $seller.'
        : 'You bought this. Your rating of $seller: ${starsInWords(mine.stars)}.';
  }
  return switch (status.refusal) {
    SellerRateRefusal.removed => sellerRatingRemovedWords(seller, status.removedReason),
    SellerRateRefusal.chatFirst =>
      'You bought this. ${sellerRateRefusalWords(SellerRateRefusal.chatFirst, seller: seller)}',
    _ => null,
  };
}

class SellerRatingBanner extends ConsumerStatefulWidget {
  const SellerRatingBanner({
    required this.listingId,
    required this.keyPrefix,
    this.openRating = false,
    this.padding = EdgeInsets.zero,
    this.toastGap = toastGapWithoutTabBar,
    super.key,
  });

  final String listingId;

  /// The banner's key is `<keyPrefix>`; its button's `<keyPrefix>-rate` or `<keyPrefix>-change`.
  final String keyPrefix;

  /// True to open the rating sheet by itself, once, as soon as the student may rate.
  final bool openRating;

  /// Room around the banner when it shows (none is taken when it does not).
  final EdgeInsets padding;

  /// How far above the bottom of the screen (and the home bar's strip) "Rating saved." floats: low on a page with
  /// nothing at its bottom, above the message box on a chat.
  final double toastGap;

  @override
  ConsumerState<SellerRatingBanner> createState() => _SellerRatingBannerState();
}

class _SellerRatingBannerState extends ConsumerState<SellerRatingBanner> {
  SellerRatingStatus? _status;
  bool _opened = false;

  /// Counts the reads, so an answer that arrives after a newer read began is not shown.
  int _reads = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(SellerRatingBanner old) {
    super.didUpdateWidget(old);
    if (old.listingId != widget.listingId) {
      _status = null;
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final int read = ++_reads;
    final SellerRatingAnswer answer = await ref.read(sellerRatingsApiProvider).status(widget.listingId);
    if (!mounted || read != _reads) return;
    // A status that could not be read shows nothing: the banner is a quiet extra, and the ask still leads here.
    setState(() => _status = switch (answer) {
          SellerRatingLoaded(:final SellerRatingStatus status) => status,
          SellerRatingNotLoaded() => null,
        });
    final SellerRatingStatus? status = _status;
    if (widget.openRating && !_opened && status != null && status.mayRate) {
      _opened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_rate(status));
      });
    }
  }

  Future<void> _rate(SellerRatingStatus status) async {
    playHaptic(ref, Haptic.selection);
    final bool saved = await showRateSellerSheet(
      context,
      listingId: status.listingId,
      sellerName: status.sellerName,
      mine: status.mine,
    );
    if (!mounted) return;
    if (saved) showLcmToast(context, message: sellerRatingSavedWords, bottomGap: widget.toastGap);
    // Whatever happened in the sheet (saved, refused, closed), the banner reads again.
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<Object?>(sellerRatingsChangedProvider, (_, _) => unawaited(_load()));
    final SellerRatingStatus? status = _status;
    final String? words = status == null ? null : sellerBannerWords(status);
    if (status == null || words == null) return const SizedBox.shrink();
    final String? action = status.mayRate ? (status.mine == null ? 'Rate' : 'Change') : null;
    final Widget body = Container(
      key: Key(widget.keyPrefix),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
      decoration: const ShapeDecoration(
        color: AppColors.emblemFill,
        shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          const ExcludeSemantics(child: Icon(AppIcons.rating, size: AppMetrics.discIcon, color: AppColors.ratingStar)),
          const SizedBox(width: AppSpace.s12),
          Expanded(child: Text(words, key: Key('${widget.keyPrefix}-words'), style: AppType.subhead)),
          if (action != null) ...<Widget>[
            const SizedBox(width: AppSpace.s12),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
              child: Center(
                widthFactor: 1,
                child: Text(
                  action,
                  key: Key('${widget.keyPrefix}-${action.toLowerCase()}'),
                  style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright),
                ),
              ),
            ),
          ],
        ],
      ),
    );
    return Padding(
      padding: widget.padding,
      child: action == null
          ? Semantics(container: true, liveRegion: true, child: body)
          : Semantics(
              button: true,
              label: '$words $action.',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => unawaited(_rate(status)),
                child: body,
              ),
            ),
    );
  }
}
