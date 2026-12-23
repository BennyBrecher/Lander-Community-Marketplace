// "Try the demo": a glass sheet of one-tap demo accounts, opened from the login screen. Tapping one signs in as
// that made-up person; they have no password, so they cannot be reached any other way. Demo build only.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/haptics.dart';
import '../data/demo_accounts.dart';
import '../data/session.dart';

/// Opens the sheet. Choosing an entry closes it and signs in; the router then swaps the login screen for Home.
Future<void> showDemoAccountsSheet(BuildContext context, WidgetRef ref) async {
  Widget sheet(BuildContext sheetContext) => _DemoAccountsSheet(
        onChoose: (String accountId) => Navigator.of(sheetContext).pop(accountId),
      );
  // In a laptop-width window: a dialog in the middle of it.
  final String? chosen = isDesktopWidth(context)
      ? await showDeskDialog<String>(context, builder: sheet)
      : await showLcmGlassSheet<String>(context: context, halfHeight: 0.58, builder: sheet);
  if (chosen == null || !context.mounted) return;
  becomeDemoPerson(ref, chosen);
}

/// Signs in as the demo person [accountId], as choosing them on the sheet does: true when it did. The Account page's
/// switch between the two demo students (features/account/presentation/demo_person_switch.dart) comes here too.
bool becomeDemoPerson(WidgetRef ref, String accountId) {
  final bool signedIn = ref.read(sessionProvider.notifier).signInAs(accountId);
  if (signedIn) playHaptic(ref, Haptic.success);
  return signedIn;
}

class _DemoAccountsSheet extends StatelessWidget {
  const _DemoAccountsSheet({required this.onChoose});

  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    // Scrolls, so at large text sizes every entry is still reachable inside the sheet's fixed height.
    return SingleChildScrollView(
      // The top 20 points of a sheet hold its drag handle.
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: const Text('Try the demo', style: AppType.title3)),
          const SizedBox(height: AppSpace.s4),
          const Text(
            'Sign in as a made-up student. Demo accounts have no password and exist only in this demo build.',
            style: AppType.footnote,
          ),
          const SizedBox(height: AppSpace.s16),
          for (final DemoSignIn entry in demoSignIns)
            Semantics(
              button: true,
              label: 'Sign in as ${entry.title}. ${entry.detail}',
              excludeSemantics: true,
              child: GestureDetector(
                key: Key('demo-sign-in-${entry.accountId}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => onChoose(entry.accountId),
                child: KeyboardReach(
                  // A stop for the Tab key, chosen by Enter and Space, with the ring while the keyboard is on it.
                  onPressed: () => onChoose(entry.accountId),
                  ringRadius: AppRadius.thumb,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: AppCards.formRow),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                      child: Row(
                        children: <Widget>[
                          AccountAvatar(initials: initialsFromName(entry.title)),
                          const SizedBox(width: AppSpace.s12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(entry.title, style: AppType.subheadStrong),
                                const SizedBox(height: AppSpace.s2),
                                Text(entry.detail, style: AppType.footnote),
                              ],
                            ),
                          ),
                          const Icon(AppIcons.chevron, size: AppSpace.s24, color: AppColors.inkTertiary),
                        ],
                      ),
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
