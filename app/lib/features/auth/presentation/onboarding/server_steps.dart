// The three wizard screens only the SERVER build has (SDD 7.4, "Sign-in and onboarding"). The fourth, Major, is the
// same screen in both builds (major_step.dart).
//
//   1 of 4  College          the college LCM matched from the school email's ending, which the student confirms
//   2 of 4  Major            major_step.dart
//   3 of 4  Profile picture  initials for now: uploading a photo needs the server's Photos part, which is not
//                            connected yet, and the screen says so instead of pretending
//   4 of 4  Alerts           asks the browser for permission to show alerts; can be skipped. "Done" tells Serverpod
//                            the wizard is finished (completeOnboarding), which unlocks listing and chat
//
// By the time these open, Keycloak has already taken the name, school email, username and password and verified
// the email, so none of that is asked here.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/backend/browser_alerts.dart';
import '../../../../core/demo/outcome.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/account_avatar.dart';
import '../../../../core/widgets/haptics.dart';
import '../../data/account.dart';
import '../../data/major_providers.dart';
import '../../data/server_session.dart';
import '../../data/tenants.dart';
import '../gate_parts.dart';
import 'onboarding_draft.dart';
import 'onboarding_frame.dart';

/// Screen 1 of 4: confirm the college.
class CollegeConfirmStep extends ConsumerWidget {
  const CollegeConfirmStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ServerSessionState session = ref.watch(serverSessionProvider);
    final Account? account = session.account;
    final String college = session.collegeName ?? tenantById(account?.tenantId ?? '')?.name ?? 'Your college';

    void confirm() {
      if (account == null) return;
      playHaptic(ref, Haptic.selection);
      ref.read(onboardingDraftProvider.notifier).update((OnboardingDraft d) => d.copyWith(tenantId: account.tenantId));
      unawaited(context.push(RoutePaths.onboarding(OnboardingStep.major.name)));
    }

    void signOut() {
      playHaptic(ref, Haptic.selection);
      unawaited(ref.read(serverSessionProvider.notifier).signOut());
    }

    return OnboardingFrame(
      step: OnboardingStep.college,
      title: 'Is this your college?',
      lead: 'LCM matched it from your school email. You only see listings and messages from your own college.',
      buttonLabel: 'Yes, continue',
      onContinue: confirm,
      // No page sits behind the first screen: leaving the wizard here means signing out.
      onBack: signOut,
      trailing: GateLink(key: const Key('onboarding-sign-out'), label: 'Sign out', onBlue: true, onTap: signOut),
      card: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const GateLabel('College'),
          const SizedBox(height: AppSpace.s8),
          OnboardingChoice(
            key: const Key('college-matched'),
            title: college,
            detail: account == null ? null : 'Signed in as ${account.email}',
            selected: true,
            onTap: confirm,
          ),
          const SizedBox(height: AppSpace.s12),
          const Text(
            'Not your college? Sign out and sign up again with your own school email.',
            key: Key('college-not-mine'),
            style: AppType.footnote,
          ),
        ],
      ),
    );
  }
}

/// Screen 3 of 4: the profile picture. Initials only until photo upload is connected.
class ProfilePictureStep extends ConsumerWidget {
  const ProfilePictureStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Account? account = ref.watch(serverSessionProvider.select((ServerSessionState s) => s.account));
    final String name = account?.displayName ?? '';

    return OnboardingFrame(
      step: OnboardingStep.photo,
      title: 'Your profile picture',
      lead: 'Other students see it beside your listings and messages.',
      buttonLabel: 'Continue',
      onContinue: () {
        playHaptic(ref, Haptic.selection);
        unawaited(context.push(RoutePaths.onboarding(OnboardingStep.alerts.name)));
      },
      card: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AccountAvatar(
            key: const Key('onboarding-avatar'),
            initials: initialsFromName(name),
            size: AppCards.profileDisc + AppSpace.s24,
          ),
          const SizedBox(height: AppSpace.s12),
          Text(name, style: AppType.headline, textAlign: TextAlign.center),
          const SizedBox(height: AppSpace.s12),
          const Text(
            'Your initials show for now. Uploading a photo is not connected to the server yet; when it is, you add '
            'one from your Account page.',
            key: Key('onboarding-photo-unavailable'),
            style: AppType.footnote,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Screen 4 of 4: alerts, then Done.
class AlertsStep extends ConsumerStatefulWidget {
  const AlertsStep({super.key});

  @override
  ConsumerState<AlertsStep> createState() => _AlertsStepState();
}

class _AlertsStepState extends ConsumerState<AlertsStep> {
  late AlertsPermission _permission = ref.read(browserAlertsProvider).now();

  /// True between pressing Done and Serverpod's answer, so a second press does nothing.
  bool _saving = false;

  /// The sentence under the card after Done did not go through, or null.
  String? _problem;

  Future<void> _allow() async {
    playHaptic(ref, Haptic.selection);
    final AlertsPermission answer = await ref.read(browserAlertsProvider).ask();
    if (mounted) setState(() => _permission = answer);
  }

  Future<void> _done() async {
    if (_saving) return;
    final String? major = ref.read(onboardingDraftProvider).major;
    if (major == null) {
      // The router only opens this screen once a major is chosen; this is the last check before anything is sent.
      context.go(RoutePaths.onboarding(OnboardingStep.major.name));
      return;
    }
    setState(() {
      _saving = true;
      _problem = null;
    });
    final Outcome outcome = await ref.read(serverSessionProvider.notifier).finishOnboarding(major: major);
    if (!mounted) return;
    switch (outcome) {
      case Succeeded():
        playHaptic(ref, Haptic.success);
        // The answers are with Serverpod now; the browser's copy is no longer needed. The session says "ready",
        // and the router swaps the wizard for Home by itself.
        ref.read(onboardingDraftProvider.notifier).reset();
      case Invalid(:final Map<String, String> problems):
        final String? major = problems['major'];
        major == null ? _failed(problems.values.first) : _backToMajor(major);
      case NotAllowed(:final String reason):
        _failed(reason);
      case final Failed failed:
        _failed(failed.sentence('Not saved'));
    }
  }

  /// LCM refused the major itself (it left the list since it was picked): back to the Major step, which says so over
  /// the choices. The list is asked for again, so that the refused one is not offered a second time.
  void _backToMajor(String sentence) {
    playHaptic(ref, Haptic.error);
    ref.read(majorRefusalProvider.notifier).say(sentence);
    ref.read(onboardingDraftProvider.notifier).forgetMajor();
    unawaited(ref.read(serverMajorsProvider.notifier).refresh());
    context.go(RoutePaths.onboarding(OnboardingStep.major.name));
  }

  void _failed(String sentence) {
    playHaptic(ref, Haptic.error);
    setState(() {
      _saving = false;
      _problem = sentence;
    });
  }

  /// One sentence about where the browser stands.
  static String _status(AlertsPermission permission) => switch (permission) {
        AlertsPermission.allowed => 'This browser will show alerts from LCM.',
        AlertsPermission.blocked =>
          "This browser is set to block alerts from LCM. You can change that in the browser's settings for this site.",
        AlertsPermission.unsupported =>
          'This browser cannot show alerts here. On an iPhone, add LCM to the Home Screen first (Share, then Add to '
              'Home Screen) and open it from there.',
        AlertsPermission.notAsked => 'Tap Allow alerts and your browser asks you to confirm.',
      };

  @override
  Widget build(BuildContext context) {
    return OnboardingFrame(
      step: OnboardingStep.alerts,
      title: 'Turn on alerts?',
      lead: 'An alert tells you about a new message while LCM is closed. You can skip this: press Done.',
      buttonLabel: _saving ? 'Saving…' : (_problem == null ? 'Done' : 'Try again'),
      onContinue: () => unawaited(_done()),
      card: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(_status(_permission), key: const Key('alerts-status'), style: AppType.subhead),
          if (_permission == AlertsPermission.notAsked) ...<Widget>[
            const SizedBox(height: AppSpace.s4),
            GateLink(key: const Key('alerts-allow'), label: 'Allow alerts', onTap: () => unawaited(_allow())),
          ],
          const SizedBox(height: AppSpace.s12),
          const Text(
            'LCM installs from the browser on iPhone and Android alike. An iPhone shows alerts only once LCM is on '
            'the Home Screen.',
            style: AppType.footnote,
          ),
          const SizedBox(height: AppSpace.s8),
          const Text(
            'LCM does not send alerts yet: that part of the server is still being built. Allowing now means they '
            'start as soon as it is. New messages always show inside LCM.',
            key: Key('alerts-not-yet'),
            style: AppType.footnote,
          ),
          if (_problem != null) ...<Widget>[
            const SizedBox(height: AppSpace.s12),
            GateError(_problem!, key: const Key('alerts-error')),
          ],
        ],
      ),
    );
  }
}
