// Wizard step 2: the student's school email (SRS 2.2: only verified students). The accepted endings come from
// the college chosen in step 1 (tenants.dart), so this screen never types a domain itself.
//
// DEMO: only the SHAPE of the address is checked. Nothing is emailed; real proof (a code sent to the address)
// arrives with AWS Cognito. The card says so in one line.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/haptics.dart';
import '../../data/accounts_repository.dart';
import '../../data/lander_email.dart';
import '../../data/tenants.dart';
import '../gate_parts.dart';
import 'onboarding_draft.dart';
import 'onboarding_frame.dart';

class EmailStep extends ConsumerStatefulWidget {
  const EmailStep({super.key});

  @override
  ConsumerState<EmailStep> createState() => _EmailStepState();
}

class _EmailStepState extends ConsumerState<EmailStep> {
  // Starts with whatever was typed here before, so Back and forward again keeps it.
  late final TextEditingController _email = TextEditingController(text: ref.read(onboardingDraftProvider).email);
  final FocusNode _focus = FocusNode();

  /// The sentence under the field after a refused Continue, or null.
  String? _problem;

  @override
  void dispose() {
    _email.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _typed(String text) {
    ref.read(onboardingDraftProvider.notifier).update((OnboardingDraft d) => d.copyWith(email: text));
    if (_problem != null) setState(() => _problem = null);
  }

  void _continue(Tenant tenant) {
    final String email = _email.text;
    final String? problem = email.trim().isEmpty
        ? 'Type your school email.'
        : !isSchoolEmail(email, tenant.emailDomains)
            ? 'That is not a ${tenant.name} address. Use one ending in ${tenant.domainsInWords}.'
            : ref.read(accountsProvider.notifier).isEmailTaken(email, tenant.id)
                ? 'This email already has an account on this phone. Go back and sign in instead.'
                : null;
    if (problem != null) {
      playHaptic(ref, Haptic.error);
      setState(() => _problem = problem);
      _focus.requestFocus();
      return;
    }
    playHaptic(ref, Haptic.selection);
    unawaited(context.push(RoutePaths.onboarding(OnboardingStep.account.name)));
  }

  @override
  Widget build(BuildContext context) {
    // The router only lets a student reach this step after choosing a college, so there always is one.
    final Tenant tenant = ref.watch(onboardingDraftProvider.select((OnboardingDraft d) => d.tenant)) ?? landerCollege;
    return OnboardingFrame(
      step: OnboardingStep.email,
      title: 'What is your school email?',
      lead: 'It shows you are a ${tenant.shortName} student or alumnus. Other students never see it.',
      buttonLabel: 'Continue',
      onContinue: () => _continue(tenant),
      card: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const GateLabel('School email', required: true),
          const SizedBox(height: AppSpace.s8),
          GateField(
            key: const Key('onboarding-email'),
            controller: _email,
            focus: _focus,
            error: _problem != null,
            placeholder: 'you@${tenant.emailDomains.first}',
            keyboardType: TextInputType.emailAddress,
            action: TextInputAction.done,
            autofill: const <String>[AutofillHints.email],
            onChanged: _typed,
            onSubmitted: () => _continue(tenant),
          ),
          const SizedBox(height: AppSpace.s8),
          if (_problem != null)
            GateError(_problem!, key: const Key('onboarding-email-error'))
          else
            Text(
              'Your address ending in ${tenant.domainsInWords}.',
              key: const Key('onboarding-email-helper'),
              style: AppType.footnote,
            ),
          const SizedBox(height: AppSpace.s12),
          const Text('Demo: only the address\'s shape is checked. Nothing is emailed yet.', style: AppType.footnote),
        ],
      ),
    );
  }
}
