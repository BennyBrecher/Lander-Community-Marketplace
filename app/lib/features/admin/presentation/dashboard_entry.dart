// The ways INTO the dashboards: one row that opens the developer dashboard or the staff dashboard.
//
// - On the Account page (server build): [DashboardEntry] asks the server what the signed-in person may open and
//   shows the row only when the answer says so; a student sees nothing here. Account is a frame that is handed its
//   sections by the router, and this is one of them.
// - On the demo build's admin page: [DashboardLinkRow] itself, placed by that page for the demo developer and the
//   demo college staff.
//
// Hiding the row protects nothing, and is not meant to: the server checks every dashboard call (see
// dashboard_screen.dart).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';

/// One row that opens a dashboard: the shield, its name, one line saying what is in it, and a chevron.
class DashboardLinkRow extends ConsumerWidget {
  const DashboardLinkRow({required this.developer, super.key});

  /// True opens the developer dashboard; false the staff dashboard.
  final bool developer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String label = developer ? 'Developer dashboard' : 'Staff dashboard';
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          playHaptic(ref, Haptic.selection);
          unawaited(context.push(developer ? RoutePaths.dev : RoutePaths.staff));
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppCards.formRow),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              children: <Widget>[
                const Icon(AppIcons.admin, size: AppMetrics.discIcon, color: AppColors.brandBlueBright),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(label, style: AppType.headline.copyWith(color: AppColors.brandBlueBright)),
                      Text(
                        developer
                            ? 'Database, email and server status, colleges, students, listings, sign-ins.'
                            : "The service review queue and your college's figures.",
                        style: AppType.footnote,
                      ),
                    ],
                  ),
                ),
                const Icon(AppIcons.chevron, size: AppSpace.s24, color: AppColors.inkTertiary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Account's dashboard section: the row for whichever dashboard the server says this person may open, or nothing.
/// It brings its own gap above, so when it shows nothing the page closes up.
class DashboardEntry extends ConsumerWidget {
  const DashboardEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AdminAccess? access = ref.watch(adminAccessProvider)?.valueOrNull;
    if (access == null) return const SizedBox.shrink();
    // A developer in LCM whose sign-in lacks Keycloak's role still gets the row: the page it opens says why the
    // tools stay closed, which is the one place they can find that out.
    final bool developer = access.developer || access.developerWithoutToken;
    if (!developer && !access.staff) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.groupGap),
      child: GroupedPanel(
        key: const Key('account-dashboard'),
        label: 'Dashboard',
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
        children: <Widget>[
          DashboardLinkRow(
            key: Key(developer ? 'account-dashboard-dev' : 'account-dashboard-staff'),
            developer: developer,
          ),
        ],
      ),
    );
  }
}
