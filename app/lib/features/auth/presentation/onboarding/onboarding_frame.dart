// The frame every step of the create-an-account wizard sits in: the login screen's blue backdrop, a back button,
// "STEP 2 OF 5", the step's question in big white words, one glass card holding the step's answer, and the flame
// Continue button at the bottom (it rides above the keyboard). Also the choice row the college and major steps
// use. One frame, so the five steps look like one wizard.
//
// In a laptop-width window the step is a stage of ONE size in the middle of the window, top to bottom as well as
// side to side: Back, the question, the glass card and, under the card's right end, Continue as wide as its word.
// The card's foot and the button are in the same place on every step ([OnboardingFrame._deskStage]).
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/glass/lcm_glass.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/util/words.dart' show keepLastTwo;
import '../../../../core/widgets/browser_edges.dart';
import '../../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../../core/widgets/dashboard/dashboard_layout.dart';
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
    // A laptop-width window: the step is a stage of one size in the middle of the window ([_deskStage]).
    if (isDesktopWidth(context)) return _backdrop(_deskStage(context, safe, keyboard));
    // With the keyboard up the button sits 12 above it; otherwise 12 above the home bar's strip.
    final double bottom = (keyboard > safe.bottom ? keyboard : safe.bottom) + AppSpace.s12;
    final Widget button = MainButton(
      key: const Key('onboarding-continue'),
      label: buttonLabel,
      flame: true,
      // It stands on the blue backdrop: the keyboard's ring is the flame there.
      ringColour: AppColors.brandFlame,
      onPressed: onContinue,
    );

    return _backdrop(
      Padding(
        padding: EdgeInsets.only(top: safe.top, bottom: bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _topRow(context),
            Expanded(
              child: SingleChildScrollView(
                key: const Key('onboarding-scroll'),
                padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s8, AppSpace.s24, AppSpace.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    ..._question(title: title, lead: lead),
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
              child: button,
            ),
          ],
        ),
      ),
    );
  }

  /// The wizard's ground: the sign-in screen's blue, with light clock and battery icons over it.
  Widget _backdrop(Widget child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: BrowserEdges(
          top: AppGate.background.colors.first,
          bottom: AppGate.background.colors.last,
          child: GlassSchemeScope(
            scheme: GlassScheme.light,
            child: DecoratedBox(decoration: const BoxDecoration(gradient: AppGate.background), child: child),
          ),
        ),
      );

  /// The row over the step: Back at its start, and the step's own link (the photo step's "Skip") at its end.
  Widget _topRow(BuildContext context) => SizedBox(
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
      );

  /// "STEP 2 OF 5", the step's question and the sentence under it.
  List<Widget> _question({required String title, required String lead}) => <Widget>[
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
      ];

  /// THE LAPTOP'S STAGE. Every step is the same box, [_DeskStage.width] by [_DeskStage.height], in the middle of
  /// the window (top to bottom as well as side to side, so no half of the window is left empty). Inside it, top to
  /// bottom: Back, the question, the glass card, and Continue under the card's right end.
  ///
  /// The card takes whatever height the question leaves, whatever the step holds, so its foot and the button under
  /// it are in the SAME PLACE on every step: going on, the eye and the mouse stay where they are. A step taller
  /// than the card (the list of majors) scrolls inside it, and the button stays in view.
  ///
  /// The question and the sentence keep their last two words together, so neither ends in a word alone on a line
  /// ("... never see" / "it.").
  Widget _deskStage(BuildContext context, EdgeInsets safe, double keyboard) {
    final double bottom = keyboard > safe.bottom ? keyboard : safe.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(0, safe.top + _DeskStage.margin, 0, bottom + _DeskStage.margin),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _DeskStage.width, maxHeight: _DeskStage.height),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _topRow(context),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s8, AppSpace.s24, AppSpace.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: _question(title: keepLastTwo(title), lead: keepLastTwo(lead)),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s24),
                  child: LcmGlassSurface(
                    key: const Key('onboarding-card'),
                    tier: GlassTier.card,
                    radius: AppRadius.sheet,
                    // The card's corners cut what scrolls inside it.
                    child: ClipRSuperellipse(
                      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.sheet)),
                      child: SingleChildScrollView(
                        key: const Key('onboarding-scroll'),
                        padding: const EdgeInsets.all(AppSpace.s24),
                        child: card,
                      ),
                    ),
                  ),
                ),
              ),
              // Continue right under the card it answers, as wide as its word. (The width is measured from the
              // word, and the button then fills it: that keeps the word in the middle of its pill, top to bottom.)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20, AppSpace.s24, 0),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: IntrinsicWidth(
                    child: MainButton(
                      key: const Key('onboarding-continue'),
                      label: buttonLabel,
                      flame: true,
                      ringColour: AppColors.brandFlame,
                      onPressed: onContinue,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The size of a wizard step in a laptop-width window: a card's width, and tall enough for the step with the most
/// in it that is not a list (a username and two passwords) to show whole. A shorter window makes it shorter.
abstract final class _DeskStage {
  static const double width = 560;
  static const double height = 640;

  /// The least room between the stage and the window's top and bottom edges.
  static const double margin = AppSpace.s24;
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
    // A stop for the Tab key too, pressed by Enter and Space, with the focus ring (2026-12-17): a college or a major
    // can be chosen without a mouse. A tap is as it was.
    return DeskPressable(
      onTap: onTap,
      selected: selected,
      semantics: detail == null ? title : '$title. $detail',
      focusOnPress: false,
      ringRadius: AppRadius.field,
      builder: (BuildContext context, DeskStates s) => Container(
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
    );
  }
}
