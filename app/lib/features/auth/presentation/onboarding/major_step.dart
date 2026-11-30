// Wizard step 4: the major the student is pursuing (SRS 3.1, step 3). Home's second row ("for your major") reads
// it, so a new student's Home is tuned to them from the first minute.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/haptics.dart';
import '../../data/majors.dart';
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
    final String? chosen = ref.watch(onboardingDraftProvider.select((OnboardingDraft d) => d.major));
    return OnboardingFrame(
      step: OnboardingStep.major,
      title: 'What is your major?',
      lead: 'Home shows you what students in your major are selling first.',
      buttonLabel: 'Continue',
      onContinue: _continue,
      card: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const GateLabel('Major', required: true),
          const SizedBox(height: AppSpace.s8),
          // The error sits above the list, so it is seen without scrolling past eleven rows.
          if (_missing) ...<Widget>[
            const GateError('Choose your major to go on.', key: Key('major-error')),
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
