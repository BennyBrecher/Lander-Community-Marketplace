// The meal half of the Looking For form (the page titled "Looking for"): what the form becomes when the student
// answers "An item, a service or a meal?" with Meal. Benny's words (2026-12-20): a third type "called meals, and that
// one when selected would remove the 'what would you pay' to enforce the meals being a free-only thing", and "a
// looking for meal selects one from the list and the looking for a trade selects two meal dropdowns one for what they
// have and one for what they want to trade for".
//
// The form's own question stays on top (the router hands it in as [MealRequestPage.kindChoice], so the Bounty Board's
// form and this page never import each other: AGENTS.md rule 7). Under it, "Ask or trade?", "Which meal?" (only meal
// times still open today), then:
//   ASK    "Which dish?" (Any dish, or one of today's menu for that meal) and an optional short note;
//   TRADE  "I have" (one dish of today's menu, required) and "I want" (Anything else, or another dish).
// No price anywhere. When no meal time is open (Saturday, Friday afternoon, late at night) Meal can still be chosen;
// one plain line says so and the button is off.
//
// THE TWO LAYOUTS are the Looking For form's: on a phone a full page with the glass header ("Cancel") and the solid
// bar at the foot; in the students' laptop frame the two columns, the fields beside a preview of the note as it will
// hang on the Bounty Board, the bar's Back, and the foot with its sentence and its one button. Keyboard reach and
// keeping a box in view with what belongs under it work as they do there (KeepInView).
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/backend/backend.dart';
import '../../../../core/demo/outcome.dart';
import '../../../../core/glass/glass.dart';
import '../../../../core/glass/lcm_glass.dart';
import '../../../../core/router/leave_page.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/chrome_backing.dart';
import '../../../../core/widgets/corkboard/board_desk.dart';
import '../../../../core/widgets/corkboard/cork_painters.dart';
import '../../../../core/widgets/corkboard/cork_pieces.dart';
import '../../../../core/widgets/corkboard/paper_sheet.dart';
import '../../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../../core/widgets/discard_changes.dart';
import '../../../../core/widgets/error_line.dart';
import '../../../../core/widgets/form_parts.dart';
import '../../../../core/widgets/grouped_panel.dart';
import '../../../../core/widgets/haptics.dart';
import '../../../../core/widgets/inset_chip.dart';
import '../../../../core/widgets/keep_in_view.dart';
import '../../../../core/widgets/pushed_page.dart';
import '../../../../core/widgets/student_desk.dart';
import '../../../../core/widgets/toast.dart';
import '../../../../core/widgets/whole_word_text.dart';
import '../../../auth/data/session.dart';
import '../../../auth/data/tenants.dart';
import '../data/college_time.dart';
import '../data/meal.dart';
import '../data/meal_asks.dart';
import '../data/meal_menu.dart';
import '../data/meal_release_times.dart';
import '../data/meal_words.dart';
import '../data/meals_providers.dart';
import 'give_meal_sheet.dart';
import 'meal_dish_picker.dart';

/// Which of the two the student is posting.
enum MealRequestMode {
  ask(askForMealAction),
  trade(tradeMyMealAction);

  const MealRequestMode(this.label);

  final String label;
}

/// The next meal of the college's posted table after [now], as (its day, its meal), or null when none is listed in the
/// next week. The practice copy's table (meal_release_times.dart): the server build never reads it, so there it is not
/// asked.
({MealDay day, MealType type})? nextMealAfter(DateTime now) {
  for (int ahead = 0; ahead <= 7; ahead++) {
    final CollegeWall wall = collegeWall(now.add(Duration(days: ahead)));
    final MealDay day = MealDay(wall.year, wall.month, wall.day);
    for (final MealPeriod p in mealPeriodsOn(day, tenantId: landerCollegeId, now: now)) {
      if (p.open) return (day: day, type: p.type);
    }
  }
  return null;
}

class MealRequestPage extends ConsumerStatefulWidget {
  const MealRequestPage({required this.kindChoice, this.startMode = MealRequestMode.ask, super.key});

  /// The Looking For form's own question, "An item, a service or a meal?", with Meal chosen.
  final Widget kindChoice;
  final MealRequestMode startMode;

  @override
  ConsumerState<MealRequestPage> createState() => _MealRequestPageState();
}

class _MealRequestPageState extends ConsumerState<MealRequestPage> {
  late MealRequestMode _mode = widget.startMode;
  MealType? _type;
  MealDish? _askDish;
  MealDish? _have;
  MealDish? _want;
  final TextEditingController _note = TextEditingController();

  bool _tried = false;
  bool _sending = false;
  String? _failure;
  bool _canRetry = true;

  /// What it started with: leaving it after a change asks "Discard changes?" first.
  bool get _changed =>
      _mode != widget.startMode ||
      _askDish != null ||
      _have != null ||
      _want != null ||
      _note.text.trim().isNotEmpty;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// The meal chosen: the student's own choice while it is still open, else the first meal still open today.
  MealType? _typeIn(List<MealPeriod> open) {
    final MealType? picked = _type;
    if (picked != null && open.any((MealPeriod p) => p.type == picked)) return picked;
    return open.isEmpty ? null : open.first.type;
  }

  void _set(VoidCallback change) => setState(() {
        change();
        _failure = null;
        _canRetry = true;
      });

  /// The one problem still in the way, or null when the post can go.
  String? _missing(MealType? type) {
    if (type == null) return null;
    if (_mode == MealRequestMode.trade && _have == null) return 'Pick the dish you have.';
    return null;
  }

  Future<void> _pick({
    required String title,
    required List<MealDish> dishes,
    required String? first,
    required String? chosenId,
    required ValueChanged<MealDish?> onPicked,
  }) async {
    playHaptic(ref, Haptic.selection);
    FocusScope.of(context).unfocus();
    final DishChoice? choice =
        await showMealDishPicker(context, title: title, dishes: dishes, first: first, chosenId: chosenId);
    if (!mounted || choice == null) return;
    _set(() => onPicked(choice.dish));
  }

  Future<void> _post(MealType type) async {
    if (_sending) return;
    if (_missing(type) != null) {
      playHaptic(ref, Haptic.error);
      setState(() => _tried = true);
      return;
    }
    setState(() {
      _sending = true;
      _failure = null;
    });
    final MealsTodayController meals = ref.read(mealsTodayProvider.notifier);
    final Outcome outcome = _mode == MealRequestMode.ask
        ? await meals.ask(type, dishId: _askDish?.id, note: _note.text.trim().isEmpty ? null : _note.text.trim())
        : await meals.postTrade(type, haveDishId: _have!.id, wantDishId: _want?.id);
    if (!mounted) return;
    setState(() => _sending = false);
    switch (outcome) {
      case Succeeded(:final String? id):
        playHaptic(ref, Haptic.success);
        // A trade LCM paired at once says so: the pass is ready.
        final MealTrade? posted = ref.read(mealsTodayProvider)?.myTrades.where((MealTrade t) => t.id == id).firstOrNull;
        showLcmToast(
          context,
          message: _mode == MealRequestMode.ask
              ? askPostedWords(type)
              : posted != null && posted.state == MealTradeState.paired
                  ? tradePairedToast(posted)
                  : tradePostedWords(type),
          bottomGap: isDesktopWidth(context) ? toastGapWithoutTabBar : null,
        );
        AsksBeforeDiscarding.release(context);
        leavePage(context);
      case Invalid(:final Map<String, String> problems):
        playHaptic(ref, Haptic.error);
        setState(() {
          _failure = problems.values.first;
          _canRetry = true;
        });
      case NotAllowed(:final String reason):
        playHaptic(ref, Haptic.error);
        setState(() {
          _failure = reason;
          _canRetry = false;
        });
      case final Failed failed:
        playHaptic(ref, Haptic.error);
        setState(() {
          _failure = failed.sentence('Not posted');
          _canRetry = true;
        });
    }
  }

  @override
  Widget build(BuildContext context) => AsksBeforeDiscarding(changed: _changed, child: _page(context));

  Widget _page(BuildContext context) {
    final MealsToday? today = ref.watch(mealsTodayProvider);
    final List<MealPeriod> open = today == null ? const <MealPeriod>[] : openMealPeriods(today);
    final MealType? type = _typeIn(open);
    final List<MealDish> menu = today == null || type == null ? const <MealDish>[] : dishesOf(today.menu, type);
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final bool desk = StudentDesk.of(context);

    final String? missing = _missing(type);
    final String intro = _mode == MealRequestMode.ask ? askIntro : tradeIntro;
    // The bar's line holds two lines at most. On a phone the intro (three lines at 375 wide, more at large text) goes
    // in the scrolling part instead, under the form, where it is never cut; the bar keeps only what is missing.
    final String? line = _failure != null
        ? null
        : type == null
            // Closed: the sentence is said once, under "Which meal?"; the foot says nothing more (P9).
            ? (today == null ? 'Loading today\'s meals…' : (open.isEmpty ? null : missing))
            : missing ?? (desk ? intro : null);
    final double barHeight = FormSubmitBar.heightFor(
      context,
      line: line,
      failure: _failure,
      maxWidth: desk ? _deskWidth : null,
    );
    final double covered = safe.bottom + barHeight + AppMetrics.chromeFade;
    Widget keptInView(Widget part) => KeepInView(coveredBelow: covered, onFocus: true, child: part);

    final List<Widget> fields = <Widget>[
      GroupedPanel(
        // On a laptop the heading stands outside the scrolling column, as "PREVIEW" does (see the page below), so
        // scrolled content ends on a clean edge under the page's title.
        label: desk ? null : 'What you need',
        // On a phone the intro sits under the form, inside the scrolling part (see [line]).
        note: !desk && type != null ? intro : null,
        // 12 above and below the questions in a laptop's window, as the item form has, so the three kinds stay put
        // when another one is pressed (P6).
        padding: desk
            ? const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12)
            : const EdgeInsets.all(AppSpace.s16),
        children: <Widget>[
          widget.kindChoice,
          const SizedBox(height: _gap),
          const FormFieldLabel(askOrTradeQuestion),
          InsetChipWrap(
            children: <Widget>[
              for (final MealRequestMode mode in MealRequestMode.values)
                InsetChip(
                  key: Key('meal-mode-${mode.name}'),
                  label: mode.label,
                  selected: _mode == mode,
                  oneOf: true,
                  onTap: () {
                    playHaptic(ref, Haptic.selection);
                    _set(() => _mode = mode);
                  },
                ),
            ],
          ),
          const SizedBox(height: _gap),
          const FormFieldLabel(whichMealQuestion),
          if (open.isEmpty)
            Text(
              today == null ? 'Loading today\'s meals…' : _closedWords(),
              key: const Key('meal-closed'),
              style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
            )
          else
            InsetChipWrap(
              children: <Widget>[
                for (final MealPeriod p in open)
                  InsetChip(
                    key: Key('meal-type-${p.type.name}'),
                    label: p.type.label,
                    selected: type == p.type,
                    oneOf: true,
                    onTap: () {
                      playHaptic(ref, Haptic.selection);
                      // Another meal has another menu: a dish picked for the first is not carried over.
                      _set(() {
                        if (_type != p.type) {
                          _askDish = null;
                          _have = null;
                          _want = null;
                        }
                        _type = p.type;
                      });
                    },
                  ),
              ],
            ),
          if (type != null && _mode == MealRequestMode.ask) ...<Widget>[
            const SizedBox(height: _gap),
            const FormFieldLabel(whichDishWords),
            MealDishField(
              key: const Key('meal-ask-dish'),
              question: whichDishWords,
              words: _askDish?.name ?? anyDishWords,
              onTap: menu.isEmpty
                  ? null
                  : () => _pick(
                        title: whichDishWords,
                        dishes: menu,
                        first: anyDishWords,
                        chosenId: _askDish?.id,
                        onPicked: (MealDish? d) => _askDish = d,
                      ),
            ),
            const SizedBox(height: _gap),
            const FormFieldLabel(noteLabel),
            keptInView(
              FormTextBox(
                key: const Key('meal-ask-note'),
                controller: _note,
                placeholder: notePlaceholder,
                maxLength: askNoteMaxLength,
                capitalization: TextCapitalization.sentences,
                onChanged: (_) => _set(() {}),
              ),
            ),
          ],
          if (type != null && _mode == MealRequestMode.trade) ...<Widget>[
            const SizedBox(height: _gap),
            const FormFieldLabel(iHaveWords, required: true),
            MealDishField(
              key: const Key('meal-trade-have'),
              question: iHaveWords,
              words: _have?.name ?? chooseDishWords,
              chosen: _have != null,
              error: _tried && _have == null,
              onTap: menu.isEmpty
                  ? null
                  : () => _pick(
                        title: iHaveWords,
                        dishes: menu,
                        first: null,
                        chosenId: _have?.id,
                        onPicked: (MealDish? d) {
                          _have = d;
                          if (_want?.id == d?.id) _want = null;
                        },
                      ),
            ),
            if (_tried && _have == null) ...<Widget>[
              const SizedBox(height: AppSpace.s8),
              const ErrorLine('Pick the dish you have.', key: Key('meal-trade-have-error')),
            ],
            const SizedBox(height: _gap),
            const FormFieldLabel(iWantWords),
            MealDishField(
              key: const Key('meal-trade-want'),
              question: iWantWords,
              words: _want?.name ?? anythingElseWords,
              onTap: menu.isEmpty
                  ? null
                  : () => _pick(
                        title: iWantWords,
                        dishes: <MealDish>[
                          for (final MealDish d in menu)
                            if (d.id != _have?.id) d,
                        ],
                        first: anythingElseWords,
                        chosenId: _want?.id,
                        onPicked: (MealDish? d) => _want = d,
                      ),
            ),
          ],
          if (menu.isEmpty && type != null) ...<Widget>[
            const SizedBox(height: AppSpace.s8),
            Text(noDishesWords(type), key: const Key('meal-no-dishes'), style: AppType.footnote),
          ],
        ],
      ),
    ];

    final FormSubmitBar submitBar = FormSubmitBar(
      height: barHeight,
      line: line,
      failure: _failure,
      label: _sending
          ? 'Sending…'
          : _failure != null && _canRetry
              ? 'Try again'
              : _mode == MealRequestMode.ask
                  ? postAskAction
                  : postTradeAction,
      onPost: type == null || _sending || (_failure != null && !_canRetry) ? null : () => unawaited(_post(type)),
      keyPrefix: 'meal',
    );

    if (desk) {
      return StudentDeskPage(
        title: 'Looking for',
        lead: DeskIconButton(
          key: const Key('bounty-cancel'),
          icon: AppIcons.back,
          label: 'Cancel',
          size: AppDesk.control,
          onTap: () => leavePage(context),
        ),
        maxWidth: _deskWidth,
        foot: submitBar,
        // "WHAT YOU NEED" over the form and "PREVIEW" over the preview, level, outside the scrolling column, as for an
        // item or a service (round 4 R4; 2026-12-21: scrolled, the heading, the first label and the three chips were
        // cut through under the page's title at 1100 by 720 and 1024 by 640).
        under: const PanelHeadings(
          key: Key('meal-form-heading'),
          main: 'What you need',
          side: 'Preview',
          sideWidth: _deskPreviewWidth,
        ),
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter - AppSpace.chromeInset),
              child: BoardBeside(
                sideWidth: _deskPreviewWidth,
                restAt: AppMetrics.chromeFade,
                main: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: fields,
                ),
                side: GroupedPanel(
                  note: 'How your note looks on the Bounty Board.',
                  children: <Widget>[
                    MealNotePreview(
                      mode: _mode,
                      type: type,
                      askDish: _askDish?.name,
                      have: _have?.name,
                      want: _want?.name,
                      note: _note.text.trim(),
                      ownerName: ref.watch(currentAccountProvider)?.displayName ?? '',
                      releaseAt: type == null ? null : today?.period(type)?.releaseAt,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    return GlassSchemeScope(
      scheme: GlassScheme.light,
      child: GlassScaffold(
        backgroundColor: AppColors.canvas,
        statusBarStyle: GlassStatusBarStyle.dark,
        edgeFade: false,
        bodyOverlays: <Widget>[
          Positioned.fill(
            child: ChromeBacking(topCover: PushedPage.headerBottom(context), bottomCover: safe.bottom + barHeight),
          ),
        ],
        appBar: LcmGlassHeader(
          title: 'Looking for',
          leading: LcmGlassTextButton(
            key: const Key('bounty-cancel'),
            label: 'Cancel',
            onPressed: () => leavePage(context),
          ),
        ),
        bottomBar: submitBar,
        bottomBarHeight: barHeight,
        body: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          scrollCacheExtent: const ScrollCacheExtent.pixels(3000),
          slivers: <Widget>[
            SliverPadding(
              padding: EdgeInsets.only(
                top: PushedPage.headerBottom(context) + AppMetrics.chromeFade,
                bottom: safe.bottom + barHeight + AppMetrics.chromeFade,
              ),
              sliver: SliverList.list(children: fields),
            ),
          ],
        ),
      ),
    );
  }

  /// The one line when no meal time is open: when the next one is, as the server worked it out from the college's
  /// meal times (server build) or from the college's posted table (practice copy).
  String _closedWords() {
    if (usesServer) {
      final MealsToday? today = ref.read(mealsTodayProvider);
      return noMealOpenWords(today?.nextMealDay, today?.nextMealType);
    }
    final ({MealDay day, MealType type})? next = nextMealAfter(ref.read(mealsTodayProvider)?.now ?? DateTime.now());
    return noMealOpenWords(next?.day, next?.type);
  }

  /// Between the meal form's questions: a little tighter than the item form's 16, so the whole trade form
  /// shows at 1100 by 720 without scrolling (2026-12-20).
  static const double _gap = AppSpace.s12;

  /// The laptop's two columns, the Looking For form's sizes.
  static const double _deskPreviewWidth = 360;
  static const double _deskWidth = AppDesk.readingWidth + _deskPreviewWidth + 2 * AppSpace.gutter;
}

/// The laptop form's preview: the note as it will hang on the Bounty Board, filled in as the student chooses. A part
/// not chosen yet shows in grey what goes there.
class MealNotePreview extends StatelessWidget {
  const MealNotePreview({
    required this.mode,
    required this.type,
    required this.askDish,
    required this.have,
    required this.want,
    required this.note,
    required this.ownerName,
    required this.releaseAt,
    super.key,
  });

  final MealRequestMode mode;
  final MealType? type;
  final String? askDish;
  final String? have;
  final String? want;
  final String note;
  final String ownerName;
  final DateTime? releaseAt;

  @override
  Widget build(BuildContext context) {
    const Color quiet = AppColors.inkTertiary;
    final TextStyle title = AppType.headline.copyWith(fontWeight: FontWeight.w700);
    final String meal = type?.label ?? 'Lunch or dinner';
    final String heading = mode == MealRequestMode.ask
        ? '$meal · ${askDish ?? anyDishWords}'
        : '${have ?? 'Your dish'} for ${want ?? 'anything else'}';
    final DateTime? until = releaseAt;
    return ExcludeSemantics(
      child: CorkSwatch(
        pin: PinKind.flame,
        paper: PaperSheet(
          key: const Key('meal-preview'),
          colour: AppBoard.paperYellow,
          tilt: degreesToRadians(-1.2),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s12 + AppSpace.s2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      type == MealType.dinner ? AppIcons.dinner : AppIcons.lunch,
                      size: AppSpace.s12 + AppSpace.s2,
                      color: AppColors.brandBlue,
                    ),
                    const SizedBox(width: AppSpace.s4),
                    Text(
                      mode == MealRequestMode.ask ? askTag : tradeTag,
                      style: AppType.kicker.copyWith(color: AppColors.brandBlue),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s4 + AppSpace.s2),
                WholeWordText(heading, style: title, maxLines: 8),
                // A trade's detail line, as the real note has it: "Lunch trade".
                if (mode == MealRequestMode.trade && type != null) ...<Widget>[
                  const SizedBox(height: AppSpace.s4 + AppSpace.s2),
                  Text('${type!.label} trade', key: const Key('meal-preview-details'), style: AppType.footnote),
                ],
                if (mode == MealRequestMode.ask) ...<Widget>[
                  const SizedBox(height: AppSpace.s4 + AppSpace.s2),
                  Text(
                    note.isEmpty ? 'Your note' : note,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.footnote.copyWith(color: note.isEmpty ? quiet : null),
                  ),
                ],
                const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                const DottedRule(),
                const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                // The same order and styles as the note on the board (bounties/presentation/bounty_note.dart): who
                // and when, the status, and at the foot the owner's "Delete". No price line: meals are free.
                Text('$ownerName · just now', maxLines: 2, overflow: TextOverflow.ellipsis, style: AppType.caption),
                if (until != null) ...<Widget>[
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    mealNoteStatusWords(mode == MealRequestMode.ask ? 'Your ask' : 'Your trade', until),
                    maxLines: 2,
                    style: AppType.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600),
                  ),
                ],
                // Nothing chosen yet (and so in the closed state, when no meal is open): a placeholder note with no
                // "Delete" (2026-12-21).
                if (type != null) ...<Widget>[
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    deleteAction,
                    style: AppType.caption.copyWith(color: AppColors.brandBlue, fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
