// What the SERVER build shows in place of a part of LCM whose server side is not connected yet.
//
// The demo build runs every tab on made-up data kept on the phone. The server build shows real listings and real
// chats, so a tab still running on made-up data would pass that data off as real. Until its server part exists, such
// a tab says so plainly, here. Each one goes away as its feature is wired.
//
// Two are left. The Bounty Board says it ON its board: the wall, the frame and the cork are the design, not data, so
// they stay, with nothing pinned up but one note ([NotConnectedBoard]). The bell's list says it on a plain page
// ([NotConnectedPage]). [NotConnectedTab] is the plain whole-tab version, kept for the next tab that needs it.
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import 'corkboard/empty_corkboard.dart';
import 'empty_state.dart';
import 'pushed_page.dart';
import 'tab_page.dart';

/// The sentence every such page uses, so they all read the same.
String notConnectedMessage(String what) =>
    'This is LCM running on its real server, and the server part for $what is still being built. Nothing shown '
    'here would be real yet, so nothing is shown.';

/// The same sentence, cut down to fit a note pinned to a corkboard. The note's title already says "Not connected
/// yet", so this keeps the two facts that matter: the server part is still being built, and nothing is pinned up
/// because nothing would be real.
String notConnectedNote(String what) =>
    'The server part for $what is still being built. Nothing here would be real yet, so nothing is pinned up.';

/// The title on a corkboard's note. The line of capitals above it names the board.
const String notConnectedNoteTitle = 'Not connected yet';

/// A whole CORKBOARD tab (the Bounty Board): the tab's own wall, frame and cork, bare, with one pinned note that
/// says the board is not connected yet. No chips, no masthead and nothing made up: this widget reads no data at all.
class NotConnectedBoard extends StatelessWidget {
  const NotConnectedBoard({required this.board, required this.what, super.key});

  /// The board's name as its masthead writes it, in capitals: "THE BOUNTY BOARD".
  final String board;

  /// What the sentence names: "Looking For requests".
  final String what;

  @override
  Widget build(BuildContext context) =>
      EmptyCorkboardTab(kicker: board, title: notConnectedNoteTitle, message: notConnectedNote(what));
}

/// A whole tab, on a plain page.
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
              // In a laptop's window the sentence keeps to a width it reads well at.
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppDesk.dialogWidth),
                  child: EmptyState(icon: icon, title: title, message: notConnectedMessage(what)),
                ),
              ),
            ),
          ),
        ],
      );
}
