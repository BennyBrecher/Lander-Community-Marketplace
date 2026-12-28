// The staff dashboard (/staff) and the developer dashboard (/dev): ONE screen, with the cards shown according to
// what the server says the signed-in person may open.
//
// - College staff: the service review queue, the ratings (since 2026-12-14) and their own college's figures.
// - A developer: everything, in this order: Health (with Matching, the part of the system that compares meaning);
//   AWS (database, email, machine, alarms, photo storage, queues, cost); Colleges and their figures; Students;
//   Listings; Services; Looking For posts; the service review queue; Ratings; Sign-ins; College staff (their
//   invitations, 2026-12-20); Categories; Majors; Rules; the demo college; the activity log.
//
// THE SERVER IS THE LOCK. Any signed-in student can type this page's address, so the page first asks the server
// what they may open (data/admin_providers.dart, adminAccessProvider) and shows one plain sentence and a way Home
// when the answer is "nothing". Even if this page were shown by mistake, every card's request is checked again on
// the server, so no data would arrive.
//
// TWO LAYOUTS, ONE CORE:
// - PHONE (below [AppDesk.from] points wide): this file. A pushed page with a strip of section chips, and the cards
//   of ONE section at a time, so the page is never one endless scroll.
// - DESKTOP (a laptop or desktop browser, where developers mostly use it): dashboard_desktop.dart. A console with a
//   rail of sections down the left and one page at a time beside it, in panels and tables, laid out for a mouse and
//   a keyboard.
// Both show the same data and offer the same actions under the same rules: the answers, the words, the
// confirmations and what each action does are written once (the cards' cores and the shared pieces), and each layout
// only draws them. This screen asks the server what may be opened, works out what to say when the answer is "not
// this", and hands the rest to whichever layout the window's width calls for.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/pushed_page.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../../auth/data/session.dart';
import 'admin_screen.dart';
import 'dashboard_activity.dart';
import 'dashboard_categories.dart';
import 'dashboard_majors.dart';
import 'dashboard_meal_menu.dart';
import 'dashboard_demo_log.dart';
import 'dashboard_desktop.dart';
import 'dashboard_matching.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_notice.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/dashboard/dashboard_practice.dart';
import 'dashboard_ratings.dart';
import 'dashboard_records.dart';
import 'dashboard_rules.dart';
import 'dashboard_services_requests.dart';
import 'dashboard_staff_invites.dart';
import 'dashboard_system.dart';

/// Which of the two dashboards an address asked for.
enum DashboardKind {
  developer('Developer dashboard'),
  staff('Staff dashboard');

  const DashboardKind(this.title);

  /// The words in the page's header.
  final String title;
}

/// The words of the chip that says who is looking: "Developer · All colleges", "College staff · Lander College".
String dashContextWords(DashboardKind kind, AdminAccess access) => kind == DashboardKind.developer
    ? '${access.role.label} · All colleges'
    : '${access.role.label} · ${access.collegeName}';

/// The sentence under it: what this dashboard covers.
String dashScopeWords(DashboardKind kind, AdminAccess access) => kind == DashboardKind.developer
    ? 'Everything here is checked again by the server. The dangerous actions ask twice.'
    : "You see ${access.collegeName}'s services, ratings and figures only.";

/// The sentence for a developer who is browsing another college.
String dashBrowsingWords(String collegeName) => 'You are browsing $collegeName (read only).';

/// The developer dashboard's sections, in the page's order. On a phone one shows at a time; on the desktop layout
/// each is a page of the rail.
enum DashSection {
  health('Health'),
  aws('AWS'),
  colleges('Colleges'),
  students('Students'),
  listings('Listings'),
  services('Services'),
  requests('Looking For'),
  review('Review queue'),
  ratings('Ratings'),
  logins('Sign-ins'),
  staff('College staff'),
  categories('Categories'),
  majors('Majors'),
  mealMenu('Meal menu'),
  rules('Rules'),
  demo('Test-data college'),
  log('Activity log');

  const DashSection(this.label);

  final String label;

  /// The section's cards, top to bottom. [awsOff] is true on a server with no AWS settings (a laptop): one calm
  /// card then stands in for the seven AWS cards.
  List<Widget> cards({required bool awsOff}) => switch (this) {
    DashSection.health => const <Widget>[HealthCard(), MatchingCard()],
    DashSection.aws =>
      awsOff
          ? const <Widget>[CloudOffCard()]
          : const <Widget>[
              DatabaseCard(),
              EmailCard(),
              MachineCard(),
              AlarmsCard(),
              StorageCard(),
              QueuesCard(),
              CostCard(),
            ],
    DashSection.colleges => const <Widget>[CollegesCard(), FiguresCard(canChoose: true), AllCollegesCard()],
    DashSection.students => const <Widget>[StudentsCard()],
    DashSection.listings => const <Widget>[ListingsCard()],
    DashSection.services => const <Widget>[ServicesCard()],
    DashSection.requests => const <Widget>[RequestsCard()],
    DashSection.review => const <Widget>[ReviewQueueCard()],
    DashSection.ratings => const <Widget>[RatingsCard()],
    DashSection.logins => const <Widget>[LoginsCard()],
    DashSection.staff => const <Widget>[StaffInvitesCard()],
    DashSection.categories => const <Widget>[CategoriesCard()],
    DashSection.majors => const <Widget>[MajorsCard()],
    DashSection.mealMenu => const <Widget>[MealMenuCard()],
    DashSection.rules => const <Widget>[RulesCard()],
    DashSection.demo => const <Widget>[DemoCollegeCard()],
    DashSection.log => const <Widget>[ActivityLogCard()],
  };
}

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({required this.kind, this.standsAlone = false, super.key});

  final DashboardKind kind;

  /// True in the server build's staff dashboard: there a college staff account lives on this page (they never see
  /// the student app, 2026-12-20), so it has nothing to go back to. Its way out is Settings and Sign out instead of
  /// Back. A developer who opens it still gets Back. (The practice copy's staff persona starts on its own admin page.)
  final bool standsAlone;

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  /// The section showing on a narrow screen.
  DashSection _section = DashSection.health;

  bool get _forDevelopers => widget.kind == DashboardKind.developer;

  /// True when this page is the signed-in account's whole app ([DashboardScreen.standsAlone]).
  bool get _isHome =>
      widget.standsAlone && (ref.watch(currentAccountProvider)?.role.usesDashboardOnly ?? false);

  void _openSettings() => unawaited(context.push(RoutePaths.settings));

  @override
  void initState() {
    super.initState();
    // An answer kept from an earlier visit is shown at once and asked for again, so a role changed since then
    // shows. (The first visit asks by itself.)
    if (ref.read(adminAccessProvider) != null) {
      unawaited(Future<void>.microtask(() => ref.read(adminAccessProvider.notifier).load()));
    }
  }

  /// Back to wherever this page was opened from; opened straight from its address, there is nowhere to go back to,
  /// so Home.
  void _back() => context.canPop() ? context.pop() : context.go(RoutePaths.home);

  @override
  Widget build(BuildContext context) {
    final AdminAnswer<AdminAccess>? answer = ref.watch(adminAccessProvider);
    // What the server allowed, once it has; and for a developer the readings every section shares.
    final AdminAccess? asked = answer?.valueOrNull;
    final AdminAccess? allowed = asked != null && (_forDevelopers ? asked.developer : asked.staff) ? asked : null;
    final bool awsOff = allowed != null && _forDevelopers && _keepSharedReadings();
    final bool home = _isHome;

    // In the demo build both layouts sit under one strip that says this is a practice copy (dashboard_practice.dart).
    if (isDesktopWidth(context)) {
      return PracticeCopy(
        child: DashDesktopShell(
          kind: widget.kind,
          access: allowed,
          awsOff: awsOff,
          onBack: _back,
          onSettings: home ? _openSettings : null,
          onSignOut: home ? () => unawaited(confirmSignOut(context, ref)) : null,
          instead: switch (answer) {
            null => const DashLoading(
              key: Key('dash-checking'),
              words: 'Checking what you may open…',
              centred: true,
            ),
            AdminRefused<AdminAccess>(:final AdminProblem problem) => _couldNotAsk(problem).forDesktop(),
            AdminGot<AdminAccess>(value: final AdminAccess access) =>
              allowed == null ? _notForYou(access).forDesktop() : null,
          },
        ),
      );
    }

    final List<Widget> slivers = switch (answer) {
      null => <Widget>[
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(AppSpace.s24),
            child: DashLoading(key: Key('dash-checking'), words: 'Checking what you may open…'),
          ),
        ),
      ],
      AdminRefused<AdminAccess>(:final AdminProblem problem) => <Widget>[
        SliverToBoxAdapter(child: _couldNotAsk(problem).forPhone()),
      ],
      AdminGot<AdminAccess>(value: final AdminAccess access) =>
        allowed != null ? _cards(access, awsOff) : <Widget>[SliverToBoxAdapter(child: _notForYou(access).forPhone())],
    };
    return PracticeCopy(
      child: PushedPage(
        title: widget.kind.title,
        // The staff's own app has nothing to go back to: the gear opens Settings, as on the practice admin page.
        leading: home
            ? LcmGlassIconButton(
                key: const Key('dash-settings'),
                label: 'Settings',
                icon: AppIcons.settings,
                onPressed: _openSettings,
              )
            : LcmGlassIconButton(key: const Key('page-back'), label: 'Back', icon: AppIcons.back, onPressed: _back),
        slivers: <Widget>[
          ...slivers,
          if (home) ...<Widget>[
            const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
            SliverToBoxAdapter(
              child: GroupedPanel(
                padding: EdgeInsets.zero,
                children: <Widget>[AdminSignOutRow(onTap: () => unawaited(confirmSignOut(context, ref)))],
              ),
            ),
          ],
          // While something is typed (a search, a tester address) the keyboard covers the bottom of the page: this
          // much more room at the end lets the box being typed in scroll clear of it.
          SliverPadding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom)),
        ],
      ),
    );
  }

  /// For a developer: keeps the readings every section shares for as long as the dashboard is open, whichever
  /// section is showing. Answers true when the server has no AWS settings (one card then says so).
  bool _keepSharedReadings() {
    // Several cards filter by college: watching the list here keeps the one fetched copy.
    ref.listen<AdminAnswer<List<CollegeRow>>?>(adminCollegesProvider, (_, _) {});
    // And reads it again when something on the page changed (a student deleted, the demo college loaded). The
    // screen does this, not the Colleges card: that card is off the screen while another section's card makes the
    // change, and would come back showing the old counts.
    ref.listen<int>(dashChangesProvider, (_, _) => unawaited(ref.read(adminCollegesProvider.notifier).load()));
    // The same for the one reading of AWS.
    return ref.watch(cloudOverviewProvider)?.valueOrNull?.configured == false;
  }

  /// The server could not be asked at all.
  DashNotice _couldNotAsk(AdminProblem problem) => DashNotice(
    key: const Key('dash-unreachable'),
    icon: AppIcons.connection,
    title: 'The dashboard could not load',
    message: problem.sentence,
    action: DashDo(
      key: const Key('dash-try-again'),
      label: 'Try again',
      onTap: () => unawaited(ref.read(adminAccessProvider.notifier).load()),
    ),
    more: DashDo(
      key: const Key('dash-open-status'),
      label: 'Is LCM up? Open the status page',
      onTap: () => unawaited(context.push(RoutePaths.status)),
    ),
  );

  /// The server said this person may not open this dashboard: one plain sentence and a way Home.
  DashNotice _notForYou(AdminAccess access) {
    final String message;
    if (_forDevelopers && access.developerWithoutToken) {
      message =
          "Your account is a developer in LCM, but this sign-in does not carry Keycloak's lcm-developer role. Both "
          'are needed, so the developer tools stay closed.';
    } else if (_forDevelopers) {
      message = 'It holds the tools that run LCM. Your account cannot open it, and nothing was loaded.';
    } else {
      message =
          "It holds the service review queue and a college's figures. Your account cannot open it, and nothing "
          'was loaded.';
    }
    return DashNotice(
      key: const Key('dash-not-for-you'),
      icon: AppIcons.admin,
      title: _forDevelopers ? "This page is for LCM's developers" : 'This page is for college staff',
      message: message,
      action: DashDo(key: const Key('dash-go-home'), label: 'Back to Home', onTap: () => context.go(RoutePaths.home)),
      // College staff who asked for the developer page are pointed at their own.
      more: _forDevelopers && access.staff
          ? DashDo(
              key: const Key('dash-open-staff'),
              label: 'Open the staff dashboard',
              onTap: () => context.go(RoutePaths.staff),
            )
          : null,
    );
  }

  /// The phone layout of a dashboard that opened: who is looking, the strip of sections (for a developer), and
  /// the cards of the section showing.
  List<Widget> _cards(AdminAccess access, bool awsOff) {
    final List<Widget> cards = _forDevelopers
        ? _section.cards(awsOff: awsOff)
        : const <Widget>[ReviewQueueCard(), RatingsCard(), FiguresCard(canChoose: false)];
    return <Widget>[
      SliverToBoxAdapter(
        child: _Intro(access: access, kind: widget.kind),
      ),
      if (_forDevelopers) ...<Widget>[
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
        SliverToBoxAdapter(
          child: GroupedPanel(
            key: const Key('dash-sections'),
            label: 'Section',
            children: <Widget>[
              InsetChipWrap(
                children: <Widget>[
                  for (final DashSection s in DashSection.values)
                    InsetChip(
                      key: Key('dash-section-${s.name}'),
                      label: s.label,
                      selected: _section == s,
                      onTap: () {
                        playHaptic(ref, Haptic.selection);
                        setState(() => _section = s);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
      const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
      SliverToBoxAdapter(child: DashColumn(children: cards)),
    ];
  }
}

/// The top of the page: who is looking and for which college, in words (SRS 4.1.4, administrative context), and,
/// for a developer, the way to the public status page.
class _Intro extends StatelessWidget {
  const _Intro({required this.access, required this.kind});

  final AdminAccess access;
  final DashboardKind kind;

  @override
  Widget build(BuildContext context) {
    final String? browsing = access.viewingCollegeName;
    return DashWho(
      icon: AppIcons.admin,
      words: dashContextWords(kind, access),
      scope: dashScopeWords(kind, access),
      also: browsing == null ? null : dashBrowsingWords(browsing),
      place: DashWhoPlace.phone,
      after: <Widget>[
        if (kind == DashboardKind.developer)
          DashAction(
            key: const Key('dash-status-link'),
            label: 'Open the public status page',
            onTap: () => unawaited(context.push(RoutePaths.status)),
          ),
      ],
    );
  }
}
