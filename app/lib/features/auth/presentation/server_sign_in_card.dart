// What the sign-in screen's glass card holds in the SERVER build (SDD 7.4): no username and no password field,
// because LCM never handles a password. "Sign in" and "Create an account" both send the browser to Keycloak's own
// LCM-themed pages (sign-up, login, the email-verification step, password reset), and Keycloak sends it back signed
// in. The card also says what is happening while LCM finds out who is signed in, and what went wrong when it
// could not: every case in features/auth/data/server_session.dart has its words here.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/brand_spinner.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../data/server_session.dart';
import 'gate_parts.dart';

class ServerSignInCard extends ConsumerWidget {
  const ServerSignInCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? setupProblem = backendSetupProblem;
    final ServerSessionState session = ref.watch(serverSessionProvider);
    // A staff invitation's own answer (expired, withdrawn, already used) is not about students: the card leaves out
    // "Students and alumni only." then (2026-12-20).
    final bool aboutInvitation =
        session.step == SignInStep.refused && (session.message ?? '').toLowerCase().contains('invitation');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Semantics(
          header: true,
          child: const Text('Sign in', key: Key('sign-in-title'), style: AppType.title3),
        ),
        if (!aboutInvitation) ...<Widget>[
          const SizedBox(height: AppSpace.s4),
          const Text('Students and alumni only.', key: Key('login-who-for'), style: AppType.footnote),
        ],
        const SizedBox(height: AppSpace.s16),
        if (setupProblem != null)
          GateError(setupProblem, key: const Key('login-setup-error'))
        else
          ..._forStep(context, ref, session),
      ],
    );
  }

  List<Widget> _forStep(BuildContext context, WidgetRef ref, ServerSessionState session) {
    final ServerSession actions = ref.read(serverSessionProvider.notifier);

    void go(Future<void> Function() action) {
      playHaptic(ref, Haptic.selection);
      unawaited(action());
    }

    switch (session.step) {
      case SignInStep.starting:
      case SignInStep.loading:
      case SignInStep.onboarding:
      case SignInStep.ready:
        // The last two only show for the instant before the router swaps this screen for the wizard or Home.
        return <Widget>[
          Row(
            key: const Key('login-checking'),
            children: <Widget>[
              const BrandSpinner(),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Text(
                  session.step == SignInStep.starting ? 'Checking whether you are signed in…' : 'Opening LCM…',
                  style: AppType.subhead,
                ),
              ),
            ],
          ),
        ];
      case SignInStep.signedOut:
        return <Widget>[
          MainButton(
            key: const Key('login-submit'),
            label: 'Sign in',
            flame: true,
            onPressed: () => go(actions.signIn),
          ),
          const SizedBox(height: AppSpace.s4),
          GateLink(
            key: const Key('login-create'),
            label: 'Create an account',
            onTap: () => go(() => actions.signIn(createAccount: true)),
          ),
          const SizedBox(height: AppSpace.s8),
          const Text(
            "Both open LCM's sign-in page, then bring you back here. A new account needs your school email, one ending in .edu; LCM "
            'sends it a link to confirm it is yours.',
            key: Key('login-how'),
            style: AppType.footnote,
          ),
        ];
      case SignInStep.refused:
        return <Widget>[
          GateError(session.message ?? 'LCM could not open an account for you.', key: const Key('login-error')),
          if (session.who?.email != null) ...<Widget>[
            const SizedBox(height: AppSpace.s8),
            Text('Signed in as ${session.who!.email}', key: const Key('login-who'), style: AppType.footnote),
          ],
          const SizedBox(height: AppSpace.s16),
          MainButton(key: const Key('login-sign-out'), label: 'Sign out', onPressed: () => go(actions.signOut)),
        ];
      case SignInStep.unreachable:
        return <Widget>[
          GateError(session.message ?? "LCM can't reach its server from this network.", key: const Key('login-error')),
          const SizedBox(height: AppSpace.s16),
          MainButton(
            key: const Key('login-retry'),
            label: 'Try again',
            flame: true,
            onPressed: () => go(actions.retry),
          ),
          if (session.hasSomebody) ...<Widget>[
            const SizedBox(height: AppSpace.s4),
            GateLink(key: const Key('login-sign-out'), label: 'Sign out', onTap: () => go(actions.signOut)),
          ],
          // When LCM cannot be reached, the next question is whether it is LCM or this network: the public status
          // page answers it, and is where a developer starts a stopped database.
          const SizedBox(height: AppSpace.s4),
          GateLink(
            key: const Key('login-status-card'),
            label: 'Is LCM up? Open the status page',
            onTap: () => go(() => context.push<void>(RoutePaths.status)),
          ),
        ];
    }
  }
}
