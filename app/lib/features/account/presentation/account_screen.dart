// The Account page (slides in over the tabs): who is signed in, what they own, and the way out. Spec 4.11, changed
// by the SRS on 2026-10-25 (SRS 3.1 and 4.1.4).
//
// Top to bottom: the big disc (the student's picture, or their initials; the header's small disc flies here and
// grows into it), their name (or username), their major (and class year when known), their rating (since slice 5:
// SRS 3.7, ratings from settled Looking For posts; it opens the list of the ratings about them, with Report, since
// ratings were approved on 2026-12-14), the "Verified ... student" chip, then the SECTIONS the router
// hands in, then DETAILS and "Sign out", which asks first.
//
// This page is a FRAME: it imports neither listings nor businesses. Each kind of thing a student owns is a section
// built in its own world and handed in by core/router/app_router.dart (the items section, since slice 3 the services
// section with "Create Service", and since slice 5 the Looking For requests with "Settle Bounty"), so the two kinds
// of data never meet here (AGENTS.md rule 7). The "Business Owner" chip beside "Verified" is handed in the same way:
// only the services world knows whether the student owns an approved service (SRS 3.4).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/rating_line.dart';
import '../../auth/data/account.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/session.dart';
import '../../auth/data/tenants.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({
    required this.itemsSection,
    this.servicesSection,
    this.requestsSection,
    this.ownerChip,
    this.dashboardSection,
    super.key,
  });

  /// The student's items for sale: their numbers, "Post a listing" and MY LISTINGS. Built by the listings world
  /// (features/listings/presentation/my_items_section.dart) and handed in by the router.
  final Widget itemsSection;

  /// The student's services: "Create Service" and MY SERVICES with each one's status, Edit and Delete. Built by the
  /// businesses world (features/businesses/presentation/my_services_section.dart) and handed in by the router.
  final Widget? servicesSection;

  /// The student's Looking For requests: "Post what you're looking for", then each request with its status and
  /// "Settle Bounty", Edit and Take down (SRS 3.7, Settle A Bounty; SRS 4.1.4). Built by the Bounty Board
  /// (features/bounties/presentation/my_bounties_section.dart) and handed in by the router.
  final Widget? requestsSection;

  /// The "Business Owner" chip, which shows itself only once one of the student's services is approved. Built by
  /// the businesses world and handed in by the router.
  final Widget? ownerChip;

  /// The row that opens the staff or developer dashboard (server build). It shows itself only when the server says
  /// this person may open one, and brings its own gap above, so for a student nothing is here at all. Built by the
  /// dashboards' feature (features/admin/presentation/dashboard_entry.dart) and handed in by the router.
  final Widget? dashboardSection;

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final bool? out = await showLcmGlassSheet<bool>(
      context: context,
      halfHeight: 0.34,
      builder: (BuildContext sheetContext) => _SignOutSheet(
        onSignOut: () => Navigator.of(sheetContext).pop(true),
        onStay: () => Navigator.of(sheetContext).pop(false),
      ),
    );
    if (out != true) return;
    // The router watches the session: with nobody signed in it shows the login screen, over everything.
    ref.read(sessionProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Account? account = ref.watch(currentAccountProvider);
    // Signing out takes this page away; for the one frame before it goes there is nobody to show.
    if (account == null) return const PushedPage(title: 'Account', slivers: <Widget>[]);
    final Tenant? college = tenantById(account.tenantId);
    final RatingSummary? rating = ref.watch(ratingSummaryProvider(account.id));
    final int? classYear = account.classYear;
    final String studies = classYear == null ? account.major : '${account.major} · Class of $classYear';

    return PushedPage(
      title: 'Account',
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s8, AppSpace.gutter, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // The header's small disc flies here and grows into this one (they share a hero tag).
                Center(
                  child: AccountAvatar(
                    key: const Key('account-avatar'),
                    initials: initialsFromName(account.displayName),
                    photo: account.photo,
                    size: AppCards.profileDisc,
                    hero: true,
                  ),
                ),
                const SizedBox(height: AppSpace.s16),
                Semantics(
                  header: true,
                  child: Text(
                    account.displayName,
                    key: const Key('account-name'),
                    textAlign: TextAlign.center,
                    style: AppType.title1,
                  ),
                ),
                // A student with a real name also shows their username; one without already shows it above.
                if (account.name != null) ...<Widget>[
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    '@${account.username}',
                    key: const Key('account-username'),
                    textAlign: TextAlign.center,
                    style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                  ),
                ],
                const SizedBox(height: AppSpace.s4),
                Text(
                  studies,
                  key: const Key('account-major'),
                  textAlign: TextAlign.center,
                  style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                ),
                const SizedBox(height: AppSpace.s4),
                // Their rating, from the Looking For posts other students settled with them (SRS 3.7). It opens the
                // list of the ratings about them, each with Report (rules approved 2026-12-14).
                Center(
                  key: const Key('account-rating'),
                  child: Semantics(
                    button: true,
                    label: '${rating?.spoken ?? 'No ratings yet'}. Open the ratings about you.',
                    excludeSemantics: true,
                    child: GestureDetector(
                      key: const Key('account-rating-open'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => unawaited(context.push<void>(RoutePaths.myRatings)),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Flexible(
                              child: rating == null
                                  ? Text(
                                      'No ratings yet',
                                      style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                                    )
                                  : RatingLine(words: rating.words, spoken: rating.spoken, style: AppType.subhead),
                            ),
                            const SizedBox(width: AppSpace.s4),
                            const Icon(AppIcons.chevron, size: AppSpace.s16, color: AppColors.inkTertiary),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (college != null || ownerChip != null) ...<Widget>[
                  const SizedBox(height: AppSpace.s12),
                  // A Wrap: at large text sizes the second chip moves under the first instead of being squeezed.
                  // No gap of its own: the owner chip brings its gap with it, so when it shows nothing the
                  // verified chip stays exactly in the middle.
                  Wrap(
                    alignment: WrapAlignment.center,
                    runSpacing: AppSpace.s8,
                    children: <Widget>[
                      if (college != null) _VerifiedChip(college: college),
                      ?ownerChip,
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.s24)),
        SliverToBoxAdapter(child: itemsSection),
        if (servicesSection != null) ...<Widget>[
          const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
          SliverToBoxAdapter(child: servicesSection),
        ],
        if (requestsSection != null) ...<Widget>[
          const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
          SliverToBoxAdapter(child: requestsSection),
        ],
        if (dashboardSection != null) SliverToBoxAdapter(child: dashboardSection),
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
        SliverToBoxAdapter(
          child: GroupedPanel(
            label: 'Details',
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
            dividers: true,
            children: <Widget>[
              FactRow(icon: AppIcons.username, label: 'Username', value: account.username),
              FactRow(
                key: const Key('account-college'),
                icon: AppIcons.college,
                label: 'College',
                value: college?.name ?? account.tenantId,
              ),
              FactRow(
                key: const Key('account-email'),
                icon: AppIcons.email,
                label: 'School email',
                value: account.email,
              ),
              FactRow(icon: AppIcons.major, label: 'Major', value: account.major),
              if (classYear != null) FactRow(icon: AppIcons.classYear, label: 'Class year', value: '$classYear'),
            ],
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(top: AppSpace.groupGap)),
        SliverToBoxAdapter(
          child: GroupedPanel(
            padding: EdgeInsets.zero,
            children: <Widget>[
              _SignOutRow(onTap: () => unawaited(_confirmSignOut(context, ref))),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Verified Lander student": a pale blue chip with the tick-in-a-badge icon, naming the student's college. Its
/// words carry the meaning; the colour only helps (spec 7). "Verified" means the school email passed the shape
/// check in the wizard; real verification arrives with AWS Cognito.
class _VerifiedChip extends StatelessWidget {
  const _VerifiedChip({required this.college});

  final Tenant college;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('account-verified'),
      constraints: const BoxConstraints(minHeight: AppCards.verifiedChipHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s4),
      decoration: const ShapeDecoration(color: AppColors.emblemFill, shape: StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(AppIcons.verified, size: AppSpace.s16, color: AppColors.brandBlue),
          const SizedBox(width: AppSpace.s4 + AppSpace.s2),
          Flexible(
            child: Text(
              'Verified ${college.shortName} student',
              style: AppType.footnoteStrong.copyWith(color: AppColors.brandBlue),
            ),
          ),
        ],
      ),
    );
  }
}

/// The "Sign out" row: red, with the door icon, the whole row one tap area.
class _SignOutRow extends StatelessWidget {
  const _SignOutRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Sign out',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('account-sign-out'),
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

/// The sheet that asks before signing out. Nothing on it is glass (it sits ON glass, spec 3.4).
class _SignOutSheet extends StatelessWidget {
  const _SignOutSheet({required this.onSignOut, required this.onStay});

  final VoidCallback onSignOut;
  final VoidCallback onStay;

  @override
  Widget build(BuildContext context) {
    // Scrolls, so at large text sizes the buttons are still reachable inside the sheet's fixed height.
    return SingleChildScrollView(
      // The top 20 points of a sheet hold its drag handle.
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: const Text('Sign out of LCM?', style: AppType.title3)),
          const SizedBox(height: AppSpace.s8),
          Text(
            usesServer
                ? 'To come back, sign in again. Your listings and chats are kept on LCM.'
                : 'To come back, sign in again. Your account and your bookmarks stay on this phone.',
            style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
          ),
          const SizedBox(height: AppSpace.s24),
          MainButton(key: const Key('sign-out-confirm'), label: 'Sign out', danger: true, onPressed: onSignOut),
          const SizedBox(height: AppSpace.s8),
          Semantics(
            button: true,
            label: 'Stay signed in',
            excludeSemantics: true,
            child: GestureDetector(
              key: const Key('sign-out-cancel'),
              behavior: HitTestBehavior.opaque,
              onTap: onStay,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                child: Center(
                  child: Text(
                    'Stay signed in',
                    style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
