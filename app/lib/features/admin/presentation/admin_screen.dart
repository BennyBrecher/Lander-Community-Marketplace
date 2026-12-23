// The admin dashboard (SRS 2.3 C: college staff and developers get "a different POV than the student users", a
// "backend CMS dashboard"; SRS 4.1.4, Administrative context: it "shall identify the current administrator's role
// and tenant context" and "present only the data and actions available to that role and tenant").
//
// An admin account sees only this page (and Settings, and a service's flyer as a preview): the router sends it here
// and keeps it out of the student app; a student who asks for it is sent Home.
//
// Top to bottom: who is signed in, with their role and college in words ("College staff · Lander College", or
// "Developer · All colleges"); for a developer, a college switcher (All colleges, or one); the services section
// (the review queue and the services by status); the listings section (by status, and the deleted ones still in
// bookmarks); and Sign out.
//
// THIS PAGE IS A FRAME (docs/srs-conformance-plan.md, section 2.3; AGENTS.md rule 7). It imports neither listings
// nor businesses. The router hands it the two sections as builders; the frame decides which college they cover and
// passes that in. The sections' providers and the writes check the admin's role and college again on their own.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import '../../auth/data/tenants.dart';
import 'dashboard_entry.dart';

/// Builds one section of the dashboard for the college [tenantFilter] (null = every college the admin may see).
typedef AdminSectionBuilder = Widget Function(String? tenantFilter);

/// "College staff · Lander College", "Developer · All colleges", "Developer · Sample College (demo)": the role and
/// the college the dashboard is showing, in words (SRS 4.1.4).
String adminContextWords(Account admin, String? tenantFilter) {
  final String college = tenantFilter == null ? 'All colleges' : (tenantById(tenantFilter)?.name ?? tenantFilter);
  return '${admin.role.label} · $college';
}

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({required this.servicesSection, required this.listingsSection, super.key});

  /// The review queue and the services by status, built by the businesses world.
  final AdminSectionBuilder servicesSection;

  /// The item listings by status, built by the listings world.
  final AdminSectionBuilder listingsSection;

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  /// The developer's choice of college; null = all. College staff never choose: theirs is fixed.
  String? _college;

  @override
  Widget build(BuildContext context) {
    final Account? admin = ref.watch(currentAccountProvider);
    // Signing out takes this page away; for the one frame before it goes there is nobody to show.
    if (admin == null || !admin.role.mayOpenDashboard) return const PushedPage(title: 'Admin', slivers: <Widget>[]);
    final bool developer = admin.role == AccountRole.developer;
    // College staff only ever see their own college (SRS 2.3 C); a developer sees all, or the one chosen.
    final String? tenantFilter = developer ? _college : admin.tenantId;
    // In a sentence the made-up college goes by its short name ("Sample College's"), not its list name with "(demo)".
    final Tenant? chosen = tenantFilter == null ? null : tenantById(tenantFilter);
    final String scope = tenantFilter == null
        ? 'You see every college\'s services and listings.'
        : 'You see ${chosen == null ? tenantFilter : (chosen.isSample ? chosen.shortName : chosen.name)}\'s '
            'services and listings only.';

    return PushedPage(
      title: 'Admin',
      // In a laptop's window: a column in the middle, not the phone's page stretched across it.
      laptopWidth: AppDesk.readingWidth + 2 * AppSpace.gutter,
      // Nothing to go back to: the dashboard is an admin's home. The gear opens Settings (and its demo controls).
      leading: LcmGlassIconButton(
        key: const Key('admin-settings'),
        label: 'Settings',
        icon: AppIcons.settings,
        onPressed: () => context.push(RoutePaths.settings),
      ),
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s8, AppSpace.gutter, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(child: AccountAvatar(initials: initialsFromName(admin.displayName), size: 64)),
                const SizedBox(height: AppSpace.s12),
                Semantics(
                  header: true,
                  child: Text(
                    admin.displayName,
                    key: const Key('admin-name'),
                    textAlign: TextAlign.center,
                    style: AppType.title2,
                  ),
                ),
                const SizedBox(height: AppSpace.s8),
                Center(child: _ContextChip(words: adminContextWords(admin, tenantFilter))),
                const SizedBox(height: AppSpace.s8),
                Text(
                  scope,
                  key: const Key('admin-scope'),
                  textAlign: TextAlign.center,
                  style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                ),
              ],
            ),
          ),
        ),
        // The way into the new dashboard for this role (database and server status and the record tools for a
        // developer; the review queue and figures for college staff). It runs on made-up data here, in the demo build.
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
        SliverToBoxAdapter(
          child: GroupedPanel(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
            children: <Widget>[
              DashboardLinkRow(key: Key(developer ? 'admin-open-dev' : 'admin-open-staff'), developer: developer),
            ],
          ),
        ),
        if (developer) ...<Widget>[
          const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
          SliverToBoxAdapter(
            child: GroupedPanel(
              key: const Key('admin-college-switcher'),
              label: 'College',
              children: <Widget>[
                InsetChipWrap(
                  children: <Widget>[
                    InsetChip(
                      key: const Key('admin-college-all'),
                      label: 'All colleges',
                      selected: _college == null,
                      onTap: () {
                        playHaptic(ref, Haptic.selection);
                        setState(() => _college = null);
                      },
                    ),
                    for (final Tenant t in tenants)
                      InsetChip(
                        key: Key('admin-college-${t.id}'),
                        label: t.name,
                        selected: _college == t.id,
                        onTap: () {
                          playHaptic(ref, Haptic.selection);
                          setState(() => _college = t.id);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
        SliverToBoxAdapter(child: widget.servicesSection(tenantFilter)),
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
        SliverToBoxAdapter(child: widget.listingsSection(tenantFilter)),
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
        SliverToBoxAdapter(
          child: GroupedPanel(
            padding: EdgeInsets.zero,
            children: <Widget>[AdminSignOutRow(onTap: () => unawaited(confirmSignOut(context, ref)))],
          ),
        ),
      ],
    );
  }
}

/// The role and college, on a pale blue chip with the admin shield. Its words carry the meaning.
class _ContextChip extends StatelessWidget {
  const _ContextChip({required this.words});

  final String words;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('admin-context'),
      constraints: const BoxConstraints(minHeight: AppCards.verifiedChipHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s4),
      decoration: const ShapeDecoration(color: AppColors.emblemFill, shape: StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(AppIcons.admin, size: AppSpace.s16, color: AppColors.brandBlue),
          const SizedBox(width: AppSpace.s4 + AppSpace.s2),
          Flexible(child: Text(words, style: AppType.footnoteStrong.copyWith(color: AppColors.brandBlue))),
        ],
      ),
    );
  }
}

/// "Sign out of LCM?", and signing out once it is confirmed. College staff's way out: from this page in the practice
/// copy, and from the staff dashboard itself in the server build (dashboard_screen.dart).
Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  playHaptic(ref, Haptic.selection);
  final bool out = await showConfirmSheet(
    context,
    title: 'Sign out of LCM?',
    message: 'To come back, sign in again from the login screen.',
    confirmLabel: 'Sign out',
    cancelLabel: 'Stay signed in',
    notDone: 'Not signed out',
    // Signing out happens on this phone only, so it always works; the router then shows the login screen.
    onConfirm: () => const Succeeded(),
    confirmKey: const Key('sign-out-confirm'),
    cancelKey: const Key('sign-out-cancel'),
  );
  if (out) ref.read(sessionProvider.notifier).signOut();
}

/// The "Sign out" row: red, with the door icon, the whole row one tap area.
class AdminSignOutRow extends StatelessWidget {
  const AdminSignOutRow({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Sign out',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('admin-sign-out'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppCards.formRow),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(AppIcons.signOut, size: AppMetrics.discIcon, color: AppColors.danger),
                const SizedBox(width: AppSpace.s8),
                Text('Sign out', style: AppType.headline.copyWith(color: AppColors.danger)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
