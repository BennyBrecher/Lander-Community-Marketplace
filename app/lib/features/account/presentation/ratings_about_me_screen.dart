// The ratings ABOUT the signed-in student (/account/ratings), opened from their rating on the Account page and from
// a "A student rated you" notification. Rules approved 2026-12-14: a rated person sees the ratings about themselves,
// with Report. A person is rated by the one student whose Looking For request they answered, or by the one they sold
// a listing to, so the page promises nothing about names: it says plainly where each rating comes from. (The server
// also knows ratings given for an auction, but no screen gives one yet, so the page does not mention them.)
//
// Top to bottom: their rating in all, in words; then each rating, newest first: its stars in words, the date, what it
// was for (the Looking For post, by its title), the text, and Report, which asks once ("Reported" once sent, on a
// line of the same height). A long list comes a page at a time, with "Show more".
//
// On a laptop-width window the ratings are a table, with the student's rating in a box beside it where the window
// has room for both (from [_sideBySideFrom]) and above it in a narrower one. Both are drawn as the Account page's
// boxes are, so the student pages have ONE table style: a name in small capitals over a white box (DeskGroup), and
// in the box the shared table's line of headings and its rows (core/widgets/desk_group_table.dart: the same row
// height, margins and headings as My listings, My services and My Looking For posts). The table's For column holds
// what kind of thing it was and its title, in quotes (Sale of “Mini fridge”); Report is the button at the row's end,
// where those tables keep theirs. In a window narrower than a laptop's layout (but wider than a phone) the phone's
// column keeps to a width a line can be read at, in the middle.
//
// Since the students' laptop frame (core/router/student_frame.dart) the page sits beside the rail: its bar (Back
// and the title) and its margins are the frame's, and the boxes start and end where the Account page's do.
//
// It shows a PERSON's ratings only, so it imports neither listings nor businesses (AGENTS.md rule 7).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/desk_group_table.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/rating_line.dart';
import '../../../core/widgets/star_picker.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/ratings_about_me.dart';
import '../../auth/data/session.dart';

/// The page's title and the sentence under the student's rating.
const String myRatingsTitle = 'Ratings about you';
const String myRatingsNoteWords = 'Each rating comes from a student you helped with a Looking For request or sold '
    'something to. Report one that breaks the rules: college staff\u00A0decide.';

/// What the page says while nobody has rated the student (once: there is no list under it then).
const String myRatingsEmptyWords = 'No ratings yet.';

/// The heading over the list.
const String myRatingsListTitle = 'Ratings';

class RatingsAboutMeScreen extends ConsumerStatefulWidget {
  const RatingsAboutMeScreen({super.key});

  @override
  ConsumerState<RatingsAboutMeScreen> createState() => _RatingsAboutMeScreenState();
}

class _RatingsAboutMeScreenState extends ConsumerState<RatingsAboutMeScreen> {
  RatingsAboutMeAnswer? _answer;
  final List<RatingAboutMe> _more = <RatingAboutMe>[];
  String? _nextCursor;
  bool _loadingMore = false;
  final Set<String> _reported = <String>{};

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final RatingsAboutMeAnswer answer = await ref.read(ratingsAboutMeApiProvider).load();
    if (!mounted) return;
    setState(() {
      _answer = answer;
      _more.clear();
      _nextCursor = answer is RatingsAboutMeLoaded ? answer.page.nextCursor : null;
    });
    // The answer carries the student's own rating: every place that shows them shows this number from now on (in
    // the server build; the demo works its number out itself).
    final String? me = ref.read(signedInStudentIdProvider);
    if (answer is RatingsAboutMeLoaded && me != null) {
      ref.read(ownServerRatingProvider.notifier).heard(me, answer.page.summary);
    }
  }

  Future<void> _showMore() async {
    final String? cursor = _nextCursor;
    if (cursor == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    final RatingsAboutMeAnswer answer = await ref.read(ratingsAboutMeApiProvider).load(cursor: cursor);
    if (!mounted) return;
    setState(() {
      _loadingMore = false;
      if (answer case RatingsAboutMeLoaded(:final RatingsAboutMePage page)) {
        _more.addAll(page.items);
        _nextCursor = page.nextCursor;
      }
    });
  }

  /// Asks once, then reports. A refusal or a failure is said in the question's own sheet, with "Try again".
  Future<void> _report(RatingAboutMe r) async {
    playHaptic(ref, Haptic.selection);
    final RatingsAboutMeApi api = ref.read(ratingsAboutMeApiProvider);
    final bool done = await showConfirmSheet(
      context,
      title: reportRatingQuestion,
      message: reportRatingExplained,
      quoteLine: '${starsInWords(r.stars)} · ${dateWords(r.updatedAt)}',
      quoteText: r.body,
      confirmLabel: reportRatingConfirm,
      cancelLabel: reportRatingKeep,
      notDone: reportRatingNotDone,
      onConfirm: () => api.report(r.id),
      confirmKey: const Key('my-rating-report-confirm'),
      cancelKey: const Key('my-rating-report-cancel'),
      asDialog: isDesktopWidth(context),
    );
    if (!done || !mounted) return;
    setState(() => _reported.add(r.id));
    showLcmToast(context, message: ratingReportedWords, bottomGap: toastGapWithoutTabBar);
  }

  @override
  Widget build(BuildContext context) {
    final RatingsAboutMeAnswer? answer = _answer;
    return PushedPage(
      title: myRatingsTitle,
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: KeyedSubtree(
            key: const Key('my-ratings'),
            child: switch (answer) {
              null => const Padding(
                  padding: EdgeInsets.all(AppSpace.s24),
                  child: Text('Loading your ratings…', key: Key('my-ratings-loading'), style: AppType.subhead),
                ),
              RatingsAboutMeNotLoaded(:final RatingsProblem problem) => Padding(
                  padding: const EdgeInsets.all(AppSpace.gutter),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ErrorLine(problem.sentence, key: const Key('my-ratings-problem')),
                      if (problem.canRetry)
                        _Link(keyName: 'my-ratings-retry', label: 'Try again', onTap: () => unawaited(_load())),
                    ],
                  ),
                ),
              RatingsAboutMeLoaded(:final RatingsAboutMePage page) =>
                isDesktopWidth(context) ? _desk(page) : _loaded(page),
            },
          ),
        ),
      ],
    );
  }

  /// The student's rating in all, or the one sentence that nobody rated them yet.
  Widget _summary(RatingSummary? summary, TextStyle style) => KeyedSubtree(
        key: const Key('my-ratings-summary'),
        child: summary == null
            ? Text(
                myRatingsEmptyWords,
                key: const Key('my-ratings-empty'),
                style: style.copyWith(color: AppColors.inkSecondary),
              )
            : RatingLine(words: summary.words, spoken: summary.spoken, style: style),
      );

  Widget _loaded(RatingsAboutMePage page) {
    final RatingSummary? summary = page.summary;
    final List<RatingAboutMe> all = <RatingAboutMe>[...page.items, ..._more];
    // A phone fills its width; a wider window keeps the column to a reading width, in the middle.
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppDesk.readingWidth + 2 * AppSpace.gutter),
        child: _phoneColumn(summary, all),
      ),
    );
  }

  Widget _phoneColumn(RatingSummary? summary, List<RatingAboutMe> all) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GroupedPanel(
          label: 'Your rating',
          note: myRatingsNoteWords,
          children: <Widget>[_summary(summary, AppType.headline)],
        ),
        if (all.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpace.groupGap),
          GroupedPanel(
            label: myRatingsListTitle,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
            dividers: true,
            children: <Widget>[
              for (final RatingAboutMe r in all)
                _Row(
                  rating: r,
                  reported: r.reported || _reported.contains(r.id),
                  onReport: () => unawaited(_report(r)),
                ),
              if (_nextCursor != null)
                _Link(
                  keyName: 'my-ratings-more',
                  label: _loadingMore ? 'Loading…' : 'Show more',
                  onTap: () => unawaited(_showMore()),
                ),
            ],
          ),
        ],
      ],
    );
  }

  /// The laptop layout: a box with the student's rating and where ratings come from, beside or above a table of the
  /// ratings (stars, what it was for, what they wrote, the date, and Report at the row's end). See the top of this
  /// file.
  Widget _desk(RatingsAboutMePage page) {
    final RatingSummary? summary = page.summary;
    final List<RatingAboutMe> all = <RatingAboutMe>[...page.items, ..._more];
    final Widget yours = DeskGroup(
      label: 'Your rating',
      note: myRatingsNoteWords,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDesk.tableSide, vertical: AppSpace.s16),
          child: _summary(summary, AppType.title3),
        ),
      ],
    );
    final Widget table = DeskGroup(
      label: myRatingsListTitle,
      // How many in all, at the end of the name's line and on a line as tall as the name's, so this box and "Your
      // rating" beside it start at the same height.
      trailing: summary == null
          ? null
          : Text(
              plural(summary.count, 'rating'),
              key: const Key('my-ratings-count'),
              style: AppType.footnote.copyWith(height: _labelLine / AppType.footnote.fontSize!),
            ),
      children: <Widget>[
        // One child, so its edges are the box's: the line of headings, then a row a rating with a line between.
        Column(
          key: const Key('my-ratings-table'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const DeskGroupTableHead(columns: _columns, actionsWidth: _reportWidth),
            for (final RatingAboutMe r in all) ...<Widget>[
              const PanelDivider(),
              DeskGroupTableRow(
                key: Key('my-rating-${r.id}'),
                columns: _columns,
                actionsWidth: _reportWidth,
                // What they wrote runs to several lines: the stars and the date stay at its first line.
                top: true,
                cells: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      StarRow(stars: r.stars, size: AppSpace.s12 + AppSpace.s2),
                      const SizedBox(height: AppSpace.s2),
                      DeskClip(starsInWords(r.stars), style: DeskClip.strong),
                    ],
                  ),
                  // The heading says it is what it was for, so the cell holds the kind of thing and its title, in
                  // quotes.
                  KeyedSubtree(
                    key: Key('my-rating-for-${r.id}'),
                    child: DeskClip(basisTitleWords(r.basis, r.basisTitle), style: DeskClip.plain, maxLines: 3),
                  ),
                  Text(keepLastTwo(r.body ?? 'Stars only, no words.'), style: AppType.footnote),
                  DeskClip(dateWords(r.updatedAt), style: DeskClip.plain),
                ],
                actions: r.reported || _reported.contains(r.id)
                    ? DashChip('Reported', key: Key('my-rating-reported-${r.id}'), tone: DashTone.waiting)
                    : DeskButton(
                        key: Key('my-rating-report-${r.id}'),
                        label: 'Report',
                        semantics: 'Report the rating of ${starsInWords(r.stars)} from ${dateWords(r.updatedAt)}',
                        height: AppDesk.rowControl,
                        onTap: () => unawaited(_report(r)),
                      ),
              ),
            ],
            if (_nextCursor != null) ...<Widget>[
              const PanelDivider(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppDesk.tableSide, vertical: AppSpace.s12),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: DeskButton(
                    key: const Key('my-ratings-more'),
                    label: _loadingMore ? 'Loading…' : 'Show more',
                    height: AppDesk.rowControl,
                    onTap: _loadingMore ? null : () => unawaited(_showMore()),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
    final bool sideBySide = MediaQuery.sizeOf(context).width >= _sideBySideFrom;
    // Inside the students' frame the margins are the frame's own, less what each box sets itself in by (as on the
    // Account page: "the boxes set themselves in by 16; 4 more makes the page's 20").
    final bool framed = StudentDesk.of(context);
    return DashDesktop(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppDesk.maxContent),
          child: Padding(
            padding: framed
                ? const EdgeInsets.symmetric(horizontal: AppSpace.gutter - AppSpace.chromeInset)
                : EdgeInsets.symmetric(
                    horizontal: deskGutter(context) - AppSpace.chromeInset,
                    vertical: AppSpace.s16,
                  ),
            child: sideBySide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      // No gap of its own between the two: each box is set in by 16, which makes 32.
                      SizedBox(width: _deskSideWidth + 2 * AppSpace.chromeInset, child: yours),
                      Expanded(child: all.isEmpty ? const SizedBox.shrink() : table),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      yours,
                      if (all.isNotEmpty) ...<Widget>[const SizedBox(height: AppSpace.groupGap), table],
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  /// The table's columns: the stars as wide as five of them and their word need, the date as wide as "12 Dec 2026"
  /// needs, and what it was for and what they wrote sharing the rest.
  static const List<DeskGroupColumn> _columns = <DeskGroupColumn>[
    DeskGroupColumn('Stars', width: 132),
    DeskGroupColumn('For'),
    DeskGroupColumn('What they wrote'),
    DeskGroupColumn('Date', width: 84),
  ];

  /// The room at a row's end for Report (or the "Reported" chip).
  static const double _reportWidth = 88;

  /// The height of a box's name line (the small capitals' own line).
  static const double _labelLine = 14;

  /// The width of the box with the student's rating, beside the table.
  static const double _deskSideWidth = 240;

  /// From this window width up the box sits beside the table; below it, above. (At 1200 the rail widens and takes
  /// back the room, so the box waits for the wider margin, as the staff's ratings table does.)
  static const double _sideBySideFrom = AppDesk.gutterRoomyFrom;
}

/// One rating about the student: stars and their word, the date, what it was for, the text, and Report.
class _Row extends StatelessWidget {
  const _Row({required this.rating, required this.reported, required this.onReport});

  final RatingAboutMe rating;
  final bool reported;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final RatingAboutMe r = rating;
    return Padding(
      key: Key('my-rating-${r.id}'),
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          MergeSemantics(
            child: Row(
              children: <Widget>[
                StarRow(stars: r.stars),
                const SizedBox(width: AppSpace.s8),
                Expanded(
                  child: Text('${starsInWords(r.stars)} · ${dateWords(r.updatedAt)}', style: AppType.subheadStrong),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s2),
          Text(basisWords(r.basis, r.basisTitle), style: AppType.footnote),
          if (r.body != null) ...<Widget>[
            const SizedBox(height: AppSpace.s4),
            Text(keepLastTwo(r.body!), style: AppType.subhead),
          ],
          // Report and Reported take one line of the same height, so the row keeps its height.
          if (reported)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
              // The same yellow chip the dashboards show a reported rating with.
              child: Align(
                alignment: Alignment.centerLeft,
                child: DashChip('Reported', key: Key('my-rating-reported-${r.id}'), tone: DashTone.waiting),
              ),
            )
          else
            _Link(keyName: 'my-rating-report-${r.id}', label: 'Report', onTap: onReport),
        ],
      ),
    );
  }
}

/// A small text button, with a 44-point tap area.
class _Link extends StatelessWidget {
  const _Link({required this.keyName, required this.label, required this.onTap});

  final String keyName;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          key: Key(keyName),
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
      );
}
