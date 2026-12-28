// The practice dashboard's way to the PRACTICE copy's majors, as an interface the dashboard owns.
//
// The list itself belongs to the accounts (features/auth/data/demo_major_store.dart), which the dashboard may read. How
// many listings carry a major it may not: listings are another world (AGENTS.md rule 7). So the router
// (core/router/app_router.dart), the one file allowed to reach both, hands the demo stand-in the list with its counts,
// as it does for the categories (category_port.dart).
import '../../auth/data/demo_major_store.dart';
import 'admin_models.dart';

abstract interface class DemoMajorPort {
  /// The list, to change it. It answers in the server's sentences.
  DemoMajorStore get list;

  /// Every major in order, retired ones included, with how many students and listings have it. [deleted] are the ids
  /// of the students the practice dashboard deleted, who are not counted.
  List<MajorRow> rows({required Set<String> deleted});
}
