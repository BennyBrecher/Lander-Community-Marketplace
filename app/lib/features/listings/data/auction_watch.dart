// The live link of an open auction's page (server build): one Serverpod stream for each page whose auction is not
// finished, so a new top bid, the end and a cancel show with no press. Built the way the chat's link is
// (features/messages/data/server_chat.dart).
//
// The page watches [auctionLiveProvider], which opens the link once the full read has brought the auction's id, and
// closes it when the page goes. What arrives goes into the store (ServerListings.applyAuction), where every screen
// reads it; this file keeps no numbers of its own.
import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/backend/live_link.dart';
import '../../../core/backend/server_outcome.dart';
import '../../auth/data/session.dart';
import '../../messages/data/server_chat.dart' show reconnectWaits;
import 'auction_api.dart';
import 'auction_merge.dart';
import 'listing.dart';
import 'listings_providers.dart';
import 'server_listings.dart';

/// The waits before each read of an auction whose end LCM has not stored yet: at once, then 2 and 10 seconds after.
const List<Duration> _resultWaits = <Duration>[Duration.zero, Duration(seconds: 2), Duration(seconds: 8)];

/// The listings whose auction's link is down right now, and what the page of each says.
final NotifierProvider<LiveTroubles, Map<String, LiveTrouble>> auctionLinkTroublesProvider =
    NotifierProvider<LiveTroubles, Map<String, LiveTrouble>>(LiveTroubles.new);

/// What the page says from the first failure of an auction's link until the next event: "Reconnecting…", or that this
/// network blocks live updates. Null while the link is up, and always in the practice copy.
final auctionLinkTroubleProvider = Provider.family<LiveTrouble?, String>(
  (Ref ref, String listingId) => usesServer
      ? ref.watch(auctionLinkTroublesProvider.select((Map<String, LiveTrouble> down) => down[listingId]))
      : null,
);

/// What a listing's page watches while it is open. In the server build it opens the auction's live link as soon as
/// the full read has brought the auction's id (a page opened from Home or a notice starts with a card's row, which
/// has none), and closes it when the page goes.
///
/// It watches the id and nothing else that changes: a provider that is rebuilt runs its clean-up first, so watching
/// more would close and reopen the stream at every change.
final auctionLiveProvider = Provider.autoDispose.family<void, String>((Ref ref, String listingId) {
  if (!usesServer) return;
  final String? auctionId =
      ref.watch(listingByIdProvider(listingId).select((Listing? listing) => listing?.auction?.id));
  if (auctionId == null) return;
  final AuctionWatch watch = ref.watch(auctionWatchProvider);
  watch.open(listingId, auctionId);
  ref.onDispose(() => watch.close(listingId));
});

/// One open page's link.
class _Link {
  _Link(this.listingId, this.auctionId);

  final String listingId;
  final String auctionId;

  StreamSubscription<Auction>? stream;
  Timer? retry;

  /// The failures in a row: picks the wait from [reconnectWaits], and what the page says.
  final LiveLinkCount count = LiveLinkCount();

  /// Fires at the auction's end. [countedTo] is the end it was set for, also after it fired.
  Timer? countdown;
  DateTime? countedTo;

  /// The next read of the result, while LCM has not stored the end. [asking] counts the rounds of reads: a new one
  /// ends the one before.
  Timer? nextRead;
  int asking = 0;

  /// True once a round of reads was started because the copy says "ended", so one end starts one round.
  bool endSeen = false;

  /// The store's copy of the auction, and the clock the countdown runs by.
  final List<ProviderSubscription<Object?>> follows = <ProviderSubscription<Object?>>[];

  void stopListening() {
    unawaited(stream?.cancel());
    stream = null;
    retry?.cancel();
    countdown?.cancel();
    nextRead?.cancel();
    asking += 1;
  }

  void dispose() {
    stopListening();
    for (final ProviderSubscription<Object?> follow in follows) {
      follow.close();
    }
    follows.clear();
  }
}

/// The links of the auction pages open now. One per signed-in student ([auctionWatchProvider]).
class AuctionWatch {
  AuctionWatch(this._ref);

  final Ref _ref;
  final Map<String, _Link> _links = <String, _Link>{};
  bool _disposed = false;

  AuctionApi get _api => _ref.read(auctionApiProvider);

  ServerListings get _store => _ref.read(serverListingsProvider.notifier);

  /// The page of [listingId] is open and its auction's id is known. Nothing happens when its link is open already, or
  /// when the copy held already has the result.
  void open(String listingId, String auctionId) {
    if (_disposed || _links.containsKey(listingId)) return;
    final Auction? held = _ref.read(listingByIdProvider(listingId))?.auction;
    if (held == null || held.recorded || held.state == AuctionState.canceled) return;
    final _Link link = _Link(listingId, auctionId);
    _links[listingId] = link;
    // Connecting changes providers, which may not happen while the page is being built: so just after.
    unawaited(Future<void>.microtask(() {
      if (!_isOpen(link)) return;
      link.follows
        ..add(_ref.listen<Auction?>(
          listingByIdProvider(listingId).select((Listing? listing) => listing?.auction),
          (Auction? _, Auction? _) => _follow(link),
        ))
        ..add(_ref.listen<DateTime Function()>(
          listingsClockProvider,
          (DateTime Function()? _, DateTime Function() _) => _reclock(link),
        ));
      _follow(link);
      unawaited(_connect(link));
    }));
  }

  /// The page closed.
  void close(String listingId) {
    final _Link? link = _links.remove(listingId);
    if (link == null) return;
    link.dispose();
    // Changing a provider may not happen while the page is being torn down: so just after. (Unless the page opened
    // another link meanwhile, whose own word stands.)
    unawaited(Future<void>.microtask(() {
      if (!_disposed && !_links.containsKey(listingId)) _say(listingId, null);
    }));
  }

  void dispose() {
    _disposed = true;
    for (final _Link link in _links.values) {
      link.dispose();
    }
    _links.clear();
  }

  bool _isOpen(_Link link) => !_disposed && _links[link.listingId] == link;

  void _say(String listingId, LiveTrouble? trouble) =>
      _ref.read(auctionLinkTroublesProvider.notifier).set(listingId, trouble);

  /// The link is back, or it is no longer needed: nothing is held against it, and the page says nothing about it.
  void _clear(_Link link) {
    link.count.returned();
    _say(link.listingId, null);
  }

  /// The copy the app shows, or null when it is gone or belongs to a newer auction on the same listing (then
  /// [auctionLiveProvider] is about to close this link).
  Auction? _held(_Link link) {
    final Auction? held = _ref.read(listingByIdProvider(link.listingId))?.auction;
    return held?.id == link.auctionId ? held : null;
  }

  void _apply(_Link link, Auction auction, {required AuctionSource from}) {
    if (_held(link) != null) _store.applyAuction(link.listingId, auction, from: from);
  }

  // ─── The stream ─────────────────────────────────────────────────────────────

  Future<void> _connect(_Link link) async {
    if (!_isOpen(link)) return;
    // The stream first, the read second: a bid saved between the two then arrives on the stream.
    link.stream = _api.watch(link.auctionId).listen(
          (Auction event) => _arrived(link, event),
          onError: (Object error) => error is AuctionWatchRefused
              ? _finishAndReadListing(link)
              : _dropped(link, forSignIn: isSignInRefusal(error)),
          onDone: () => _dropped(link),
          cancelOnError: true,
        );
    final Auction? now = await _api.auction(link.auctionId);
    if (now == null || !_isOpen(link)) return;
    // An ordinary call got through. While the stream has not failed this time, its first event may be on its way, so
    // what the page says waits for one or the other.
    link.count.callSucceeded();
    if (link.stream == null) _say(link.listingId, link.count.trouble);
    _apply(link, now, from: AuctionSource.full);
    _follow(link);
  }

  void _arrived(_Link link, Auction event) {
    if (!_isOpen(link)) return;
    _clear(link);
    // The close's own event: LCM has stored the end, so the result is asked for again at once.
    if (event.state == AuctionState.ended) link.endSeen = false;
    _apply(link, event, from: AuctionSource.event);
    if (event.state == AuctionState.canceled) {
      _finishAndReadListing(link);
    } else {
      _follow(link);
    }
  }

  /// The stream ended or failed: the page says so, and the link connects again after a wait that grows. [forSignIn]:
  /// LCM refused it because the student's sign-in ran out.
  void _dropped(_Link link, {bool forSignIn = false}) {
    if (!_isOpen(link) || link.stream == null) return;
    unawaited(link.stream?.cancel());
    link.stream = null;
    final Duration wait = reconnectWaits[min(link.count.failures, reconnectWaits.length - 1)];
    forSignIn ? link.count.refusedForSignIn() : link.count.failed();
    _say(link.listingId, link.count.trouble);
    link.retry?.cancel();
    link.retry = Timer(wait, () => unawaited(_connect(link)));
  }

  /// The auction was canceled, or LCM refuses to follow it (the listing was taken down, the auction is gone, or the
  /// student changed college). Either way asking about the auction again would only be refused: the link stops for
  /// good, and the LISTING is read once. The page then shows it as it now is.
  void _finishAndReadListing(_Link link) {
    if (!_isOpen(link) || link.follows.isEmpty) return;
    link.dispose();
    _clear(link);
    unawaited(_store.load(link.listingId));
  }

  // ─── The end ────────────────────────────────────────────────────────────────

  /// Does what the copy held now asks for: stops when it has the result, asks for the result when it has ended, and
  /// otherwise counts down to its end.
  void _follow(_Link link) {
    if (!_isOpen(link) || link.follows.isEmpty) return;
    final Auction? held = _held(link);
    if (held == null) return;
    if (held.state == AuctionState.canceled) {
      _finishAndReadListing(link);
      return;
    }
    if (held.recorded) {
      link
        ..stopListening()
        ..endSeen = false; // an older answer that arrives late can still say "not recorded": it is asked again then
      _clear(link);
      return;
    }
    if (held.state == AuctionState.ended) {
      link.countdown?.cancel();
      if (!link.endSeen) _askForResult(link);
      return;
    }
    if (held.endsAt == link.countedTo) return;
    link.countedTo = held.endsAt;
    link.countdown?.cancel();
    // The end moved, so reads that were waiting for the old one's result stop.
    link.nextRead?.cancel();
    link.asking += 1;
    link.endSeen = false;
    final Duration left = held.endsAt.difference(_ref.read(listingsClockProvider)());
    if (left <= Duration.zero) {
      _askForResult(link);
    } else {
      link.countdown = Timer(left, () => _askForResult(link));
    }
  }

  /// The app learned how far the server's clock is ahead: a countdown still running is set again by it.
  void _reclock(_Link link) {
    final DateTime? end = link.countedTo;
    if (end == null) return;
    final bool running = link.countdown?.isActive ?? false;
    if (!running && !end.isAfter(_ref.read(listingsClockProvider)())) return;
    link.countedTo = null;
    _follow(link);
  }

  /// Reads the auction now, and while LCM has not stored its end, twice more ([_resultWaits]).
  void _askForResult(_Link link) {
    if (!_isOpen(link)) return;
    link.endSeen = true;
    link.nextRead?.cancel();
    link.asking += 1;
    unawaited(_readResult(link, round: link.asking, step: 0, answered: false));
  }

  Future<void> _readResult(_Link link, {required int round, required int step, required bool answered}) async {
    final Auction? now = await _api.auction(link.auctionId);
    if (!_isOpen(link)) return;
    if (now != null) _apply(link, now, from: AuctionSource.full);
    // A read that brought the result, or a new end time, ends the round.
    _follow(link);
    if (!_isOpen(link) || round != link.asking) return;
    final bool heard = answered || now != null;
    if (step + 1 < _resultWaits.length) {
      link.nextRead = Timer(
        _resultWaits[step + 1],
        () => unawaited(_readResult(link, round: round, step: step + 1, answered: heard)),
      );
      return;
    }
    // Three times nothing: a refusal and a lost request look alike here, and a refusal means the listing was taken
    // down meanwhile. The listing's own read tells the two apart.
    if (!heard) unawaited(_store.load(link.listingId));
  }
}

/// The signed-in student's [AuctionWatch]. A different student signing in gets a new one: the old one's streams and
/// timers are closed first.
final Provider<AuctionWatch> auctionWatchProvider = Provider<AuctionWatch>((Ref ref) {
  ref.watch(signedInStudentIdProvider);
  final AuctionWatch watch = AuctionWatch(ref);
  ref.onDispose(watch.dispose);
  return watch;
});
