// Leaving a page that may be the only one open.
//
// On a phone a pushed page always has the page it was opened from underneath it. In a browser it may not: a
// refreshed tab, or a link opened directly, shows that one page alone. "Go back" then had nothing to go back to,
// so Back, Close and Cancel did nothing, and a form that closed itself after saving left a blank screen.
//
// Since 2026-12-15 the browser's address is the page in front's own (app_router.dart), so a reload on ANY page opened
// over another lands here: that page, alone. Its Back then goes to the part of LCM the page belongs to
// ([backFrom]), not always to Home.
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'route_paths.dart';

/// Where Back goes from the page at [path] (an address without its "?...") when no page is under it: the page it
/// hangs from, or its tab. The ratings about you hang from Account; a service's page belongs to the Service Hub, a
/// Looking For post to the Bounty Board, a conversation to Chat Archives. Everything else goes Home: a listing, a row
/// opened in full, Account, Settings, Notifications, and every FORM (new or edit, a listing's, a service's, a
/// request's, settling one), as a form opened alone always has: it is left from where the student started it.
String backFrom(String path) {
  if (path.startsWith('${RoutePaths.account}/')) return RoutePaths.account;
  if (path.startsWith('${RoutePaths.chats}/')) return RoutePaths.chats;
  final List<String> parts = Uri.parse(path).pathSegments;
  // "/service/<id>" and "/bounty/<id>" exactly: "/service/new", "/service/<id>/edit", "/bounty/<id>/settle" are forms.
  final bool form = parts.length != 2 || parts[1] == 'new';
  if (!form && parts.first == 'service') return RoutePaths.services;
  if (!form && parts.first == 'bounty') return RoutePaths.bounties;
  return RoutePaths.home;
}

/// Goes back to the page underneath. When this page is the only one open, goes to [orElse] instead, or, when the
/// page names none, to where its address says it belongs ([backFrom]), so the button always does something.
void leavePage(BuildContext context, {String? orElse}) {
  final NavigatorState navigator = Navigator.of(context);
  if (navigator.canPop()) {
    navigator.pop();
  } else {
    final GoRouter router = GoRouter.of(context);
    // The only page open: the stack's address is this page's.
    router.go(orElse ?? backFrom(router.routerDelegate.currentConfiguration.uri.path));
  }
}
