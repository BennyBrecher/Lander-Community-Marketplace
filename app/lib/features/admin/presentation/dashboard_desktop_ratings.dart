// The desktop layout's Ratings page (rules approved 2026-12-14): the phone's Ratings card as a TABLE, like its
// neighbours (dashboard_desktop_records.dart). A toolbar with the three views (All, Reported, Removed), for a
// developer the college menu, and the count ("50 of 88 ratings"); then one row per rating: its stars in words, what
// it says (and what a student's rating was for), what it is about, who wrote it and when, where it stands, and its
// decisions at the row's end (Keep or Restore over Remove in red, which opens a dialog asking for the reason). Under
// the last row, "Show 38 more" asks for the next 50.
//
// The widths: the stars, the state and the decisions keep narrow fixed columns, so what it says and what it is about
// get the room. In a window narrower than [_splitFrom], About and Written by are one column of two lines.
//
// The page only draws: the views, the answer, and what each decision does and asks live in [RatingsCore]
// (dashboard_ratings.dart), which the phone's card stands on too.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import 'dashboard_desktop_records.dart';
import 'dashboard_ratings.dart';
import 'dashboard_screen.dart';

class DeskRatingsPage extends ConsumerStatefulWidget {
  const DeskRatingsPage({super.key});

  @override
  ConsumerState<DeskRatingsPage> createState() => _DeskRatingsPageState();
}

/// From this window width up, About and Written by are two columns; below it, one column of two lines. (At 1200 the
/// rail widens and takes back most of the room, so the split waits until what it says has as much room as at 1024.)
const double _splitFrom = AppDesk.gutterRoomyFrom;

class _DeskRatingsPageState extends RatingsCore<DeskRatingsPage> {
  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    final bool developer = ref.watch(adminAccessProvider)?.valueOrNull?.developer ?? false;
    final AdminList<RatingRow>? found = answer?.valueOrNull;
    final List<RatingRow> ratings = found == null ? const <RatingRow>[] : loaded(found);
    final bool split = MediaQuery.sizeOf(context).width >= _splitFrom;
    return DeskPage(
      title: DashSection.ratings.label,
      sentence: ratingsNoteWords,
      scrolls: false,
      child: KeyedSubtree(
        key: const Key('dash-ratings'),
        child: DeskTable<RatingRow>(
          // A rating's text and a removal's reason run to several lines, so each row's cells start at its top.
          top: true,
          rows: ratings,
          rowKey: (RatingRow r) => Key('dash-rating-${r.id}'),
          above: DeskToolbar(
            count: found == null ? null : countOf(found),
            children: <Widget>[
              DeskSegmented(
                segments: <DeskSegment>[
                  for (final RatingFilter f in RatingFilter.values)
                    DeskSegment(
                      key: Key('dash-ratings-${f.name}'),
                      label: f.label,
                      selected: filter == f,
                      onTap: () => show(f),
                    ),
                ],
              ),
              if (developer)
                DeskCollegeMenu(keyPrefix: 'dash-ratings', selected: collegeId, onChanged: chooseCollege),
            ],
          ),
          below: found == null ? null : _below(found),
          instead: deskInsteadOfRows<AdminList<RatingRow>>(
            answer,
            keyPrefix: 'dash-ratings',
            onRetry: () => unawaited(reload()),
            isEmpty: (AdminList<RatingRow> all) => all.rows.isEmpty,
            emptyWords: ratingsEmptyWords(filter),
          ),
          columns: <DeskColumn<RatingRow>>[
            DeskColumn<RatingRow>(label: 'Stars', width: 124, cell: (_, RatingRow r) => deskRatingStars(r)),
            DeskColumn<RatingRow>(
              label: 'What it says',
              flex: 5,
              // The text is what staff decide on, so it is shown whole; under it, what a student's rating was for,
              // and a removal's reason or the report.
              cell: (_, RatingRow r) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(keepLastTwo(r.body ?? 'Stars only, no words.'), style: AppType.footnote),
                  if (ratingForWords(r) case final String forWords)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s2),
                      child: Text(forWords, key: Key('dash-rating-for-${r.id}'), style: DeskClip.quiet),
                    ),
                  if (ratingStateWords(r, now) case final String state)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s2),
                      child: Text(state, key: Key('dash-rating-state-words-${r.id}'), style: AppType.footnoteStrong),
                    ),
                ],
              ),
            ),
            if (split) ...<DeskColumn<RatingRow>>[
              DeskColumn<RatingRow>(
                label: 'About',
                width: 192,
                cell: (_, RatingRow r) => _TwoWrapped(first: ratingAboutWords(r), second: r.collegeName),
              ),
              DeskColumn<RatingRow>(
                label: 'Written by',
                width: 136,
                cell: (_, RatingRow r) => DeskTwoLines(
                  first: r.raterUsername ?? 'an account that is gone',
                  second: agoWords(r.createdAt, now),
                ),
              ),
            ] else
              DeskColumn<RatingRow>(
                label: 'About · written by',
                width: 200,
                // A developer sees every college: the rating's gets a quiet line of its own, so a two-word name
                // is never split after the writer and the date.
                cell: (_, RatingRow r) => _TwoWrapped(
                  first: ratingAboutWords(r),
                  second: '${ratingFromWords(r)}, ${agoWords(r.createdAt, now)}',
                  third: developer ? r.collegeName : null,
                ),
              ),
            DeskColumn<RatingRow>(label: 'State', width: 92, cell: (_, RatingRow r) => chipOf(r)),
            // The decisions one over the other, so the column stays narrow: Keep or Restore, then Remove.
            DeskColumn<RatingRow>(
              label: 'Decide',
              width: 112,
              end: true,
              cell: (_, RatingRow r) => Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (keepAction(r) case final DashDo keep) keep.asButton(),
                  if (restoreAction(r) case final DashDo restore) restore.asButton(),
                  if (keepAction(r) != null && removeAction(r) != null) const SizedBox(height: AppSpace.s4),
                  if (removeAction(r) case final DashDo remove) remove.asButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Under the last row: why the next page could not be read, and "Show 38 more" while some are not read yet.
  Widget? _below(AdminList<RatingRow> found) {
    final AdminProblem? problem = moreProblem;
    if (notReadOf(found) == 0 && problem == null) return null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDesk.tableSide, vertical: AppSpace.s12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: problem == null
                ? const SizedBox.shrink()
                : ErrorLine(problem.sentence, key: const Key('dash-ratings-more-problem')),
          ),
          if (notReadOf(found) > 0)
            DeskButton(
              key: const Key('dash-ratings-more'),
              label: showMoreWords(found),
              height: AppDesk.rowControl,
              onTap: loadingMore ? null : () => unawaited(showMore(found)),
            ),
        ],
      ),
    );
  }
}

/// A cell of two lines that wrap instead of being cut: what a rating is about (a service's whole name) over a
/// quieter line. Each line takes two lines at most.
class _TwoWrapped extends StatelessWidget {
  const _TwoWrapped({required this.first, required this.second, this.third});

  final String first;
  final String second;

  /// A second quiet line, when there is one more thing to say (the college, on a developer's table).
  final String? third;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          DeskClip(first, style: DeskClip.strong, maxLines: 2),
          DeskClip(second, style: DeskClip.quiet, maxLines: 2),
          if (third != null) DeskClip(third!, style: DeskClip.quiet, maxLines: 2),
        ],
      );
}
