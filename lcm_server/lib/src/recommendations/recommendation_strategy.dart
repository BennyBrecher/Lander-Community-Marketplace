// The one question behind the recommended row on Home: which listings, in what order, for this student (SDD 4.7,
// decision D13). ListingsEndpoint.recommendedListings asks it through this interface, so another way of ranking can
// take the place of InterestStrategy without a change to the call or the app.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

abstract interface class RecommendationStrategy {
  /// At most [limit] listings [caller] may see and buy, best first, worked out anew on each call. Never one of
  /// their own, and never the same one twice.
  Future<RecommendedListings> rank(
    Session session, {
    required Student caller,
    required int limit,
  });
}
