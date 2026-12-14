// Where Looking For posts come from: the interface both builds fill in, and the server build's empty stand-in.
//
// The demo build reads the made-up posts of demo_bounties.dart. Looking For has no server half yet, so the server
// build reads none at all (the Bounty Board shows its "Not connected yet" note). bounties_providers.dart picks one
// through the compile-time usesServer, so the compiler leaves the made-up posts out of the server build.
import 'bounty.dart';

abstract interface class BountiesRepository {
  /// Every post of every college in every status.
  List<Bounty> all();
}

/// The server build's stand-in until Looking For posts have a server half: no posts.
class NotConnectedBountiesRepository implements BountiesRepository {
  const NotConnectedBountiesRepository();

  @override
  List<Bounty> all() => const <Bounty>[];
}
