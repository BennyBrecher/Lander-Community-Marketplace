// A student's BUSINESS DASHBOARD (/business): everything about the services they run, in one place.
//
// SRS 2.3 B, the "Entrepreneurial Student": a student creates a service, college staff approve it, it goes on the
// Service Hub and the student is a Business Owner; they edit it or delete it; a deleted service is Unlisted, stays
// openable for the students who bookmarked it for 30 days, and is then gone; and they are told when someone
// bookmarks it or writes about it. Until now the only owner's screen was the small "My services" panel on Account.
// This page gathers the rest: how many students opened, bookmarked and wrote about each service, which chats wait
// for an answer, what college staff decided, and the buttons to act on each.
//
// A sibling of the staff and developer dashboards (features/admin), built from the same shared pieces
// (core/widgets/dashboard/), with the same two layouts:
// - PHONE (below [AppDesk.from] points wide): this file. A pushed page with a strip of section chips and the cards
//   of ONE section at a time.
// - DESKTOP (a laptop's browser): business_dashboard_desktop.dart. A rail down the left and one page beside it, in
//   tiles, tables and panels.
// Both show the same data and offer the same actions: this screen loads the answer, decides what each button does
// ([BizBoard]) and what to say when there is no dashboard to show, and hands the rest to whichever layout the
// window's width calls for. In the demo build both sit under the "Practice copy" strip.
//
// EVERYTHING ON IT IS THE STUDENT'S OWN. The answer comes from one call that only ever returns the caller's own
// services (data/my_business.dart), so there is nothing here to lock: any signed-in student may open the page, and a
// student with no service is told what a service is and how to make one.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/corkboard/post_card.dart';
import '../../../core/widgets/dashboard/dashboard_all_time.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_notice.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/dashboard/dashboard_practice.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/pushed_page.dart';
import '../data/my_business.dart';
import '../data/my_business_providers.dart';
import '../data/my_business_words.dart';
import 'business_dashboard_cards.dart';
import 'business_dashboard_desktop.dart';
import 'business_dashboard_ratings.dart';
import 'service_form_screen.dart';

class BusinessDashboardScreen extends ConsumerStatefulWidget {
  const BusinessDashboardScreen({super.key});

  @override
  ConsumerState<BusinessDashboardScreen> createState() => _BusinessDashboardScreenState();
}

class _BusinessDashboardScreenState extends ConsumerState<BusinessDashboardScreen> {
  /// The section showing (on a phone, the chip chosen; on the desktop layout, the rail's page).
  BizSection _section = BizSection.overview;

  /// The service the charts show, or null for all of them together.
  String? _chartService;

  /// The stretch of time the charts show. The all-time history is read when it is chosen, not before.
  ActivityPeriod _period = ActivityPeriod.twoWeeks;

  /// The last all-time history read; null while one is on its way (or before the first was asked for).
  MyBusinessHistoryAnswer? _history;

  /// Goes up with every history asked for, so an answer to an earlier question (another service, before a
  /// refresh) is told from the newest and dropped.
  int _historyAsked = 0;

  @override
  void initState() {
    super.initState();
    // An answer kept from an earlier visit (or from Account's row) is shown at once and asked for again, so what
    // changed since then shows. (The first visit asks by itself.)
    if (ref.read(myBusinessProvider) != null) unawaited(Future<void>.microtask(_reload));
  }

  Future<void> _reload() => ref.read(myBusinessProvider.notifier).load();

  /// The service the charts show, when [_chartService] still names one of the student's; null for all of them.
  String? get _chartedId {
    final String? id = _chartService;
    final MyBusiness? business = ref.read(myBusinessProvider)?.businessOrNull;
    return id == null || business?.service(id) == null ? null : id;
  }

  /// Reads the all-time history of the service the charts show. [fresh] shows "loading" meanwhile, for when the
  /// service changed and the history on screen would be the wrong one; otherwise it stays until the new one arrives.
  Future<void> _readHistory({bool fresh = false}) async {
    final int mine = ++_historyAsked;
    final String? serviceId = _chartedId;
    if (fresh && _history != null) setState(() => _history = null);
    final MyBusinessHistoryAnswer next = await ref.read(myBusinessApiProvider).history(serviceId: serviceId);
    if (mounted && mine == _historyAsked) setState(() => _history = next);
  }

  /// Shows the last 14 days or all time. The history is read when all time is chosen; from "loading" when the one
  /// on screen was read for another service.
  void _choosePeriod(ActivityPeriod next) {
    if (next == _period) return;
    playHaptic(ref, Haptic.selection);
    setState(() => _period = next);
    if (next == ActivityPeriod.allTime) {
      unawaited(_readHistory(fresh: _history?.historyOrNull?.serviceId != _chartedId));
    }
  }

  /// Charts another service (or all of them). While all time shows, its history is read from "loading".
  void _chooseChartService(String? id) {
    if (id == _chartService) return;
    setState(() => _chartService = id);
    if (_period == ActivityPeriod.allTime) unawaited(_readHistory(fresh: true));
  }

  /// Back to wherever this page was opened from; opened straight from its address, there is nowhere to go back to,
  /// so Home.
  void _back() => context.canPop() ? context.pop() : context.go(RoutePaths.home);

  void _go(BizSection section) {
    if (section != _section) setState(() => _section = section);
  }

  /// Opens another page over this one and reads the dashboard again once the student comes back: they may have
  /// answered a chat, changed a service or sent a new one.
  Future<void> _visit(String address) async {
    playHaptic(ref, Haptic.selection);
    await context.push<void>(address);
    if (mounted) unawaited(_reload());
  }

  Future<void> _refresh() async {
    playHaptic(ref, Haptic.selection);
    await _reload();
    if (!mounted) return;
    final MyBusinessProblem? problem = switch (ref.read(myBusinessProvider)) {
      MyBusinessNotLoaded(:final MyBusinessProblem problem) => problem,
      _ => null,
    };
    // A dashboard that did not load says so in place of itself; a toast is for one that did.
    if (problem == null) showDashToast(context, message: 'Up to date.', onDesktop: isDesktopWidth(context));
  }

  Future<void> _delete(MyService service, int days) async {
    playHaptic(ref, Haptic.selection);
    // This page stands above its own desktop layout, so it says which shape the question and the toast take.
    final bool desktop = isDesktopWidth(context);
    final bool deleted = await showDeleteServiceSheet(
      context,
      asDialog: desktop,
      name: service.name,
      status: service.status,
      days: days,
      onDelete: () async {
        final MyBusinessProblem? problem = await ref.read(myBusinessProvider.notifier).delist(service.id);
        if (problem == null) return const Succeeded();
        // The sheet shows the sentence as it is. One that may work on a second try keeps "Try again".
        return problem.canRetry
            ? Invalid(<String, String>{'service': problem.sentence})
            : NotAllowed(problem.sentence);
      },
    );
    if (deleted && mounted) {
      showDashToast(context, message: deletedServiceWords(service.name, days), onDesktop: desktop);
    }
  }

  BizBoard _board(MyBusiness business) => BizBoard(
        business: business,
        now: ref.read(demoClockProvider)(),
        chartService: _chartService,
        onChartService: _chooseChartService,
        period: _period,
        onPeriod: _choosePeriod,
        history: _history,
        onRetryHistory: () => unawaited(_readHistory(fresh: true)),
        onGo: _go,
        onOpenChat: (MyServiceChat chat) => unawaited(_visit(RoutePaths.chat(chat.conversationId))),
        onOpenService: (MyService s) => unawaited(_visit(RoutePaths.service(s.id))),
        onEditService: (MyService s) => unawaited(_visit(RoutePaths.editService(s.id))),
        onDeleteService: (MyService s) => unawaited(_delete(s, business.unlistedDays)),
        onCreate: () => unawaited(_visit(RoutePaths.newService)),
        onRefresh: () => unawaited(_refresh()),
      );

  /// The dashboard could not be loaded, or LCM said no: the sentence as it is, and the one thing to do about it.
  DashNotice _notLoaded(MyBusinessProblem problem) => problem.canRetry
      ? DashNotice(
          key: const Key('biz-unreachable'),
          icon: AppIcons.connection,
          title: 'The dashboard could not load',
          message: problem.sentence,
          action: DashDo(key: const Key('biz-try-again'), label: 'Try again', onTap: () => unawaited(_reload())),
          more: DashDo(
            key: const Key('biz-open-status'),
            label: 'Is LCM up? Open the status page',
            onTap: () => unawaited(context.push(RoutePaths.status)),
          ),
        )
      : DashNotice(
          key: const Key('biz-refused'),
          icon: AppIcons.businessOwner,
          title: 'Your business dashboard did not open',
          message: problem.sentence,
          action: DashDo(key: const Key('biz-go-home'), label: 'Back to Home', onTap: () => context.go(RoutePaths.home)),
        );

  /// A student with no service yet: what a service is, that college staff approve it first, and the way to make one.
  DashNotice _noServices(BizBoard board) => DashNotice(
        key: const Key('biz-empty'),
        icon: AppIcons.createService,
        title: myBusinessEmptyTitle,
        message: myBusinessEmptyWords,
        action: DashDo(key: const Key('biz-create'), label: createServiceWords, onTap: board.onCreate),
      );

  @override
  Widget build(BuildContext context) {
    // Whenever the dashboard is read again (Refresh, a service unlisted, coming back from another page, a change in
    // the demo's stores), so is the all-time history while it shows, so the two agree.
    ref.listen<MyBusinessAnswer?>(myBusinessProvider, (MyBusinessAnswer? before, MyBusinessAnswer? next) {
      if (_period == ActivityPeriod.allTime && next is MyBusinessLoaded && !identical(before, next)) {
        unawaited(_readHistory());
      }
    });
    final MyBusinessAnswer? answer = ref.watch(myBusinessProvider);
    final MyBusiness? business = answer?.businessOrNull;
    final BizBoard? board = business == null ? null : _board(business);
    final bool empty = business != null && business.services.isEmpty;
    // What the page says in place of the dashboard, if anything: still asking, could not load, or nothing to show.
    final DashNotice? notice = switch (answer) {
      null => null,
      MyBusinessNotLoaded(:final MyBusinessProblem problem) => _notLoaded(problem),
      MyBusinessLoaded() => empty ? _noServices(board!) : null,
    };
    Widget loading({required bool centred}) =>
        DashLoading(key: const Key('biz-loading'), words: 'Loading your business dashboard…', centred: centred);

    // In the demo build both layouts sit under one strip that says this is a practice copy.
    if (isDesktopWidth(context)) {
      return PracticeCopy(
        child: BusinessDashboardDesktop(
          board: empty ? null : board,
          section: _section,
          onBack: _back,
          instead: answer == null ? loading(centred: true) : notice?.forDesktop(),
        ),
      );
    }

    final List<Widget> slivers = <Widget>[
      if (answer == null)
        SliverToBoxAdapter(
          child: Padding(padding: const EdgeInsets.all(AppSpace.s24), child: loading(centred: false)),
        )
      else if (notice != null)
        SliverToBoxAdapter(child: notice.forPhone())
      else
        ..._phone(board!),
    ];
    return PracticeCopy(
      child: PushedPage(
        title: myBusinessTitle,
        leading: LcmGlassIconButton(key: const Key('page-back'), label: 'Back', icon: AppIcons.back, onPressed: _back),
        slivers: slivers,
      ),
    );
  }

  /// The phone layout of a dashboard that loaded: who is looking, the two buttons that are always there, the strip of
  /// sections, and the cards of the section showing.
  List<Widget> _phone(BizBoard board) => <Widget>[
        SliverToBoxAdapter(
          child: DashWho(
            icon: AppIcons.businessOwner,
            words: myBusinessWhoWords(board.business),
            scope: myBusinessScopeWords,
            place: DashWhoPlace.phone,
            after: <Widget>[
              // Side by side while they fit; at a large text size the second drops under the first.
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpace.s24,
                children: <Widget>[
                  DashAction(
                    key: const Key('biz-create'),
                    label: createServiceWords,
                    icon: AppIcons.createService,
                    onTap: board.onCreate,
                  ),
                  DashAction(
                    key: const Key('biz-refresh'),
                    label: refreshWords,
                    icon: AppIcons.retry,
                    onTap: board.onRefresh,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
        SliverToBoxAdapter(
          child: GroupedPanel(
            key: const Key('biz-sections'),
            label: 'Section',
            children: <Widget>[
              InsetChipWrap(
                children: <Widget>[
                  for (final BizSection s in BizSection.values)
                    InsetChip(
                      key: Key('biz-section-${s.name}'),
                      label: s.label,
                      selected: _section == s,
                      onTap: () {
                        playHaptic(ref, Haptic.selection);
                        _go(s);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
        SliverToBoxAdapter(
          child: DashColumn(
            // Its key is the section's, so choosing another section starts that one's cards afresh.
            key: ValueKey<BizSection>(_section),
            children: switch (_section) {
              BizSection.overview => <Widget>[
                  BizFiguresCard(board: board),
                  BizNeedsCard(board: board),
                  BizChartsCard(board: board),
                  BizRatingsCard(board: board),
                  BizServicesListCard(board: board),
                ],
              BizSection.services => <Widget>[
                  for (final MyService s in board.business.services) BizServiceCard(service: s, board: board),
                ],
              BizSection.messages => <Widget>[BizInboxCard(board: board)],
              BizSection.activity => <Widget>[BizActivityCard(board: board)],
            },
          ),
        ),
      ];
}
