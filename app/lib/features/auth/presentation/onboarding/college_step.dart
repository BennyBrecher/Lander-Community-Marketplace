// Wizard step 1: which college the student is from (SRS 3.1, step 1). The college decides which school email
// endings are accepted next, and, as LCM grows, whose listings and services the student sees.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/haptics.dart';
import '../../data/tenants.dart';
import '../gate_parts.dart';
import 'onboarding_draft.dart';
import 'onboarding_frame.dart';

class CollegeStep extends ConsumerStatefulWidget {
  const CollegeStep({super.key});

  @override
  ConsumerState<CollegeStep> createState() => _CollegeStepState();
}

class _CollegeStepState extends ConsumerState<CollegeStep> {
  /// True after Continue was pressed with no college chosen.
  bool _missing = false;

  void _choose(Tenant tenant) {
    playHaptic(ref, Haptic.selection);
    ref.read(onboardingDraftProvider.notifier).update((OnboardingDraft d) => d.copyWith(tenantId: tenant.id));
    setState(() => _missing = false);
  }

  void _continue() {
    if (ref.read(onboardingDraftProvider).tenantId == null) {
      playHaptic(ref, Haptic.error);
      setState(() => _missing = true);
      return;
    }
    playHaptic(ref, Haptic.selection);
    unawaited(context.push(RoutePaths.onboarding(OnboardingStep.email.name)));
  }

  @override
  Widget build(BuildContext context) {
    final String? chosen = ref.watch(onboardingDraftProvider.select((OnboardingDraft d) => d.tenantId));
    return OnboardingFrame(
      step: OnboardingStep.college,
      title: 'Which college are you from?',
      lead: 'LCM is only for the students and alumni of the colleges it serves.',
      buttonLabel: 'Continue',
      onContinue: _continue,
      card: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const GateLabel('College', required: true),
          const SizedBox(height: AppSpace.s8),
          for (final Tenant tenant in tenants) ...<Widget>[
            OnboardingChoice(
              key: Key('college-${tenant.id}'),
              title: tenant.name,
              detail: 'School email ending in ${tenant.domainsInWords}',
              selected: tenant.id == chosen,
              onTap: () => _choose(tenant),
            ),
            const SizedBox(height: AppSpace.s8),
          ],
          if (_missing) const GateError('Choose your college to go on.', key: Key('college-error')),
        ],
      ),
    );
  }
}
