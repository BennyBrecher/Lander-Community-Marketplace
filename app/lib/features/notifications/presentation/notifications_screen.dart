// The bell's list: every notification the signed-in student was sent, newest first (SRS 3.3, 3.5; slice 4). Spec
// 4.14, added by the SRS on 2026-10-25. It slides in over the tabs from the bell beside the gear.
//
// Each row says what happened in words (who wrote, who bookmarked what, which service was reviewed), when, and
// whether it is new; tapping it opens what it is about and marks it read. "Mark all as read" clears the bell's count.
// The list keeps everything, also the kinds switched off in Settings (those only lose their banner and count).
//
// In the students' laptop frame it is a list of a width a line reads well at, starting at the room's left edge, as
// every page does (the review of 2026-12-15, item 4, moved it there from the middle of the room). The list's
// own heading line holds its name ("NEWEST FIRST") at the list's left edge and "Mark all as read" at its right edge,
// a button as wide as its words: the action sits on the list it acts on, and both line up with the box under them
// (the line keeps its height when the button goes, so the list does not jump up under the mouse that pressed it).
// Each row is one target for the mouse (it tints under it, and Tab and Enter reach it); and what is new is marked
// three ways: its icon on the blue tile, its first line in bold with the word "New" before its age, and a blue dot
// at the row's end.
//
// In the server build the list is LCM's server's (features/notifications/data/server_notifications.dart): it is asked
// for again each time this page opens, it says "Loading your notifications…" until the first answer, and "did not
// load" with "Try again" when that answer did not come (a refresh that fails later keeps the list as it is). Older
// notifications come as the student scrolls to the end. Opening one, and "Mark all as read", show at once; when the
// server refuses, the change is put back and a toast says so. A notification with no page (an auction that is no
// longer on LCM) opens nothing.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import '../data/app_notification.dart';
import '../data/notifications_repository.dart';
import '../data/rating_notifications.dart';
import '../data/server_notifications.dart';
import '../../../core/router/open_route.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({this.askAgainWhen, super.key});

  /// Something whose change can re-word a notice on the list, handed in by the router because this feature may not
  /// name it (AGENTS.md rule 7): the meals as they stand. A notice about a meal says where the meal stands NOW
  /// ("· another student claimed it"); in the server build those words come with the list, so while the list is open
  /// a change asks for it again.
  final ProviderListenable<Object?>? askAgainWhen;

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // The server build asks for the newest page each time the list opens.
    if (usesServer) unawaited(Future<void>.microtask(() => ref.read(serverNotificationsProvider.notifier).refresh()));
  }

  @override
  Widget build(BuildContext context) {
    final ProviderListenable<Object?>? askAgainWhen = widget.askAgainWhen;
    if (usesServer && askAgainWhen != null) {
      ref.listen<Object?>(
        askAgainWhen,
        (_, _) => unawaited(ref.read(serverNotificationsProvider.notifier).refresh()),
      );
    }
    final List<AppNotification> notes = ref.watch(myNotificationsProvider);
    // In the server build the count also covers unread notifications on pages not fetched yet.
    final bool anyNew = notes.any((AppNotification n) => !n.read) || ref.watch(unreadNotificationCountProvider) > 0;
    final DateTime now = ref.watch(demoClockProvider)();
    final bool desk = StudentDesk.of(context);
    final ServerNotificationsState? server = usesServer ? ref.watch(serverNotificationsProvider) : null;

    void readAll() {
      final Account? me = ref.read(currentAccountProvider);
      if (me == null) return;
      playHaptic(ref, Haptic.selection);
      if (!usesServer) {
        ref.read(notificationsStoreProvider.notifier).markAllRead(me.id);
        return;
      }
      unawaited(() async {
        final Outcome outcome = await ref.read(serverNotificationsProvider.notifier).markAllRead();
        if (outcome is! Succeeded && context.mounted) _sayNotMarked(context, outcome);
      }());
    }

    // The server build's two states before there is a list: waiting for the first answer, and that answer not come.
    final Widget? notYet = switch (server) {
      ServerNotificationsState(loaded: false, :final Failed failure) => EmptyState(
          key: const Key('notifications-failed'),
          icon: AppIcons.notifications,
          title: 'Notifications did not load',
          message: failure.plainSentence,
          actionLabel: 'Try again',
          onAction: () => unawaited(ref.read(serverNotificationsProvider.notifier).refresh()),
        ),
      ServerNotificationsState(loaded: false) => Padding(
          padding: const EdgeInsets.all(AppSpace.s24),
          child: Text(
            'Loading your notifications…',
            key: const Key('notifications-loading'),
            textAlign: TextAlign.center,
            style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
          ),
        ),
      _ => null,
    };

    // The end of the list in the server build while older pages are left: it asks for the next one when the student
    // scrolls to it, and offers "Show more" when that did not come.
    final List<Widget> more = <Widget>[
      if (server != null && server.nextCursor != null)
        SliverList.builder(
          itemCount: 1,
          itemBuilder: (BuildContext context, int _) => _MoreRow(
            cursor: server.nextCursor!,
            loading: server.loadingMore,
            failed: server.moreFailed,
            onMore: () => unawaited(ref.read(serverNotificationsProvider.notifier).loadMore()),
          ),
        ),
    ];

    const EmptyState nothing = EmptyState(
      key: Key('notifications-empty'),
      icon: AppIcons.notifications,
      title: 'No notifications yet',
      message: 'When someone messages you, bookmarks your listing or service, or staff review your service, '
          'it shows here.',
    );

    // The laptop's list. See the top of this file.
    if (desk) {
      return PushedPage(
        title: 'Notifications',
        deskWidth: _deskWidth,
        slivers: <Widget>[
          if (notYet != null)
            SliverFillRemaining(hasScrollBody: false, child: Center(child: notYet))
          else if (notes.isEmpty)
            const SliverFillRemaining(hasScrollBody: false, child: Center(child: nothing))
          else
            SliverToBoxAdapter(
              // The box's own margin is the phone panel's; this makes it the page's, so the box starts at the left
              // edge the title starts at, as Settings' and Account's boxes do.
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter - AppSpace.chromeInset),
                child: DeskGroup(
                  label: 'Newest first',
                  // On the list's own heading line, ending where the list's box ends. With nothing new the line keeps
                  // the button's height.
                  trailing: anyNew
                      ? DeskButton(
                          key: const Key('notifications-read-all'),
                          label: 'Mark all as read',
                          height: AppDesk.rowControl,
                          onTap: readAll,
                        )
                      : const SizedBox(height: AppDesk.rowControl),
                  // The line between two rows starts under their words, past the icon.
                  dividerInset: AppSpace.s16 + AppCards.settingsIconTile + AppSpace.s12,
                  children: <Widget>[
                    for (final AppNotification note in notes) _DeskNotificationRow(note: note, now: now),
                  ],
                ),
              ),
            ),
          if (notYet == null && notes.isNotEmpty) ...more,
        ],
      );
    }

    return PushedPage(
      title: 'Notifications',
      slivers: <Widget>[
        if (notYet != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpace.s56),
              child: notYet,
            ),
          )
        else if (notes.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(top: AppSpace.s56),
              child: nothing,
            ),
          )
        else
          SliverList.list(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text('NEWEST FIRST', style: AppType.kicker),
                      ),
                    ),
                    // With nothing new the button goes but its room stays, so the list does not jump up when it is
                    // pressed.
                    Visibility(
                      visible: anyNew,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: Semantics(
                        button: true,
                        label: 'Mark all as read',
                        excludeSemantics: true,
                        child: GestureDetector(
                          key: anyNew ? const Key('notifications-read-all') : null,
                          behavior: HitTestBehavior.opaque,
                          onTap: readAll,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                            child: Center(
                              widthFactor: 1,
                              child: Text(
                                'Mark all as read',
                                style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.chromeInset),
                child: ClipRSuperellipse(
                  borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
                  child: ColoredBox(
                    color: AppColors.surface,
                    child: Column(
                      children: <Widget>[
                        for (int i = 0; i < notes.length; i++) ...<Widget>[
                          if (i > 0)
                            const Padding(
                              padding: EdgeInsets.only(left: AppSpace.s16 + AppCards.settingsIconTile + AppSpace.s12),
                              child: SizedBox(
                                height: 1,
                                width: double.infinity,
                                child: ColoredBox(color: AppColors.separator),
                              ),
                            ),
                          _NotificationRow(note: notes[i], now: now),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        if (notYet == null && notes.isNotEmpty) ...more,
      ],
    );
  }

  /// The laptop's list: as wide as a line reads well at, with the page's own margins.
  static const double _deskWidth = AppDesk.readingWidth + 2 * AppSpace.gutter;
}

/// Opens what [note] is about and marks it read (on the server, in the server build: shown at once, and put back with
/// a toast if the server refuses). A notification with no page (its auction is no longer on LCM) opens nothing.
void openNotification(BuildContext context, WidgetRef ref, AppNotification note) {
  playHaptic(ref, Haptic.selection);
  if (usesServer) {
    final ServerNotifications server = ref.read(serverNotificationsProvider.notifier);
    unawaited(() async {
      final Outcome outcome = await server.markRead(note.id);
      if (outcome is! Succeeded && context.mounted) _sayNotMarked(context, outcome);
    }());
  } else {
    ref.read(notificationsStoreProvider.notifier).markRead(note.id);
  }
  // A tab's own address is gone to, never pushed (core/router/open_route.dart).
  if (note.route.isNotEmpty) openRoute(GoRouter.of(context), note.route);
}

/// The toast when the server refused to mark a notification (or all of them) read.
void _sayNotMarked(BuildContext context, Outcome outcome) => showLcmToast(
      context,
      message: notMarkedWords(outcome),
      bottomGap: toastGapWithoutTabBar,
    );

/// What that toast says.
String notMarkedWords(Outcome outcome) => switch (outcome) {
      Failed(:final String plainSentence) => 'Not marked as read. $plainSentence',
      _ => 'Not marked as read. Try again in a moment.',
    };

/// The end of the server build's list while older notifications are left: asks for them as soon as it is built (the
/// student scrolled to it), says "Loading…" meanwhile, and offers "Show more" when they did not come.
class _MoreRow extends StatefulWidget {
  const _MoreRow({required this.cursor, required this.loading, required this.failed, required this.onMore});

  /// Where the next page starts: a new one (the last page came and there is another) asks again.
  final String cursor;
  final bool loading;
  final bool failed;
  final VoidCallback onMore;

  @override
  State<_MoreRow> createState() => _MoreRowState();
}

class _MoreRowState extends State<_MoreRow> {
  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(_MoreRow old) {
    super.didUpdateWidget(old);
    if (old.cursor != widget.cursor) _ask();
  }

  void _ask() {
    if (widget.loading || widget.failed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onMore();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool offer = widget.failed && !widget.loading;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter, vertical: AppSpace.s8),
      child: Center(
        child: offer
            ? Semantics(
                button: true,
                label: 'Show more',
                excludeSemantics: true,
                child: GestureDetector(
                  key: const Key('notifications-more'),
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onMore,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        'Show more',
                        style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright),
                      ),
                    ),
                  ),
                ),
              )
            : ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    'Loading…',
                    key: const Key('notifications-loading-more'),
                    style: AppType.footnote.copyWith(color: AppColors.inkSecondary),
                  ),
                ),
              ),
      ),
    );
  }
}

/// How long ago [at] was, in words: "just now", "5 minutes ago", "2 hours ago", "3 days ago".
String notificationAge(DateTime at, DateTime now) {
  final Duration ago = now.difference(at);
  String plural(int n, String unit) => n == 1 ? '1 $unit ago' : '$n ${unit}s ago';
  if (ago.inMinutes < 1) return 'just now';
  if (ago.inHours < 1) return plural(ago.inMinutes, 'minute');
  if (ago.inDays < 1) return plural(ago.inHours, 'hour');
  return plural(ago.inDays, 'day');
}

/// The height of [title] in the heavier weight of a new notification's title, wrapped at [width].
double _heavyTitleHeight(BuildContext context, String title, double width) {
  final TextPainter painter = TextPainter(
    text: TextSpan(text: title, style: DefaultTextStyle.of(context).style.merge(AppType.headline)),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout(maxWidth: width);
  final double height = painter.height;
  painter.dispose();
  return height;
}

class _NotificationRow extends ConsumerWidget {
  const _NotificationRow({required this.note, required this.now});

  final AppNotification note;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String age = notificationAge(note.at, now);
    return Semantics(
      button: true,
      // No "." added after a part that already ends a sentence: a title or body may end in "." or "?" (round 4 R14).
      label: spokenJoin(<String>[if (!note.read) 'New', note.title, note.body, age], closed: true),
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('notification-${note.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => openNotification(context, ref, note),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // The kind's icon in the small grey tile Settings uses, so the bell's list and the switches match.
              Container(
                width: AppCards.settingsIconTile,
                height: AppCards.settingsIconTile,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceSunken,
                  borderRadius: BorderRadius.all(Radius.circular(AppCards.settingsIconTileRadius)),
                ),
                child: Icon(note.kind.icon, size: AppMetrics.discIcon, color: AppColors.inkSecondary),
              ),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Read, the title is drawn lighter but given the height it takes in the heavier weight it had
                    // while new, so marking it read never moves the rows under it.
                    LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints space) => ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: note.read ? _heavyTitleHeight(context, note.title, space.maxWidth) : 0,
                        ),
                        child: Text(
                          note.title,
                          style: note.read ? AppType.body : AppType.headline,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    // Two lines at most, but for a kind whose words must be read whole (staff's reason for removing
                    // a rating).
                    Text(
                      showsWholeBody(note) ? keepLastTwo(note.body) : note.body,
                      maxLines: showsWholeBody(note) ? null : 2,
                      overflow: showsWholeBody(note) ? null : TextOverflow.ellipsis,
                      style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Text(note.read ? age : 'New · $age', style: AppType.footnote),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              // The dot says "new" to the eye; the words "New ·" say it too, so colour is not the only signal. Its room
              // is kept once read, so the words wrap the same either way.
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s8),
                child: SizedBox.square(
                  dimension: AppSpace.s8,
                  child: note.read
                      ? null
                      : const DecoratedBox(
                          decoration: ShapeDecoration(color: AppColors.brandBlue, shape: CircleBorder()),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One notification in the laptop's list: the whole row opens what it is about and marks it read, as on the phone.
class _DeskNotificationRow extends ConsumerWidget {
  const _DeskNotificationRow({required this.note, required this.now});

  final AppNotification note;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String age = notificationAge(note.at, now);
    final bool unread = !note.read;
    return DeskGroupRow(
      key: Key('notification-${note.id}'),
      // As on the phone: a body that ends its own sentence ("This trade was canceled.") gets no second full stop.
      semantics: spokenJoin(<String>[if (unread) 'New', note.title, note.body, age], closed: true),
      onTap: () => openNotification(context, ref, note),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: AppCards.settingsIconTile,
            height: AppCards.settingsIconTile,
            decoration: BoxDecoration(
              color: unread ? AppColors.emblemFill : AppColors.surfaceSunken,
              borderRadius: const BorderRadius.all(Radius.circular(AppCards.settingsIconTileRadius)),
            ),
            child: Icon(
              note.kind.icon,
              size: AppMetrics.discIcon,
              color: unread ? AppColors.brandBlue : AppColors.inkSecondary,
            ),
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(note.title, style: unread ? AppType.subheadStrong : AppType.subhead),
                const SizedBox(height: AppSpace.s2),
                // Two lines at most, but for a kind whose words must be read whole (staff's reason for removing a
                // rating).
                Text(
                  showsWholeBody(note) ? keepLastTwo(note.body) : note.body,
                  maxLines: showsWholeBody(note) ? null : 2,
                  overflow: showsWholeBody(note) ? null : TextOverflow.ellipsis,
                  style: AppType.footnote.copyWith(color: AppColors.inkSecondary),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(unread ? 'New · $age' : age, style: unread ? AppType.footnoteStrong : AppType.footnote),
              ],
            ),
          ),
          if (unread) ...<Widget>[
            const SizedBox(width: AppSpace.s12),
            // The dot says "new" to the eye; the bold line and the word "New" say it too, so colour is not the only
            // signal.
            const SizedBox(
              height: AppCards.settingsIconTile,
              child: Center(
                child: SizedBox.square(
                  key: Key('notification-new-dot'),
                  dimension: AppSpace.s8,
                  child: DecoratedBox(decoration: ShapeDecoration(color: AppColors.brandBlue, shape: CircleBorder())),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
