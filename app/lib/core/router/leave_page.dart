// Leaving a page that may be the only one open.
//
// On a phone a pushed page always has the page it was opened from underneath it. In a browser it may not: a
// refreshed tab, or a link opened directly, shows that one page alone. "Go back" then had nothing to go back to,
// so Back, Close and Cancel did nothing, and a form that closed itself after saving left a blank screen.
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'route_paths.dart';

/// Goes back to the page underneath. When this page is the only one open, goes to [orElse] instead (Home unless
/// the page names its own tab), so the button always does something.
void leavePage(BuildContext context, {String orElse = RoutePaths.home}) {
  final NavigatorState navigator = Navigator.of(context);
  if (navigator.canPop()) {
    navigator.pop();
  } else {
    GoRouter.of(context).go(orElse);
  }
}
