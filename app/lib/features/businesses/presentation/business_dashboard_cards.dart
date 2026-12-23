// The cards of a student's BUSINESS DASHBOARD: what both of its layouts are built from.
//
// Each card is made of the dashboards' shared pieces (core/widgets/dashboard/), so on a phone it is a card for a
// thumb and inside the desktop layout the SAME card draws itself as a panel for a mouse. A fact or an action
// therefore cannot be on one layout and missing from the other. What each layout adds of its own (the phone's page
// of section chips, the desktop's rail, tiles and tables) is in business_dashboard_screen.dart and
// business_dashboard_desktop.dart.
//
// The words come from data/my_business_words.dart, where a test checks them. Nothing here names a student the data
// does not name, and nothing here invents a figure: every number is one the dashboard's answer holds.
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/dashboard/dashboard_all_time.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/rating_line.dart';
import '../../auth/data/ratings.dart';
import '../data/business.dart';
import '../data/my_business.dart';
import '../data/my_business_words.dart';

/// The words on one of the two buttons that are on every page of the dashboard. The other's, "Create Service", are
/// shared with every other door to that form (core/widgets/corkboard/post_card.dart).
const String refreshWords = 'Refresh';

/// The dashboard's pages. On a phone one shows at a time, chosen from a strip of chips; on the desktop layout each
/// is a page of the rail.
enum BizSection {
  overview('Overview', AppIcons.overview, 'How your services are doing, and what needs you.'),
  services('Services', AppIcons.services, 'Each of your services: where it stands, its figures, and what students see.'),
  messages('Messages', AppIcons.message, 'The chats about your services. Open one to read it and answer.'),
  activity('Activity', AppIcons.recent, 'What happened to your services lately, newest first.');

  const BizSection(this.label, this.icon, this.sentence);

  final String label;
  final IconData icon;

  /// One plain sentence under the page's title on the desktop layout.
  final String sentence;
}

/// Everything a card needs: the dashboard's answer, the time, and what each button does. The screen makes one and
/// hands it to both layouts, so a button does the same thing wherever it is drawn.
@immutable
class BizBoard {
  const BizBoard({
    required this.business,
    required this.now,
    required this.chartService,
    required this.onChartService,
    required this.period,
    required this.onPeriod,
    required this.history,
    required this.onRetryHistory,
    required this.onGo,
    required this.onOpenChat,
    required this.onOpenService,
    required this.onEditService,
    required this.onDeleteService,
    required this.onCreate,
    required this.onRefresh,
  });

  final MyBusiness business;
  final DateTime now;

  /// The service the charts show, or null for all of them together.
  final String? chartService;
  final ValueChanged<String?> onChartService;

  /// The stretch of time the charts show (the last 14 days, or all time), and the switch that changes it.
  final ActivityPeriod period;
  final ValueChanged<ActivityPeriod> onPeriod;

  /// The all-time history of the charted service (or of all of them), once read: null while it is on its way. Only
  /// read, and only shown, while [period] is all time.
  final MyBusinessHistoryAnswer? history;

  /// Asks for the history again, after it could not be read.
  final VoidCallback onRetryHistory;

  /// Shows another page of the dashboard.
  final ValueChanged<BizSection> onGo;
  final ValueChanged<MyServiceChat> onOpenChat;

  /// Opens the service's own page, as students see it.
  final ValueChanged<MyService> onOpenService;
  final ValueChanged<MyService> onEditService;
  final ValueChanged<MyService> onDeleteService;
  final VoidCallback onCreate;
  final VoidCallback onRefresh;

  /// The service the charts show, when [chartService] still names one of the student's.
  MyService? get charted => chartService == null ? null : business.service(chartService!);
}

/// How a service's status chip is coloured: green while it is up, yellow while it waits, grey when it was turned
/// down or is unlisted. The word is always there too.
DashTone toneOfStatus(BusinessStatus status) => switch (status) {
      BusinessStatus.available => DashTone.good,
      BusinessStatus.waiting => DashTone.waiting,
      BusinessStatus.notApproved || BusinessStatus.unlisted => DashTone.quiet,
    };

/// The chip that says where a service stands.
Widget statusChip(MyService service, {String keyPrefix = 'biz-service-status'}) =>
    DashChip(service.status.label, key: Key('$keyPrefix-${service.id}'), tone: toneOfStatus(service.status));

/// The mark on a chat: "Waiting for your reply" in yellow, or a quiet "You replied".
Widget replyChip(MyServiceChat chat, {String keyPrefix = 'biz-chat-reply'}) => DashChip(
      chat.fromOther ? waitingForReplyWords : youRepliedWords,
      key: Key('$keyPrefix-${chat.conversationId}'),
      tone: chat.fromOther ? DashTone.waiting : DashTone.quiet,
    );

/// The three charts, each a number per day: their titles, keys and values for [days].
List<({String title, Key key, List<int> values})> bizCharts(List<MyServiceDay> days) =>
    <({String title, Key key, List<int> values})>[
      (title: 'Views', key: const Key('biz-chart-views'), values: <int>[for (final MyServiceDay d in days) d.views]),
      (
        title: 'Bookmarks',
        key: const Key('biz-chart-bookmarks'),
        values: <int>[for (final MyServiceDay d in days) d.bookmarks],
      ),
      (
        title: 'New chats',
        key: const Key('biz-chart-chats'),
        values: <int>[for (final MyServiceDay d in days) d.chats],
      ),
    ];

/// The services the charts can be narrowed to: the ones that have been on the Service Hub. One that never was has
/// nothing to chart.
List<MyService> chartableServices(MyBusiness business) => <MyService>[
      for (final MyService s in business.services)
        if (hasFigures(s)) s,
    ];

/// The words of the choice the charts are showing: "All services", or the one service's name.
String chartChoiceWords(BizBoard board) => board.charted?.name ?? 'All services';

/// The words over the charts, matching the switch: "Last 14 days" or "All time".
String chartPeriodWords(ActivityPeriod period) => switch (period) {
      ActivityPeriod.twoWeeks => 'Last 14 days',
      ActivityPeriod.allTime => 'All time',
    };

/// The quiet sentence under the charts' heading, in both layouts.
const String chartsNoteWords = 'A view is one student opening a service on one day.';

/// The switch over the charts, "14 days | All time", the same in both layouts.
Widget chartPeriodSwitch(BizBoard board) => DashChoice<ActivityPeriod>(
      options: activityPeriods('biz-charts'),
      selected: board.period,
      onChanged: board.onPeriod,
    );

/// The history's three totals as one line: "1,204 views, 86 bookmarks and 41 chats in all."
String historyTotalsWords(MyBusinessHistory history) => inAllTotalsWords(<String>[
      plural(history.views, 'view'),
      plural(history.bookmarks, 'bookmark'),
      plural(history.chats, 'chat'),
    ]);

/// The three all-time charts (views, bookmarks, new chats), grouped by day, week or month, with the day counting
/// started and the totals under them. While the history is on its way it says so; when it could not be read, the
/// sentence and "Try again" (when trying again could work); when nothing was ever counted, one quiet line. Drawn for
/// whichever layout it is in.
class BizAllTimeCharts extends StatelessWidget {
  const BizAllTimeCharts({required this.board, super.key});

  final BizBoard board;

  @override
  Widget build(BuildContext context) => switch (board.history) {
        null => const DashLoading(key: Key('biz-charts-all-loading')),
        MyBusinessHistoryNotLoaded(:final MyBusinessProblem problem) => Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ErrorLine(problem.sentence, key: const Key('biz-charts-all-problem')),
                if (problem.canRetry)
                  DashAction(
                    key: const Key('biz-charts-all-retry'),
                    label: 'Try again',
                    icon: AppIcons.retry,
                    onTap: board.onRetryHistory,
                  ),
              ],
            ),
          ),
        MyBusinessHistoryLoaded(:final MyBusinessHistory history) => _charts(history),
      };

  Widget _charts(MyBusinessHistory history) {
    final DateTime? since = history.countingSince;
    if (since == null || history.isEmpty) return const DashQuiet(lifetimeEmptyWords, key: Key('biz-charts-all-empty'));
    final ({ActivityGrain grain, List<GroupedBar> bars}) grouped = groupDays<MyServiceDay>(
      history.days,
      dayOf: (MyServiceDay d) => d.day,
      countsOf: (MyServiceDay d) => <int>[d.views, d.bookmarks, d.chats],
    );
    List<int> series(int i) => <int>[for (final GroupedBar b in grouped.bars) b.sums[i]];
    return DashAllTimeCharts(
      keyPrefix: 'biz-charts-all',
      since: since,
      grain: grouped.grain,
      labels: <String>[for (final GroupedBar b in grouped.bars) b.label],
      charts: <AllTimeSeries>[
        (title: 'Views', name: 'views', values: series(0)),
        (title: 'Bookmarks', name: 'bookmarks', values: series(1)),
        (title: 'New chats', name: 'chats', values: series(2)),
      ],
      totals: historyTotalsWords(history),
    );
  }
}

// ─── Overview ─────────────────────────────────────────────────────────────────────────────────────────────────────

/// The five figures of the Overview, as the phone's rows. (The desktop layout shows the same five as tiles.)
class BizFiguresCard extends StatelessWidget {
  const BizFiguresCard({required this.board, super.key = const Key('biz-figures')});

  final BizBoard board;

  @override
  Widget build(BuildContext context) {
    final MyBusiness b = board.business;
    return DashCard(
      label: 'Your business',
      children: <Widget>[
        DashFact(
          key: const Key('biz-figure-views'),
          label: 'Views',
          value: '${countWords(b.viewsTotal)}\n${countWords(b.views14)} in the last 14 days',
        ),
        DashFact(
          key: const Key('biz-figure-bookmarks'),
          label: 'Bookmarks',
          value: '${countWords(b.bookmarksTotal)}\n${countWords(b.bookmarks14)} in the last 14 days',
        ),
        DashFact(
          key: const Key('biz-figure-chats'),
          label: 'Chats',
          value: '${countWords(b.chatsTotal)}\n${countWords(b.chats14)} new in the last 14 days',
        ),
        DashFact(
          key: const Key('biz-figure-waiting'),
          label: waitingForReplyWords,
          value: countWords(b.awaitingReply),
        ),
        // The services' rating together, like the rows above it (rules approved 2026-12-14: it is about the
        // services, not the student). The one service the charts pick has its own beside the picker.
        DashFact(
          key: const Key('biz-figure-rating'),
          label: 'Rating',
          value: '${b.ratingOf(null)?.words ?? noRatingsYetShortWords}\n${newRatingsWords(b.ratings14Of(null))}',
        ),
      ],
    );
  }
}

/// What a rating says while nobody has rated: in a figure or a cell, and as a sentence.
const String noRatingsYetShortWords = 'No ratings yet';

/// Where a service's rating comes from, for one nobody rated yet (rules approved 2026-12-14: a student may rate a
/// service once they and its owner have both written in a chat about it).
const String noRatingsYetMeansWords = 'Students rate a service once you have both written in a chat about\u00A0it.';

/// "3 new ratings in the last 14 days": the ratings first given lately.
String newRatingsWords(int n) => '${countWords(n)} new ${n == 1 ? 'rating' : 'ratings'} in the last 14 days';

/// The picked service's own rating, beside the charts' service picker (in both layouts): its rating in all, with the
/// new ones under it. Nothing while every service is shown: the figures above are about all of them.
class BizPickedRating extends StatelessWidget {
  const BizPickedRating({required this.board, super.key = const Key('biz-chart-rating')});

  final BizBoard board;

  @override
  Widget build(BuildContext context) {
    final MyService? service = board.charted;
    if (service == null) return const SizedBox.shrink();
    final bool desktop = DashDesktop.of(context);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          KeyedSubtree(
            key: const Key('biz-chart-rating-words'),
            child: ratingWords(service.rating, style: desktop ? AppType.footnoteStrong : AppType.subheadStrong),
          ),
          Text(newRatingsWords(service.ratings14), key: const Key('biz-chart-rating-recent'), style: AppType.footnote),
        ],
      ),
    );
  }
}

/// A rating the way the app shows one everywhere, or the plain words when nobody has rated yet.
Widget ratingWords(RatingSummary? rating, {required TextStyle style}) => rating == null
    ? Text(noRatingsYetShortWords, style: style)
    : RatingLine(words: rating.words, spoken: rating.spoken, style: style);

/// "Needs you": what the owner should act on, each with its button, and what they should simply know.
class BizNeedsCard extends StatelessWidget {
  const BizNeedsCard({required this.board, super.key = const Key('biz-needs')});

  final BizBoard board;

  @override
  Widget build(BuildContext context) {
    final List<MyNeed> needs = needsOf(board.business, board.now);
    return DashCard(
      label: 'Needs you',
      children: <Widget>[
        if (needs.isEmpty) const DashQuiet(nothingNeedsYouWords, key: Key('biz-needs-none')),
        for (final MyNeed need in needs) _row(need),
      ],
    );
  }

  Widget _row(MyNeed need) {
    final MyServiceChat? chat = need.chat;
    final MyService? service = need.service;
    final String id = chat?.conversationId ?? service!.id;
    final DashAction? action = switch (need.kind) {
      MyNeedKind.reply => DashAction(
          key: Key('biz-need-open-chat-$id'),
          label: 'Open chat',
          semantics: 'Open the chat with ${chat!.otherName}',
          icon: AppIcons.message,
          onTap: () => board.onOpenChat(chat),
        ),
      MyNeedKind.notApproved => DashAction(
          key: Key('biz-need-edit-$id'),
          label: 'Edit and send again',
          semantics: 'Edit ${service!.name} and send it again',
          icon: AppIcons.edit,
          onTap: () => board.onEditService(service),
        ),
      MyNeedKind.unlisted || MyNeedKind.waiting => null,
    };
    return Padding(
      key: Key('biz-need-${need.kind.name}-$id'),
      padding: action == null ? dashRowPadding : dashRowEndingInActions,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            need.words,
            // The two that only inform are set quieter than the two that ask for something.
            style: need.hasAction ? AppType.subhead : AppType.subhead.copyWith(color: AppColors.inkSecondary),
          ),
          if (action != null) DashActions(children: <Widget>[action]),
        ],
      ),
    );
  }
}

/// The last 14 days, or all time, as three small charts, for every service together or for one. On a phone both
/// choices are strips of chips; the desktop layout draws larger charts of its own from the same numbers ([bizCharts],
/// [BizAllTimeCharts]).
class BizChartsCard extends StatelessWidget {
  const BizChartsCard({required this.board, super.key = const Key('biz-charts')});

  final BizBoard board;

  @override
  Widget build(BuildContext context) {
    final List<MyServiceDay> days = board.business.daysOf(board.chartService);
    return DashCard(
      label: chartPeriodWords(board.period),
      note: chartsNoteWords,
      children: <Widget>[
        // Which stretch of time, then which service: one row, so no line is drawn between the two.
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              chartPeriodSwitch(board),
              const SizedBox(height: AppSpace.s8),
              DashChoice<String?>(
                options: <({String? value, String key, String label})>[
                  (value: null, key: 'biz-chart-all', label: 'All services'),
                  for (final MyService s in chartableServices(board.business))
                    (value: s.id, key: 'biz-chart-of-${s.id}', label: s.name),
                ],
                selected: board.charted?.id,
                onChanged: board.onChartService,
              ),
              if (board.charted != null) ...<Widget>[
                const SizedBox(height: AppSpace.s8),
                BizPickedRating(board: board),
              ],
            ],
          ),
        ),
        if (board.period == ActivityPeriod.allTime)
          BizAllTimeCharts(board: board)
        else if (days.isNotEmpty)
          for (final ({String title, Key key, List<int> values}) chart in bizCharts(days))
            DashBars(
              key: chart.key,
              title: chart.title,
              values: chart.values,
              firstLabel: shortDay(days.first.day),
              lastLabel: shortDay(days.last.day),
            ),
      ],
    );
  }
}

/// The student's services at a glance: each name with its status, and the way to the Services page.
class BizServicesListCard extends StatelessWidget {
  const BizServicesListCard({required this.board, super.key = const Key('biz-services-list')});

  final BizBoard board;

  @override
  Widget build(BuildContext context) => DashCard(
        label: 'Your services',
        children: <Widget>[
          for (final MyService s in board.business.services)
            Container(
              key: Key('biz-services-list-${s.id}'),
              constraints: const BoxConstraints(minHeight: AppCards.factRow),
              padding: dashRowPadding,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(s.name, style: AppType.subheadStrong),
                        Text(s.categoryName, style: AppType.footnote),
                        KeyedSubtree(
                          key: Key('biz-services-list-rating-${s.id}'),
                          child: ratingWords(s.rating, style: AppType.footnote),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.s8),
                  statusChip(s, keyPrefix: 'biz-services-list-status'),
                ],
              ),
            ),
          DashActions(
            alignEnd: true,
            children: <Widget>[
              DashAction(
                key: const Key('biz-services-list-open'),
                label: 'Open Services',
                onTap: () => board.onGo(BizSection.services),
              ),
            ],
          ),
        ],
      );
}

// ─── Services ─────────────────────────────────────────────────────────────────────────────────────────────────────

/// What a service that has never been on the Service Hub says in place of its figures.
const String noFiguresYetWords = 'No figures yet: it has not been on the Service Hub.';

/// The heading over a service's details.
const String asStudentsSeeItWords = 'As students see it';

/// The sentence at the top of the Services page.
String servicesCountWords(MyBusiness business) => plural(business.services.length, 'service');

/// One service, whole: where it stands and what that means, its figures, its details as students see them, and the
/// buttons that apply to it. An unlisted service has no button that would bring it back.
class BizServiceCard extends StatelessWidget {
  BizServiceCard({required this.service, required this.board}) : super(key: Key('biz-service-${service.id}'));

  final MyService service;
  final BizBoard board;

  @override
  Widget build(BuildContext context) {
    final MyService s = service;
    final bool unlisted = s.status == BusinessStatus.unlisted;
    final bool turnedDown = s.status == BusinessStatus.notApproved;
    final int? left = s.daysLeft(board.now);
    final String? dates = serviceDatesWords(s, board.now);
    // Its details, as its own page shows them to students. The heading travels with the first of them, so no line
    // is drawn between the two.
    final List<Widget> details = <Widget>[
      if ((s.priceNote ?? '').isNotEmpty) DashFact(label: 'Price', value: s.priceNote!),
      if ((s.hours ?? '').isNotEmpty) DashFact(label: 'Hours', value: s.hours!),
      if ((s.area ?? '').isNotEmpty) DashFact(label: 'Where', value: s.area!),
      if ((s.contactNote ?? '').isNotEmpty) DashFact(label: 'Contact', value: s.contactNote!),
    ];
    return DashCard(
      label: s.name,
      children: <Widget>[
        // Where it stands, in a word and in a sentence.
        Padding(
          padding: dashRowPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(child: Text(s.categoryName, style: AppType.footnote)),
                  const SizedBox(width: AppSpace.s8),
                  if (unlisted && left != null) ...<Widget>[
                    DashChip(daysLeftWords(left), key: Key('biz-service-days-left-${s.id}'), tone: DashTone.waiting),
                    const SizedBox(width: AppSpace.s8),
                  ],
                  statusChip(s),
                ],
              ),
              const SizedBox(height: AppSpace.s8),
              Text(
                statusMeansWords(s, board.now),
                key: Key('biz-service-means-${s.id}'),
                style: turnedDown ? AppType.subheadStrong : AppType.subhead,
              ),
              if (dates != null) ...<Widget>[
                const SizedBox(height: AppSpace.s4),
                Text(dates, key: Key('biz-service-dates-${s.id}'), style: AppType.footnote),
              ],
            ],
          ),
        ),
        if (hasFigures(s)) ...<Widget>[
          DashFact(
            key: Key('biz-service-views-${s.id}'),
            label: 'Views',
            value: '${countWords(s.views14)} in the last 14 days\n${inAllWords(s.viewsTotal)}',
          ),
          DashFact(
            key: Key('biz-service-bookmarks-${s.id}'),
            label: 'Bookmarks',
            value: '${countWords(s.bookmarks14)} in the last 14 days\n${inAllWords(s.bookmarksTotal)}',
          ),
          DashFact(
            key: Key('biz-service-chats-${s.id}'),
            label: 'Chats',
            value: '${countWords(s.chats14)} new in the last 14 days\n${inAllWords(s.chatsTotal)}',
          ),
          DashFact(
            key: Key('biz-service-waiting-${s.id}'),
            label: waitingForReplyWords,
            value: countWords(s.awaitingReply),
          ),
          DashFact(
            key: Key('biz-service-rating-${s.id}'),
            label: 'Rating',
            // The last 14 days first, then all time, as on the rows above.
            value: '${newRatingsWords(s.ratings14)}\n${s.rating?.words ?? noRatingsYetShortWords}',
          ),
        ] else
          DashQuiet(noFiguresYetWords, key: Key('biz-service-no-figures-${s.id}')),
        if (details.isNotEmpty) ...<Widget>[
          Column(
            key: Key('biz-service-details-${s.id}'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s16),
                child: Text(asStudentsSeeItWords.toUpperCase(), style: AppType.kicker),
              ),
              details.first,
            ],
          ),
          ...details.skip(1),
        ],
        // What can be done to it.
        DashActions(
          children: <Widget>[
            DashAction(
              key: Key('biz-service-open-${s.id}'),
              label: 'Open its page',
              semantics: 'Open ${s.name} as students see it',
              icon: AppIcons.openPage,
              onTap: () => board.onOpenService(s),
            ),
            if (!unlisted)
              DashAction(
                key: Key('biz-service-edit-${s.id}'),
                label: turnedDown ? 'Edit and send again' : 'Edit',
                semantics: turnedDown ? 'Edit ${s.name} and send it again' : 'Edit ${s.name}',
                icon: AppIcons.edit,
                onTap: () => board.onEditService(s),
              ),
          ],
        ),
        if (!unlisted)
          DashDangerLine(
            actionKey: Key('biz-service-delete-${s.id}'),
            label: 'Unlist…',
            semantics: 'Unlist ${s.name}',
            icon: AppIcons.delete,
            onTap: () => board.onDeleteService(s),
          ),
      ],
    );
  }
}

// ─── Messages ─────────────────────────────────────────────────────────────────────────────────────────────────────

/// What the Messages page says when no student has written yet, and the sentence under the inbox.
const String noChatsYetWords = 'No chats about your services yet.';
const String inboxNoteWords = 'The words of a chat stay in Chats. Open one to read it and answer.';

/// "5 chats · 2 waiting for your reply".
String inboxCountWords(MyBusiness business) {
  final int waiting = business.inbox.where((MyServiceChat c) => c.fromOther).length;
  final String chats = plural(business.inbox.length, 'chat');
  return waiting == 0 ? chats : '$chats · $waiting waiting for your reply';
}

/// The button that opens one chat, written once for both layouts.
DashDo openChatAction(BizBoard board, MyServiceChat chat) => DashDo(
      key: Key('biz-chat-open-${chat.conversationId}'),
      label: 'Open chat',
      semantics: 'Open the chat with ${chat.otherName} about ${chat.serviceName}',
      icon: AppIcons.message,
      onTap: () => board.onOpenChat(chat),
    );

/// The inbox on a phone: who, about which service, when, and whether the owner owes an answer. No message text.
class BizInboxCard extends StatelessWidget {
  const BizInboxCard({required this.board, super.key = const Key('biz-inbox')});

  final BizBoard board;

  @override
  Widget build(BuildContext context) {
    final List<MyServiceChat> inbox = board.business.inbox;
    return DashCard(
      label: 'Inbox',
      note: inboxNoteWords,
      children: <Widget>[
        if (inbox.isEmpty) const DashQuiet(noChatsYetWords, key: Key('biz-inbox-empty')),
        for (final MyServiceChat chat in inbox)
          Padding(
            key: Key('biz-chat-${chat.conversationId}'),
            padding: dashRowEndingInActions,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(child: Text(chat.otherName, style: AppType.subheadStrong)),
                    const SizedBox(width: AppSpace.s8),
                    replyChip(chat),
                  ],
                ),
                const SizedBox(height: AppSpace.s2),
                Text('About ${chat.serviceName}', style: AppType.footnote),
                Text(agoWords(chat.lastMessageAt, board.now), style: AppType.footnote),
                DashActions(children: <Widget>[openChatAction(board, chat).asAction()]),
              ],
            ),
          ),
      ],
    );
  }
}

// ─── Activity ─────────────────────────────────────────────────────────────────────────────────────────────────────

/// What the Activity page says before anything has happened.
const String noActivityYetWords = 'Nothing has happened to your services yet.';

/// The small picture beside one thing that happened.
IconData eventIcon(MyServiceEventKind kind) => switch (kind) {
      MyServiceEventKind.message => AppIcons.message,
      MyServiceEventKind.bookmark => AppIcons.savedOn,
      MyServiceEventKind.approved => AppIcons.approve,
      MyServiceEventKind.notApproved => AppIcons.reject,
      MyServiceEventKind.reviewed => AppIcons.reviewQueue,
      MyServiceEventKind.other => AppIcons.notifications,
    };

/// The word for the kind of thing that happened, for the desktop table's first column.
String eventKindWords(MyServiceEventKind kind) => switch (kind) {
      MyServiceEventKind.message => 'Message',
      MyServiceEventKind.bookmark => 'Bookmark',
      MyServiceEventKind.approved || MyServiceEventKind.notApproved || MyServiceEventKind.reviewed => 'Review',
      MyServiceEventKind.other => 'News',
    };

/// The recent events on a phone, newest first: what happened, in plain words, and when.
class BizActivityCard extends StatelessWidget {
  const BizActivityCard({required this.board, super.key = const Key('biz-activity')});

  final BizBoard board;

  @override
  Widget build(BuildContext context) {
    final List<MyServiceEvent> events = board.business.events;
    return DashCard(
      label: 'Recent activity',
      children: <Widget>[
        if (events.isEmpty) const DashQuiet(noActivityYetWords, key: Key('biz-activity-empty')),
        for (int i = 0; i < events.length; i++)
          Container(
            key: Key('biz-event-$i'),
            constraints: const BoxConstraints(minHeight: AppCards.factRow),
            padding: dashRowPadding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(eventIcon(events[i].kind), size: AppSpace.s16 + AppSpace.s2, color: AppColors.inkSecondary),
                ),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(eventWords(events[i]), style: AppType.subhead),
                      Text(agoWords(events[i].at, board.now), style: AppType.footnote),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
