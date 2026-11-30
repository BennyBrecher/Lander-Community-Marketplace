// The frame every step of the create-an-account wizard sits in: the login screen's blue backdrop, a back button,
// "STEP 2 OF 5", the step's question in big white words, one glass card holding the step's answer, and the flame
// Continue button at the bottom (it rides above the keyboard). Also the choice row the college and major steps
// use. One frame, so the five steps look like one wizard.
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/glass/lcm_glass.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/main_button.dart';
import 'onboarding_draft.dart';

class OnboardingFrame extends StatelessWidget {
  const OnboardingFrame({
    required this.step,
    required this.title,
    required this.lead,
    required this.card,
    required this.buttonLabel,
    required this.onContinue,
    this.trailing,
    this.onBack,
    super.key,
  });

  final OnboardingStep step;

  /// What the back button does. Null = go back one page, the usual. The server build's first screen has no page
  /// behind it, so it hands in "sign out" instead.
  final VoidCallback? onBack;

  /// The step's question ("Which college are you from?").
  final String title;

  /// One sentence under it saying why it is asked.
  final String lead;

  /// What goes on the glass card: the fields or choices.
  final Widget card;

  final String buttonLabel;
  final VoidCallback onContinue;

  /// Something for the top-right corner (the photo step's "Skip").
  final Widget? trailing;

  /// Back: to the page underneath when there is one. A wizard opened in the middle (the server build brings a
  /// student back to the screen they left, SDD 7.4) has no page underneath, so Back opens the step before instead.
  void _back(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    final int at = OnboardingStep.inOrder.indexOf(step);
    if (at > 0) context.go(RoutePaths.onboarding(OnboardingStep.inOrder[at - 1].name));
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final double keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // With the keyboard up the button sits 12 above it; otherwise 12 above the home bar's strip.
    final double bottom = (keyboard > safe.bottom ? keyboard : safe.bottom) + AppSpace.s12;

    // Light clock and battery icons over the deep blue.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: GlassSchemeScope(
        scheme: GlassScheme.light,
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppGate.background),
          child: Padding(
            padding: EdgeInsets.only(top: safe.top, bottom: bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                  height: AppMetrics.headerHeight,
                  child: Row(
                    children: <Widget>[
                      const SizedBox(width: AppSpace.chromeInset),
                      // White on blue glass: an ink arrow would be lost against the deep blue behind it.
                      LcmGlassIconButton(
                        key: const Key('onboarding-back'),
                        label: 'Back',
                        icon: AppIcons.back,
                        scheme: GlassScheme.board,
                        onPressed: onBack ?? () => _back(context),
                      ),
                      const Spacer(),
                      ?trailing,
                      const SizedBox(width: AppSpace.chromeInset),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    key: const Key('onboarding-scroll'),
                    padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s8, AppSpace.s24, AppSpace.s24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          'STEP ${step.number} OF ${OnboardingStep.inOrder.length}',
                          key: const Key('onboarding-step'),
                          style: AppType.kicker.copyWith(color: AppColors.whiteSoft),
                        ),
                        const SizedBox(height: AppSpace.s8),
                        Semantics(
                          header: true,
                          child: Text(title, style: AppType.title1.copyWith(color: AppColors.white)),
                        ),
                        const SizedBox(height: AppSpace.s8),
                        Text(lead, style: AppType.body.copyWith(color: AppColors.whiteSoft)),
                        const SizedBox(height: AppSpace.s24),
                        LcmGlassSurface(
                          key: const Key('onboarding-card'),
                          tier: GlassTier.card,
                          radius: AppRadius.sheet,
                          padding: const EdgeInsets.all(AppSpace.s24),
                          child: card,
                        ),
                      ],
                    ),
                  ),
                ),
                // 12 of air between the scrolling card and the button, so the card never runs straight into it.
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.chromeInset, AppSpace.s12, AppSpace.chromeInset, 0),
                  child: MainButton(
                    key: const Key('onboarding-continue'),
                    label: buttonLabel,
                    flame: true,
                    onPressed: onContinue,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One choice in a list (a college, a major): solid white, the whole row one tap area. The chosen one has a
/// 2-point blue outline AND a tick, so the colour is never the only sign (spec 7).
class OnboardingChoice extends StatelessWidget {
  const OnboardingChoice({
    required this.title,
    required this.selected,
    required this.onTap,
    this.detail,
    super.key,
  });

  final String title;
  final String? detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: detail == null ? title : '$title. $detail',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppCards.formRow),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.field),
            border: Border.all(
              color: selected ? AppColors.brandBlueBright : AppColors.fieldBorder,
              width: selected ? AppGate.errorOutline : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(title, style: selected ? AppType.subheadStrong : AppType.subhead),
                    if (detail != null) ...<Widget>[
                      const SizedBox(height: AppSpace.s2),
                      Text(detail!, style: AppType.footnote),
                    ],
                  ],
                ),
              ),
              if (selected) ...<Widget>[
                const SizedBox(width: AppSpace.s8),
                const Icon(AppIcons.tick, size: AppSpace.s20, color: AppColors.brandBlueBright),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
