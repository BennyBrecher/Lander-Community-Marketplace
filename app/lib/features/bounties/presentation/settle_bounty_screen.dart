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
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/outcome.dart';
import '../../../core/glass/glass.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/chrome_backing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/rating_line.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/session.dart';
import '../data/bounties_providers.dart';
import '../data/bounty.dart';
import '../data/bounty_writes.dart';

class SettleBountyScreen extends ConsumerStatefulWidget {
  const SettleBountyScreen({required this.bountyId, super.key});

  final String bountyId;

  @override
  ConsumerState<SettleBountyScreen> createState() => _SettleBountyScreenState();
}

class _SettleBountyScreenState extends ConsumerState<SettleBountyScreen> {
  String? _claimantId;
  int? _stars;

  /// True once the button was pressed with an answer missing.
  bool _tried = false;

  /// Sentences the pretend server sent back, by field ("claimant", "stars").
  Map<String, String> _serverProblems = const <String, String>{};

  String? _failure;
  bool _canRetry = true;

  /// True once it was settled: the page keeps its form while it slides away.
  bool _done = false;

  Map<String, String> get _problems => <String, String>{
        if (_tried && _claimantId == null) settleClaimantField: 'Choose the student who helped you.',
        if (_tried && _stars == null) settleStarsField: 'Choose how many stars to give, from 1 to 5.',
        ..._serverProblems,
      };

  void _settle(Bounty b) {
    if (_claimantId == null || _stars == null) {
      playHaptic(ref, Haptic.error);
      setState(() {
        _tried = true;
        _failure = null;
      });
      return;
    }
    final Outcome outcome = ref.read(bountyWritesProvider).settle(b.id, claimantId: _claimantId, stars: _stars);
    switch (outcome) {
      case Succeeded():
        playHaptic(ref, Haptic.success);
        _done = true;
        final BountyClaim helper = b.claims.firstWhere((BountyClaim c) => c.claimantId == _claimantId);
        final RatingSummary? now = ref.read(ratingSummaryProvider(helper.claimantId));
        showLcmToast(
          context,
          message: 'Settled with ${helper.claimantName}. '
              '${now == null ? '' : 'Their rating is now ${now.words}.'}',
        );
        leavePage(context);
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

  String? _barLine() {
    if (_failure != null) return null;
    final List<String> missing = <String>[
      if (_claimantId == null) 'who helped you',
      if (_stars == null) 'a rating',
    ];
    if (missing.isEmpty) return 'Ready. Settling takes the request off the Bounty Board for good.';
    return 'Still needed: ${missing.join(' and ')}.';
  }

  @override
  Widget build(BuildContext context) {
    final Bounty? b = ref.watch(bountyByIdProvider(widget.bountyId));
    final String? me = ref.watch(currentAccountProvider)?.id;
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
    final double barHeight = FormSubmitBar.heightFor(context, line: barLine, failure: _failure);
    String? helperName;
    for (final BountyClaim c in b.claims) {
      if (c.claimantId == _claimantId) helperName = c.claimantName;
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
          title: 'Settle Bounty',
          leading: LcmGlassTextButton(
            key: const Key('settle-cancel'),
            label: 'Cancel',
            onPressed: () => leavePage(context),
          ),
        ),
        bottomBar: FormSubmitBar(
          height: barHeight,
          line: barLine,
          failure: _failure,
          label: _failure != null && _canRetry ? 'Try again' : 'Settle Bounty',
          onPost: _failure != null && !_canRetry ? null : () => _settle(b),
          keyPrefix: 'settle',
        ),
        bottomBarHeight: barHeight,
        body: CustomScrollView(
          slivers: <Widget>[
            SliverPadding(
              padding: EdgeInsets.only(
                top: PushedPage.headerBottom(context) + AppMetrics.chromeFade,
                bottom: safe.bottom + barHeight + AppMetrics.chromeFade,
              ),
              sliver: SliverList.list(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
                    child: Text(
                      '“${b.title}”: pick the student who helped you, then rate them. Your rating joins their '
                      'rating everywhere it shows.',
                      key: const Key('settle-intro'),
                      style: AppType.footnote,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s16),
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
                  const SizedBox(height: AppSpace.groupGap),
                  GroupedPanel(
                    label: helperName == null ? 'Rate them' : 'How did $helperName do?',
                    note: 'Ratings only come from settled requests. Be fair: it is how other students choose.',
                    children: <Widget>[
                      const FormFieldLabel('Stars', required: true),
                      _StarPicker(
                        stars: _stars,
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
                        _stars == null
                            ? 'Tap a star: 1 is poor, 5 is excellent.'
                            : '$_stars out of 5 · ${starWords[_stars]}',
                        key: const Key('settle-stars-words'),
                        style: AppType.subhead,
                      ),
                      if (problems[settleStarsField] != null) ...<Widget>[
                        const SizedBox(height: AppSpace.s8),
                        ErrorLine(problems[settleStarsField]!, key: const Key('settle-error-stars')),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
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
      label: '${claim.claimantName}, claimed $ago. ${rating?.spoken ?? 'No ratings yet'}.',
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('settle-claimant-${claim.claimantId}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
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
    );
  }
}

/// Five stars to tap, each a 44-point button that says its number and its word to VoiceOver ("4 out of 5, Very
/// good"). Stars up to the chosen one are filled gold; the words under the stars say the choice too.
class _StarPicker extends StatelessWidget {
  const _StarPicker({required this.stars, required this.onPick});

  final int? stars;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final int chosen = stars ?? 0;
    return Row(
      children: <Widget>[
        for (int n = lowestStars; n <= highestStars; n++)
          Semantics(
            button: true,
            selected: n == stars,
            label: '$n out of 5, ${starWords[n]}',
            excludeSemantics: true,
            child: GestureDetector(
              key: Key('settle-star-$n'),
              behavior: HitTestBehavior.opaque,
              onTap: () => onPick(n),
              child: SizedBox.square(
                dimension: AppMetrics.minTapTarget + AppSpace.s4,
                child: Icon(
                  n <= chosen ? AppIcons.rating : AppIcons.ratingOff,
                  size: AppSpace.s40,
                  color: n <= chosen ? AppColors.ratingStar : AppColors.inkTertiary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
