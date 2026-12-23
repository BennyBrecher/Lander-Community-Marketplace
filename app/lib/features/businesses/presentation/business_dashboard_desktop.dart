// THE DESKTOP LAYOUT of a student's business dashboard: what a laptop's browser gets, from [AppDesk.from] points
// wide, in place of the phone's pushed page. Laid out for a mouse and a keyboard, in the dashboards' shared frame
// (core/widgets/dashboard/dashboard_desktop_shell.dart):
//
//   ┌────────────┬───────────────────────────────────────────────────────────┐
//   │ LCM        │  Overview                       [Refresh] [Create Service] │
//   │ Business   │  How your services are doing, and what needs you.          │
//   │ dashboard  │  ┌──────┐ ┌──────┐ ┌──────┐ ┌──────┐ ┌──────┐              │
//   │            │  │ tile │ │ tile │ │ tile │ │ tile │ │ tile │              │
//   │ Overview   │  └──────┘ └──────┘ └──────┘ └──────┘ └──────┘              │
//   │ Services   │  ┌─ Needs you ──────┐ ┌─ Your services (a table) ───────┐  │
//   │ Messages 2 │  └──────────────────┘ └─────────────────────────────────┘  │
//   │ Activity   │  ┌─ Last 14 days or all time: three charts ─────────────┐  │
//   │ Back       │  └──────────────────────────────────────────────────────┘  │
//   └────────────┴───────────────────────────────────────────────────────────┘
//
// - OVERVIEW: the five figures as tiles (each but the Rating opens the page it is about), "Needs you" beside a table
//   of the services, three charts (the last 14 days, or all time: a switch) with a menu that picks one service and
//   that service's rating beside it, and the ratings of the service that menu picks (or of every service).
// - SERVICES: one panel per service, side by side, each with everything about it and its buttons.
// - MESSAGES and ACTIVITY: tables.
//
// SAME DATA, SAME ACTIONS as the phone layout: the panels are the phone's own cards drawing themselves for a mouse
// (business_dashboard_cards.dart), and every button calls the same [BizBoard]. What this file adds is only where
// things sit, and the tiles, tables and larger charts a wide window has room for.
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/corkboard/post_card.dart';
import '../../../core/widgets/dashboard/dashboard_all_time.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_shell.dart';
import '../../../core/widgets/dashboard/dashboard_notice.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/rating_line.dart';
import '../../auth/data/ratings.dart';
import '../data/my_business.dart';
import '../data/my_business_words.dart';
import 'business_dashboard_cards.dart';
import 'business_dashboard_ratings.dart';

/// The desktop layout. [board] is the dashboard once it loaded and has a service to show; until then (still asking,
/// could not load, or no service yet) it is null and [instead] is what the page shows.
class BusinessDashboardDesktop extends StatelessWidget {
  const BusinessDashboardDesktop({
    required this.board,
    required this.section,
    required this.onBack,
    this.instead,
    super.key,
  });

  final BizBoard? board;
  final BizSection section;
  final VoidCallback onBack;
  final Widget? instead;

  @override
  Widget build(BuildContext context) {
    final BizBoard? board = this.board;
    final bool wideRail = deskRailIsWide(context);
    Widget who(DashWhoPlace place) => DashWho(
          icon: AppIcons.businessOwner,
          words: myBusinessWhoWords(board!.business),
          scope: myBusinessScopeWords,
          place: place,
        );
    return DeskShell(
      rail: DeskRail(
        title: myBusinessTitle,
        wide: wideRail,
        who: board == null ? null : who(DashWhoPlace.rail),
        pages: <DeskRailEntry>[
          if (board != null)
            for (final BizSection s in BizSection.values)
              DeskRailEntry(
                key: Key('biz-nav-${s.name}'),
                icon: s.icon,
                label: s.label,
                selected: s == section,
                // The chats waiting for an answer, beside Messages.
                count: s == BizSection.messages ? board.business.awaitingReply : null,
                countKey: const Key('biz-nav-messages-count'),
                onTap: () => board.onGo(s),
              ),
        ],
        links: <DeskRailEntry>[
          DeskRailEntry(key: const Key('page-back'), icon: AppIcons.back, label: 'Back to LCM', onTap: onBack),
        ],
      ),
      // With the rail down to icons, who is looking is said across the top of the page instead.
      top: board != null && !wideRail ? who(DashWhoPlace.top) : null,
      page: board == null
          ? DeskShell.instead(instead)
          // Its key is the section's, so going to another page starts that page afresh.
          : KeyedSubtree(
              key: ValueKey<BizSection>(section),
              child: switch (section) {
                BizSection.overview => _OverviewPage(board: board),
                BizSection.services => _ServicesPage(board: board),
                BizSection.messages => _MessagesPage(board: board),
                BizSection.activity => _ActivityPage(board: board),
              },
            ),
    );
  }
}

/// The two buttons every page's header carries: read the dashboard again, and make a new service.
List<Widget> _pageButtons(BizBoard board) => <Widget>[
      DeskButton(key: const Key('biz-refresh'), label: refreshWords, icon: AppIcons.retry, onTap: board.onRefresh),
      DeskButton(
        key: const Key('biz-create'),
        label: createServiceWords,
        icon: AppIcons.createService,
        kind: DeskButtonKind.filled,
        colour: AppColors.brandBlue,
        onTap: board.onCreate,
      ),
    ];

/// A cell of plain words.
Widget _plain(String words) => DeskClip(words, style: DeskClip.plain);

/// A cell of a figure in all, with the last 14 days' count on a quieter line under it, against the column's right
/// edge. The table's toolbar says which is which ([servicesTableNoteWords]), so the cell stays narrow.
Widget _inAllAndRecent(int total, int recent) => DeskEndTwoLines(first: countWords(total), second: countWords(recent));

/// The services table's line under a service's rating: its ratings of the last 14 days, "3 new".
String servicesTableNewRatingsWords(int recent) => '${countWords(recent)} new';

/// From this content width up the Overview's five figure tiles share one row.
const double _tilesInOneRowFrom = 1000;

/// The Rating tile's words under the average: "From 4 students, 3 new in the last 14 days".
String ratingTileWords(RatingSummary rated, int recent) =>
    'From ${plural(rated.count, 'student')}, ${countWords(recent)} new in the last 14 days';

/// The Rating tile's words while nobody rated a service yet.
const String ratingTileUnratedWords = 'Students rate a service after a chat with you about\u00A0it.';

/// What the services table's numbers are, beside its title.
const String servicesTableNoteWords = 'All time, with the last 14 days under each number';

// ─── Overview ─────────────────────────────────────────────────────────────────────────────────────────────────────

class _OverviewPage extends StatelessWidget {
  const _OverviewPage({required this.board});

  final BizBoard board;

  @override
  Widget build(BuildContext context) {
    final MyBusiness b = board.business;
    final int waiting = b.awaitingReply;
    final List<Widget> tiles = <Widget>[
      DeskTile(
        key: const Key('biz-tile-views'),
        label: 'Views',
        icon: AppIcons.figures,
        value: countWords(b.viewsTotal),
        detail: '${countWords(b.views14)} in the last 14 days',
        opens: BizSection.services.label,
        onOpen: () => board.onGo(BizSection.services),
      ),
      DeskTile(
        key: const Key('biz-tile-bookmarks'),
        label: 'Bookmarks',
        icon: AppIcons.savedOff,
        value: countWords(b.bookmarksTotal),
        detail: '${countWords(b.bookmarks14)} in the last 14 days',
        opens: BizSection.services.label,
        onOpen: () => board.onGo(BizSection.services),
      ),
      DeskTile(
        key: const Key('biz-tile-chats'),
        label: 'Chats',
        icon: AppIcons.message,
        value: countWords(b.chatsTotal),
        detail: '${countWords(b.chats14)} new in the last 14 days',
        opens: BizSection.messages.label,
        onOpen: () => board.onGo(BizSection.messages),
      ),
      DeskTile(
        key: const Key('biz-tile-waiting'),
        label: waitingForReplyWords,
        icon: AppIcons.chatsOff,
        value: countWords(waiting),
        detail: waiting == 0 ? 'Every chat is answered' : 'Open Messages to answer',
        opens: BizSection.messages.label,
        onOpen: () => board.onGo(BizSection.messages),
      ),
    ];
    // The services' rating together, as a fifth figure in the row (rules approved 2026-12-14): the average with
    // the app's star, and under it how many students it is from and how many are new. It opens nothing: the ratings
    // are listed under the charts. The one service the charts pick has its own beside the charts' menu.
    final RatingSummary? rated = b.ratingOf(null);
    tiles.add(
      DeskTile(
        key: const Key('biz-tile-rating'),
        label: 'Rating',
        icon: AppIcons.ratingOff,
        value: noRatingsYetShortWords,
        detail: rated == null ? ratingTileUnratedWords : null,
        child: rated == null
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  KeyedSubtree(
                    key: const Key('biz-figure-rating'),
                    child: RatingLine(words: rated.averageWords, spoken: rated.spoken, style: AppType.title3),
                  ),
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    ratingTileWords(rated, b.ratings14Of(null)),
                    key: const Key('biz-figure-rating-recent'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.footnote,
                  ),
                ],
              ),
      ),
    );
    return DeskPage(
      title: BizSection.overview.label,
      sentence: BizSection.overview.sentence,
      actions: _pageButtons(board),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // The five in one row while each has room for its figure and words, a label taking two lines where it
          // needs them ("Waiting for your reply"); three to a row in a narrower window, where each label fits on one.
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              final bool oneRow = box.maxWidth >= _tilesInOneRowFrom;
              return KeyedSubtree(
                key: const Key('biz-tiles'),
                child: DeskGrid(
                  columns: oneRow ? tiles.length : 3,
                  children: <Widget>[
                    for (final Widget tile in tiles)
                      DeskTileLabelLines(lines: oneRow ? 2 : 1, child: tile),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppSpace.s16),
          // "Needs you" beside the services while the table has room for a service's name on two lines; in a
          // narrower window the table goes under it, at the page's full width. Side by side, each is as tall as what
          // it holds: neither is stretched to the other's height.
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              final Widget needs = BizNeedsCard(board: board);
              final Widget table = _ServicesTable(board: board);
              if (box.maxWidth < 1040) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[needs, const SizedBox(height: AppSpace.s16), table],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(flex: 4, child: needs),
                  const SizedBox(width: AppSpace.s16),
                  Expanded(flex: 8, child: table),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpace.s16),
          _ChartsPanel(board: board),
          const SizedBox(height: AppSpace.s16),
          BizRatingsCard(board: board),
        ],
      ),
    );
  }
}

/// The services at a glance, as a table: each with its status, and its views and chats in all with the last 14 days
/// under them.
class _ServicesTable extends StatelessWidget {
  const _ServicesTable({required this.board});

  final BizBoard board;

  @override
  Widget build(BuildContext context) => KeyedSubtree(
        key: const Key('biz-services-list'),
        child: DeskTable<MyService>(
          fill: false,
          rows: board.business.services,
          rowKey: (MyService s) => Key('biz-services-list-${s.id}'),
          above: DeskToolbar(
            count: servicesCountWords(board.business),
            children: <Widget>[
              Text('Your services', style: AppType.subheadStrong),
              Text(servicesTableNoteWords, style: AppType.footnote),
              DeskButton(
                key: const Key('biz-services-list-open'),
                label: 'Open Services',
                height: AppDesk.rowControl,
                onTap: () => board.onGo(BizSection.services),
              ),
            ],
          ),
          columns: <DeskColumn<MyService>>[
            DeskColumn<MyService>(
              label: 'Service',
              flex: 5,
              // A long name takes a second line rather than being cut, at every width the table is beside "Needs you".
              cell: (_, MyService s) => DeskTwoLines(first: s.name, second: s.categoryName, firstLines: 2),
            ),
            DeskColumn<MyService>(
              label: 'Status',
              width: 132,
              cell: (_, MyService s) => statusChip(s, keyPrefix: 'biz-services-list-status'),
            ),
            // Its own rating in all, with the new ones of the last 14 days under it ("3 new"), like the numbers beside
            // it (rules approved 2026-12-14). A service nobody rated says so, with no second line.
            DeskColumn<MyService>(
              label: 'Rating',
              width: 136,
              cell: (_, MyService s) => KeyedSubtree(
                key: Key('biz-services-list-rating-${s.id}'),
                child: DeskTwoLines(
                  first: s.rating?.words ?? noRatingsYetShortWords,
                  second: s.rating == null ? null : servicesTableNewRatingsWords(s.ratings14),
                ),
              ),
            ),
            DeskColumn<MyService>(
              label: 'Views',
              width: 88,
              end: true,
              cell: (_, MyService s) => _inAllAndRecent(s.viewsTotal, s.views14),
            ),
            DeskColumn<MyService>(
              label: 'Chats',
              width: 88,
              end: true,
              cell: (_, MyService s) => _inAllAndRecent(s.chatsTotal, s.chats14),
            ),
          ],
        ),
      );
}

/// The last 14 days, or all time, as three charts side by side, for every service together or for the one the menu
/// picks.
class _ChartsPanel extends StatelessWidget {
  const _ChartsPanel({required this.board});

  final BizBoard board;

  @override
  Widget build(BuildContext context) {
    final List<MyServiceDay> days = board.business.daysOf(board.chartService);
    final List<String> labels = <String>[for (final MyServiceDay d in days) shortDay(d.day)];
    final List<({String title, Key key, List<int> values})> charts = bizCharts(days);
    return KeyedSubtree(
      key: const Key('biz-charts'),
      child: DeskPanel(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        note: chartsNoteWords,
        dividers: false,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s16, bottom: AppSpace.s20),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        chartPeriodWords(board.period).toUpperCase(),
                        key: const Key('biz-charts-period-words'),
                        style: AppType.kicker,
                      ),
                      Text(chartChoiceWords(board), key: const Key('biz-chart-showing'), style: AppType.title3),
                      if (board.charted != null) ...<Widget>[
                        const SizedBox(height: AppSpace.s2),
                        BizPickedRating(board: board),
                      ],
                    ],
                  ),
                ),
                chartPeriodSwitch(board),
                const SizedBox(width: AppSpace.s8),
                DeskMenuButton(
                  key: const Key('biz-chart-menu'),
                  lead: 'Show',
                  label: chartChoiceWords(board),
                  semantics: 'Show the charts of ${chartChoiceWords(board)}. Choose a service.',
                  maxWidth: 320,
                  items: <DeskMenuItem>[
                    DeskMenuItem(
                      key: const Key('biz-chart-all'),
                      label: 'All services',
                      selected: board.charted == null,
                      onTap: () => board.onChartService(null),
                    ),
                    for (final MyService s in chartableServices(board.business))
                      DeskMenuItem(
                        key: Key('biz-chart-of-${s.id}'),
                        label: s.name,
                        selected: board.charted?.id == s.id,
                        onTap: () => board.onChartService(s.id),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (board.period == ActivityPeriod.allTime)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s20),
              child: BizAllTimeCharts(board: board),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (int i = 0; i < charts.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: AppSpace.s40),
                    Expanded(
                      child: DeskBarChart(
                        key: charts[i].key,
                        title: charts[i].title,
                        values: charts[i].values,
                        dayLabels: labels,
                        summary: dashBarsSummary(charts[i].title, charts[i].values),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Services ─────────────────────────────────────────────────────────────────────────────────────────────────────

class _ServicesPage extends StatelessWidget {
  const _ServicesPage({required this.board});

  final BizBoard board;

  @override
  Widget build(BuildContext context) => DeskPage(
        title: BizSection.services.label,
        sentence: BizSection.services.sentence,
        actions: _pageButtons(board),
        // One panel per service: two side by side while each has room for its facts, one in a narrower window.
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) => DeskMasonry(
            columns: box.maxWidth >= 1280 ? 3 : (box.maxWidth >= 820 ? 2 : 1),
            children: <Widget>[
              for (final MyService s in board.business.services) BizServiceCard(service: s, board: board),
            ],
          ),
        ),
      );
}

// ─── Messages ─────────────────────────────────────────────────────────────────────────────────────────────────────

class _MessagesPage extends StatelessWidget {
  const _MessagesPage({required this.board});

  final BizBoard board;

  @override
  Widget build(BuildContext context) {
    final List<MyServiceChat> inbox = board.business.inbox;
    return DeskPage(
      title: BizSection.messages.label,
      sentence: BizSection.messages.sentence,
      actions: _pageButtons(board),
      scrolls: false,
      child: KeyedSubtree(
        key: const Key('biz-inbox'),
        child: DeskTable<MyServiceChat>(
          rows: inbox,
          rowKey: (MyServiceChat c) => Key('biz-chat-${c.conversationId}'),
          above: DeskToolbar(
            count: inboxCountWords(board.business),
            children: <Widget>[Text(inboxNoteWords, style: AppType.footnote)],
          ),
          instead: inbox.isEmpty ? const DashQuiet(noChatsYetWords, key: Key('biz-inbox-empty')) : null,
          columns: <DeskColumn<MyServiceChat>>[
            DeskColumn<MyServiceChat>(
              label: 'Student',
              flex: 3,
              cell: (_, MyServiceChat c) => DeskClip(c.otherName, style: DeskClip.strong),
            ),
            DeskColumn<MyServiceChat>(label: 'About', flex: 4, cell: (_, MyServiceChat c) => _plain(c.serviceName)),
            DeskColumn<MyServiceChat>(
              label: 'Last message',
              width: 132,
              cell: (_, MyServiceChat c) => _plain(agoWords(c.lastMessageAt, board.now)),
            ),
            DeskColumn<MyServiceChat>(label: 'Reply', width: 176, cell: (_, MyServiceChat c) => replyChip(c)),
            DeskColumn<MyServiceChat>(
              label: 'Open',
              width: 124,
              end: true,
              cell: (_, MyServiceChat c) => openChatAction(board, c).asButton(),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Activity ─────────────────────────────────────────────────────────────────────────────────────────────────────

class _ActivityPage extends StatelessWidget {
  const _ActivityPage({required this.board});

  final BizBoard board;

  @override
  Widget build(BuildContext context) {
    final List<MyServiceEvent> events = board.business.events;
    // A table's row needs a key of its own; an event has no id, so its place in the list stands in.
    final List<(int, MyServiceEvent)> rows = <(int, MyServiceEvent)>[
      for (int i = 0; i < events.length; i++) (i, events[i]),
    ];
    return DeskPage(
      title: BizSection.activity.label,
      sentence: BizSection.activity.sentence,
      actions: _pageButtons(board),
      scrolls: false,
      child: KeyedSubtree(
        key: const Key('biz-activity'),
        child: DeskTable<(int, MyServiceEvent)>(
          rows: rows,
          rowKey: ((int, MyServiceEvent) row) => Key('biz-event-${row.$1}'),
          instead: events.isEmpty ? const DashQuiet(noActivityYetWords, key: Key('biz-activity-empty')) : null,
          columns: <DeskColumn<(int, MyServiceEvent)>>[
            DeskColumn<(int, MyServiceEvent)>(
              label: 'Kind',
              width: 132,
              cell: (_, (int, MyServiceEvent) row) => Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(eventIcon(row.$2.kind), size: AppSpace.s16, color: AppColors.inkSecondary),
                  const SizedBox(width: AppSpace.s8),
                  Flexible(child: _plain(eventKindWords(row.$2.kind))),
                ],
              ),
            ),
            DeskColumn<(int, MyServiceEvent)>(
              label: 'What happened',
              flex: 5,
              cell: (_, (int, MyServiceEvent) row) => DeskClip(eventWords(row.$2), style: DeskClip.strong),
            ),
            DeskColumn<(int, MyServiceEvent)>(
              label: 'When',
              width: 132,
              cell: (_, (int, MyServiceEvent) row) => _plain(agoWords(row.$2.at, board.now)),
            ),
            DeskColumn<(int, MyServiceEvent)>(
              label: 'Date',
              width: 176,
              cell: (_, (int, MyServiceEvent) row) => _plain(exactTime(row.$2.at)),
            ),
          ],
        ),
      ),
    );
  }
}
