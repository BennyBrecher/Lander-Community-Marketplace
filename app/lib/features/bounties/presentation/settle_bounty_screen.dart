// Settling a Looking For request (SRS 3.7, Settle A Bounty: "pressed will trigger a popup form to takeover the screen
// that will prompt the LFL poster to select the User who claimed their bounty, and then it will ask you to rate the
// user"). A full page over the tabs at /bounty/<id>/settle, opened by "Settle Bounty" on the Account page or on the
// request itself.
//
// Two questions, in order: WHO HELPED YOU (one of the students who claimed it) and HOW DID THEY DO (1 to 5 stars, each
// said in words too). "Settle Bounty" then takes the request off the Bounty Board for good, adds the rating, and tells
// the student who helped; their new rating shows at once wherever they appear (SRS 3.7: "the user's ratings will
// display their new rating"). Form feedback as everywhere (SRS 4.1.1): both questions say "Required", a missing
// answer gets a sentence under it, a failure keeps both answers and offers "Try again" (SRS 4.4).
//
// Since ratings were approved (2026-12-14): an optional text beside the stars (at most 300 characters, with a count),
// and one voice: when the requester rated the chosen student before, the page says this rating replaces the earlier
// one; when staff removed their earlier rating of that student, the settle still goes through, the page says (with
// staff's reason) that no rating is added, and it asks for no stars. The page says the chosen student sees the
// rating and knows it is from the requester: a person is rated by the one student whose request they answered. On a
// laptop-width window the text box keeps to a reading width.
//
// IN THE STUDENTS' LAPTOP FRAME (core/router/student_frame.dart) the two questions sit side by side under the page's
// bar: who helped on the left, how they did on the right (one under the other where the room is too narrow for
// both). The bar has Back (the phone's "Cancel"); the foot has the sentence and "Settle Bounty", as wide as its
// words. The same questions, words, keys and rules.
//
// THE SERVER BUILD (features/bounties/data/server_bounties.dart): the request, with the students who claimed it, is
// asked of the server when the page opens; until it answers the page says "Loading this request…", and when it did
// not come it says so with "Try again". "Settle Bounty" asks the server and waits: the button says "Settling…" and
// cannot be pressed twice. The page cannot know beforehand that staff removed the requester's earlier rating of a
// student (the server keeps that), so it asks for stars as usual; when the server answers that no rating was added,
// the toast says so in the server's words.
//
// LEAVING ASKS FIRST, as the three forms do (core/widgets/discard_changes.dart): once a student is chosen, a star is
// picked or words are typed, every way out (Cancel, the back swipe, the browser's Back, a line of the laptop's rail)
// asks "Discard changes?"; an untouched page, and one whose words were deleted again with nothing chosen, leaves at
// once; a request that was settled never asks.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/glass.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/chrome_backing.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/discard_changes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/keep_in_view.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/rating_line.dart';
import '../../../core/widgets/star_picker.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/session.dart';
import '../data/bounties_providers.dart';
import '../data/bounty.dart';
import '../data/bounty_writes.dart';
import '../data/server_bounties.dart';
import 'bounty_server_parts.dart';

/// The most lines the text box grows to on the settle page before it scrolls inside.
const int settleTextMostLines = 5;

class SettleBountyScreen extends ConsumerStatefulWidget {
  const SettleBountyScreen({required this.bountyId, super.key});

  final String bountyId;

  @override
  ConsumerState<SettleBountyScreen> createState() => _SettleBountyScreenState();
}

class _SettleBountyScreenState extends ConsumerState<SettleBountyScreen> {
  String? _claimantId;
  int? _stars;
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// True once the button was pressed with an answer missing.
  bool _tried = false;

  /// Sentences the pretend server sent back, by field ("claimant", "stars").
  Map<String, String> _serverProblems = const <String, String>{};

  String? _failure;
  bool _canRetry = true;

  /// True once it was settled: the page keeps its form while it slides away.
  bool _done = false;

  /// The server build: true while "Settle Bounty" waits for the server's answer.
  bool _sending = false;

  /// The line under the text box (what to leave empty, or what to fix, and the count), measured once it is drawn.
  final GlobalKey _underTheBox = GlobalKey();

  /// That line's height as last drawn, and the 4-point gap above it: one footnote line until it is measured.
  double _underTheBoxHeight = AppSpace.s4 + 18;

  /// Measures the line under the box after a frame, and keeps the box's own scroll in step if its height changed.
  void _measureUnderTheBox() {
    final Size? drawn = _underTheBox.currentContext?.size;
    if (!mounted || drawn == null) return;
    final double height = AppSpace.s4 + drawn.height;
    if ((height - _underTheBoxHeight).abs() > 0.5) setState(() => _underTheBoxHeight = height);
  }

  Map<String, String> get _problems => <String, String>{
        if (_tried && _claimantId == null) settleClaimantField: 'Choose the student who helped you.',
        if (_tried && _stars == null && !_removedChosen)
          settleStarsField: 'Choose how many stars to give, from 1 to 5.',
        ..._serverProblems,
      };

  /// The requester's earlier rating of the chosen student, removed or not, or null.
  Rating? get _earlierOfChosen {
    final String? me = ref.read(currentAccountProvider)?.id;
    final String? chosen = _claimantId;
    if (me == null || chosen == null) return null;
    return ref.read(ratingsStoreProvider.notifier).between(me, chosen);
  }

  /// True when staff removed the requester's earlier rating of the chosen student: settling adds no rating then.
  bool get _removedChosen => _earlierOfChosen?.removed ?? false;

  void _settle(Bounty b) {
    final bool removed = _removedChosen;
    if (_claimantId == null || (_stars == null && !removed)) {
      playHaptic(ref, Haptic.error);
      setState(() {
        _tried = true;
        _failure = null;
      });
      return;
    }
    if (usesServer) {
      unawaited(_settleOnServer(b));
      return;
    }
    _answered(
      b,
      ref.read(bountyWritesProvider).settle(b.id, claimantId: _claimantId, stars: _stars, body: _text.text),
      removed: removed,
    );
  }

  /// The server build's settle: asked once, the button greyed out until the answer comes.
  Future<void> _settleOnServer(Bounty b) async {
    if (_sending) return;
    setState(() => _sending = true);
    final SettleAnswer answer;
    try {
      answer = await ref
          .read(lookingForWritesProvider)
          .settle(b.id, claimantId: _claimantId, stars: _stars, body: _text.text);
    } finally {
      // Whatever the answer (or none at all), the button works again.
      if (mounted) setState(() => _sending = false);
    }
    if (!mounted) return;
    _answered(b, answer.outcome, removed: !answer.ratingWritten, note: answer.ratingNote);
  }

  /// Says what settling answered. [removed]: no rating was added (staff removed the earlier one); [note] is the
  /// server's sentence saying so, when it sent one.
  void _answered(Bounty b, Outcome outcome, {required bool removed, String? note}) {
    switch (outcome) {
      case Succeeded():
        playHaptic(ref, Haptic.success);
        _done = true;
        final BountyClaim helper = b.claims.firstWhere((BountyClaim c) => c.claimantId == _claimantId);
        final RatingSummary? now = ref.read(ratingSummaryProvider(helper.claimantId));
        showLcmToast(
          context,
          message: removed
              ? 'Settled with ${helper.claimantName}. ${note ?? 'No rating was added.'}'
              : 'Settled with ${helper.claimantName}. '
                  '${now == null ? '' : 'Their rating is now ${now.words}.'}',
          // In a laptop-width window no page has a tab bar: the toast sits low, as the dashboards' do.
          bottomGap: isDesktopWidth(context) ? toastGapWithoutTabBar : null,
        );
        // Settled: the page goes without asking. In a browser the settle page's place in its history becomes the page
        // underneath, so Back never leads to the settled form (it could only say "Already closed").
        AsksBeforeDiscarding.release(context);
        Router.neglect(context, () => leavePage(context));
      case Invalid(:final Map<String, String> problems):
        playHaptic(ref, Haptic.error);
        setState(() {
          _tried = true;
          _serverProblems = problems;
          _failure = null;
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
          _failure = failed.sentence('Not settled');
          _canRetry = true;
        });
    }
  }

  bool get _tooLong => ratingTextLength(_text.text) > ratingTextMax;

  /// True once the page holds an answer that leaving would lose: a chosen student, stars, or typed words. (Words
  /// deleted again, with nothing chosen, are no change.)
  bool get _changed => _claimantId != null || _stars != null || _text.text.trim().isNotEmpty;

  /// What the page says about the requester's earlier rating of the student [chosen], if there is one (one voice):
  /// that the new one replaces it, or that staff removed it (and why) so settling adds no rating.
  List<Widget> _earlier(String? me, String chosen, String? name) {
    if (me == null) return const <Widget>[];
    final String id = personRatingId(me, chosen);
    Rating? earlier;
    for (final Rating r in ref.watch(ratingsStoreProvider)) {
      if (r.id == id) earlier = r;
    }
    if (earlier == null) return const <Widget>[];
    return <Widget>[
      Text(
        earlier.removed
            ? settleRatingRemovedWords(name ?? 'this student', earlier.removedReason)
            : 'You rated ${name ?? 'this student'} before. This rating replaces your earlier one.',
        key: Key(earlier.removed ? 'settle-rating-removed' : 'settle-replaces'),
        style: earlier.removed ? AppType.subheadStrong.copyWith(color: AppColors.danger) : AppType.subheadStrong,
      ),
      const SizedBox(height: AppSpace.s12),
    ];
  }

  String? _barLine() {
    if (_failure != null) return null;
    final List<String> missing = <String>[
      if (_claimantId == null) 'who helped you',
      if (_stars == null && !_removedChosen) 'a rating',
    ];
    if (missing.isEmpty) return 'Ready. Settling takes the request off the Bounty Board for\u00A0good.';
    return 'Still needed: ${missing.join(' and ')}.';
  }

  @override
  Widget build(BuildContext context) {
    final Bounty? b = ref.watch(bountyByIdProvider(widget.bountyId));
    final String? me = ref.watch(currentAccountProvider)?.id;
    // The server build, while the request is not held: on its way, or it did not come.
    final BountyLookup? lookup = usesServer && b == null ? ref.watch(bountyOpeningProvider(widget.bountyId)) : null;
    if (lookup != null && lookup.step != BountyLookupStep.gone) {
      final Failed? failed = lookup.failure;
      return PushedPage(
        title: 'Settle Bounty',
        deskWidth: _formWidth,
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter, vertical: AppSpace.s24),
              child: lookup.step == BountyLookupStep.failed && failed != null
                  ? BountyTrouble(
                      key: const Key('settle-not-loaded'),
                      retryKey: const Key('settle-retry'),
                      title: 'This request did not load',
                      failure: failed,
                      onRetry: () => unawaited(ref.read(bountyOpeningProvider(widget.bountyId).notifier).retry()),
                      desk: StudentDesk.of(context),
                    )
                  : const BountyLoadingLine('Loading this request…', key: Key('settle-loading')),
            ),
          ),
        ],
      );
    }
    final bool settleable = b != null && b.ownerId == me && (b.isOpen || _failure != null || _done);
    if (!settleable) {
      return PushedPage(
        title: 'Settle Bounty',
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: EmptyState(
              key: const Key('settle-unavailable'),
              icon: AppIcons.settle,
              title: b == null || b.ownerId != me ? 'Not your request' : 'Already closed',
              message: b == null || b.ownerId != me
                  ? 'Only the student who posted a request can settle it.'
                  : 'This request was settled or taken down already.',
            ),
          ),
        ],
      );
    }

    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final Map<String, String> problems = _problems;
    final String? barLine = _barLine();
    final double barHeight = FormSubmitBar.heightFor(context, line: barLine, failure: _failure, maxWidth: _formWidth);
    String? helperName;
    for (final BountyClaim c in b.claims) {
      if (c.claimantId == _claimantId) helperName = c.claimantName;
    }
    // Once drawn, the line under the text box is measured (see [_rate]).
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureUnderTheBox());
    // The laptop's layout (see the top of this file).
    final bool desk = StudentDesk.of(context);
    // While typing, the box and the line under it stay above what covers the bottom of the page: on a phone the bar
    // and its fade (the bar's own height, the home bar's strip, the fade); on the laptop, where the foot is under the
    // page and covers none of it, only the soft edge.
    final double covered = desk ? AppMetrics.chromeFade : safe.bottom + barHeight + AppMetrics.chromeFade;

    // The page's pieces, the same in both layouts.
    final Widget intro = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Text(
        '“${b.title}”: pick the student who helped you, then rate them. Your rating joins '
        'their rating everywhere it shows.',
        key: const Key('settle-intro'),
        style: AppType.footnote,
      ),
    );
    final List<Widget> who = <Widget>[
      GroupedPanel(
        label: 'Who helped you?',
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s4),
        dividers: true,
        children: <Widget>[
          for (final BountyClaim c in b.claims)
            _ClaimantRow(
              claim: c,
              chosen: c.claimantId == _claimantId,
              ago: postedAgo(c.at, ref.watch(bountiesNowProvider)),
              onTap: () {
                playHaptic(ref, Haptic.selection);
                setState(() {
                  _claimantId = c.claimantId;
                  _serverProblems = const <String, String>{};
                });
              },
            ),
        ],
      ),
      if (problems[settleClaimantField] != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s8, AppSpace.gutter, 0),
          child: ErrorLine(problems[settleClaimantField]!, key: const Key('settle-error-claimant')),
        ),
    ];
    final Widget rate = GroupedPanel(
      label: helperName == null ? 'Rate them' : 'How did $helperName do?',
      note: '${helperName ?? 'The student you choose'} will see this rating and know it is from '
          'you. Be fair: other students go by ratings when they choose.',
      children: <Widget>[
        if (_claimantId case final String chosen) ..._earlier(me, chosen, helperName),
        if (!_removedChosen) ..._rate(problems, covered: covered),
      ],
    );
    final FormSubmitBar submitBar = FormSubmitBar(
      height: barHeight,
      line: barLine,
      failure: _failure,
      label: _sending
          ? 'Settling…'
          : _failure != null && _canRetry
              ? 'Try again'
              : 'Settle Bounty',
      onPost: _sending || (_failure != null && !_canRetry) ? null : () => _settle(b),
      keyPrefix: 'settle',
    );

    // The questions ask before they are left once one holds an answer. (The "Loading", "did not load" and "Already
    // closed" pages above hold nothing to lose.)
    Widget asksFirst(Widget page) => AsksBeforeDiscarding(changed: _changed, child: page);

    if (desk) {
      final Widget page = StudentDeskPage(
        title: 'Settle Bounty',
        // The back control is the phone's "Cancel": it leaves the page.
        lead: DeskIconButton(
          key: const Key('settle-cancel'),
          icon: AppIcons.back,
          label: 'Cancel',
          size: AppDesk.control,
          onTap: () => leavePage(context),
        ),
        maxWidth: _deskWidth,
        foot: submitBar,
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              // The panels set themselves in by 16; 4 more makes the page's 20.
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter - AppSpace.chromeInset),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints room) => Column(
                  key: const Key('settle-form'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    intro,
                    const SizedBox(height: AppSpace.s16),
                    if (room.maxWidth >= _sideBySideFrom)
                      // Who, then how: the two questions side by side, read left to right.
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            flex: 5,
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: who),
                          ),
                          Expanded(flex: 6, child: rate),
                        ],
                      )
                    else ...<Widget>[...who, const SizedBox(height: AppSpace.groupGap), rate],
                  ],
                ),
              ),
            ),
          ),
        ],
      );
      return asksFirst(page);
    }

    final Widget page = GlassSchemeScope(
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
          title: 'Settle Bounty',
          leading: LcmGlassTextButton(
            key: const Key('settle-cancel'),
            label: 'Cancel',
            onPressed: () => leavePage(context),
          ),
        ),
        // The bar keeps to the form's width too, in the middle of a wide window.
        bottomBar: ColoredBox(
          color: AppColors.canvas,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: _formWidth), child: submitBar),
          ),
        ),
        bottomBarHeight: barHeight,
        body: CustomScrollView(
          slivers: <Widget>[
            SliverPadding(
              padding: EdgeInsets.only(
                top: PushedPage.headerBottom(context) + AppMetrics.chromeFade,
                bottom: safe.bottom + barHeight + AppMetrics.chromeFade,
              ),
              // One column at a phone's width, or at a reading width in the middle of a wider window.
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    key: const Key('settle-form'),
                    constraints: const BoxConstraints(maxWidth: _formWidth),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        intro,
                        const SizedBox(height: AppSpace.s16),
                        ...who,
                        const SizedBox(height: AppSpace.groupGap),
                        rate,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return asksFirst(page);
  }

  /// The laptop's two questions together, and the narrowest room they sit side by side in.
  static const double _deskWidth = 1040;
  static const double _sideBySideFrom = 840;

  /// The widest the form runs (its words, its panels and its button): a reading width and the panels' margins.
  static const double _formWidth = AppDesk.readingWidth + 2 * AppSpace.gutter;

  /// The stars, their words and the text box: what a rating is. On a laptop-width window the box keeps to a width a
  /// line can be read at. While the box is typed in, it and the line under it stay in view above the bottom [covered]
  /// points of the page (the bar and its fade); the box grows to five lines before it scrolls inside.
  ///
  /// The box's own scroll, which brings the line being typed on into view, keeps the same room under that line as
  /// [KeepInView] keeps under the box: what is inside the box under its last line, the line under the box as drawn,
  /// and the bar with its fade. (It kept a fixed 142 points, 14 short of that, and when it ran while the page was
  /// still scrolling for a new line it stopped the page there, with the line under the box in the fade.)
  List<Widget> _rate(Map<String, String> problems, {required double covered}) => <Widget>[
        const FormFieldLabel('Stars', required: true),
        StarPicker(
          stars: _stars,
          words: starWords,
          keyPrefix: 'settle-star',
          onPick: (int stars) {
            playHaptic(ref, Haptic.selection);
            setState(() {
              _stars = stars;
              _serverProblems = const <String, String>{};
            });
          },
        ),
        const SizedBox(height: AppSpace.s8),
        Text(
          _stars == null ? 'Pick a star: 1 is poor, 5 is excellent.' : starsInWords(_stars!),
          key: const Key('settle-stars-words'),
          style: AppType.subhead,
        ),
        if (problems[settleStarsField] != null) ...<Widget>[
          const SizedBox(height: AppSpace.s8),
          ErrorLine(problems[settleStarsField]!, key: const Key('settle-error-stars')),
        ],
        const SizedBox(height: AppSpace.s16),
        const FormFieldLabel('Your words'),
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppDesk.readingWidth),
            child: KeepInView(
              key: const Key('settle-keep-in-view'),
              coveredBelow: covered,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  FormTextBox(
                    key: const Key('settle-text'),
                    controller: _text,
                    placeholder: 'Optional. How did they help?',
                    lines: 3,
                    growTo: settleTextMostLines,
                    roomUnderCaret: FormTextBox.insideBelowText + _underTheBoxHeight + covered,
                    capitalization: TextCapitalization.sentences,
                    error: problems[settleTextField] != null || _tooLong,
                    onChanged: (_) => setState(() => _serverProblems = const <String, String>{}),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  Row(
                    key: _underTheBox,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: problems[settleTextField] != null || _tooLong
                            ? ErrorLine(
                                problems[settleTextField] ?? 'Keep the text to $ratingTextMax characters.',
                                key: const Key('settle-error-text'),
                              )
                            : const Text(
                                'Leave it empty to give stars only.',
                                key: Key('settle-text-note'),
                                style: AppType.footnote,
                              ),
                      ),
                      const SizedBox(width: AppSpace.s12),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          '${ratingTextLength(_text.text)} of $ratingTextMax',
                          key: const Key('settle-text-count'),
                          style: AppType.footnote.copyWith(color: _tooLong ? AppColors.danger : null),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
}

/// One student who claimed the request: a round choice mark, their initials, name, rating and when they claimed it.
/// The whole row is one tap area; the chosen row's mark is a filled blue tick (not colour alone: the tick says it).
class _ClaimantRow extends ConsumerWidget {
  const _ClaimantRow({required this.claim, required this.chosen, required this.ago, required this.onTap});

  final BountyClaim claim;
  final bool chosen;
  final String ago;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RatingSummary? rating = ref.watch(ratingSummaryProvider(claim.claimantId));
    return Semantics(
      button: true,
      selected: chosen,
      // One of the students who claimed it, chosen or not: a radio button (a browser reads "selected" alone on a
      // button as "current").
      checked: chosen,
      inMutuallyExclusiveGroup: true,
      label: '${claim.claimantName}, claimed $ago. ${rating?.spoken ?? 'No ratings yet'}.',
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('settle-claimant-${claim.claimantId}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: KeyboardReach(
          // A stop for the Tab key, chosen by Enter and Space, with the ring while the keyboard is on it.
          onPressed: onTap,
          ringRadius: AppRadius.thumb,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppCards.formRow),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
              child: Row(
                children: <Widget>[
                  Icon(
                    chosen ? AppIcons.done : AppIcons.choiceOff,
                    size: AppSpace.s24,
                    color: chosen ? AppColors.brandBlueBright : AppColors.inkTertiary,
                  ),
                  const SizedBox(width: AppSpace.s12),
                  AccountAvatar(initials: initialsFromName(claim.claimantName), size: 40),
                  const SizedBox(width: AppSpace.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(claim.claimantName, style: AppType.headline),
                        if (rating != null)
                          RatingLine(words: rating.words, spoken: rating.spoken)
                        else
                          const Text('No ratings yet', style: AppType.footnote),
                        Text('Claimed $ago', style: AppType.footnote),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
