// THE DESKTOP LAYOUT of the staff and developer dashboards: what a laptop or desktop browser gets, from
// [AppDesk.from] points wide, in place of the phone's pushed page.
//
// It is a console, laid out for a mouse and a keyboard:
//
//   ┌────────────┬───────────────────────────────────────────────────────────┐
//   │ LCM        │  Students                                   [page buttons] │
//   │ Developer  │  Find a student, change a role ...                         │
//   │ dashboard  │  ┌───────────────────────────────────────────────────────┐ │
//   │            │  │ search, filters                           17 students │ │
//   │ Overview   │  ├───────────────────────────────────────────────────────┤ │
//   │ SYSTEM     │  │ STUDENT        COLLEGE   ROLE   LISTINGS   ...        │ │
//   │  Health    │  │ rows                                                  │ │
//   │  AWS       │  └───────────────────────────────────────────────────────┘ │
//   │ RECORDS    │                                                            │
//   │  ...       │                                                            │
//   │ Back       │                                                            │
//   └────────────┴───────────────────────────────────────────────────────────┘
//
// - THE RAIL, fixed down the left: the product and the dashboard's name, who is looking, and the sections in groups.
//   At its foot, the public status page and the way back to LCM. From [AppDesk.railWideFrom] wide it shows its
//   words; in a narrower window it is icons only (each with its name in a tooltip), so the tables keep the room.
// - THE PAGE, beside it: one section at a time, with its own header.
// The rail and the frame themselves are the dashboards' shared ones (core/widgets/dashboard/
// dashboard_desktop_shell.dart); this file says which pages and links go in them.
//
// SAME DATA, SAME ACTIONS, SAME RULES as the phone layout (dashboard_screen.dart): every page here stands on the
// same cores and the same pieces. Only the layout differs. The one page the phone does not have is the Overview,
// and it shows nothing of its own: it re-presents what the other sections load (dashboard_desktop_overview.dart).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../data/admin_api.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import 'dashboard_desktop_log.dart';
import 'dashboard_desktop_marketplace.dart';
import 'dashboard_majors.dart';
import 'dashboard_meal_menu.dart';
import 'dashboard_desktop_overview.dart';
import 'dashboard_desktop_ratings.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_shell.dart';
import '../../../core/widgets/dashboard/dashboard_notice.dart';
import 'dashboard_desktop_records.dart';
import 'dashboard_desktop_staff.dart';
import 'dashboard_desktop_system.dart';
import 'dashboard_screen.dart';

/// The pages of the desktop layout. The ones in the middle are the phone's sections, under the same names; the
/// Overview is the page a developer lands on, and "College figures" is the staff dashboard's last page (a developer
/// finds the figures on the Colleges page).
enum DeskSection {
  overview(AppIcons.overview),
  health(AppIcons.health, phone: DashSection.health, group: 'System'),
  aws(AppIcons.server, phone: DashSection.aws, group: 'System'),
  colleges(AppIcons.college, phone: DashSection.colleges, group: 'Records'),
  students(AppIcons.team, phone: DashSection.students, group: 'Records'),
  listings(AppIcons.items, phone: DashSection.listings, group: 'Records'),
  services(AppIcons.services, phone: DashSection.services, group: 'Records'),
  requests(AppIcons.lookingFor, phone: DashSection.requests, group: 'Records'),
  review(AppIcons.reviewQueue, phone: DashSection.review, group: 'Records'),
  ratings(AppIcons.rating, phone: DashSection.ratings, group: 'Records'),
  logins(AppIcons.signIns, phone: DashSection.logins, group: 'Records'),
  staff(AppIcons.staffInvite, phone: DashSection.staff, group: 'Records'),
  categories(AppIcons.categories, phone: DashSection.categories, group: 'Marketplace'),
  majors(AppIcons.major, phone: DashSection.majors, group: 'Marketplace'),
  mealMenu(AppIcons.mealMenu, phone: DashSection.mealMenu, group: 'Marketplace'),
  rules(AppIcons.rules, phone: DashSection.rules, group: 'Marketplace'),
  demo(AppIcons.demoData, phone: DashSection.demo, group: 'Tools'),
  log(AppIcons.recent, phone: DashSection.log, group: 'Tools'),
  figures(AppIcons.figures);

  const DeskSection(this.icon, {this.phone, this.group});

  final IconData icon;

  /// The phone's section this page is the desktop form of, or null for the two the phone has no chip for.
  final DashSection? phone;

  /// The small heading this page sits under in the rail, or null for one that stands alone.
  final String? group;

  /// The words in the rail: the phone section's own name, so the two layouts never call a section two things.
  String get label => phone?.label ?? (this == DeskSection.overview ? 'Overview' : 'College figures');

  /// The page for the phone's [section].
  static DeskSection of(DashSection section) => DeskSection.values.firstWhere((DeskSection s) => s.phone == section);

  /// A developer's pages, in the rail's order; and the two a member of college staff has.
  static const List<DeskSection> forDevelopers = <DeskSection>[
    overview,
    health,
    aws,
    colleges,
    students,
    listings,
    services,
    requests,
    review,
    ratings,
    logins,
    staff,
    categories,
    majors,
    mealMenu,
    rules,
    demo,
    log,
  ];
  static const List<DeskSection> forStaff = <DeskSection>[review, ratings, figures];
}

/// The desktop layout. [access] is what the server said this person may open, once it allowed this dashboard; until
/// then (still asking, could not ask, or not theirs) it is null and [instead] is what the page shows.
class DashDesktopShell extends ConsumerStatefulWidget {
  const DashDesktopShell({
    required this.kind,
    required this.access,
    required this.awsOff,
    required this.onBack,
    this.instead,
    this.onSettings,
    this.onSignOut,
    super.key,
  });

  final DashboardKind kind;
  final AdminAccess? access;

  /// True on a server with no AWS settings: the AWS page is then one calm panel.
  final bool awsOff;
  final VoidCallback onBack;
  final Widget? instead;

  /// Given when the dashboard is the account's whole app (college staff in the server build): the rail's foot then
  /// offers Settings and Sign out instead of the way back to LCM.
  final VoidCallback? onSettings;
  final VoidCallback? onSignOut;

  @override
  ConsumerState<DashDesktopShell> createState() => _DashDesktopShellState();
}

class _DashDesktopShellState extends ConsumerState<DashDesktopShell> {
  late DeskSection _section = _sections.first;

  /// The services waiting for review, for the number beside "Review queue" in the rail and the Overview's tile.
  /// Null until the first answer. Read when the dashboard opens and again whenever something on it changes.
  AdminAnswer<AdminList<ReviewService>>? _waiting;

  /// The ratings with an open report, for the number beside "Ratings" in the rail. Null until the first answer.
  AdminAnswer<AdminList<RatingRow>>? _reported;

  bool get _forDevelopers => widget.kind == DashboardKind.developer;

  List<DeskSection> get _sections => _forDevelopers ? DeskSection.forDevelopers : DeskSection.forStaff;

  @override
  void initState() {
    super.initState();
    if (widget.access != null) unawaited(_readWaiting());
  }

  @override
  void didUpdateWidget(DashDesktopShell old) {
    super.didUpdateWidget(old);
    // The server's answer arrived after the layout was first drawn.
    if (old.access == null && widget.access != null) unawaited(_readWaiting());
  }

  Future<void> _readWaiting() async {
    final AdminApi api = ref.read(adminApiProvider);
    final (AdminAnswer<AdminList<ReviewService>> waiting, AdminAnswer<AdminList<RatingRow>> reported) =
        await (api.reviewQueue(), api.findRatings(filter: RatingFilter.reported)).wait;
    if (mounted) {
      setState(() {
        _waiting = waiting;
        _reported = reported;
      });
    }
  }

  void _open(DeskSection section) {
    if (section != _section) setState(() => _section = section);
  }

  @override
  Widget build(BuildContext context) {
    final AdminAccess? access = widget.access;
    // A service approved or turned down (or anything else changed) moves the count.
    if (access != null) ref.listen<int>(dashChangesProvider, (_, _) => unawaited(_readWaiting()));
    final bool wideRail = deskRailIsWide(context);
    final List<DeskSection> sections = access == null ? const <DeskSection>[] : _sections;
    return DeskShell(
      rail: DeskRail(
        title: widget.kind.title,
        wide: wideRail,
        // The logo: Home for a developer (a student too); for staff, who see only the dashboard, its first page.
        onLogo: _forDevelopers
            ? () => context.go(RoutePaths.home)
            : () => _open(sections.isEmpty ? DeskSection.forStaff.first : sections.first),
        logoName: _forDevelopers ? 'Home' : 'Review queue',
        who: access == null ? null : DashWhoIsLooking(kind: widget.kind, access: access, inOneLine: false),
        pages: <DeskRailEntry>[
          for (final DeskSection section in sections)
            DeskRailEntry(
              key: Key('dash-nav-${section.name}'),
              icon: section.icon,
              label: section.label,
              group: section.group,
              selected: section == _section,
              // The number of services waiting, beside the review queue, and of open reports, beside Ratings.
              count: switch (section) {
                DeskSection.review => _waiting?.valueOrNull?.total,
                DeskSection.ratings => _reported?.valueOrNull?.total,
                _ => null,
              },
              countKey: Key('dash-nav-${section.name}-count'),
              onTap: () => _open(section),
            ),
        ],
        links: <DeskRailEntry>[
          // The public status page: for a developer, as on the phone.
          if (access != null && _forDevelopers)
            DeskRailEntry(
              key: const Key('dash-status-link'),
              icon: AppIcons.openPage,
              label: 'Open the public status page',
              onTap: () => unawaited(context.push(RoutePaths.status)),
            ),
          if (widget.onSettings case final VoidCallback settings?)
            DeskRailEntry(key: const Key('dash-settings'), icon: AppIcons.settings, label: 'Settings', onTap: settings),
          if (widget.onSignOut case final VoidCallback signOut?)
            DeskRailEntry(key: const Key('admin-sign-out'), icon: AppIcons.signOut, label: 'Sign out', onTap: signOut)
          else
            DeskRailEntry(key: const Key('page-back'), icon: AppIcons.back, label: 'Back to LCM', onTap: widget.onBack),
        ],
      ),
      // With the rail down to icons, who is looking is said across the top of the page instead.
      top: access != null && !wideRail
          ? DashWhoIsLooking(kind: widget.kind, access: access, inOneLine: true)
          : null,
      // "Checking…", "could not load" or "not for you": in the middle of the page.
      page: access == null ? DeskShell.instead(widget.instead) : _page(),
    );
  }

  /// The page of the section showing. Its key is the section's, so going to another section starts that page
  /// afresh, as choosing another section chip does on a phone.
  Widget _page() => KeyedSubtree(
    key: ValueKey<DeskSection>(_section),
    child: switch (_section) {
      DeskSection.overview => DeskOverviewPage(
        awsOff: widget.awsOff,
        waiting: _waiting,
        onOpen: _open,
        onReadWaiting: () => unawaited(_readWaiting()),
      ),
      DeskSection.health => const DeskHealthPage(),
      DeskSection.aws => DeskAwsPage(awsOff: widget.awsOff),
      DeskSection.colleges => const DeskCollegesPage(),
      DeskSection.students => const DeskStudentsPage(),
      DeskSection.listings => const DeskListingsPage(),
      DeskSection.services => const DeskServicesPage(),
      DeskSection.requests => const DeskRequestsPage(),
      DeskSection.review => const DeskReviewPage(),
      DeskSection.ratings => const DeskRatingsPage(),
      DeskSection.logins => const DeskLoginsPage(),
      DeskSection.staff => const DeskStaffPage(),
      DeskSection.categories => const DeskCategoriesPage(),
      DeskSection.majors => const DeskMajorsPage(),
      DeskSection.mealMenu => const DeskMealMenuPage(),
      DeskSection.rules => const DeskRulesPage(),
      DeskSection.demo => const DeskDemoPage(),
      DeskSection.log => const DeskLogPage(),
      DeskSection.figures => const DeskFiguresPage(),
    },
  );
}

/// Who is looking and for which college, in words (SRS 4.1.4, administrative context): the same three things the
/// phone's page starts with, under the same keys. [inOneLine] lays them side by side (across the top of the page,
/// when the rail is icons only); otherwise one under the other (in the rail).
class DashWhoIsLooking extends StatelessWidget {
  const DashWhoIsLooking({required this.kind, required this.access, required this.inOneLine, super.key});

  final DashboardKind kind;
  final AdminAccess access;
  final bool inOneLine;

  @override
  Widget build(BuildContext context) {
    final String? browsing = access.viewingCollegeName;
    return DashWho(
      icon: AppIcons.admin,
      words: dashContextWords(kind, access),
      scope: dashScopeWords(kind, access),
      also: browsing == null ? null : dashBrowsingWords(browsing),
      place: inOneLine ? DashWhoPlace.top : DashWhoPlace.rail,
    );
  }
}
