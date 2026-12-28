// Wizard step 4: the major the student is pursuing (SRS 3.1, step 3). Home's second row ("for your major") reads
// it, so a new student's Home is tuned to them from the first minute. The list is the server's in the server build,
// already here in the wizard (data/major_providers.dart).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/haptics.dart';
import '../../data/major_providers.dart';
import '../gate_parts.dart';
import 'onboarding_draft.dart';
import 'onboarding_frame.dart';

class MajorStep extends ConsumerStatefulWidget {
  const MajorStep({super.key});

  @override
  ConsumerState<MajorStep> createState() => _MajorStepState();
}

class _MajorStepState extends ConsumerState<MajorStep> {
  /// True after Continue was pressed with no major chosen.
  bool _missing = false;

  void _choose(String major) {
    playHaptic(ref, Haptic.selection);
    ref.read(onboardingDraftProvider.notifier).update((OnboardingDraft d) => d.copyWith(major: major));
    ref.read(majorRefusalProvider.notifier).say(null);
    setState(() => _missing = false);
  }

  void _continue() {
    if (ref.read(onboardingDraftProvider).major == null) {
      playHaptic(ref, Haptic.error);
      setState(() => _missing = true);
      return;
    }
    playHaptic(ref, Haptic.selection);
    unawaited(context.push(RoutePaths.onboarding(OnboardingStep.photo.name)));
  }

  @override
  Widget build(BuildContext context) {
    final List<String> majors = ref.watch(majorCatalogProvider).open;
    final String? refused = ref.watch(majorRefusalProvider);
    final String? chosen = ref.watch(onboardingDraftProvider.select((OnboardingDraft d) => d.major));
    return OnboardingFrame(
      step: OnboardingStep.major,
      title: 'What is your major?',
      lead: 'Home has a row of listings that sellers marked as useful for your major.',
      buttonLabel: 'Continue',
      onContinue: _continue,
      card: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const GateLabel('Major', required: true),
          const SizedBox(height: AppSpace.s8),
          // The error sits above the list, so it is seen without scrolling past every row.
          if (refused != null || _missing) ...<Widget>[
            GateError(refused ?? 'Choose your major to go on.', key: const Key('major-error')),
            const SizedBox(height: AppSpace.s8),
          ],
          for (final String major in majors) ...<Widget>[
            OnboardingChoice(
              key: Key('major-$major'),
              title: major,
              selected: major == chosen,
              onTap: () => _choose(major),
            ),
            const SizedBox(height: AppSpace.s8),
          ],
        ],
      ),
    );
  }
}
