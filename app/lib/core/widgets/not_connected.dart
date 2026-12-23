// What the SERVER build shows in place of a part of LCM whose server side is not connected yet.
//
// The demo build runs every tab on made-up data kept on the phone. The server build shows real listings and real
// chats, so a page still running on made-up data would pass that data off as real. Until its server part exists, such
// a page says so plainly, here. Each one goes away as its feature is wired.
//
// What is left (2026-12-16): nothing. Both corkboard tabs are connected (Services on 2026-12-15 morning, the Bounty
// Board that evening), and the bell's list on 2026-12-16, so the page-shaped version it used is gone too;
// [NotConnectedTab] is the plain whole-tab version, kept for the next tab that needs it.
import 'package:flutter/widgets.dart';

import 'empty_state.dart';
import 'tab_page.dart';

/// The sentence every such page uses, so they all read the same.
String notConnectedMessage(String what) =>
    'This is LCM running on its real server, and the server part for $what is still being built. Nothing shown '
    'here would be real yet, so nothing is shown.';

/// A whole tab: "Bookmarks are not connected yet".
class NotConnectedTab extends StatelessWidget {
  const NotConnectedTab({required this.title, required this.what, required this.icon, super.key});

  /// "Bookmarks are not connected yet".
  final String title;

  /// What the sentence names: "bookmarks".
  final String what;
  final IconData icon;

  @override
  Widget build(BuildContext context) => TabPage(
        slivers: <Widget>[
          TabPageCentre(child: EmptyState(icon: icon, title: title, message: notConnectedMessage(what))),
        ],
      );
}
