// The practice dashboard's way to the DEMO build's ratings, as an interface the dashboard owns (the same way
// category_port.dart reaches the demo categories).
//
// Why it is needed: the demo build keeps a service's ratings in the businesses world
// (features/businesses/data/demo_service_ratings.dart) and a person's with the accounts (features/auth/data/
// ratings.dart), because the flyer, the cards, the business dashboard and the Account page read them there. The
// dashboard is a FRAME and may not import a world (AGENTS.md rule 7). So the dashboard says here what it needs, and
// the router (core/router/app_router.dart), the one file allowed to reach both, hands the demo stand-in something
// that does it with the real stores. Removing a rating on the practice dashboard therefore takes it off the
// practice flyer at once, and tells its writer.
//
// The spotlight's rule travels the same way: the practice Rules page changes it, and the Service Hub (in the
// businesses world) follows it.
import 'admin_models.dart';

abstract interface class DemoRatingsPort {
  /// Every rating of a service or a person kept in the demo build, removed ones included, with who wrote each.
  List<RatingRow> rows();

  /// Staff remove the rating [id] with [reason]; [byUsername] is who did. Its writer is told.
  void remove(String id, {required String reason, required String byUsername});

  /// Staff put the removed rating [id] back as it was.
  void restore(String id);

  /// Staff keep the reported rating [id] as it is; its report is cleared.
  void keep(String id);

  /// The Rules page's "Ratings for the spotlight" is now [value].
  void spotlightRuleChanged(int value);
}
