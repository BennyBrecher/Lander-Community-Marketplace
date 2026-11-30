// What the SERVER build shows in place of a part of LCM whose server side is not connected yet.
//
// The demo build runs every tab on made-up data kept on the phone. The server build shows real listings and real
// chats, so a tab still running on made-up data would pass that data off as real. Until its server part exists, such
// a tab says so plainly, here. Each one goes away as its feature is wired.
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import 'empty_state.dart';
import 'pushed_page.dart';
import 'tab_page.dart';

/// The sentence every such page uses, so they all read the same.
String notConnectedMessage(String what) =>
    'This is LCM running on its real server, and the server part for $what is still being built. Nothing shown '
    'here would be real yet, so nothing is shown.';

/// A whole tab: "Services are not connected yet".
class NotConnectedTab extends StatelessWidget {
  const NotConnectedTab({required this.title, required this.what, required this.icon, super.key});

  /// "Services are not connected yet".
  final String title;

  /// What the sentence names: "services", "the Bounty Board", "bookmarks".
  final String what;
  final IconData icon;

  @override
  Widget build(BuildContext context) => TabPage(
        slivers: <Widget>[
          TabPageCentre(child: EmptyState(icon: icon, title: title, message: notConnectedMessage(what))),
        ],
      );
}

/// A page that slides in over the tabs: the bell's list.
class NotConnectedPage extends StatelessWidget {
  const NotConnectedPage({required this.pageTitle, required this.title, required this.what, required this.icon, super.key});

  /// The words in the page's header: "Notifications".
  final String pageTitle;
  final String title;
  final String what;
  final IconData icon;

  @override
  Widget build(BuildContext context) => PushedPage(
        title: pageTitle,
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpace.s56),
              child: EmptyState(icon: icon, title: title, message: notConnectedMessage(what)),
            ),
          ),
        ],
      );
}
