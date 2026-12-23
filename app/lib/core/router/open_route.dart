// Opening an address that came from data (a notice, a banner, a chat's subject chip): a tab's own address is GONE
// to, every other address is pushed over the page in front.
//
// Why: pushing a tab's address (Home, the Bounty Board, ...) on top of another page put a second copy of the tabs on
// the page stack. Flutter's navigator then holds two pages with one key; on the iPhone simulator the app stopped
// answering (Back, the tab bar and swipes did nothing until it was killed), found 2026-12-21 after a tap on a meal
// notice that opens Home. test/features/notifications/notice_to_tab_test.dart holds it.
import 'package:go_router/go_router.dart';

import 'route_paths.dart';

/// The five tabs' own addresses.
const Set<String> tabAddresses = <String>{
  RoutePaths.home,
  RoutePaths.services,
  RoutePaths.bounties,
  RoutePaths.chats,
  RoutePaths.bookmarks,
};

/// True when [route] (with or without "?...") is one of the tabs' own addresses.
bool isTabAddress(String route) => tabAddresses.contains(Uri.parse(route).path);

/// Opens [route] with [router]: goes to a tab's own address (the pages over the tabs close), pushes any other.
void openRoute(GoRouter router, String route) {
  if (route.isEmpty) return;
  if (isTabAddress(route)) {
    router.go(route);
  } else {
    // Not awaited: a push's future ends only when the page is closed again.
    // ignore: discarded_futures
    router.push(route);
  }
}
