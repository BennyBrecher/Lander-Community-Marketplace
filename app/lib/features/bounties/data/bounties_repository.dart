// Where Looking For posts come from: the interface both builds fill in.
//
// The demo build reads the made-up posts of demo_bounties.dart. The server build reads the posts fetched from
// Serverpod ([FetchedBountiesRepository], filled by server_bounties.dart). bounties_providers.dart picks one through
// the compile-time usesServer, so the compiler leaves the made-up posts out of the server build.
// [NotConnectedBountiesRepository] is the empty stand-in the server build used before Looking For was connected.
import 'bounty.dart';

abstract interface class BountiesRepository {
  /// Every post of every college in every status.
  List<Bounty> all();
}

/// The posts the server build has fetched (the board's, Account's, and every page opened).
class FetchedBountiesRepository implements BountiesRepository {
  FetchedBountiesRepository(Iterable<Bounty> fetched) : _all = List<Bounty>.unmodifiable(fetched);

  final List<Bounty> _all;

  @override
  List<Bounty> all() => _all;
}

/// The server build's stand-in from before Looking For posts had a server half: no posts.
class NotConnectedBountiesRepository implements BountiesRepository {
  const NotConnectedBountiesRepository();

  @override
  List<Bounty> all() => const <Bounty>[];
}
