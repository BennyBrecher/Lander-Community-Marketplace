// Home's "Meals today" row: every hefker meal of the day in one slim strip. A student sees the meals other
// students are giving ("Lunch from Dov Brenner", "until 4:30 PM", Claim), their own meal and where it stands, the
// meal they hold with the way to its pass, and one quiet "Give my meal".
//
// Meals are a small part of LCM (Benny: "i personally dont think it should be a large focus of ours"), so the row
// is light: a line of small capitals in place of a row's big title, stubs a third the height of a listing card, and
// no row at all when there is nothing to do: on Saturday, on Friday once lunch is released, and every night after the
// last release time ([mealsRowShows]). When nobody is giving a meal it says so in one line, and points a student who
// wants one to a request in Meals.
//
// ON A PHONE the stubs run sideways, like Home's other rows. IN THE STUDENTS' LAPTOP FRAME they are one line of as
// many as fit (more wrap under it), in columns, with buttons for a mouse; a meal that was claimed from you also gets
// "Chat" beside "Pass", where the phone's narrower stub reaches the chat through the pass.
//
// WHERE IT SITS is Home's choice (home_screen.dart), from what this file says there is to show ([mealsRowLeads]). A
// meal is only useful in the minutes after it is given, so while the row has a stub (a meal to claim, the student's
// own meal, or the meal they hold) it is the FIRST thing in Home's content, at both sizes: seen at once. While all it
// has is the one line that nobody is giving, it waits lower (under the first row on a phone, under the second in a
// laptop's window), so Home's first screen is not spent on it.
//
// ASKS AND TRADES (2026-12-20). The row also holds the asks of students who have no meal and the trade posts of
// students who want another dish, the student's own among them. Each kind of card is told apart at a glance by one
// small label and nothing louder: FREE (a meal up for a claim, and one given or held), TRADE (a trade post, and a
// meal got by trading), WANTED (an ask). One calm way in to the three actions, "Give, ask or trade", opens a short
// list: "Give my meal", "Ask for a meal", "Trade my meal" (meal_actions.dart). The quiet line when nobody is giving
// opens the Looking For form with Meal already chosen.
//
// THE KEYBOARD: in the laptop's layout "Give, ask or trade", each stub's buttons and the empty line's link are stops
// for the Tab key, after Home's bar and before the rail, each with the desk's focus ring, and Enter or Space presses the
// one the keyboard is on. (They were taken out of the Tab order when the row was first built, only to keep an older
// test's count; put back 2026-12-17.)
//
// RULE: Home gets a "Meals today" row (approved in a blanket way on 2026-12-16, so easy to take out). TO REMOVE IT:
// delete the two lines in home_screen.dart that build [MealsTodayRow], the one that reads [mealsRowLeadsProvider]
// (and the import), and count the rows without it there. This file and the rest of the meals folder then have no
// way in; a meal's pass would still open from a chat or a notice.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/demo/outcome.dart';
import '../../../../core/glass/lcm_glass.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/util/words.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../../core/widgets/haptics.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/student_desk.dart';
import '../../../../core/widgets/toast.dart';
import '../../../../core/widgets/whole_word_text.dart';
import '../data/meal.dart';
import '../data/meal_asks.dart';
import '../data/meal_words.dart';
import '../data/meals_providers.dart';
import 'give_meal_sheet.dart';
import 'meal_actions.dart';
import 'meal_chat_link.dart';

/// What one stub of the row is.
enum MealStubKind {
  /// A meal the student claimed (or got by trading, or was given for an ask): theirs until its release time.
  holding,

  /// The student's own meal, claimed by someone.
  givenAndClaimed,

  /// The student's own meal, still up.
  givenAndOpen,

  /// Another student's meal, up for a claim.
  claimable,

  /// Another student's ask for a meal.
  wanted,

  /// The student's own ask, still up.
  myAsk,

  /// Another student's trade post, waiting for a trade.
  trade,

  /// The student's own trade post, still waiting.
  myTrade,
}

/// The small label on a card: one word, the same quiet look on every kind.
String mealStubLabel(MealStubEntry entry) => switch (entry.kind) {
      MealStubKind.wanted || MealStubKind.myAsk => wantedLabel,
      MealStubKind.trade || MealStubKind.myTrade => tradeLabel,
      MealStubKind.holding || MealStubKind.givenAndClaimed =>
        entry.offer?.isTrade ?? false ? tradeLabel : freeLabel,
      MealStubKind.claimable || MealStubKind.givenAndOpen => freeLabel,
    };

/// One stub: what it is, and the meal, the ask or the trade post it shows. [canAct] is false on another student's ask
/// or trade the student cannot answer or take now (already gave that meal, has a trade up, holds one): the card then
/// has no button.
typedef MealStubEntry = ({MealStubKind kind, MealOffer? offer, MealAsk? ask, MealTrade? trade, bool canAct});

/// The id a stub's keys are made from.
String mealStubId(MealStubEntry e) => e.offer?.id ?? e.ask?.id ?? e.trade!.id;

/// The meal a stub is about.
MealType mealStubType(MealStubEntry e) => e.offer?.type ?? e.ask?.type ?? e.trade!.type;

/// The stubs of the row for [today], in its order: the meal the student holds first (it is the one they need at the
/// counter), then their own meals, asks and trade posts, then what the others are giving, then the others' trade
/// posts and asks; lunch before dinner and the older first in each. A meal, an ask or a post that is over, taken back
/// or deleted has no stub. A meal the student gave in a trade is not shown twice: the meal they got stands for the
/// trade.
List<MealStubEntry> mealStubsFor(MealsToday today) {
  int inOrder(MealOffer a, MealOffer b) {
    final int byMeal = a.type.index.compareTo(b.type.index);
    return byMeal != 0 ? byMeal : a.postedAt.compareTo(b.postedAt);
  }

  int asksInOrder(MealAsk a, MealAsk b) {
    final int byMeal = a.type.index.compareTo(b.type.index);
    return byMeal != 0 ? byMeal : a.postedAt.compareTo(b.postedAt);
  }

  int tradesInOrder(MealTrade a, MealTrade b) {
    final int byMeal = a.type.index.compareTo(b.type.index);
    return byMeal != 0 ? byMeal : a.postedAt.compareTo(b.postedAt);
  }

  MealStubEntry offer(MealStubKind kind, MealOffer o) =>
      (kind: kind, offer: o, ask: null, trade: null, canAct: true);

  return <MealStubEntry>[
    for (final MealOffer o in <MealOffer>[...today.myClaims]..sort(inOrder))
      if (o.state == MealOfferState.claimed) offer(MealStubKind.holding, o),
    for (final MealOffer o in <MealOffer>[...today.myOffers]..sort(inOrder))
      if (o.state == MealOfferState.claimed && !o.isTrade)
        offer(MealStubKind.givenAndClaimed, o)
      else if (o.state == MealOfferState.open)
        offer(MealStubKind.givenAndOpen, o),
    for (final MealAsk a in <MealAsk>[...today.myAsks]..sort(asksInOrder))
      if (a.isLive) (kind: MealStubKind.myAsk, offer: null, ask: a, trade: null, canAct: true),
    for (final MealTrade t in <MealTrade>[...today.myTrades]..sort(tradesInOrder))
      if (t.isLive) (kind: MealStubKind.myTrade, offer: null, ask: null, trade: t, canAct: true),
    for (final MealOffer o in <MealOffer>[...today.offers]..sort(inOrder))
      if (o.state == MealOfferState.open) offer(MealStubKind.claimable, o),
    for (final MealTrade t in <MealTrade>[...today.trades]..sort(tradesInOrder))
      if (t.isLive)
        (kind: MealStubKind.trade, offer: null, ask: null, trade: t, canAct: canTakeTrade(today, t.type)),
    for (final MealAsk a in <MealAsk>[...today.asks]..sort(asksInOrder))
      if (a.isLive)
        (kind: MealStubKind.wanted, offer: null, ask: a, trade: null, canAct: canAnswerAsk(today, a.type)),
  ];
}

/// True while the row has a meal to show for [today] (one to claim, the student's own, or the one they hold): Home
/// then puts the row first. False while it has only its empty line, or does not show at all.
bool mealsRowLeads(MealsToday? today) => today != null && mealsRowShows(today) && mealStubsFor(today).isNotEmpty;

/// The same, for the day as the app holds it now: what Home watches to place the row.
final Provider<bool> mealsRowLeadsProvider =
    Provider<bool>((Ref ref) => mealsRowLeads(ref.watch(mealsTodayProvider)));

class MealsTodayRow extends ConsumerStatefulWidget {
  const MealsTodayRow({super.key});

  @override
  ConsumerState<MealsTodayRow> createState() => _MealsTodayRowState();
}

class _MealsTodayRowState extends ConsumerState<MealsTodayRow> {
  /// The meal a claim is on its way for, so a second press cannot send a second one.
  String? _claiming;

  /// Home's own place (its scrolling page), which stays while this row moves: a meal given, taken back or claimed
  /// away can change whether the row comes first ([mealsRowLeads]), and what is said afterwards (a sheet's toast,
  /// a refusal) must not be lost with the row's old place.
  BuildContext get _page => Scrollable.maybeOf(context)?.context ?? context;

  Future<void> _give(MealsToday today) async {
    // Home's scrolling page, which stays while this row moves (the row itself may be off the window, and so not
    // built, by the time the sheet closes).
    final ScrollableState? page = Scrollable.maybeOf(context);
    final bool laptop = StudentDesk.of(context);
    final bool still = MediaQuery.disableAnimationsOf(context);
    final MealPeriod? gave = await showMealActions(_page, ref, today);
    // In a laptop's window a meal given puts the row first on Home, at its top: Home is brought back up to it, so
    // the row does not leave the window from under the student who scrolled down to the quiet line (2026-12-17).
    if (gave == null || !laptop || page == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Home's page may have been rebuilt or closed while the sheet was open (the window narrowed to a phone's, or the
      // student signed out): then there is nothing to bring up. Its scrolling is read now, not before the sheet.
      if (!page.mounted) return;
      final ScrollPosition home = page.position;
      if (!home.hasPixels || home.pixels <= home.minScrollExtent) return;
      if (still) {
        home.jumpTo(home.minScrollExtent);
      } else {
        unawaited(home.animateTo(home.minScrollExtent, duration: AppMotion.move, curve: AppMotion.moveCurve));
      }
    });
  }

  /// Claim: one tap, first wins. The pass opens the moment LCM says yes; a refusal is said in a toast, and the row
  /// already shows the meals as they now stand.
  Future<void> _claim(MealOffer offer) async {
    if (_claiming != null) return;
    playHaptic(ref, Haptic.medium);
    setState(() => _claiming = offer.id);
    final GoRouter router = GoRouter.of(context);
    final BuildContext page = _page;
    final bool hadAsk = hasLiveAskFor(ref.read(mealsTodayProvider), offer.type);
    final Outcome outcome = await ref.read(mealsTodayProvider.notifier).claim(offer.id);
    if (mounted) {
      setState(() => _claiming = null);
      playHaptic(ref, outcome.succeeded ? Haptic.success : Haptic.error);
    }
    if (!page.mounted) return;
    if (outcome.succeeded) {
      sayAskCameDown(page, hadAsk: hadAsk, type: offer.type);
      unawaited(router.push(RoutePaths.mealPass(offer.id)));
    } else {
      showLcmToast(page, scheme: GlassScheme.light, message: mealProblemWords(outcome));
    }
  }

  /// Take back: asks first, then says so.
  Future<void> _takeBack(MealOffer offer) async {
    playHaptic(ref, Haptic.selection);
    final BuildContext page = _page;
    final MealsTodayController meals = ref.read(mealsTodayProvider.notifier);
    final bool done = await showConfirmSheet(
      page,
      title: takeBackTitle(offer),
      message: takeBackMessage(offer),
      confirmLabel: takeBackConfirm,
      cancelLabel: takeBackCancel,
      notDone: takeBackNotDone,
      confirmKey: const Key('meal-take-back-confirm'),
      cancelKey: const Key('meal-take-back-cancel'),
      // In a laptop-width window the question is a dialog in the middle of it.
      asDialog: isDesktopWidth(page),
      onConfirm: () => meals.takeBack(offer.id),
    );
    if (done && page.mounted) showLcmToast(page, scheme: GlassScheme.light, message: tookBackToast(offer));
  }

  void _openPass(MealOffer offer) {
    playHaptic(ref, Haptic.light);
    unawaited(context.push(RoutePaths.mealPass(offer.id)));
  }

  void _openChat(String conversationId) {
    playHaptic(ref, Haptic.light);
    openMealChat(context, ref, conversationId);
  }

  void _postRequest() {
    playHaptic(ref, Haptic.selection);
    // The Looking For form, with Meal already chosen (on "Ask for a meal").
    unawaited(context.push(RoutePaths.newMealRequest));
  }

  Widget _stub(MealStubEntry entry, {required bool desk, bool tall = false, bool firstTwo = false}) {
    final MealOffer? offer = entry.offer;
    final MealAsk? ask = entry.ask;
    final MealTrade? trade = entry.trade;
    final String? chat = offer?.conversationId;
    return MealStub(
      key: Key('meal-stub-${mealStubId(entry)}'),
      entry: entry,
      desk: desk,
      onClaim: offer == null || _claiming != null ? null : () => unawaited(_claim(offer)),
      onTakeBack: offer == null ? () {} : () => unawaited(_takeBack(offer)),
      onPass: offer == null ? () {} : () => _openPass(offer),
      onChat: chat == null ? null : () => _openChat(chat),
      onAnswer: ask == null ? null : () => unawaited(answerAsk(_page, ref, ask)),
      onTrade: trade == null ? null : () => unawaited(takeTrade(_page, ref, trade)),
      tall: tall,
      firstTwo: firstTwo,
      onDelete: switch (entry.kind) {
        MealStubKind.myAsk => () => unawaited(deleteMyAsk(_page, ref, ask!)),
        MealStubKind.myTrade => () => unawaited(deleteMyTrade(_page, ref, trade!)),
        _ => null,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final MealsToday? today = ref.watch(mealsTodayProvider);
    if (today == null || !mealsRowShows(today)) return const SizedBox.shrink();
    final List<MealStubEntry> stubs = mealStubsFor(today);
    // "Give, ask or trade" shows while some meal of today is still open.
    final VoidCallback? onGive = openMealPeriods(today).isEmpty ? null : () => unawaited(_give(today));
    return StudentDesk.of(context) ? _desk(stubs, onGive) : _phone(stubs, onGive);
  }

  /// The phone: the heading line, then the stubs in a row that scrolls sideways (one stub alone is as wide as the
  /// page), or the one line that says nobody is giving.
  Widget _phone(List<MealStubEntry> stubs, VoidCallback? onGive) {
    return Padding(
      key: const Key('meals-today'),
      padding: const EdgeInsets.only(bottom: AppSpace.rowGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(left: AppSpace.gutter, right: AppSpace.s12),
            // As tall with "Give my meal" as without it, so the stubs do not move when the last meal is given.
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  const Expanded(child: _Heading(beside: AppMetrics.minTapTarget)),
                  // At a very large text size its words take a second line rather than push past the edge.
                  if (onGive != null) Flexible(child: _GiveLink(onTap: onGive)),
                ],
              ),
            ),
          ),
          if (stubs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
              child: _NobodyGiving(onRequest: _postRequest, desk: false),
            )
          else
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints room) {
                final double whole = room.maxWidth - 2 * AppSpace.gutter;
                // Several: each narrow enough that a slice of the next shows, which says the row scrolls.
                final double width =
                    stubs.length == 1 ? whole : math.min(AppMeals.stubWidth, whole - AppSpace.s32);
                // A first line too long for one line beside its button takes a second rather than being cut; then
                // every card of the row makes room for it, so the row stays one height.
                final bool firstTwo =
                    stubs.any((MealStubEntry e) => MealStub.firstNeedsTwoLines(context, e, width, desk: false));
                return SizedBox(
                  height: MealStub.heightFor(
                    MediaQuery.textScalerOf(context),
                    tall: stubs.any(MealStub.needsTwoLines),
                    firstTwo: firstTwo,
                  ),
                  child: ListView.separated(
                    key: const Key('meals-stubs'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
                    itemCount: stubs.length,
                    separatorBuilder: (_, _) => const SizedBox(width: AppSpace.cardGap),
                    itemBuilder: (BuildContext context, int i) =>
                        SizedBox(
                          width: width,
                          child: _stub(
                            stubs[i],
                            desk: false,
                            tall: stubs.any(MealStub.needsTwoLines),
                            firstTwo: firstTwo,
                          ),
                        ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  /// The laptop: the heading line with "Give my meal" at its end, then the stubs in columns, as many to a line as
  /// fit.
  Widget _desk(List<MealStubEntry> stubs, VoidCallback? onGive) {
    // Its buttons are stops for the Tab key, in reading order: "Give my meal", then each stub's (the top of this
    // file). The group keeps the keyboard inside the row until its last button, wherever the stubs wrap.
    return FocusTraversalGroup(
      child: Padding(
        key: const Key('meals-today'),
        padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 0, AppSpace.gutter, AppSpace.rowGap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppDesk.control),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  const Expanded(child: _Heading(beside: AppDesk.control)),
                  if (onGive != null)
                    DeskButton(
                      key: const Key('meals-give'),
                      label: mealActionsWords,
                      icon: AppIcons.add,
                      onTap: onGive,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s4),
            if (stubs.isEmpty)
              _NobodyGiving(onRequest: _postRequest, desk: true)
            else
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints room) {
                  // A stub with Chat and Pass needs more room for its words than one with a single button.
                  final bool twoButtons = stubs.any(
                    (MealStubEntry e) =>
                        e.offer?.conversationId != null &&
                        (e.kind == MealStubKind.holding || e.kind == MealStubKind.givenAndClaimed),
                  );
                  // Each column at least as wide as the widest card's first line needs to stay on one line beside
                  // its buttons ("Lunch for e2e.student.b" was cut while the row had room to spare), never wider
                  // than the row; a line that still does not fit takes a second line rather than being cut.
                  double least = twoButtons ? AppMeals.stubDeskLeastTwoButtons : AppMeals.stubDeskLeast;
                  for (final MealStubEntry e in stubs) {
                    least = math.max(least, MealStub.oneLineWidth(context, e, desk: true));
                  }
                  final int columns = deskColumns(room.maxWidth, least: math.min(least, room.maxWidth));
                  final double width = deskColumnWidth(room.maxWidth, columns);
                  final bool firstTwo =
                      stubs.any((MealStubEntry e) => MealStub.firstNeedsTwoLines(context, e, width, desk: true));
                  // Line by line, each line as tall as its tallest card needs and its cards level with it.
                  double lineHeight(int start) {
                    double most = 0;
                    for (int i = start; i < math.min(start + columns, stubs.length); i++) {
                      most = math.max(most, MealStub.deskHeight(context, stubs[i], width));
                    }
                    return most;
                  }

                  return Column(
                    key: const Key('meals-stubs'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (int start = 0; start < stubs.length; start += columns) ...<Widget>[
                        if (start > 0) const SizedBox(height: AppSpace.s12),
                        SizedBox(
                          height: lineHeight(start),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              for (int i = start; i < math.min(start + columns, stubs.length); i++) ...<Widget>[
                                if (i > start) const SizedBox(width: deskCardGap),
                                SizedBox(
                                  width: width,
                                  child: _stub(
                                    stubs[i],
                                    desk: true,
                                    tall: stubs.any(MealStub.needsTwoLines),
                                    firstTwo: firstTwo,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// The row's heading: the flame tick every row of Home starts with, and "MEALS TODAY" in small capitals where a
/// row of listings has its big title.
class _Heading extends StatelessWidget {
  const _Heading({required this.beside});

  /// How tall the action at the end of the heading's line is ("Give my meal"). The capitals are lifted off the foot
  /// of the line by half of what that leaves, so the two sets of words are level.
  final double beside;

  @override
  Widget build(BuildContext context) {
    final double capitals = MediaQuery.textScalerOf(context).scale(AppType.kicker.fontSize! * AppType.kicker.height!);
    return Padding(
      padding: EdgeInsets.only(bottom: math.max(0, (beside - capitals) / 2)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const ExcludeSemantics(
            child: SizedBox(
              width: AppSpace.s24,
              height: SectionHeader.tickHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.brandFlame,
                  borderRadius: BorderRadius.all(Radius.circular(AppSpace.s2)),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s8),
          Semantics(
            header: true,
            child: Text(mealsRowTitle.toUpperCase(), key: const Key('meals-title'), style: AppType.kicker),
          ),
        ],
      ),
    );
  }
}

/// "Give, ask or trade" on the phone: quiet blue words with a 44-point target, like a row's "See all".
class _GiveLink extends StatelessWidget {
  const _GiveLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: mealActionsWords,
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('meals-give'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
          child: Padding(
            padding: const EdgeInsets.only(left: AppSpace.s12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(AppIcons.add, size: AppSpace.s16 + AppSpace.s2, color: AppColors.brandBlueBright),
                const SizedBox(width: AppSpace.s2),
                Flexible(
                  child: Text(
                    mealActionsWords,
                    maxLines: 2,
                    style: AppType.footnoteStrong.copyWith(color: AppColors.brandBlueBright),
                  ),
                ),
                const SizedBox(width: AppSpace.s8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The one line when nobody is giving a meal, with its link to a new Looking For request.
class _NobodyGiving extends StatelessWidget {
  const _NobodyGiving({required this.onRequest, required this.desk});

  final VoidCallback onRequest;
  final bool desk;

  @override
  Widget build(BuildContext context) {
    final TextStyle words = AppType.subhead.copyWith(color: AppColors.inkSecondary);
    final TextStyle link = AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright);
    if (!desk) {
      // On a phone the link runs on in its sentence, and the whole line is the target: a link of its own, 44 points
      // tall, fell to a line of its own with a gap above it once the sentence took two lines.
      return Semantics(
        button: true,
        label: '$noMealsWords$noMealsLink$noMealsEnd',
        excludeSemantics: true,
        child: GestureDetector(
          key: const Key('meals-request'),
          behavior: HitTestBehavior.opaque,
          onTap: onRequest,
          child: ConstrainedBox(
            key: const Key('meals-none'),
            constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              child: Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(text: noMealsWords, style: words),
                    TextSpan(text: noMealsLink, style: link),
                    TextSpan(text: noMealsEnd, style: words),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Wrap(
      key: const Key('meals-none'),
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(noMealsWords, style: words),
        DeskPressable(
          key: const Key('meals-request'),
          onTap: onRequest,
          semantics: noMealsLink,
          ringRadius: AppRadius.tag,
          builder: (BuildContext context, DeskStates s) => Text(
            noMealsLink,
            style: link.copyWith(
              decoration: s.hovered || s.pressed ? TextDecoration.underline : TextDecoration.none,
              decorationColor: AppColors.brandBlueBright,
            ),
          ),
        ),
        Text(noMealsEnd, style: words),
      ],
    );
  }
}

/// One meal on the row: a round mark (a sun for lunch, a moon for dinner), two short lines, and what can be done
/// with it. White paper with a hairline, like an auction's ticket.
class MealStub extends StatelessWidget {
  const MealStub({
    required this.entry,
    required this.desk,
    required this.onClaim,
    required this.onTakeBack,
    required this.onPass,
    required this.onChat,
    this.onAnswer,
    this.onTrade,
    this.onDelete,
    this.tall = false,
    this.firstTwo = false,
    super.key,
  });

  /// True when the row's cards make room for a second line of two lines ([heightFor]).
  final bool tall;

  /// True when the row's cards make room for a first line of two lines: some card's first line ("Lunch for
  /// e2e.student.b") does not fit beside its button on one line, so it wraps rather than being cut ([heightFor]).
  final bool firstTwo;

  /// "Give my meal" on another student's ask, "Trade" on another student's post, "Delete" on the student's own.
  final VoidCallback? onAnswer;
  final VoidCallback? onTrade;
  final VoidCallback? onDelete;

  final MealStubEntry entry;

  /// True in the students' laptop frame: buttons for a mouse, and "Chat" beside "Pass".
  final bool desk;

  /// Null while a claim is on its way.
  final VoidCallback? onClaim;
  final VoidCallback onTakeBack;
  final VoidCallback onPass;

  /// Null when the meal has no conversation (nobody holds it).
  final VoidCallback? onChat;

  /// The margins above and below the stub's lines.
  static const double _pad = AppSpace.s8 + AppSpace.s2;

  /// The text size a stub's words stop growing at: it is a small ticket, like a flyer's tear-off tab, and has to stay
  /// one line of the row. (A screen reader says the whole sentence.)
  static TextScaler _clamped(TextScaler scaler) =>
      scaler.clamp(maxScaleFactor: AppType.chromeMaxTextScale);

  /// How many lines the first line of words may take: one at the usual text size, two at a larger one, where the
  /// meal and the name no longer fit beside the button.
  static int _firstLines(TextScaler scaler, {bool firstTwo = false}) =>
      firstTwo || _clamped(scaler).scale(100) > 105 ? 2 : 1;

  /// The first line's words of [entry]: "Lunch from Dov B.", "Your lunch", "Lunch for Shmuel T.".
  static String firstWords(MealStubEntry entry) => switch (entry.kind) {
        MealStubKind.claimable || MealStubKind.holding => mealFromWords(entry.offer!),
        MealStubKind.givenAndOpen || MealStubKind.givenAndClaimed => yourMealWords(entry.offer!),
        MealStubKind.wanted => askFromWords(entry.ask!),
        MealStubKind.myAsk => yourAskWords(entry.ask!),
        MealStubKind.trade => tradeFromWords(entry.trade!),
        MealStubKind.myTrade => yourTradeWords(entry.trade!),
      };

  /// The words of [entry]'s buttons, left to right ("Chat" beside "Pass" only on a laptop, and only with a chat).
  static List<String> _buttonWords(MealStubEntry entry, {required bool desk}) => switch (entry.kind) {
        MealStubKind.claimable => const <String>[claimAction],
        MealStubKind.givenAndOpen => const <String>[takeBackAction],
        MealStubKind.wanted => entry.canAct ? const <String>[giveToAskAction] : const <String>[],
        MealStubKind.trade => entry.canAct ? const <String>[tradeAction] : const <String>[],
        MealStubKind.myAsk || MealStubKind.myTrade => const <String>[deleteAction],
        MealStubKind.holding || MealStubKind.givenAndClaimed => <String>[
            if (desk && entry.offer?.conversationId != null) chatAction,
            passAction,
          ],
      };

  static double _oneLineWidth(BuildContext context, String words, TextStyle style) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: words, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: TextDirection.ltr,
      textScaler: _clamped(MediaQuery.textScalerOf(context)),
      maxLines: 1,
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  /// How wide a stub must be for [entry]'s first line to stay on one line beside its mark and its buttons, as
  /// [build] lays them out (the phone's pill buttons: 12 points each side of the word, at least 44 wide; a laptop's:
  /// its small button, 12 points each side).
  static double oneLineWidth(BuildContext context, MealStubEntry entry, {required bool desk}) {
    final List<String> buttons = _buttonWords(entry, desk: desk);
    double room = 0;
    for (final String b in buttons) {
      room += desk
          ? _oneLineWidth(context, b, AppType.footnoteStrong) + 2 * AppSpace.s12
          : math.max(AppMetrics.minTapTarget, _oneLineWidth(context, b, AppType.subheadStrong) + 2 * AppSpace.s12);
    }
    room += buttons.isEmpty ? -AppSpace.s8 : (buttons.length - 1) * AppSpace.s8;
    return AppSpace.s12 +
        AppMeals.stubMark +
        AppSpace.s8 +
        AppSpace.s2 +
        _oneLineWidth(context, firstWords(entry), AppType.subheadStrong) +
        AppSpace.s8 +
        room +
        AppSpace.s8 +
        // A point to spare, so a line that just fits is not cut by rounding.
        1;
  }

  /// The most lines a laptop card's second line of words takes: the menu's two longest dishes in a trade need three or
  /// four beside the button (at two, the dish you want was lost: 2026-12-22). A card is only as tall as it needs.
  static const int _deskSecondLines = 4;

  /// A laptop card's height for [entry] in a card [width] wide: its words' lines as they will wrap,
  /// the small label, 12 points above and below, and at least the button's row. The cards of a line take the tallest
  /// of the line ([MealsTodayRow] on a laptop), so the line is only as tall as its tallest card needs.
  static double deskHeight(BuildContext context, MealStubEntry entry, double width) {
    final TextScaler scaler = _clamped(MediaQuery.textScalerOf(context));
    final TextStyle base = DefaultTextStyle.of(context).style;
    // The words' width: the card less its mark, its buttons and its insets (what [oneLineWidth] adds to the first
    // line).
    final double around =
        oneLineWidth(context, entry, desk: true) - _oneLineWidth(context, firstWords(entry), AppType.subheadStrong);
    final double words = width - around;
    double tall(String text, TextStyle style, int lines) {
      final TextPainter p = TextPainter(
        text: TextSpan(text: text, style: base.merge(style)),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: lines,
      )..layout(maxWidth: math.max(1, words));
      final double h = p.height;
      p.dispose();
      return h;
    }

    final double label = scaler.scale(AppType.kicker.fontSize! * AppType.kicker.height!) + 1;
    final double content = 2 * AppSpace.s12 +
        label +
        tall(firstWords(entry), AppType.subheadStrong, 2) +
        tall(secondWords(entry), AppType.footnote, _deskSecondLines);
    // Whole points, as on the phone ([heightFor]).
    return math.max(AppMeals.stubHeight, content).ceilToDouble();
  }

  /// The second line's words of [entry], as [build] draws them.
  static String secondWords(MealStubEntry entry) {
    final MealOffer? offer = entry.offer;
    final MealAsk? ask = entry.ask;
    final MealTrade? trade = entry.trade;
    return keepTimesWhole(switch (entry.kind) {
      MealStubKind.claimable => _withDish(offer!, mealUntilWords(offer)),
      MealStubKind.holding => _withDish(offer!, yoursUntilWords(offer)),
      MealStubKind.givenAndOpen || MealStubKind.givenAndClaimed => _withDish(offer!, yourMealStateWords(offer)),
      MealStubKind.wanted || MealStubKind.myAsk => askWantsWords(ask!),
      MealStubKind.trade || MealStubKind.myTrade => tradeOfferWords(trade!),
    });
  }

  /// True when [entry]'s first line does not fit on one line in a stub [width] wide.
  static bool firstNeedsTwoLines(BuildContext context, MealStubEntry entry, double width, {required bool desk}) =>
      oneLineWidth(context, entry, desk: desk) > width;

  /// How tall a stub is at the text size [scaler]: its lines and their margins, and at least the stub's own height
  /// (which also fits its 44-point button).
  ///
  /// The card's small label (Free, Trade, Wanted) stands on a line of its own above the words, so the words keep
  /// their room beside the button (2026-12-20); that line adds its height. ([desk] is kept for the callers.)
  ///
  /// With [tall] (some card of the row has a second line that may need two lines: a dish, a trade's two dishes) the
  /// cards make room for one more line of it, so it wraps rather than being cut.
  static double heightFor(TextScaler scaler, {bool desk = false, bool tall = false, bool firstTwo = false}) {
    final TextScaler words = _clamped(scaler);
    final double label = words.scale(AppType.kicker.fontSize! * AppType.kicker.height!) + _labelGap;
    final double footnote = words.scale(AppType.footnote.fontSize! * AppType.footnote.height!);
    return math.max(
      AppMeals.stubHeight + label + (tall ? footnote : 0),
      _firstLines(scaler, firstTwo: firstTwo) *
              words.scale(AppType.subheadStrong.fontSize! * AppType.subheadStrong.height!) +
          footnote * (tall ? 2 : 1) +
          label +
          2 * _pad,
    // Whole points: at a text size such as 1.15 the lines' drawn heights round up, and the words ran half a point past
    // the card (round 5, 2026-12-21).
    ).ceilToDouble();
  }

  /// True when [entry]'s second line may need two lines: a trade's two dishes, a dish named on a meal or an ask.
  static bool needsTwoLines(MealStubEntry entry) =>
      entry.trade != null || entry.offer?.dishName != null || entry.ask?.dishName != null;

  /// Under the phone's label line, and its own padding top and bottom.
  static const double _labelGap = 1;

  /// The second line of a meal with a dish: "Teriyaki Salmon · until 4:30 PM".
  static String _withDish(MealOffer offer, String words) =>
      offer.dishName == null ? words : '${offer.dishName} · $words';

  @override
  Widget build(BuildContext context) {
    final MealOffer? offer = entry.offer;
    final MealAsk? ask = entry.ask;
    final MealTrade? trade = entry.trade;
    final MealStubKind kind = entry.kind;
    final MealType type = mealStubType(entry);
    final String first = firstWords(entry);
    // A clock time on a card never breaks between its digits and AM or PM (2026-12-21).
    final String second = secondWords(entry);
    // Green marks a meal that has found its student (the app's "Active"); the words under it say so too.
    final bool settled = kind == MealStubKind.holding || kind == MealStubKind.givenAndClaimed;
    final bool opensPass = settled;

    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextStyle secondStyle =
        AppType.footnote.copyWith(color: settled ? AppColors.success : AppColors.inkSecondary);
    final Widget words = desk
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // On a laptop a name too long for its line ends after a whole word, never part way through one.
              _KindLabel(mealStubLabel(entry)),
              const SizedBox(height: 1),
              WholeWordText(first, maxLines: _firstLines(scaler, firstTwo: firstTwo), style: AppType.subheadStrong),
              // A trade's two dishes take the lines they need ([deskHeight] made the card that tall).
              WholeWordText(second, maxLines: _deskSecondLines, style: secondStyle),
            ],
          )
        : LayoutBuilder(
            builder: (BuildContext context, BoxConstraints room) {
              // At a large text size the stub has room for two first lines. When the first takes only one ("Your
              // dinner"), the second may take the other, so "Claimed by Chaim W." keeps the name whole (held together)
              // instead of losing its initial.
              final TextPainter painter = TextPainter(
                text: TextSpan(text: first, style: DefaultTextStyle.of(context).style.merge(AppType.subheadStrong)),
                textDirection: TextDirection.ltr,
                textScaler: _clamped(scaler),
              )..layout(maxWidth: room.maxWidth);
              final int firstLines = _firstLines(scaler, firstTwo: firstTwo);
              final int firstUses = math.min(firstLines, painter.computeLineMetrics().length);
              painter.dispose();
              final int secondLines = 1 + firstLines - firstUses + (tall ? 1 : 0);
              final String kept = 1 + firstLines - firstUses > 1 && kind == MealStubKind.givenAndClaimed
                  ? keepLastTwo(second)
                  : second;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _KindLabel(mealStubLabel(entry)),
                  const SizedBox(height: 1),
                  Text(
                    first,
                    maxLines: firstLines,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.subheadStrong,
                  ),
                  Text(kept, maxLines: secondLines, overflow: TextOverflow.ellipsis, style: secondStyle),
                ],
              );
            },
          );

    final List<Widget> actions = switch (kind) {
      MealStubKind.claimable => <Widget>[
          _StubButton(
            key: Key('meal-claim-${offer!.id}'),
            label: claimAction,
            spoken: '$claimAction ${offer.type.word} from ${offer.giver.name}',
            desk: desk,
            onTap: onClaim,
          ),
        ],
      MealStubKind.givenAndOpen => <Widget>[
          _StubButton(
            key: Key('meal-take-back-${offer!.id}'),
            label: takeBackAction,
            spoken: '$takeBackAction your ${offer.type.word}',
            desk: desk,
            onTap: onTakeBack,
          ),
        ],
      MealStubKind.wanted || MealStubKind.trade when !entry.canAct => const <Widget>[],
      MealStubKind.wanted => <Widget>[
          _StubButton(
            key: Key('meal-give-to-${ask!.id}'),
            label: giveToAskAction,
            spoken: 'Give ${ask.asker.name} your ${ask.type.word}',
            desk: desk,
            onTap: onAnswer,
          ),
        ],
      MealStubKind.trade => <Widget>[
          _StubButton(
            key: Key('meal-trade-${trade!.id}'),
            label: tradeAction,
            spoken: 'Trade with ${trade.owner.name}: ${tradeOfferWords(trade)}',
            desk: desk,
            onTap: onTrade,
          ),
        ],
      MealStubKind.myAsk || MealStubKind.myTrade => <Widget>[
          _StubButton(
            key: Key('meal-delete-${mealStubId(entry)}'),
            label: deleteAction,
            spoken: 'Delete your ${type.word} ${kind == MealStubKind.myAsk ? 'ask' : 'trade'}',
            desk: desk,
            onTap: onDelete,
          ),
        ],
      MealStubKind.holding || MealStubKind.givenAndClaimed => <Widget>[
          // The phone's stub has room for one button: there the chat is one tap further, on the pass.
          if (desk && onChat != null) ...<Widget>[
            _StubButton(
              key: Key('meal-chat-${offer!.id}'),
              label: chatAction,
              spoken: 'Open the chat about ${yourOrTheir(kind, offer)}',
              desk: desk,
              onTap: onChat,
            ),
            const SizedBox(width: AppSpace.s8),
          ],
          _StubButton(
            key: Key('meal-show-pass-${offer!.id}'),
            label: passAction,
            spoken: 'Show the pass for ${yourOrTheir(kind, offer)}',
            desk: desk,
            onTap: onPass,
          ),
        ],
    };

    final Widget paper = DecoratedBox(
      decoration: const ShapeDecoration(
        color: AppColors.surface,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.tile)),
          side: BorderSide(color: AppColors.separator),
        ),
      ),
      // On a laptop a card is as tall as its words need (and the cards of a line are made level by their line, see
      // _desk), with its words AppSpace.s12 under its top, as far as its side inset (2026-12-21: the label sat 10
      // under the top with about 40 empty under the last line). The phone's row keeps its one fixed height.
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: desk ? AppMeals.stubHeight : heightFor(scaler, desk: desk, tall: tall, firstTwo: firstTwo),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: AppSpace.s12, right: AppSpace.s8),
          child: Row(
            crossAxisAlignment: desk ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
            children: <Widget>[
              ExcludeSemantics(
                child: _centredOnDesk(desk, SizedBox.square(
                  dimension: AppMeals.stubMark,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: settled ? AppColors.statusActiveFill : AppColors.emblemFill,
                      shape: const CircleBorder(),
                    ),
                    child: Icon(
                      type == MealType.dinner ? AppIcons.dinner : AppIcons.lunch,
                      size: AppMetrics.discIcon + AppSpace.s2,
                      color: settled ? AppColors.success : AppColors.brandBlue,
                    ),
                  ),
                )),
              ),
              const SizedBox(width: AppSpace.s8 + AppSpace.s2),
              // The words start at the same height on every card of a row, whatever their lines (P15, 2026-12-20:
              // a card whose second line wrapped sat its label and title 9 points higher than its neighbours).
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: desk ? AppSpace.s12 : _pad),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: desk ? 0 : heightFor(scaler, desk: desk, tall: tall, firstTwo: firstTwo) - 2 * _pad,
                    ),
                    child: Align(alignment: Alignment.topLeft, child: words),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              if (desk) Center(child: Row(mainAxisSize: MainAxisSize.min, children: actions)) else ...actions,
            ],
          ),
        ),
      ),
    );
    // On the phone the whole stub of a meal with a pass opens it, so the pass is one easy tap at the counter.
    final Widget stub =
        !opensPass || desk ? paper : GestureDetector(behavior: HitTestBehavior.opaque, onTap: onPass, child: paper);
    return MediaQuery.withClampedTextScaling(maxScaleFactor: AppType.chromeMaxTextScale, child: stub);
  }

  /// "your lunch", or "Dov Brenner's lunch": the meal in a button's spoken name.
  static String yourOrTheir(MealStubKind kind, MealOffer offer) =>
      kind == MealStubKind.holding ? "${offer.giver.name}'s ${offer.type.word}" : 'your ${offer.type.word}';
}

/// [child] centred in a laptop card's full height (its row stretches its parts so its words can start at the top).
Widget _centredOnDesk(bool desk, Widget child) => desk ? Center(child: child) : child;

/// The one small label that tells the kinds of card apart (Free, Trade, Wanted): quiet capitals on the pale emblem
/// ground, the same on every kind, so no card is louder than another. A screen reader hears it before the card's
/// words.
class _KindLabel extends StatelessWidget {
  const _KindLabel(this.words);

  final String words;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const ShapeDecoration(
          color: AppColors.emblemFill,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.tag))),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4 + AppSpace.s2),
          child: Text(
            words.toUpperCase(),
            key: Key('meal-kind-${words.toLowerCase()}'),
            maxLines: 1,
            style: AppType.kicker.copyWith(color: AppColors.brandBlue),
          ),
        ),
      );
}

/// The one thing to do with a stub. On the phone: a pale blue pill with Lander-blue words, 36 tall in a 44-point
/// target (never solid blue: Home's one solid button is Post). On the laptop: the desk's quiet button.
class _StubButton extends StatelessWidget {
  const _StubButton({required this.label, required this.spoken, required this.desk, required this.onTap, super.key});

  final String label;

  /// What a screen reader says: the label and which meal ("Claim lunch from Dov Brenner").
  final String spoken;
  final bool desk;

  /// Null greys it out.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (desk) return DeskButton(label: label, semantics: spoken, onTap: onTap);
    final bool enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: spoken,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: AppMetrics.minTapTarget),
          child: Center(
            widthFactor: 1,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: enabled ? AppColors.emblemFill : AppColors.disabledFill,
                shape: const StadiumBorder(),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppCards.insetChipHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
                  // As tall and as wide as its word (and never less than the pill's own height).
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: AppType.subheadStrong.copyWith(
                        color: enabled ? AppColors.brandBlue : AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
