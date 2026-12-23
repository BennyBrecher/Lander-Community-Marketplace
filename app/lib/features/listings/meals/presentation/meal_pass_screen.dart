// The meal pass's page, at `/meal/<id>`: where the pass is shown to someone else. It opens the moment a claim
// succeeds, and its giver and the student who claimed it can open it again from Home's row, from the notice and from
// the top of their chat, until the release time. After that it still opens, and says plainly that it is over.
//
// ON A PHONE it fills the screen: the white ticket (meal_pass_ticket.dart) in the middle of a deep-blue ground, a
// close button above it, and under it "Open chat" and, for the student who claimed it, "Release this meal" (it asks
// first). Nothing else is on the page, so nothing else can be mistaken for the pass at the counter.
//
// IN A LAPTOP-WIDTH WINDOW the same thing is a dialog: the page that opened it stays where it is, dimmed, with the
// rail beside it, and the pass stands in the middle of the room on a deep-blue panel. Escape, the close button or a
// click outside closes it.
//
// THE CLOCK ON IT KEEPS MOVING. The pass is answered with the answerer's own "now" (the server's, in the server
// build); the page notes how far that is from the phone's clock and counts on from there, once a second, so "Right
// now" is the server's time and "over" arrives by itself, to the second, without asking again.
import 'dart:async';

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/demo/demo_clock.dart';
import '../../../../core/demo/outcome.dart';
import '../../../../core/glass/lcm_glass.dart';
import '../../../../core/router/leave_page.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/browser_edges.dart';
import '../../../../core/widgets/fade_mask.dart';
import '../../../../core/widgets/corkboard/board_desk.dart' show ClosesOnEscape;
import '../../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../../core/widgets/haptics.dart';
import '../../../../core/widgets/student_desk.dart';
import '../../../../core/widgets/toast.dart';
import '../../../auth/data/session.dart';
import '../data/meal.dart';
import '../data/meal_words.dart';
import '../data/meals_api.dart';
import '../data/meals_providers.dart';
import 'meal_chat_link.dart';
import 'meal_pass_ticket.dart';
import 'meal_release.dart';

/// The page the router shows at `/meal/<id>`. See-through, so in a laptop-width window the page that opened it
/// shows, dimmed, around the pass.
class MealPassPage extends Page<void> {
  const MealPassPage({required this.offerId, this.frame, super.key, super.name});

  final String offerId;

  /// Puts the pass in the students' laptop frame (the router hands it in: core/router/student_frame.dart). In a
  /// laptop-width window the rail then stays beside the dimmed page; on a phone it changes nothing.
  final Widget Function(Widget pass)? frame;

  @override
  Route<void> createRoute(BuildContext context) => _MealPassRoute(this);
}

/// Like a Looking For post's route, it is left alone when a sheet opens over it (`canTransitionTo` is false), so its
/// glass close button is never rebuilt in one go (see StillPage in core/router/app_router.dart).
class _MealPassRoute extends PageRoute<void> {
  _MealPassRoute(MealPassPage page) : super(settings: page);

  MealPassPage get _page => settings as MealPassPage;

  @override
  bool get opaque => false;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) => false;

  @override
  Duration get transitionDuration => AppMotion.move;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final Widget pass = MealPassScreen(offerId: _page.offerId);
    return _page.frame?.call(pass) ?? pass;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final CurvedAnimation eased = CurvedAnimation(parent: animation, curve: AppMotion.moveCurve);
    // In a laptop-width window the page holds the rail too, which must stay still: it only fades.
    if (MediaQuery.disableAnimationsOf(context) || (_page.frame != null && isDesktopWidth(context))) {
      return FadeTransition(opacity: eased, child: child);
    }
    // The pass grows the last few percent into place as it fades in, like a card being handed over.
    return FadeTransition(
      opacity: eased,
      child: ScaleTransition(scale: Tween<double>(begin: 0.94, end: 1).animate(eased), child: child),
    );
  }
}

class MealPassScreen extends ConsumerStatefulWidget {
  const MealPassScreen({required this.offerId, super.key});

  final String offerId;

  @override
  ConsumerState<MealPassScreen> createState() => _MealPassScreenState();
}

class _MealPassScreenState extends ConsumerState<MealPassScreen> {
  /// What asking for the pass answered, or null while the first answer is on its way.
  MealsAnswer<MealPass>? _answer;

  /// How far the answerer's clock is ahead of this phone's (zero in the practice copy).
  Duration _ahead = Duration.zero;

  /// Redraws the page once a second, so the clock on the pass moves.
  Timer? _tick;

  /// True from the moment the claimer confirms "Release this meal" until the release is refused. Releasing changes
  /// "today", which asks for the pass again, and the server then refuses it (it is no longer the claimer's): that
  /// refusal must not replace the pass while the page fades out (browser run of 2026-12-17).
  bool _releasing = false;

  /// True once the page has started to close: a second close (Escape, a click on the dimmed page, the button) while it
  /// fades would close the page under it too.
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _answer?.value != null) setState(() {});
    });
    // Just after this page is built: asking may change what the app holds (the practice copy brings its made-up day
    // up to the minute first), which may not happen while a page is being built.
    unawaited(Future<void>.microtask(_load));
  }

  @override
  void didUpdateWidget(MealPassScreen old) {
    super.didUpdateWidget(old);
    if (old.offerId != widget.offerId) {
      _answer = null;
      unawaited(Future<void>.microtask(_load));
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  DateTime get _phoneNow => ref.read(demoClockProvider)();

  /// The moment it is now, by the clock the pass was answered with.
  DateTime get _now => _phoneNow.add(_ahead);

  Future<void> _load() async {
    if (!mounted) return;
    final DateTime asked = _phoneNow;
    final MealsAnswer<MealPass> answer = await ref.read(mealsTodayProvider.notifier).pass(widget.offerId);
    if (!mounted) return;
    if (_releasing && answer.value == null) return;
    final MealPass? pass = answer.value;
    // A request that did not get through keeps the pass already on screen: it is still the pass.
    if (pass == null && answer.problem is Failed && _answer?.value != null) return;
    setState(() {
      _answer = answer;
      if (pass != null) _ahead = pass.now.difference(asked);
    });
  }

  void _close() {
    if (_leaving) return;
    _leaving = true;
    leavePage(context, orElse: RoutePaths.home);
  }

  /// This pass's meal in [today], wherever it stands there (given, held, or up for a claim), or null.
  MealOffer? _meal(MealsToday? today) {
    for (final MealOffer offer in <MealOffer>[...?today?.myOffers, ...?today?.myClaims, ...?today?.offers]) {
      if (offer.id == widget.offerId) return offer;
    }
    return null;
  }

  void _openChat(String conversationId) {
    playHaptic(ref, Haptic.light);
    openMealChat(context, ref, conversationId);
  }

  /// The meal was released (or its trade canceled): the pass is gone, so the page closes and says what happened where
  /// the student lands.
  void _released(MealPass pass) {
    final NavigatorState pages = Navigator.of(context);
    _close();
    showLcmToast(
      pages.context,
      scheme: GlassScheme.light,
      message: pass.isTrade ? tradeCanceledToast : releasedToast(pass),
    );
  }

  @override
  Widget build(BuildContext context) {
    // This pass's meal changed in "today" (claimed, released, or its release time came): the pass is asked for again,
    // so the giver's open pass follows what the other student does. A new "today" in which this meal stands as it did
    // (Home asks every 20 seconds) asks nothing.
    ref.listen<MealsToday?>(mealsTodayProvider, (MealsToday? before, MealsToday? now) {
      if (_meal(before) != _meal(now)) unawaited(_load());
    });
    final MealsToday? today = ref.watch(mealsTodayProvider);
    final String? me = ref.watch(currentAccountProvider)?.id;
    final MealsAnswer<MealPass>? answer = _answer;
    final MealPass? pass = answer?.value;
    final bool desk = StudentDesk.of(context);
    final DateTime now = _now;

    final Widget content;
    // On a laptop the pass's actions are pinned at the dialog's foot and the ticket scrolls above them, so "Open chat"
    // and "Release this meal" or "Cancel trade" are on screen at any window from 600 points tall (2026-12-20: at
    // 1100 by 720 "Cancel trade" was below the window, with nothing to say the dialog scrolled).
    Widget? ticket;
    Widget? actions;
    if (answer == null) {
      content = const _Waiting();
    } else if (pass == null) {
      content = _NoPass(reason: mealProblemWords(answer.problem ?? mealGone), onClose: _close);
    } else {
      // The two students' conversation, from the student's own meals of today (the pass itself does not carry it).
      String? conversationId;
      for (final MealOffer offer in <MealOffer>[...?today?.myOffers, ...?today?.myClaims]) {
        if (offer.id == pass.offerId) conversationId = offer.conversationId;
      }
      final bool mine = me != null && me == pass.receiver.id;
      // On a trade's pass, the dish the reader gave: their own meal of the pair.
      String? gaveDish;
      for (final MealOffer offer in <MealOffer>[...?today?.myOffers]) {
        if (offer.id == pass.pairedOfferId) gaveDish = offer.dishName;
      }
      ticket = MealPassTicket(pass: pass, now: now, gaveDish: gaveDish);
      // A toast shown while the pass is open stays above these buttons, never on them (round 4 R6).
      actions = KeepToastsAbove(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (conversationId != null) ...<Widget>[
              SizedBox(
                height: _short(context) || (desk && _shortDesk(context)) ? AppSpace.s4 + AppSpace.s2 : AppSpace.s20,
              ),
              _WhiteButton(
                key: const Key('meal-pass-chat'),
                label: openChatAction,
                onTap: () => _openChat(conversationId!),
              ),
            ],
            // RULE: a claimer may release (meal_release.dart). This line is all of it on the pass. A trade's meal says
            // "Cancel trade" there instead, for either of the two students.
            if ((mine || pass.isTrade) && !passIsOver(pass, now))
              Center(
                child: MealReleaseLink(
                  pass: pass,
                  onReleasing: (bool releasing) => _releasing = releasing,
                  onReleased: () => _released(pass),
                ),
              ),
          ],
          ),
      );
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[ticket, actions],
      );
    }

    final Widget close = LcmGlassIconButton(
      key: const Key('meal-pass-close'),
      label: 'Close',
      icon: AppIcons.close,
      scheme: GlassScheme.board,
      onPressed: _close,
    );

    return ClosesOnEscape(
      onClose: _close,
      // The page's ground is deep blue, but what opens FROM it (the question before releasing, a toast) is the light
      // kind, with dark words: only the close button, which sits on the blue, is told it is on the dark.
      child: GlassSchemeScope(
        scheme: GlassScheme.light,
        child: desk
            ? _dialog(content, close, ticket: ticket, actions: actions)
            : _page(content, close, ticket: ticket, actions: actions),
      ),
    );
  }

  /// True on a phone under 700 points tall (an iPhone SE): the gaps around and between the pass's parts are trimmed,
  /// about 40 points in all, so "Open chat" and "Release this meal" show at rest under the ticket. The ticket itself
  /// is never made smaller. A taller phone keeps every gap as it was.
  static bool _short(BuildContext context) => MediaQuery.sizeOf(context).height < 700;

  /// True in a laptop window under 860 points tall: the dialog's gaps are trimmed (about 36 points in all) so a pass
  /// with a dish and a two-line pick-up sentence still ends with as much room under its last link ("Release this
  /// meal", "Cancel trade") as above its close button, at rest. In an 800-point window the link used to sit on the
  /// dialog's bottom edge (found on the real local stack, 2026-12-20). A shorter window still scrolls.
  static bool _shortDesk(BuildContext context) => MediaQuery.sizeOf(context).height < 860;

  /// The phone's page: the deep-blue ground edge to edge, the close button at the top right, and the pass in the
  /// middle of what is left (it scrolls on a short screen, so nothing is ever cut).
  /// The phone's page. With a pass, its actions ("Open chat", "Release this meal" or "Cancel trade") are pinned at the
  /// foot, 16 points above the bottom inset, and the ticket scrolls above them whenever it does not fit, as in the
  /// laptop's dialog (round 5 F1, 2026-12-21: on the iPhone SE the ticket filled the screen, the page did not scroll,
  /// and the two actions were below its edge, so a trade could not be canceled from its pass).
  Widget _page(Widget content, Widget close, {Widget? ticket, Widget? actions}) {
    final bool short = _short(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // White clock and battery icons over the deep blue.
      value: SystemUiOverlayStyle.light,
      child: BrowserEdges(
        top: AppMeals.passGround.colors.first,
        bottom: AppMeals.passGround.colors.last,
        child: DecoratedBox(
          key: const Key('meal-pass-page'),
          decoration: const BoxDecoration(gradient: AppMeals.passGround),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.fromLTRB(AppSpace.chromeInset, short ? 0 : AppSpace.s2, AppSpace.chromeInset, 0),
                  child: Align(alignment: Alignment.centerRight, child: close),
                ),
                if (ticket != null) ...<Widget>[
                  SizedBox(height: short ? 0 : AppSpace.s8),
                  Expanded(child: _ScrollWithBar(phone: true, child: ticket)),
                  if (actions != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s4, AppSpace.gutter, AppSpace.s16),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: AppMeals.passWidth),
                          child: actions,
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: AppSpace.s16),
                ] else
                  Expanded(
                    child: LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints room) => SingleChildScrollView(
                        // At least 16 under the last action on every phone, the iPhone SE too, above the safe area
                        // (round 4 R12: it was 0 on a short screen).
                        padding: EdgeInsets.fromLTRB(
                          AppSpace.gutter,
                          short ? 0 : AppSpace.s8,
                          AppSpace.gutter,
                          AppSpace.s16,
                        ),
                        child: ConstrainedBox(
                          // At least as tall as the room, so a pass shorter than the screen sits in its middle.
                          constraints: BoxConstraints(
                            minHeight: room.maxHeight - (short ? 0 : AppSpace.s8) - AppSpace.s16,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: AppMeals.passWidth),
                              child: content,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The laptop's dialog: the page under it dimmed (a click on it closes the pass), and the pass on a deep-blue panel
  /// in the middle of the room.
  Widget _dialog(Widget content, Widget close, {Widget? ticket, Widget? actions}) {
    final double gutter = deskGutter(context);
    final bool short = _shortDesk(context);
    final double edge = short ? AppSpace.s8 : AppSpace.s12;
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: Semantics(
            button: true,
            label: 'Close',
            excludeSemantics: true,
            child: GestureDetector(
              key: const Key('meal-pass-scrim'),
              behavior: HitTestBehavior.opaque,
              onTap: _close,
              child: const ColoredBox(color: AppColors.scrim),
            ),
          ),
        ),
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.all(gutter),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppMeals.passWidth + 2 * AppDesk.dialogPadding),
                child: DecoratedBox(
                  key: const Key('meal-pass-dialog'),
                  decoration: const ShapeDecoration(
                    gradient: AppMeals.passGround,
                    shadows: AppShadows.lift,
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.all(Radius.circular(AppRadius.feature)),
                    ),
                  ),
                  child: ClipRSuperellipse(
                    borderRadius: const BorderRadius.all(Radius.circular(AppRadius.feature)),
                    // As much room under the last link as above the close button (trimmed in a short window).
                    child: Padding(
                      // The scrollbar's gutter is taken from the right margin, outside the ticket, so the ticket
                      // stays its full 400 points wide and sits in the middle (round 4 R3).
                      padding: EdgeInsets.fromLTRB(
                        AppDesk.dialogPadding,
                        edge,
                        AppDesk.dialogPadding - passScrollGutter,
                        edge,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          // Set out by its own margin, so the button's disc ends where the ticket's edge does (the
                          // ticket keeps a gutter for its scrollbar at its right).
                          Padding(
                            padding: const EdgeInsets.only(right: passScrollGutter),
                            child: Align(alignment: Alignment.centerRight, child: close),
                          ),
                          SizedBox(height: short ? AppSpace.s4 : AppSpace.s8),
                          // The ticket scrolls (with its scrollbar showing) when the window is too short for all of
                          // it; the actions stay at the foot.
                          Flexible(
                            child: _ScrollWithBar(child: ticket ?? content),
                          ),
                          if (actions != null) ...<Widget>[
                            const SizedBox(height: AppSpace.s4),
                            Padding(padding: const EdgeInsets.only(right: passScrollGutter), child: actions),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// While the first answer is on its way (the practice copy answers at once; a server takes a moment).
class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s56),
      child: Text(
        'Opening the pass…',
        key: const Key('meal-pass-waiting'),
        textAlign: TextAlign.center,
        style: AppType.subhead.copyWith(color: AppColors.white),
      ),
    );
  }
}

/// What the page shows when there is no pass to show: a plain piece of the ticket's paper with the reason.
class _NoPass extends StatelessWidget {
  const _NoPass({required this.reason, required this.onClose});

  final String reason;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          key: const Key('meal-pass-none'),
          decoration: const ShapeDecoration(
            color: AppMeals.passPaper,
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.all(Radius.circular(AppMeals.passCorner)),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Semantics(header: true, child: const Text(passNotShownTitle, style: AppType.title2)),
                const SizedBox(height: AppSpace.s8),
                Text(
                  reason,
                  key: const Key('meal-pass-reason'),
                  style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s20),
        _WhiteButton(key: const Key('meal-pass-done'), label: 'Close', onTap: onClose),
      ],
    );
  }
}

/// The pass's one button: a white pill with Lander-blue words, the main button's colours swapped, because the page
/// it stands on is the blue. Reached with Tab and pressed with Enter in a laptop's window.
class _WhiteButton extends StatelessWidget {
  const _WhiteButton({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DeskPressable(
      onTap: onTap,
      semantics: label,
      ringColour: AppColors.brandFlame,
      builder: (BuildContext context, DeskStates s) => Container(
        constraints: const BoxConstraints(minHeight: AppMeals.passButton),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s24, vertical: AppSpace.s12),
        decoration: ShapeDecoration(
          color: s.pressed ? AppColors.surfaceSunken : (s.hovered ? AppColors.emblemFill : AppColors.white),
          shape: const StadiumBorder(),
        ),
        child: Text(label, textAlign: TextAlign.center, style: AppType.headline.copyWith(color: AppColors.brandBlue)),
      ),
    );
  }
}


/// The room beside the laptop pass's ticket where its scrollbar runs.
const double passScrollGutter = AppSpace.s12;

/// A scroll area with its scrollbar shown while there is more to see (the laptop's pass, when the window is short).
class _ScrollWithBar extends StatefulWidget {
  const _ScrollWithBar({required this.child, this.phone = false});

  final Widget child;

  /// On a phone's page: the ticket in the middle of the room, the page's margins at its sides, and centred up and
  /// down while it is shorter than the room (round 5 F1).
  final bool phone;

  @override
  State<_ScrollWithBar> createState() => _ScrollWithBarState();
}

class _ScrollWithBarState extends State<_ScrollWithBar> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  // The scrollbar runs in a gutter of its own beside the ticket, never on its art; and the scrolling part's foot fades,
  // so a cut never falls cleanly on the ticket's tear line and looks complete (2026-12-21, at 1024 by 640).
  Widget build(BuildContext context) => RawScrollbar(
        controller: _scroll,
        thumbVisibility: true,
        thumbColor: AppColors.passScrollThumb,
        radius: const Radius.circular(AppSpace.s4),
        // The fade shows only while there is more below: a ticket that fits is left whole (round 4 R3). The scrollbar
        // is drawn only when the ticket overflows.
        child: FadeWhenMore(
          controller: _scroll,
          child: widget.phone
              ? LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints room) => SingleChildScrollView(
                    key: const Key('meal-pass-scroll'),
                    controller: _scroll,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: room.maxHeight),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: AppMeals.passWidth),
                          child: widget.child,
                        ),
                      ),
                    ),
                  ),
                )
              : SingleChildScrollView(
                  key: const Key('meal-pass-scroll'),
                  controller: _scroll,
                  padding: const EdgeInsets.only(right: passScrollGutter),
                  child: widget.child,
                ),
        ),
      );
}
