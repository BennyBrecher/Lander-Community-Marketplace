// The RATINGS part of a service's own page (the flyer). Folded, it is one row: the service's own rating in words
// ("4.6 from 5 students"; "2 ratings" while it has too few for its average to show, ShownServiceRating; or "No
// ratings yet.") and, at its right, "Ratings" with a chevron. Pressing the row opens the
// rest in place under it (pressing again folds it): "Rate this service" in whichever state it is in for the student
// looking, then the ratings students gave it, newest first, with no names (rules approved 2026-12-14). Each shows its
// stars in words and the month it was given; only the student's own rating says when it was changed. (Folded by
// default since 2026-12-14: everything at once made the flyer look clogged.) While the average is hidden, the opened
// part starts with one quiet line saying why, for students only: "An average shows once a service has 3 ratings."
//
// "Rate this service", by state:
//   - may rate:        a quiet button of its own width (the flyer's one solid button is Message);
//   - already rated:   their stars and words, with Change (while they still may rate it); their rating is then left
//                      out of the list under it, so it is not shown twice;
//   - chat first:      a sentence saying to message the owner first, pointing at the flyer's Message button;
//   - removed by staff: staff's reason, and that it cannot be rated again;
//   - own service, or an admin looking: nothing at all.
// Its owner sees Report on each rating, which asks once before it reports (and "Reported" once sent, on a line of the
// same height). Ratings come a page at a time; "Show more" asks for the next. The flyer may open the sheet at once
// (the ask to rate a service leads here); the section then starts open, and it opens after a rating is saved, so the
// student sees it. Every other notification about the service's ratings (a student rated your service; staff removed
// your rating) starts it open too, without the sheet. On a service no one rated yet, the word beside the chevron
// names what opening the row shows: "Rate it", "How to rate" or "Your rating". With nothing to show inside (no
// ratings and nothing to say about rating), the row is not a button.
// While the ratings load, the row holds a quiet grey bar where the words go, so nothing moves when they come. On a
// laptop-width window the section keeps to a reading width, and opens in place there too. (In the students' laptop
// frame the flyer itself is that wide, so the row runs as wide as the words above it: business_flyer.dart.) Under
// that width (a phone, a tablet) the row runs to the paper's right margin, as every line above it does: "Ratings"
// and its chevron end where the words above them end.
//
// The flyer can change to another service under it (its address changed, or Back or Forward), so everything here
// starts again when the service does, folded.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/rating_line.dart';
import '../../../core/widgets/star_picker.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/ratings.dart';
import '../data/business.dart';
import '../data/service_ratings.dart';
import '../data/service_ratings_providers.dart';
import 'rate_service_sheet.dart';

/// What the section says before anyone rated the service (once: there is no list under it then).
const String noRatingsYetWords = 'No ratings yet.';

/// The sentence for a student who must message the owner first, naming the owner. It points at the flyer's Message
/// button: [above] the ratings on a phone; in the students' laptop frame the button is on the sheet beside the flyer,
/// so there the sentence names it instead.
String chatFirstWords(String ownerName, {bool above = true}) => above
    ? 'To rate it, message $ownerName first with the button above. You can rate it once you have both\u00A0written.'
    : 'To rate it, message $ownerName first with the Message button. You can rate it once you have both\u00A0written.';

/// The word beside the chevron at the right of the folded row: what pressing it opens. With ratings to list it is
/// "Ratings"; on a service no one rated yet it names what is inside instead ([foldWordsFor]).
const String ratingsFoldWords = 'Ratings';

/// What the arrow says on a service with no ratings, by what opening it shows the student looking.
const String rateItFoldWords = 'Rate it';
const String howToRateFoldWords = 'How to rate';
const String yourRatingFoldWords = 'Your rating';

/// The word beside the chevron for [page], seen by a student who [canRate] (false for its owner and for staff).
String foldWordsFor(ServiceRatingsPage page, {required bool canRate}) {
  if (page.summary != null || page.ratings.isNotEmpty || !canRate) return ratingsFoldWords;
  if (page.mine != null) return yourRatingFoldWords;
  if (page.mayRate) return rateItFoldWords;
  return switch (page.refusal) {
    RateRefusal.chatFirst => howToRateFoldWords,
    RateRefusal.removed => yourRatingFoldWords,
    _ => ratingsFoldWords,
  };
}

/// What the row says when the ratings could not be read (opening it says why, with Try again).
const String ratingsNotLoadedWords = 'Ratings did not load.';

/// The toast after a rating was saved. (After a report: [ratingReportedWords].)
const String ratingSavedWords = 'Rating saved.';

/// "4 stars, Very good · Dec 2026": one rating in the list, as students and the owner see it. The month only, and
/// never whether its writer changed it.
String serviceRatingLine(ServiceRating r) => '${starsInWords(r.stars)} · ${monthWords(r.updatedAt)}';

/// "Dec 2026 (changed)": when the student's own rating was given, and whether they changed it since.
String ownRatingDateWords(ServiceRating r) =>
    '${monthWords(r.updatedAt)}${r.updatedAt.isAfter(r.createdAt) ? ' (changed)' : ''}';

class ServiceRatingsSection extends ConsumerStatefulWidget {
  const ServiceRatingsSection({
    required this.business,
    required this.canRate,
    this.openSheet = false,
    this.startOpen = false,
    this.messageAbove = true,
    super.key,
  });

  final Business business;

  /// True when the flyer's Message button is above this section (the phone's flyer, and an admin's). False in the
  /// students' laptop frame, where it is on the sheet beside the flyer: the "message first" sentence follows.
  final bool messageAbove;

  /// False for the owner and for an admin: "Rate this service" is not shown at all.
  final bool canRate;

  /// True opens the rating sheet once the page has loaded, if the student may rate (the ask leads here). The section
  /// starts open then too.
  final bool openSheet;

  /// True starts the section open without the sheet: the page was reached from a notification about its ratings.
  final bool startOpen;

  @override
  ConsumerState<ServiceRatingsSection> createState() => _ServiceRatingsSectionState();
}

/// The asks to rate already used on each page (the route a flyer is on): the ids of the services whose rating sheet
/// the address ("?rate=1") opened there. Kept with the page and not with the section, because the section can be
/// built afresh while its page stays (in a laptop window it is built again as the page leaves), and a fresh section
/// would open the sheet again: after Save it came back as "Change your rating..." and stayed on top of the Service
/// Hub (browser runs of 2026-12-17). An Expando forgets a page once the page itself is gone.
final Expando<Set<String>> _asksUsed = Expando<Set<String>>('rating asks used');

class _ServiceRatingsSectionState extends ConsumerState<ServiceRatingsSection> with SingleTickerProviderStateMixin {
  ServiceRatingsAnswer? _answer;

  /// True while the section is open (the row's chevron points up). It starts open only when the page was reached from
  /// a notification about its ratings (the ask to rate it among them).
  late bool _open = _startsOpen;

  bool get _startsOpen => widget.openSheet || widget.startOpen;

  /// How far open the section is drawn, 0 to 1. Moves at the app's own pace, or jumps with Reduce Motion on.
  late final AnimationController _fold =
      AnimationController(vsync: this, duration: AppMotion.move, value: _open ? 1 : 0);
  late final Animation<double> _folding = CurvedAnimation(parent: _fold, curve: AppMotion.moveCurve);

  /// The chevron: pointing down while folded, up while open.
  late final Animation<double> _chevronTurns = Tween<double>(begin: 0.25, end: -0.25).animate(_folding);

  /// The ratings of the pages after the first, as "Show more" brought them.
  final List<ServiceRating> _more = <ServiceRating>[];
  String? _nextCursor;
  bool _loadingMore = false;
  RatingsProblem? _moreProblem;

  /// The ratings reported from this page, shown as "Reported" at once.
  final Set<String> _reported = <String>{};

  /// True once the sheet was opened by itself, so it opens at most once.
  bool _openedSheet = false;

  /// The page this section is on, as the navigator knows it ([_asksUsed]).
  Route<Object?>? get _page => ModalRoute.of(context);

  /// True when the address's ask already opened the sheet on this page, or the page is leaving or covered: then it
  /// does not open again ([_asksUsed]).
  bool get _askUsedHere {
    final Route<Object?>? page = _page;
    return page != null && (!page.isCurrent || (_asksUsed[page]?.contains(widget.business.id) ?? false));
  }

  /// Counts the loads, so an older answer arriving late is dropped.
  int _asked = 0;

  /// The student's own rating (the block above the list), so it can be shown clear of the toast after saving.
  final GlobalKey _mineKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _fold.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ServiceRatingsSection old) {
    super.didUpdateWidget(old);
    // Another service under the same flyer: forget this one's ratings, reports and opened sheet, fold up again (open
    // only if this address comes from a notification about its ratings), and read its own.
    final bool another = old.business.id != widget.business.id;
    if (!another && widget.startOpen && !old.startOpen && !widget.openSheet) {
      _setOpen(true);
      return;
    }
    if (another || (widget.openSheet && !old.openSheet)) {
      setState(() {
        if (another) {
          _answer = null;
          _more.clear();
          _nextCursor = null;
          _loadingMore = false;
          _moreProblem = null;
          _reported.clear();
          _open = _startsOpen;
          _fold.value = _open ? 1 : 0;
        }
        _openedSheet = false;
        // A new ask on the same page (the address gained "?rate=1" again) may open the sheet once more.
        final Route<Object?>? page = _page;
        if (page != null) _asksUsed[page]?.remove(widget.business.id);
      });
      if (!another) _setOpen(true);
      unawaited(_load());
    }
  }

  /// Opens or folds the section: a size change at the app's own pace, or at once with Reduce Motion on.
  void _setOpen(bool open) {
    if (!mounted) return;
    setState(() => _open = open);
    if (MediaQuery.disableAnimationsOf(context)) {
      _fold.value = open ? 1 : 0;
    } else if (open) {
      unawaited(_fold.forward());
    } else {
      unawaited(_fold.reverse());
    }
  }

  void _toggle() {
    playHaptic(ref, Haptic.selection);
    _setOpen(!_open);
  }

  Future<void> _load() async {
    final int mine = ++_asked;
    final ServiceRatingsAnswer answer = await ref.read(serviceRatingsApiProvider).load(widget.business.id);
    if (!mounted || mine != _asked) return;
    setState(() {
      _answer = answer;
      _more.clear();
      _moreProblem = null;
      _nextCursor = answer.pageOrNull?.nextCursor;
    });
    final ServiceRatingsPage? page = answer.pageOrNull;
    if (widget.openSheet && !_openedSheet && !_askUsedHere && page != null && page.mayRate && widget.canRate) {
      _openedSheet = true;
      final Route<Object?>? here = _page;
      if (here != null) (_asksUsed[here] ??= <String>{}).add(widget.business.id);
      unawaited(_rate(page));
    }
  }

  Future<void> _showMore() async {
    final String? cursor = _nextCursor;
    if (cursor == null || _loadingMore) return;
    final String serviceId = widget.business.id;
    setState(() {
      _loadingMore = true;
      _moreProblem = null;
    });
    final ServiceRatingsAnswer answer = await ref.read(serviceRatingsApiProvider).load(serviceId, cursor: cursor);
    // Dropped when the flyer moved on to another service meanwhile.
    if (!mounted || serviceId != widget.business.id) return;
    setState(() {
      _loadingMore = false;
      switch (answer) {
        case ServiceRatingsLoaded(:final ServiceRatingsPage page):
          _more.addAll(page.ratings);
          _nextCursor = page.nextCursor;
        case ServiceRatingsNotLoaded(:final RatingsProblem problem):
          _moreProblem = problem;
      }
    });
  }

  Future<void> _rate(ServiceRatingsPage page) async {
    playHaptic(ref, Haptic.selection);
    final bool saved = await showRateServiceSheet(
      context,
      serviceId: widget.business.id,
      serviceName: widget.business.name,
      mine: page.mine,
    );
    if (!mounted) return;
    if (saved) {
      showLcmToast(context, message: ratingSavedWords, bottomGap: toastGapWithoutTabBar);
      // Open, so the student sees what they gave.
      _setOpen(true);
    }
    // Whatever happened in the sheet (saved, refused, closed), the page reads the ratings again.
    await _load();
    // On a phone the toast sits low over the paper; in a laptop-width window it does not reach the rating, and the
    // page stays where it is.
    if (saved && mounted && !isDesktopWidth(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showMineClearOfTheToast());
    }
  }

  /// Scrolls the paper, if it must, so the rating just saved sits above the toast that says so at the bottom.
  void _showMineClearOfTheToast() {
    final RenderObject? mine = _mineKey.currentContext?.findRenderObject();
    if (!mounted || mine is! RenderBox || !mine.attached || !mine.hasSize) return;
    mine.showOnScreen(
      rect: Offset.zero & Size(mine.size.width, mine.size.height + toastRoom),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.move,
      curve: AppMotion.moveCurve,
    );
  }

  /// Asks once, then reports. A refusal or a failure is said in the question's own sheet, with "Try again".
  Future<void> _report(ServiceRating r) async {
    playHaptic(ref, Haptic.selection);
    final ServiceRatingsApi api = ref.read(serviceRatingsApiProvider);
    final bool done = await showConfirmSheet(
      context,
      title: reportRatingQuestion,
      message: reportRatingExplained,
      quoteLine: serviceRatingLine(r),
      quoteText: r.body,
      confirmLabel: reportRatingConfirm,
      cancelLabel: reportRatingKeep,
      notDone: reportRatingNotDone,
      onConfirm: () => api.report(r.id),
      confirmKey: const Key('flyer-rating-report-confirm'),
      cancelKey: const Key('flyer-rating-report-cancel'),
      asDialog: isDesktopWidth(context),
    );
    if (!done || !mounted) return;
    setState(() => _reported.add(r.id));
    showLcmToast(context, message: ratingReportedWords, bottomGap: toastGapWithoutTabBar);
  }

  @override
  Widget build(BuildContext context) {
    // A rating given, reported or decided by staff elsewhere on this phone reads the page again.
    ref.listen<Object?>(serviceRatingsChangedProvider, (_, _) => unawaited(_load()));
    final ServiceRatingsAnswer? answer = _answer;
    // The service's own rating as students see it: its average only once it has enough ratings (the Rules page's
    // "Ratings before an average shows"), below that how many ("2 ratings"); each rating is still listed when the row
    // is opened.
    final ShownServiceRating? shown = switch (answer) {
      ServiceRatingsLoaded(:final ServiceRatingsPage page) =>
        ShownServiceRating.of(page.summary, least: ref.watch(spotlightMinRatingsProvider)),
      _ => null,
    };
    // What opening the row shows; empty while loading, and when there is nothing to show at all.
    final List<Widget> inside = switch (answer) {
      null => const <Widget>[],
      ServiceRatingsNotLoaded(:final RatingsProblem problem) => <Widget>[
          ErrorLine(problem.sentence, key: const Key('flyer-ratings-problem')),
          if (problem.canRetry) _link('flyer-ratings-retry', 'Try again', () => unawaited(_load())),
        ],
      ServiceRatingsLoaded(:final ServiceRatingsPage page) => _inside(page, shown),
    };
    // On a laptop-width window the paper is wide; the ratings keep to a width a line can be read at. Narrower, they
    // run as wide as the paper's other words.
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktopWidth(context) ? AppDesk.readingWidth : double.infinity),
        child: Column(
          key: const Key('flyer-ratings'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _FoldRow(
              spoken: switch (answer) {
                null => 'Ratings, loading',
                ServiceRatingsNotLoaded() => 'Ratings, they did not load',
                ServiceRatingsLoaded() => 'Ratings, ${shown?.spoken ?? 'no ratings yet'}',
              },
              canOpen: inside.isNotEmpty,
              words: switch (answer) {
                ServiceRatingsLoaded(:final ServiceRatingsPage page) => foldWordsFor(page, canRate: widget.canRate),
                _ => ratingsFoldWords,
              },
              open: _open,
              turns: _chevronTurns,
              onTap: _toggle,
              child: switch (answer) {
                null => const _LoadingBar(key: Key('flyer-ratings-loading')),
                ServiceRatingsNotLoaded() => Text(
                    ratingsNotLoadedWords,
                    key: const Key('flyer-ratings-failed'),
                    style: AppType.body.copyWith(color: AppColors.inkSecondary),
                  ),
                ServiceRatingsLoaded() => KeyedSubtree(
                    // The service's own rating, in words.
                    key: const Key('flyer-rating'),
                    child: shown == null
                        ? Text(noRatingsYetWords, style: AppType.body.copyWith(color: AppColors.inkSecondary))
                        : RatingLine(words: shown.words, spoken: shown.spoken, style: AppType.body),
                  ),
              },
            ),
            // The rest, opened in place: its height grows from nothing (and back), the part not yet open clipped.
            AnimatedBuilder(
              animation: _fold,
              builder: (BuildContext context, Widget? _) => _fold.value == 0 || inside.isEmpty
                  ? const SizedBox.shrink()
                  : SizeTransition(
                      sizeFactor: _folding,
                      alignment: AlignmentDirectional.topStart,
                      child: Column(
                        key: const Key('flyer-ratings-open'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: inside,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _inside(ServiceRatingsPage page, ShownServiceRating? shown) {
    // The student's own rating is in the box above the list, so the list leaves it out.
    final String? mineId = widget.canRate ? page.mine?.id : null;
    final List<ServiceRating> all = <ServiceRating>[
      for (final ServiceRating r in <ServiceRating>[...page.ratings, ..._more])
        if (r.id != mineId) r,
    ];
    final bool rateBlock = widget.canRate && _RateBlock.showsAnything(page);
    if (!rateBlock && all.isEmpty && _moreProblem == null && _nextCursor == null) return const <Widget>[];
    // Why the row shows a count and no average, quietly, to students only (the owner and staff know the rule).
    final String? why = widget.canRate ? shown?.whyNoAverage : null;
    return <Widget>[
      if (why != null)
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s4),
          child: Text(why, key: const Key('flyer-ratings-why-no-average'), style: AppType.caption),
        ),
      // The student's own state first.
      if (rateBlock) ...<Widget>[
        const SizedBox(height: AppSpace.s4),
        _RateBlock(
          key: _mineKey,
          page: page,
          ownerName: widget.business.ownerName,
          messageAbove: widget.messageAbove,
          onRate: () => unawaited(_rate(page)),
        ),
      ],
      if (all.isNotEmpty) ...<Widget>[
        const SizedBox(height: AppSpace.s4),
        for (final ServiceRating r in all)
          _RatingRow(
            rating: r,
            canReport: page.mayReport,
            reported: r.reported || _reported.contains(r.id),
            onReport: () => unawaited(_report(r)),
          ),
      ],
      if (_moreProblem != null) ErrorLine(_moreProblem!.sentence, key: const Key('flyer-ratings-more-problem')),
      if (_nextCursor != null)
        _link('flyer-ratings-more', _loadingMore ? 'Loading…' : 'Show more', () => unawaited(_showMore())),
    ];
  }

  Widget _link(String key, String label, VoidCallback onTap) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: KeyboardReach(
          onPressed: onTap,
          ringRadius: AppRadius.thumb,
          child: GestureDetector(
            key: Key(key),
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(label, style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
              ),
            ),
          ),
        ),
      );
}

/// "Rate this service" in the state it is in for the student looking.
class _RateBlock extends StatelessWidget {
  const _RateBlock({
    required this.page,
    required this.ownerName,
    required this.onRate,
    this.messageAbove = true,
    super.key,
  });

  final ServiceRatingsPage page;
  final String ownerName;
  final bool messageAbove;
  final VoidCallback onRate;

  /// False when the block draws nothing for this student (their own service, or nothing to say), so the section can
  /// tell whether opening it would show anything.
  static bool showsAnything(ServiceRatingsPage page) =>
      page.refusal != RateRefusal.ownService && (page.mine != null || page.mayRate || page.refusal != null);

  @override
  Widget build(BuildContext context) {
    final ServiceRating? mine = page.mine;
    final RateRefusal? refusal = page.refusal;
    // Their own service: nothing to say (the flyer already says it is theirs).
    if (refusal == RateRefusal.ownService) return const SizedBox.shrink();
    if (mine != null) {
      return Container(
        key: const Key('flyer-rate-mine'),
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpace.s12),
        decoration: const ShapeDecoration(
          color: AppColors.statusActiveFill,
          shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('YOUR RATING', style: AppType.kicker),
            const SizedBox(height: AppSpace.s4),
            Row(
              children: <Widget>[
                StarRow(stars: mine.stars),
                const SizedBox(width: AppSpace.s8),
                Flexible(child: Text(starsInWords(mine.stars), style: AppType.subheadStrong)),
              ],
            ),
            Text(ownRatingDateWords(mine), key: const Key('flyer-rate-mine-date'), style: AppType.footnote),
            if (mine.body != null) ...<Widget>[
              const SizedBox(height: AppSpace.s4),
              Text(keepLastTwo(mine.body!), style: AppType.subhead),
            ],
            if (page.mayRate)
              _Pressable(key: const Key('flyer-rate-change'), label: 'Change', onTap: onRate)
            else if (refusal != null) ...<Widget>[
              const SizedBox(height: AppSpace.s4),
              Text(_refusalWords(refusal), style: AppType.footnote),
            ],
          ],
        ),
      );
    }
    if (page.mayRate) {
      return _QuietButton(key: const Key('flyer-rate'), label: 'Rate this service', onTap: onRate);
    }
    if (refusal == null) return const SizedBox.shrink();
    return Text(
      _refusalWords(refusal),
      key: Key(switch (refusal) {
        RateRefusal.chatFirst => 'flyer-rate-chat-first',
        RateRefusal.removed => 'flyer-rate-removed',
        _ => 'flyer-rate-refused',
      }),
      style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
    );
  }

  String _refusalWords(RateRefusal refusal) => switch (refusal) {
        RateRefusal.chatFirst => chatFirstWords(ownerName, above: messageAbove),
        RateRefusal.removed => removedRatingWords(page.removedReason),
        _ => rateRefusalWords(refusal),
      };
}

/// The folded row: what it says at the left ([child]) and, when there is something to open, "Ratings" with a chevron
/// at the right that points down while folded and up while open. The whole row is the button, at least 44 tall; a
/// screen reader hears the rating and whether it is open. With nothing to open it is plain words, not a button.
class _FoldRow extends StatelessWidget {
  const _FoldRow({
    required this.spoken,
    required this.canOpen,
    required this.words,
    required this.open,
    required this.turns,
    required this.onTap,
    required this.child,
  });

  final String spoken;
  final bool canOpen;

  /// What the arrow says: what pressing the row opens.
  final String words;
  final bool open;
  final Animation<double> turns;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Widget row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
      child: Row(
        children: <Widget>[
          Expanded(child: Align(alignment: Alignment.centerLeft, child: child)),
          if (canOpen) ...<Widget>[
            const SizedBox(width: AppSpace.s12),
            Text(
              words,
              key: const Key('flyer-ratings-fold-words'),
              style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright),
            ),
            const SizedBox(width: AppSpace.s2),
            RotationTransition(
              key: const Key('flyer-ratings-chevron'),
              turns: turns,
              child: const Icon(AppIcons.chevron, size: AppSpace.s20, color: AppColors.brandBlueBright),
            ),
          ],
        ],
      ),
    );
    if (!canOpen) {
      return Semantics(
        key: const Key('flyer-ratings-row'),
        container: true,
        label: spoken,
        excludeSemantics: true,
        child: row,
      );
    }
    return Semantics(
      key: const Key('flyer-ratings-row'),
      button: true,
      label: spoken,
      value: open ? 'Expanded' : 'Collapsed',
      // The press itself, so a screen reader's double tap opens it (the words under it are left out).
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('flyer-ratings-fold'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: KeyboardReach(
          // A stop for the Tab key, opened and folded by Enter and Space, with the ring while the keyboard is on it.
          onPressed: onTap,
          ringRadius: AppRadius.thumb,
          child: row,
        ),
      ),
    );
  }
}

/// Where the rating's words go while they load: a quiet grey bar of about their size, so nothing moves when they come.
class _LoadingBar extends StatelessWidget {
  const _LoadingBar({super.key});

  static const Size size = Size(136, 14);

  @override
  Widget build(BuildContext context) => Container(
        width: size.width,
        height: size.height,
        decoration: const ShapeDecoration(color: AppColors.surfaceSunken, shape: StadiumBorder()),
      );
}

/// A button that is not the page's main one: a quiet grey pill with blue words, as wide as its words, 44 points tall.
class _QuietButton extends StatelessWidget {
  const _QuietButton({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: KeyboardReach(
          onPressed: onTap,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
              decoration: const ShapeDecoration(color: AppColors.quietFill, shape: StadiumBorder()),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(AppIcons.ratingOff, size: AppSpace.s16, color: AppColors.brandBlueBright),
                  const SizedBox(width: AppSpace.s8),
                  Flexible(
                    child: Text(label, style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

/// One rating as anyone sees it: its stars with their word, the date, the text; for the owner, Report or Reported.
class _RatingRow extends StatelessWidget {
  const _RatingRow({
    required this.rating,
    required this.canReport,
    required this.reported,
    required this.onReport,
  });

  final ServiceRating rating;
  final bool canReport;
  final bool reported;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final ServiceRating r = rating;
    return Padding(
      key: Key('flyer-rating-${r.id}'),
      padding: const EdgeInsets.only(top: AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          MergeSemantics(
            child: Row(
              children: <Widget>[
                StarRow(stars: r.stars),
                const SizedBox(width: AppSpace.s8),
                Flexible(child: Text(serviceRatingLine(r), style: AppType.footnote)),
              ],
            ),
          ),
          if (r.body != null) ...<Widget>[
            const SizedBox(height: AppSpace.s2),
            Text(keepLastTwo(r.body!), style: AppType.subhead),
          ],
          // Report and Reported take one line of the same height, so the rows stay even and nothing moves.
          if (canReport)
            reported
                ? ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                    // The same yellow chip the dashboards show a reported rating with.
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: DashChip('Reported', key: Key('flyer-rating-reported-${r.id}'), tone: DashTone.waiting),
                    ),
                  )
                : _Pressable(key: Key('flyer-rating-report-${r.id}'), label: 'Report', onTap: onReport),
        ],
      ),
    );
  }
}

/// A small text button on the paper, with a 44-point tap area.
class _Pressable extends StatelessWidget {
  const _Pressable({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: KeyboardReach(
          onPressed: onTap,
          ringRadius: AppRadius.thumb,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(label, style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
              ),
            ),
          ),
        ),
      );
}
