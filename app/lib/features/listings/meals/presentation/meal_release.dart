// RULE: the student who claimed a meal may RELEASE it, which puts it back up for someone else if its release time
// has not passed. This file is the whole of that rule on screen: the quiet "Release this meal" under the pass, and
// the question it asks first.
//
// Benny approved it in a blanket way on 2026-12-16 (it was not one of his own decisions), so it is kept apart and
// easy to take out. TO REMOVE IT: delete this file, the lines in meal_pass_screen.dart that show [MealReleaseLink],
// and that page's `_releasing` note. (The interface keeps its `release` call; nothing would press it.)
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/demo/outcome.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../../core/widgets/haptics.dart';
import '../data/meal.dart';
import '../data/meal_words.dart';
import '../data/meals_providers.dart';

/// "Release this meal", under the pass of the student who claimed it: white words on the pass's deep blue, a
/// 44-point target. It asks first; [onReleased] runs once LCM has released the meal.
class MealReleaseLink extends ConsumerWidget {
  const MealReleaseLink({required this.pass, required this.onReleased, this.onReleasing, super.key});

  final MealPass pass;
  final VoidCallback onReleased;

  /// One of a trade's two meals: "Cancel trade" in its place, which hands both meals back (2026-12-20).
  bool get _trade => pass.isTrade;

  /// Told true just before the release is sent, and false again if it did not go through, so the pass page can tell
  /// its own release from the meal being taken from it.
  final ValueChanged<bool>? onReleasing;

  Future<void> _ask(BuildContext context, WidgetRef ref) async {
    playHaptic(ref, Haptic.selection);
    final MealsTodayController meals = ref.read(mealsTodayProvider.notifier);
    final bool released = await showConfirmSheet(
      context,
      title: _trade ? cancelTradeTitle : releaseTitle,
      message: _trade ? cancelTradeMessage(pass) : releaseMessage(pass),
      confirmLabel: _trade ? cancelTradeConfirm : releaseConfirm,
      cancelLabel: _trade ? cancelTradeCancel : releaseCancel,
      notDone: _trade ? cancelTradeNotDone : releaseNotDone,
      confirmKey: const Key('meal-release-confirm'),
      cancelKey: const Key('meal-release-cancel'),
      // In a laptop-width window the question is a dialog in the middle of it.
      asDialog: isDesktopWidth(context),
      onConfirm: () async {
        onReleasing?.call(true);
        final Outcome outcome =
            _trade ? await meals.cancelTrade(pass.offerId) : await meals.release(pass.offerId);
        if (outcome is! Succeeded) onReleasing?.call(false);
        return outcome;
      },
    );
    if (released) onReleased();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DeskPressable(
      key: Key(_trade ? 'meal-cancel-trade' : 'meal-release'),
      onTap: () => _ask(context, ref),
      semantics: _trade ? cancelTradeAction : releaseAction,
      // The ring goes round the words, not round the 44-point tap area, whose ring touched "Open chat" just above
      // (2026-12-17).
      ownRing: true,
      builder: (BuildContext context, DeskStates s) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          child: Center(
            widthFactor: 1,
            child: CustomPaint(
              foregroundPainter: DeskFocusRing(show: s.focused, radius: AppRadius.tag, colour: AppColors.brandFlame),
              child: Text(
                _trade ? cancelTradeAction : releaseAction,
                style: AppType.subheadStrong.copyWith(
                  color: AppColors.white,
                  // Under the mouse the words are underlined, as a link is.
                  decoration: s.hovered || s.pressed ? TextDecoration.underline : TextDecoration.none,
                  decorationColor: AppColors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
