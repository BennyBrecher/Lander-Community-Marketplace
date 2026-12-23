// What a student does with someone else's ask or trade, and with their own, wherever it is shown (Home's row, a note
// on the Bounty Board): each asks first, in a sheet on a phone and a dialog in a laptop's window, and says what came
// of it. Also the one calm way in to the three meal actions ("Give, ask or trade").
//
//   ANSWER AN ASK  "Give Shmuel Tessler your lunch?": the dish question when the ask said "Any dish" (a named dish is
//                  given as that dish), then the meal is given straight to the asker.
//   TAKE A TRADE   "Trade with Eitan Roth?": when the post wants one dish the step says what goes each way; when it
//                  wants anything else the taker says what they have first. The pass of the meal they get opens.
//   DELETE         the student's own ask or trade post, while it is up.
import 'dart:async';

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/demo/outcome.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../../core/widgets/dashboard/dashboard_sheets.dart';
import '../../../../core/widgets/error_line.dart';
import '../../../../core/widgets/form_parts.dart';
import '../../../../core/widgets/sheet_measure.dart';
import '../../../../core/widgets/haptics.dart';
import '../../../../core/widgets/toast.dart';
import '../../../../core/glass/lcm_glass.dart';
import '../data/meal.dart';
import '../data/meal_asks.dart';
import '../data/meal_menu.dart';
import '../data/meal_words.dart';
import '../data/meals_providers.dart';
import 'give_meal_sheet.dart';
import 'meal_dish_picker.dart';

/// Opens a meal sheet: a dialog in a laptop-width window, a glass sheet on a phone. The phone's sheet is the light
/// one wherever it opens (over the Bounty Board's navy too, where it used to take the board's colours and its dark
/// words became unreadable), and it is [fitted] tall: it ends one margin under its last button.
Future<T?> _showMealSheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  required double Function(SheetMeasure m) fitted,
}) =>
    isDesktopWidth(context)
        ? showDeskDialog<T>(context, builder: builder)
        : showLcmGlassSheet<T>(
            context: context,
            scheme: GlassScheme.light,
            panelHeight: _mealSheetMeasure(context).fittedHeight(fitted(_mealSheetMeasure(context))),
            maxWidth: dashSheetMaxOuterWidth,
            builder: builder,
          );

SheetMeasure _mealSheetMeasure(BuildContext context) =>
    SheetMeasure(context, maxOuterWidth: dashSheetMaxOuterWidth, maxWordsWidth: dashSheetMaxWidth);

/// The top of a meal sheet down to its title's last line ([DashSheetBody]: the handle's 20 points, then 16).
double _sheetTop(SheetMeasure m, String title) => AppSpace.s20 + AppSpace.s16 + m.text(title, AppType.title3);

/// A sheet that asks one dish question and then confirms ([_GiveToAskSheet], [_TakeTradeSheet]): its title, its
/// sentence (the longest it may say), the question's label and its row, both buttons and the bottom margin.
double _dishQuestionSheetHeight(SheetMeasure m, String title, List<String> sentences, String question,
        {bool required = false}) =>
    _sheetTop(m, title) +
    AppSpace.s8 +
    sentences.map((String w) => m.text(w, AppType.subhead)).fold<double>(0, math.max) +
    AppSpace.s16 +
    m.label(question, required: required) +
    AppCards.formRow +
    AppSpace.s16 +
    m.buttons +
    AppSpace.s24;

/// "Give my meal" on someone's ask. Completes with true once given.
Future<bool> answerAsk(BuildContext context, WidgetRef ref, MealAsk ask) async {
  playHaptic(ref, Haptic.medium);
  final MealsTodayController meals = ref.read(mealsTodayProvider.notifier);
  final List<MealDish> menu = dishesOf(ref.read(mealsTodayProvider)?.menu ?? const <MealDish>[], ask.type);
  final bool done;
  if (ask.dishId != null || menu.isEmpty) {
    done = await showConfirmSheet(
      context,
      title: giveToAskTitle(ask),
      message: giveToAskMessage(ask),
      confirmLabel: giveToAskConfirm,
      cancelLabel: 'Cancel',
      notDone: giveToAskNotDone,
      confirmKey: const Key('meal-give-to-ask-confirm'),
      danger: false,
      cancelKey: const Key('meal-give-to-ask-cancel'),
      asDialog: isDesktopWidth(context),
      scheme: GlassScheme.light,
      onConfirm: () => meals.giveToAsk(ask.id),
    );
  } else {
    done = await _showMealSheet<bool>(
          context,
          (_) => _GiveToAskSheet(ask: ask, menu: menu),
          fitted: (SheetMeasure m) => _dishQuestionSheetHeight(
            m,
            giveToAskTitle(ask),
            <String>[giveToAskMessage(ask)],
            whatDidYouOrderWords,
          ),
        ) ??
        false;
  }
  if (done && context.mounted) showLcmToast(context, scheme: GlassScheme.light, message: gaveToAskToast(ask));
  return done;
}

/// "Trade" on someone's trade post. The pass of the meal the student gets opens once traded.
Future<void> takeTrade(BuildContext context, WidgetRef ref, MealTrade trade) async {
  playHaptic(ref, Haptic.medium);
  final GoRouter router = GoRouter.of(context);
  final MealsTodayController meals = ref.read(mealsTodayProvider.notifier);
  final List<MealDish> menu = dishesOf(ref.read(mealsTodayProvider)?.menu ?? const <MealDish>[], trade.type);
  final bool hadLiveAsk = hasLiveAskFor(ref.read(mealsTodayProvider), trade.type);
  String? got;
  if (trade.wantDishId != null) {
    final String want = trade.wantDishName!;
    await showConfirmSheet(
      context,
      title: takeTradeTitle(trade),
      message: takeTradeMessage(trade, want),
      confirmLabel: takeTradeConfirm,
      cancelLabel: 'Cancel',
      notDone: takeTradeNotDone,
      confirmKey: const Key('meal-take-trade-confirm'),
      danger: false,
      cancelKey: const Key('meal-take-trade-cancel'),
      asDialog: isDesktopWidth(context),
      scheme: GlassScheme.light,
      onConfirm: () async {
        final Outcome outcome = await meals.takeTrade(trade.id);
        if (outcome case Succeeded(:final String? id)) got = id;
        return outcome;
      },
    );
  } else {
    final List<MealDish> mine = <MealDish>[
      for (final MealDish d in menu)
        if (d.id != trade.haveDishId) d,
    ];
    got = await _showMealSheet<String>(
      context,
      (_) => _TakeTradeSheet(trade: trade, menu: mine),
      fitted: (SheetMeasure m) => _dishQuestionSheetHeight(
        m,
        takeTradeTitle(trade),
        <String>[
          _TakeTradeSheet.pickWords(trade),
          for (final MealDish d in mine) takeTradeMessage(trade, d.name),
        ],
        whatDoYouHave,
        required: true,
      ),
    );
  }
  final String? offer = got;
  if (offer != null) {
    if (context.mounted) sayAskCameDown(context, hadAsk: hadLiveAsk, type: trade.type);
    unawaited(router.push(RoutePaths.mealPass(offer)));
  }
}

/// True when [today] holds the student's own live ask for [type]: taking a trade or claiming a meal of that time
/// closes it (the approved rule), and the app then says so once ([sayAskCameDown]).
bool hasLiveAskFor(MealsToday? today, MealType type) =>
    today?.myAsks.any((MealAsk a) => a.type == type && a.isLive) ?? false;

/// After a trade or a claim: "Your lunch ask came down." when the student had a live ask for that meal time, which
/// the rule closed and which does not come back if the trade is later canceled (2026-12-21: nothing said so). From
/// facts the app already holds, in both builds.
void sayAskCameDown(BuildContext context, {required bool hadAsk, required MealType type}) {
  if (!hadAsk) return;
  showLcmToast(context, scheme: GlassScheme.light, message: askCameDownWords(type));
}

/// "Delete" on the student's own ask.
Future<void> deleteMyAsk(BuildContext context, WidgetRef ref, MealAsk ask) async {
  playHaptic(ref, Haptic.selection);
  final MealsTodayController meals = ref.read(mealsTodayProvider.notifier);
  final bool done = await showConfirmSheet(
    context,
    title: deleteAskTitle(ask),
    message: deleteWantMessage(ask.releaseAt),
    confirmLabel: deleteConfirm,
    cancelLabel: deleteCancel,
    notDone: deleteNotDone,
    confirmKey: const Key('meal-delete-confirm'),
    cancelKey: const Key('meal-delete-cancel'),
    asDialog: isDesktopWidth(context),
    scheme: GlassScheme.light,
    onConfirm: () => meals.deleteAsk(ask.id),
  );
  if (done && context.mounted) showLcmToast(context, scheme: GlassScheme.light, message: deletedToast);
}

/// "Delete" on the student's own trade post.
Future<void> deleteMyTrade(BuildContext context, WidgetRef ref, MealTrade trade) async {
  playHaptic(ref, Haptic.selection);
  final MealsTodayController meals = ref.read(mealsTodayProvider.notifier);
  final bool done = await showConfirmSheet(
    context,
    title: deleteTradeTitle(trade),
    message: deleteWantMessage(trade.releaseAt),
    confirmLabel: deleteConfirm,
    cancelLabel: deleteCancel,
    notDone: deleteNotDone,
    confirmKey: const Key('meal-delete-confirm'),
    cancelKey: const Key('meal-delete-cancel'),
    asDialog: isDesktopWidth(context),
    scheme: GlassScheme.light,
    onConfirm: () => meals.deleteTrade(trade.id),
  );
  if (done && context.mounted) showLcmToast(context, scheme: GlassScheme.light, message: deletedToast);
}

/// The one way in to the three actions. "Give my meal" opens the give sheet; the other two open the Looking For form
/// with Meal chosen, on Ask or on Trade. Completes with the meal given, when one was.
Future<MealPeriod?> showMealActions(BuildContext context, WidgetRef ref, MealsToday today) async {
  playHaptic(ref, Haptic.selection);
  final GoRouter router = GoRouter.of(context);
  final bool canGive = givableMealPeriods(today).isNotEmpty;
  final String? picked = await _showMealSheet<String>(
    context,
    (_) => _MealActionsSheet(canGive: canGive),
    fitted: (SheetMeasure m) => _MealActionsSheet.fittedHeight(m, canGive: canGive),
  );
  if (picked == null || !context.mounted) return null;
  switch (picked) {
    case 'give':
      return showGiveMealSheet(context, today);
    case 'ask':
      unawaited(router.push(RoutePaths.newMealAsk));
    case 'trade':
      unawaited(router.push(RoutePaths.newMealTrade));
  }
  return null;
}

class _MealActionsSheet extends StatelessWidget {
  const _MealActionsSheet({required this.canGive});

  final bool canGive;

  static String _giveHint(bool canGive) => canGive ? giveMealHint : 'You already gave every meal still open today.';

  /// Its height on a phone, part by part as [build] lays it out, ending one margin under "Close".
  static double fittedHeight(SheetMeasure m, {required bool canGive}) {
    // A choice's row: its two lines and 8 points above and below, at least a form row; the chevron and its 12-point
    // side padding take their room from the words' width.
    double row(String title, String hint) {
      final double words = m.width - 2 * AppSpace.s12 - AppSpace.s24;
      return math.max(
        AppCards.formRow,
        m.text(title, AppType.body, width: words) + m.text(hint, AppType.footnote, width: words) + 2 * AppSpace.s8,
      );
    }

    return _sheetTop(m, mealActionsTitle) +
        AppSpace.s12 +
        row(giveMealAction, _giveHint(canGive)) +
        row(askForMealAction, askMealHint) +
        row(tradeMyMealAction, tradeMealHint) +
        AppSpace.s12 +
        math.max(AppMetrics.minTapTarget, m.line(AppType.subheadStrong)) +
        AppSpace.s24;
  }

  @override
  Widget build(BuildContext context) {
    Widget choice(String key, String title, String hint, {bool enabled = true}) => DeskPressable(
          key: Key('meal-action-$key'),
          onTap: enabled ? () => Navigator.of(context).pop(key) : null,
          semantics: '$title. $hint',
          ringRadius: AppRadius.field,
          focusOnPress: MediaQuery.sizeOf(context).width >= AppDesk.from,
          builder: (BuildContext context, DeskStates s) => Container(
            constraints: const BoxConstraints(minHeight: AppCards.formRow),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s8),
            decoration: ShapeDecoration(
              color: s.hovered || s.pressed ? AppColors.rowHover : AppColors.transparent,
              shape: const RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.field))),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        title,
                        style: AppType.body.copyWith(color: enabled ? AppColors.ink : AppColors.inkTertiary),
                      ),
                      Text(hint, style: AppType.footnote),
                    ],
                  ),
                ),
                const Icon(AppIcons.chevron, size: AppSpace.s24, color: AppColors.inkTertiary),
              ],
            ),
          ),
        );
    return DashSheetBody(
      children: <Widget>[
        Semantics(header: true, child: const Text(mealActionsTitle, style: AppType.title3)),
        const SizedBox(height: AppSpace.s12),
        choice('give', giveMealAction, _giveHint(canGive), enabled: canGive),
        choice('ask', askForMealAction, askMealHint),
        choice('trade', tradeMyMealAction, tradeMealHint),
        const SizedBox(height: AppSpace.s12),
        // A quiet "Cancel", as the give dialog has: nothing here is a main action (it was a filled "Close").
        if (DashDesktop.of(context))
          Align(
            alignment: Alignment.centerRight,
            child: DeskButton(
              key: const Key('meal-actions-close'),
              label: 'Cancel',
              onTap: () => Navigator.of(context).pop(),
            ),
          )
        else
          Semantics(
            button: true,
            label: 'Cancel',
            excludeSemantics: true,
            child: GestureDetector(
              key: const Key('meal-actions-close'),
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pop(),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                child: Center(
                  child: Text('Cancel', style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Answering an ask that said "Any dish": what the giver ordered (or "Not sure"), then the meal goes.
class _GiveToAskSheet extends ConsumerStatefulWidget {
  const _GiveToAskSheet({required this.ask, required this.menu});

  final MealAsk ask;
  final List<MealDish> menu;

  @override
  ConsumerState<_GiveToAskSheet> createState() => _GiveToAskSheetState();
}

class _GiveToAskSheetState extends ConsumerState<_GiveToAskSheet> {
  MealDish? _dish;
  String? _problem;
  bool _canRetry = true;
  bool _waiting = false;

  Future<void> _give() async {
    setState(() {
      _waiting = true;
      _problem = null;
    });
    final Outcome outcome =
        await ref.read(mealsTodayProvider.notifier).giveToAsk(widget.ask.id, dishId: _dish?.id);
    if (!mounted) return;
    if (outcome.succeeded) {
      playHaptic(ref, Haptic.success);
      Navigator.of(context).pop(true);
      return;
    }
    playHaptic(ref, Haptic.error);
    setState(() {
      _waiting = false;
      _problem = mealProblemWords(outcome);
      _canRetry = outcome is Failed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final MealAsk ask = widget.ask;
    final String? problem = _problem;
    return DashSheetBody(
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(giveToAskTitle(ask), key: const Key('meal-give-to-ask-title'), style: AppType.title3),
        ),
        const SizedBox(height: AppSpace.s8),
        // A failure's red sentence takes the grey one's place, which keeps its room, so the sheet's buttons never move
        // and "Cancel" keeps its full height (2026-12-21: it shrank to 38 points in the error state).
        _InPlaceOf(
          message: Text(giveToAskMessage(ask), style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
          problem: problem == null ? null : ErrorLine(problem, key: const Key('meal-give-to-ask-problem')),
        ),
        const SizedBox(height: AppSpace.s16),
        const FormFieldLabel(whatDidYouOrderWords),
        MealDishField(
          key: const Key('meal-give-to-ask-dish'),
          question: whatDidYouOrderWords,
          words: _dish?.name ?? notSureWords,
          onTap: _waiting
              ? null
              : () async {
                  final DishChoice? choice = await showMealDishPicker(
                    context,
                    title: whatDidYouOrderWords,
                    dishes: widget.menu,
                    first: notSureWords,
                    chosenId: _dish?.id,
                  );
                  if (choice != null && mounted) setState(() => _dish = choice.dish);
                },
        ),
        const SizedBox(height: AppSpace.s16),

        DashSheetButtons(
          mainKey: const Key('meal-give-to-ask-confirm'),
          label: _waiting ? 'Giving…' : (problem != null && _canRetry ? 'Try again' : giveToAskConfirm),
          onPressed: _waiting || (problem != null && !_canRetry) ? null : () => unawaited(_give()),
          cancelKey: const Key('meal-give-to-ask-cancel'),
          onCancel: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}

/// Taking a trade that wants anything else: what the taker has (not the same dish), then the two meals go.
/// Completes with the id of the meal the taker gets.
class _TakeTradeSheet extends ConsumerStatefulWidget {
  const _TakeTradeSheet({required this.trade, required this.menu});

  final MealTrade trade;
  final List<MealDish> menu;

  /// The sentence before the taker picks: what the poster gives.
  static String pickWords(MealTrade trade) => 'They give their ${trade.haveDishName}. Pick what you give them.';

  @override
  ConsumerState<_TakeTradeSheet> createState() => _TakeTradeSheetState();
}

class _TakeTradeSheetState extends ConsumerState<_TakeTradeSheet> {
  MealDish? _have;
  String? _problem;
  bool _canRetry = true;
  bool _waiting = false;

  Future<void> _take() async {
    final MealDish? have = _have;
    if (have == null) {
      setState(() => _problem = 'Pick the dish you have.');
      return;
    }
    setState(() {
      _waiting = true;
      _problem = null;
    });
    final Outcome outcome = await ref.read(mealsTodayProvider.notifier).takeTrade(widget.trade.id, haveDishId: have.id);
    if (!mounted) return;
    if (outcome case Succeeded(:final String? id)) {
      playHaptic(ref, Haptic.success);
      Navigator.of(context).pop(id);
      return;
    }
    playHaptic(ref, Haptic.error);
    setState(() {
      _waiting = false;
      _problem = mealProblemWords(outcome);
      _canRetry = outcome is Failed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final MealTrade trade = widget.trade;
    final MealDish? have = _have;
    final String? problem = _problem;
    return DashSheetBody(
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(takeTradeTitle(trade), key: const Key('meal-take-trade-title'), style: AppType.title3),
        ),
        const SizedBox(height: AppSpace.s8),
        _InPlaceOf(
          message: Text(
            have == null ? _TakeTradeSheet.pickWords(trade) : takeTradeMessage(trade, have.name),
            key: const Key('meal-take-trade-words'),
            style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
          ),
          problem: problem == null ? null : ErrorLine(problem, key: const Key('meal-take-trade-problem')),
        ),
        const SizedBox(height: AppSpace.s16),
        const FormFieldLabel(whatDoYouHave, required: true),
        MealDishField(
          key: const Key('meal-take-trade-have'),
          question: whatDoYouHave,
          words: have?.name ?? chooseDishWords,
          chosen: have != null,
          onTap: _waiting
              ? null
              : () async {
                  final DishChoice? choice = await showMealDishPicker(
                    context,
                    title: whatDoYouHave,
                    dishes: widget.menu,
                    chosenId: have?.id,
                  );
                  if (choice != null && mounted) {
                    setState(() {
                      _have = choice.dish;
                      _problem = null;
                    });
                  }
                },
        ),
        const SizedBox(height: AppSpace.s16),

        DashSheetButtons(
          mainKey: const Key('meal-take-trade-confirm'),
          label: _waiting
              ? 'Trading…'
              : (problem != null && _canRetry && have != null ? 'Try again' : takeTradeConfirm),
          onPressed: _waiting || (problem != null && !_canRetry) ? null : () => unawaited(_take()),
          cancelKey: const Key('meal-take-trade-cancel'),
          onCancel: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// [message], or in its place [problem] while there is one: the grey sentence is still laid out (not drawn, not read
/// out), so the place is at least as tall as it was (as the confirm sheet does it, core/widgets/confirm_sheet.dart).
class _InPlaceOf extends StatelessWidget {
  const _InPlaceOf({required this.message, required this.problem});

  final Widget message;
  final Widget? problem;

  @override
  Widget build(BuildContext context) {
    final Widget? problem = this.problem;
    if (problem == null) return message;
    return Stack(
      children: <Widget>[
        Visibility(visible: false, maintainSize: true, maintainAnimation: true, maintainState: true, child: message),
        problem,
      ],
    );
  }
}

// ─── On the Bounty Board ──────────────────────────────────────────────────────────────────────────────────────────

/// One note the board hangs for the meals, in plain values (the board may not import the meals: the router turns
/// these into its notes). [id] says which ask or trade post it is.
typedef MealBoardEntry = ({
  String id,
  String tag,
  String title,
  String details,
  String line,
  String status,
  String ownerId,
  String ownerName,
  DateTime postedAt,
  bool dinner,
  String? action,
});

const String _askNote = 'meal-ask:';
const String _tradeNote = 'meal-trade:';

/// The board's meal notes now: every live ask and trade post of the student's college, the student's own among them.
/// Called while the board builds, so it follows "today".
List<MealBoardEntry> mealBoardEntries(WidgetRef ref) {
  final MealsToday? today = ref.watch(mealsTodayProvider);
  if (today == null) return const <MealBoardEntry>[];
  return <MealBoardEntry>[
    for (final (MealAsk a, bool mine) in <(MealAsk, bool)>[
      for (final MealAsk a in today.myAsks)
        if (a.isLive) (a, true),
      for (final MealAsk a in today.asks)
        if (a.isLive) (a, false),
    ])
      (
        id: '$_askNote${a.id}',
        tag: askTag,
        title: mealWithDish(a.type, a.dishName ?? anyDishWords),
        details: a.note ?? '',
        line: mealNoteLine,
        status: mealNoteStatusWords(mine ? 'Your ask' : null, a.releaseAt),
        action: mine ? deleteAction : (canAnswerAsk(today, a.type) ? giveToAskAction : null),
        ownerId: a.asker.id,
        ownerName: a.asker.name,
        postedAt: a.postedAt,
        dinner: a.type == MealType.dinner,
      ),
    for (final (MealTrade t, bool mine) in <(MealTrade, bool)>[
      for (final MealTrade t in today.myTrades)
        if (t.isLive) (t, true),
      for (final MealTrade t in today.trades)
        if (t.isLive) (t, false),
    ])
      (
        id: '$_tradeNote${t.id}',
        tag: tradeTag,
        title: tradeOfferWords(t),
        details: tradeNoteDetails(t),
        line: mealNoteLine,
        status: mealNoteStatusWords(mine ? 'Your trade' : null, t.releaseAt),
        action: mine ? deleteAction : (canTakeTrade(today, t.type) ? tradeAction : null),
        ownerId: t.owner.id,
        ownerName: t.owner.name,
        postedAt: t.postedAt,
        dinner: t.type == MealType.dinner,
      ),
  ];
}

/// A tap on a meal note on the board [id]: "Give my meal" on an ask, "Trade" on a trade post, "Delete" on the
/// student's own. A note that is no longer up says so.
void openMealBoardNote(BuildContext context, WidgetRef ref, String id) {
  final MealsToday? today = ref.read(mealsTodayProvider);
  if (today == null) return;
  if (id.startsWith(_askNote)) {
    final String askId = id.substring(_askNote.length);
    final MealAsk? mine = today.myAsks.where((MealAsk a) => a.id == askId && a.isLive).firstOrNull;
    final MealAsk? theirs = today.asks.where((MealAsk a) => a.id == askId && a.isLive).firstOrNull;
    if (mine != null) {
      unawaited(deleteMyAsk(context, ref, mine));
    } else if (theirs != null) {
      // A note that offers no action (the student cannot give that meal now) opens nothing.
      if (canAnswerAsk(today, theirs.type)) unawaited(answerAsk(context, ref, theirs));
    } else {
      showLcmToast(context, scheme: GlassScheme.light, message: mealProblemWords(askGone));
    }
    return;
  }
  if (id.startsWith(_tradeNote)) {
    final String tradeId = id.substring(_tradeNote.length);
    final MealTrade? mine = today.myTrades.where((MealTrade t) => t.id == tradeId && t.isLive).firstOrNull;
    final MealTrade? theirs = today.trades.where((MealTrade t) => t.id == tradeId && t.isLive).firstOrNull;
    if (mine != null) {
      unawaited(deleteMyTrade(context, ref, mine));
    } else if (theirs != null) {
      if (canTakeTrade(today, theirs.type)) unawaited(takeTrade(context, ref, theirs));
    } else {
      showLcmToast(context, scheme: GlassScheme.light, message: mealProblemWords(tradeGone));
    }
  }
}
