// "Give my meal": the two-tap post. Benny's words (2026-12-09): "a two-tap 'my lunch is free today' post that
// expires at the cut-off". Tap one picks the meal, tap two confirms; it ends by itself at that meal's release time.
//
// The choices are the meals of today whose release time is still ahead. One the student already gave stays in the
// list, greyed, with the reason under it. When only one meal can be given it is already picked, so one tap does it.
// On a phone it is a sheet at its content's height; in a laptop-width window a dialog. What LCM says back lands in
// plain words above the button: a refusal ("Lunch is already free for everyone since 4:30 PM."), or a failure with
// "Try again" and the choice kept.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/demo/outcome.dart';
import '../../../../core/glass/lcm_glass.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../../core/widgets/dashboard/dashboard_sheets.dart';
import '../../../../core/widgets/error_line.dart';
import '../../../../core/widgets/haptics.dart';
import '../../../../core/widgets/sheet_measure.dart';
import '../../../../core/widgets/toast.dart';
import '../data/meal.dart';
import '../data/meal_asks.dart';
import '../data/rule_one_claim.dart';
import '../data/meal_menu.dart';
import '../data/meal_words.dart';
import '../data/meals_providers.dart';
import 'meal_dish_picker.dart';

/// The meals of [today] the give sheet lists: the ones whose release time is still ahead. (Since 2026-12-20 the
/// sheet also asks, once a meal is picked, "What did you order?": today's menu for that meal, first "Not sure".)
List<MealPeriod> openMealPeriods(MealsToday today) => <MealPeriod>[
      for (final MealPeriod period in today.periods)
        if (period.open) period,
    ];

/// True when the student already gave their [type] meal today (one they took back does not count).
bool alreadyGaveToday(MealsToday today, MealType type) =>
    today.myOffers.any((MealOffer offer) => offer.type == type && offer.state != MealOfferState.withdrawn);

/// True when the student can answer another student's [type] ask now, by the facts the server refuses on
/// (meals.giveMealToAsk): they have not given that meal today and have no trade up for it. Otherwise Home's card and
/// the board's note offer no "Give my meal" (2026-12-20).
bool canAnswerAsk(MealsToday today, MealType type) =>
    !alreadyGaveToday(today, type) && !today.myTrades.any((MealTrade t) => t.type == type && t.isLive);

/// True when the student can take another student's [type] trade now (meals.takeMealTrade): as for an ask, and they
/// do not already hold a meal of that time (the one-claim rule: a trade gives them one).
bool canTakeTrade(MealsToday today, MealType type) =>
    canAnswerAsk(today, type) && oneClaimPerMeal(today.myClaims, type) == null;

/// The meals of [today] the student can still give.
List<MealPeriod> givableMealPeriods(MealsToday today) => <MealPeriod>[
      for (final MealPeriod period in openMealPeriods(today))
        if (!alreadyGaveToday(today, period.type)) period,
    ];

/// Opens the give sheet for [today]. Once a meal is given the sheet closes and a toast says until when it is up;
/// Home's row shows it by then. Completes with the meal given, or null.
Future<MealPeriod?> showGiveMealSheet(BuildContext context, MealsToday today) async {
  Widget sheet(BuildContext _) => GiveMealSheet(today: today);
  final MealPeriod? gave = isDesktopWidth(context)
      ? await showDeskDialog<MealPeriod>(context, builder: sheet)
      : await showLcmGlassSheet<MealPeriod>(
          context: context,
          // The light sheet wherever it opens, as the other meal sheets (meal_actions.dart).
          scheme: GlassScheme.light,
          panelHeight: GiveMealSheet.fittedHeight(context, today),
          maxWidth: dashSheetMaxOuterWidth,
          builder: sheet,
        );
  if (gave != null && context.mounted) {
    showLcmToast(context, scheme: GlassScheme.light, message: mealIsUpWords(gave.type, gave.releaseAt));
  }
  return gave;
}

class GiveMealSheet extends ConsumerStatefulWidget {
  const GiveMealSheet({required this.today, super.key});

  /// "Today" as it stood when the sheet opened. (If it has moved on since, LCM's answer says so.)
  final MealsToday today;

  /// How far a choice's words sit from its row's start: the round mark and the gap after it.
  static const double _markRoom = AppMetrics.discIcon + AppSpace.s12;

  /// True when the sheet asks "What did you order?": the menu has a dish for a meal still open.
  static bool _asksDish(MealsToday today) =>
      openMealPeriods(today).any((MealPeriod p) => dishesOf(today.menu, p.type).isNotEmpty);

  static String _detail(MealsToday today, MealPeriod period) =>
      alreadyGaveToday(today, period.type) ? alreadyGaveWords(period.type) : releasedAtWords(period);

  /// The height of one choice's row: its two lines, and at least a form row.
  static double _rowHeight(SheetMeasure m, MealsToday today, MealPeriod period) => math.max(
        AppCards.formRow,
        m.text(period.type.label, AppType.body, width: m.width - _markRoom) +
            m.text(_detail(today, period), AppType.footnote, width: m.width - _markRoom) +
            2 * AppSpace.s8,
      );

  /// The height of the sheet's panel on a phone: its content's height, part by part, as [build] lays it out, ending
  /// one margin under "Cancel" as the confirm sheets do.
  static double fittedHeight(BuildContext context, MealsToday today) {
    final SheetMeasure m =
        SheetMeasure(context, maxOuterWidth: dashSheetMaxOuterWidth, maxWordsWidth: dashSheetMaxWidth);
    double rows = 0;
    for (final MealPeriod period in openMealPeriods(today)) {
      rows += _rowHeight(m, today, period);
    }
    final double content = AppSpace.s20 +
        AppSpace.s16 +
        m.text(giveSheetTitle, AppType.title3) +
        AppSpace.s8 +
        m.text(giveSheetIntro, AppType.subhead) +
        AppSpace.s16 +
        rows +
        // The dish question, once a meal is picked (the taller of the two, so the sheet does not grow under it).
        (_asksDish(today)
            ? AppSpace.s12 + m.text(whatDidYouOrderWords, AppType.subheadStrong) + AppSpace.s8 + AppCards.formRow
            : 0) +
        AppSpace.s16 +
        m.buttons +
        AppSpace.s24;
    return m.fittedHeight(content);
  }

  @override
  ConsumerState<GiveMealSheet> createState() => _GiveMealSheetState();
}

class _GiveMealSheetState extends ConsumerState<GiveMealSheet> {
  /// The meal picked. When only one can be given it is picked already.
  late MealPeriod? _chosen = () {
    final List<MealPeriod> givable = givableMealPeriods(widget.today);
    return givable.length == 1 ? givable.single : null;
  }();

  /// What the student ordered, or null for "Not sure" (the default: givers often do not know).
  MealDish? _dish;

  /// A refusal or a failure, said above the button.
  String? _problem;

  /// False once LCM said no for good: trying the same meal again would only fail the same way.
  bool _canRetry = true;
  bool _waiting = false;

  bool get _ready => _chosen != null && !_waiting && _canRetry;

  Future<void> _give() async {
    final MealPeriod? chosen = _chosen;
    if (chosen == null || !_ready) return;
    setState(() {
      _waiting = true;
      _problem = null;
    });
    final Outcome outcome = await ref.read(mealsTodayProvider.notifier).give(chosen.type, dishId: _dish?.id);
    if (!mounted) return;
    if (outcome.succeeded) {
      playHaptic(ref, Haptic.success);
      Navigator.of(context).pop(chosen);
      return;
    }
    playHaptic(ref, Haptic.error);
    setState(() {
      _waiting = false;
      _problem = mealProblemWords(outcome);
      // A request that did not get through may be tried again; a refusal may not.
      _canRetry = outcome is Failed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool desktop = DashDesktop.of(context);
    final MealsToday today = widget.today;
    final MealPeriod? chosen = _chosen;
    final String? problem = _problem;
    final String main = _waiting
        ? 'Giving…'
        : problem != null && _canRetry
            ? 'Try again'
            : chosen == null
                ? chooseMealWords
                : giveButtonWords(chosen.type);
    return DashSheetBody(
      children: <Widget>[
        Semantics(
          header: true,
          child: const Text(giveSheetTitle, key: Key('give-title'), style: AppType.title3),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(
          giveSheetIntro,
          key: const Key('give-intro'),
          style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
        ),
        const SizedBox(height: AppSpace.s16),
        for (final MealPeriod period in openMealPeriods(today))
          _MealChoice(
            key: Key('give-${period.type.name}'),
            title: period.type.label,
            detail: GiveMealSheet._detail(today, period),
            chosen: chosen?.type == period.type,
            onTap: alreadyGaveToday(today, period.type) || _waiting
                ? null
                : () {
                    playHaptic(ref, Haptic.selection);
                    setState(() {
                      // Another meal has another menu: a dish picked for the first is not carried over.
                      if (_chosen?.type != period.type) _dish = null;
                      _chosen = period;
                      // Another meal is another request: it may be tried.
                      _problem = null;
                      _canRetry = true;
                    });
                  },
          ),
        // Shown whenever the menu has a dish for a meal still open, so the sheet keeps one height; greyed until a meal
        // with dishes is picked.
        if (GiveMealSheet._asksDish(today)) ...<Widget>[
          const SizedBox(height: AppSpace.s12),
          Text(whatDidYouOrderWords, style: AppType.subheadStrong),
          const SizedBox(height: AppSpace.s8),
          MealDishField(
            key: const Key('give-dish'),
            question: whatDidYouOrderWords,
            words: _dish?.name ?? notSureWords,
            onTap: _waiting || chosen == null || dishesOf(today.menu, chosen.type).isEmpty
                ? null
                : () async {
                    final DishChoice? choice = await showMealDishPicker(
                      context,
                      title: whatDidYouOrderWords,
                      dishes: dishesOf(today.menu, chosen.type),
                      first: notSureWords,
                      chosenId: _dish?.id,
                    );
                    if (choice != null && mounted) setState(() => _dish = choice.dish);
                  },
          ),
        ],
        const SizedBox(height: AppSpace.s16),
        if (problem != null) ...<Widget>[
          if (desktop)
            ErrorLine(problem, key: const Key('give-problem'))
          else
            Center(child: ErrorLine(problem, key: const Key('give-problem'), centred: true)),
          const SizedBox(height: AppSpace.s12),
        ],
        DashSheetButtons(
          mainKey: const Key('give-confirm'),
          label: main,
          onPressed: _ready ? () => unawaited(_give()) : null,
          cancelKey: const Key('give-cancel'),
          onCancel: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// One meal to pick: a round mark (filled when chosen), its name, and one line under it. The whole row is the
/// target; Tab reaches it and Space or Enter picks it. With no [onTap] it is greyed and cannot be picked.
class _MealChoice extends StatelessWidget {
  const _MealChoice({required this.title, required this.detail, required this.chosen, required this.onTap, super.key});

  final String title;
  final String detail;
  final bool chosen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    return DeskPressable(
      semantics: '$title. $detail',
      // On a phone a tap leaves the keyboard's place where it was, as the star picker's does: a glass sheet goes up to
      // its full height whenever something inside it takes that place.
      focusOnPress: MediaQuery.sizeOf(context).width >= AppDesk.from,
      selected: chosen,
      // Heard as one of two radio buttons, chosen or not (2026-12-17: heard as plain buttons).
      oneOf: true,
      ringRadius: AppRadius.field,
      onTap: onTap,
      builder: (BuildContext context, DeskStates _) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppCards.formRow),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
          child: Row(
            children: <Widget>[
              Icon(
                chosen ? AppIcons.done : AppIcons.choiceOff,
                size: AppMetrics.discIcon,
                color: chosen ? AppColors.brandBlueBright : AppColors.inkTertiary,
              ),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(title, style: AppType.body.copyWith(color: enabled ? AppColors.ink : AppColors.inkTertiary)),
                    Text(detail, style: AppType.footnote),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
