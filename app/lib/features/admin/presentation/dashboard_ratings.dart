// RATINGS on the staff and developer dashboards, wherever the service review queue is (rules approved 2026-12-14):
// every rating of a service or a student, with what only staff see: who wrote it. Three views (All, Reported,
// Removed); each row shows the stars in words, the text, what it is about (and, for a student's rating, the request
// or auction it was for), who wrote it, when, and where it stands. The server sends 50 at a time; "Show more" asks for
// the next 50, and the count says how many there are in all. Three decisions, one line at the row's end on a phone:
//   - REMOVE… : it is no longer shown or counted. It needs a reason of 3 to 300 characters, which its writer is told,
//     asked for in the same kind of sheet as turning a service down (dashboard_turn_down.dart). Its writer cannot
//     rate that service or student again.
//   - RESTORE : a removed rating is shown and counted again, as it was.
//   - KEEP    : a reported rating stays as it is, and its report is cleared.
// Staff see their own college; a developer every college, or one.
//
// ONE CORE, TWO LAYOUTS: [RatingsCore] holds the filters, the answer and what each decision does and asks; the
// phone's card (this file) and the desktop layout's table (dashboard_desktop_ratings.dart) stand on it and only draw.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/dashboard/dashboard_sheets.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/quote_box.dart';
import '../../../core/widgets/sheet_measure.dart';
import '../../../core/widgets/star_picker.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/ratings_about_me.dart';
import '../data/admin_api.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import 'dashboard_parts.dart';
import 'dashboard_records.dart';
import 'dashboard_turn_down.dart';

/// The quiet sentence under the ratings, and what each view says when it has nothing to show.
const String ratingsNoteWords =
    'Only staff see who wrote a rating. A removed rating is no longer shown or counted, and its writer is told why.';
/// What each view says when it has nothing to show.
String ratingsEmptyWords(RatingFilter filter) => switch (filter) {
      RatingFilter.all => 'No ratings yet.',
      RatingFilter.reported => 'No reported ratings.',
      RatingFilter.removed => 'No removed ratings.',
    };

/// "4 stars, Very good": a rating's stars with their word, as the app says them everywhere.
String ratingStarsWords(int stars) => starsInWords(stars);

/// What a rating is about: "Service: Fade Street", "Student: yoni.adler".
String ratingAboutWords(RatingRow r) => r.aboutService ? 'Service: ${r.serviceName}' : 'Student: ${r.ratedUsername}';

/// What a student's rating was for: 'For the Looking For post “Ride to JFK”', 'For the auction “Desk lamp”', 'For the
/// sale of “Mini fridge”', in the same words as the ratings about a student. Null for a service's rating.
String? ratingForWords(RatingRow r) => r.aboutService ? null : basisWords(r.basis, r.basedOnTitle);

/// Who wrote it: "From dov.brenner".
String ratingFromWords(RatingRow r) => 'From ${r.raterUsername ?? 'an account that is gone'}';

/// What happened to it, under its text: the open report, or the removal with its reason.
String? ratingStateWords(RatingRow r, DateTime now) => switch (r.state) {
      RatingState.shown => null,
      RatingState.reported => 'Reported by ${r.reportedByUsername ?? 'its owner'} ${agoWords(r.reportedAt!, now)}',
      RatingState.removed =>
        'Removed by ${r.removedByUsername ?? 'staff'} ${agoWords(r.removedAt!, now)}: ${r.removedReason ?? ''}',
    };

/// How a rating's chip is coloured: yellow while a report waits, grey once removed. The word is always there too.
DashTone toneOfRating(RatingState state) => switch (state) {
      RatingState.shown => DashTone.good,
      RatingState.reported => DashTone.waiting,
      RatingState.removed => DashTone.quiet,
    };

class RatingsCard extends ConsumerStatefulWidget {
  const RatingsCard({super.key});

  @override
  ConsumerState<RatingsCard> createState() => _RatingsCardState();
}

/// What both layouts of the ratings share: the view and college chosen, the answer and the pages after it, and what
/// each decision does.
abstract class RatingsCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, AdminList<RatingRow>> {
  RatingFilter filter = RatingFilter.all;
  String? collegeId;

  /// The rows of the pages after the first, as "Show more" brought them, and how many match in all as the latest
  /// page counted them.
  final List<RatingRow> _later = <RatingRow>[];
  int? _total;
  bool loadingMore = false;
  AdminProblem? moreProblem;

  @override
  Future<AdminAnswer<AdminList<RatingRow>>> fetch() =>
      ref.read(adminApiProvider).findRatings(collegeId: collegeId, filter: filter);

  /// Reads the first page again and forgets the later ones.
  @override
  Future<void> reload() async {
    final AdminAnswer<AdminList<RatingRow>> next = await fetch();
    if (!mounted) return;
    setState(() {
      answer = next;
      _later.clear();
      _total = null;
      moreProblem = null;
      loadingMore = false;
    });
  }

  /// Every row read so far: the first page, then the later ones.
  List<RatingRow> loaded(AdminList<RatingRow> first) => <RatingRow>[...first.rows, ..._later];

  /// How many match in all.
  int totalOf(AdminList<RatingRow> first) => math.max(_total ?? first.total, loaded(first).length);

  /// How many match and were not read yet.
  int notReadOf(AdminList<RatingRow> first) => totalOf(first) - loaded(first).length;

  /// "50 of 88 ratings", or "88 ratings" once all are read.
  String countOf(AdminList<RatingRow> first) => listCountWords(loaded(first).length, totalOf(first), 'rating');

  /// Asks for the next page, from where the rows read so far end.
  Future<void> showMore(AdminList<RatingRow> first) async {
    if (loadingMore) return;
    setState(() {
      loadingMore = true;
      moreProblem = null;
    });
    final AdminAnswer<AdminList<RatingRow>> next = await ref
        .read(adminApiProvider)
        .findRatings(collegeId: collegeId, filter: filter, offset: loaded(first).length);
    if (!mounted || !identical(answer?.valueOrNull, first)) return;
    setState(() {
      loadingMore = false;
      switch (next) {
        case AdminGot<AdminList<RatingRow>>(:final AdminList<RatingRow> value):
          final Set<String> have = <String>{for (final RatingRow r in loaded(first)) r.id};
          _later.addAll(<RatingRow>[
            for (final RatingRow r in value.rows)
              if (!have.contains(r.id)) r,
          ]);
          _total = value.matching ?? _total;
        case AdminRefused<AdminList<RatingRow>>(:final AdminProblem problem):
          moreProblem = problem;
      }
    });
  }

  /// "Show 38 more": the next page's size, or what is left.
  String showMoreWords(AdminList<RatingRow> first) =>
      loadingMore ? 'Loading…' : 'Show ${countWords(math.min(notReadOf(first), adminListCap))} more';

  /// Shows another view and reads the list again.
  void show(RatingFilter which) {
    setState(() => filter = which);
    unawaited(reload());
  }

  /// Narrows the list to one college (null = all of them) and reads it again.
  void chooseCollege(String? id) {
    setState(() => collegeId = id);
    unawaited(reload());
  }

  /// The chip that says where a rating stands.
  Widget chipOf(RatingRow r) =>
      DashChip(r.state.label, key: Key('dash-rating-state-${r.id}'), tone: toneOfRating(r.state));

  /// The decisions a rating takes: Keep while a report waits, Remove while it is shown, Restore once removed.
  DashDo? keepAction(RatingRow r) => r.state != RatingState.reported
      ? null
      : DashDo(
          key: Key('dash-rating-keep-${r.id}'),
          label: 'Keep',
          semantics: 'Keep the rating ${ratingFromWords(r).toLowerCase()} and clear its report',
          onTap: () => unawaited(_keep(r)),
        );

  DashDo? restoreAction(RatingRow r) => r.state != RatingState.removed
      ? null
      : DashDo(
          key: Key('dash-rating-restore-${r.id}'),
          label: 'Restore',
          semantics: 'Restore the rating ${ratingFromWords(r).toLowerCase()}',
          onTap: () => unawaited(_restore(r)),
        );

  DashDo? removeAction(RatingRow r) => r.state == RatingState.removed
      ? null
      : DashDo(
          key: Key('dash-rating-remove-${r.id}'),
          label: 'Remove…',
          semantics: 'Remove the rating ${ratingFromWords(r).toLowerCase()}',
          icon: AppIcons.delete,
          colour: AppColors.danger,
          onTap: () => unawaited(_remove(r)),
        );

  void _changed() {
    ref.read(dashChangesProvider.notifier).note();
    unawaited(reload());
  }

  Future<void> _keep(RatingRow r) async {
    final AdminProblem? problem = await ref.read(adminApiProvider).keepRating(r.id);
    if (!mounted) return;
    dashToast(context, ref, problem: problem, done: 'Kept. The rating stays, and its report is cleared.');
    if (problem == null) _changed();
  }

  Future<void> _restore(RatingRow r) async {
    final AdminProblem? problem = await ref.read(adminApiProvider).restoreRating(r.id);
    if (!mounted) return;
    dashToast(context, ref, problem: problem, done: 'Restored. The rating is shown and counted again.');
    if (problem == null) _changed();
  }

  Future<void> _remove(RatingRow r) async {
    playHaptic(ref, Haptic.selection);
    final bool? done = await showRemoveRating(context, r);
    if (done != true || !mounted) return;
    dashToast(context, ref, problem: null, done: 'Removed. Its writer is told why, and cannot rate it again.');
    _changed();
  }
}

class _RatingsCardState extends RatingsCore<RatingsCard> {
  bool _showAll = false;

  @override
  void show(RatingFilter which) {
    _showAll = false;
    super.show(which);
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    final bool developer = ref.watch(adminAccessProvider)?.valueOrNull?.developer ?? false;
    return DashCard(
      key: const Key('dash-ratings'),
      label: 'Ratings',
      note: ratingsNoteWords,
      children: <Widget>[
        // The three views, and for a developer the colleges. (There is no search: the server takes none.)
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s8, bottom: AppSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
                child: InsetChipWrap(
                  children: <Widget>[
                    for (final RatingFilter f in RatingFilter.values)
                      InsetChip(
                        key: Key('dash-ratings-${f.name}'),
                        label: f.label,
                        selected: filter == f,
                        onTap: () => show(f),
                      ),
                  ],
                ),
              ),
              if (developer)
                DashCollegeChips(keyPrefix: 'dash-ratings', selected: collegeId, onChanged: chooseCollege),
            ],
          ),
        ),
        ...rowsWhenLoaded('dash-ratings', (AdminList<RatingRow> found) {
          final List<RatingRow> ratings = loaded(found);
          final List<RatingRow> shown = _showAll ? ratings : ratings.take(dashRowsAtFirst).toList();
          final int total = totalOf(found);
          return <Widget>[
            if (ratings.isEmpty) DashQuiet(ratingsEmptyWords(filter), key: const Key('dash-ratings-empty')),
            for (final RatingRow r in shown)
              Padding(
                key: Key('dash-rating-${r.id}'),
                padding: dashRowEndingInActions,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        StarRow(stars: r.stars),
                        const SizedBox(width: AppSpace.s8),
                        Expanded(child: Text(ratingStarsWords(r.stars), style: AppType.subheadStrong)),
                        const SizedBox(width: AppSpace.s8),
                        chipOf(r),
                      ],
                    ),
                    if (r.body != null) Text(keepLastTwo(r.body!), style: AppType.subhead),
                    Text('${ratingAboutWords(r)} · ${r.collegeName}', style: AppType.footnote),
                    if (ratingForWords(r) case final String forWords)
                      Text(forWords, key: Key('dash-rating-for-${r.id}'), style: AppType.footnote),
                    Text('${ratingFromWords(r)} · ${agoWords(r.createdAt, now)}', style: AppType.footnote),
                    if (ratingStateWords(r, now) case final String state)
                      Text(state, key: Key('dash-rating-state-words-${r.id}'), style: AppType.footnoteStrong),
                    // One line of decisions at the row's end, as the review queue's cards have.
                    DashActions(
                      alignEnd: true,
                      children: <Widget>[
                        if (keepAction(r) case final DashDo keep) keep.asAction(),
                        if (restoreAction(r) case final DashDo restore) restore.asAction(),
                        if (removeAction(r) case final DashDo remove) remove.asAction(),
                      ],
                    ),
                  ],
                ),
              ),
            if (moreProblem case final AdminProblem problem)
              Padding(
                padding: dashRowPadding,
                child: ErrorLine(problem.sentence, key: const Key('dash-ratings-more-problem')),
              ),
            // First the rows already read, then the next page from the server.
            // It names how many it shows only when that agrees with the count under it ("Showing 8 of 89"): the
            // rows read already are fewer than all that match.
            if (ratings.length > shown.length)
              DashShowMore(
                key: const Key('dash-ratings-show-all'),
                hidden: ratings.length == total ? ratings.length - shown.length : null,
                onTap: () => setState(() => _showAll = true),
              )
            else if (notReadOf(found) > 0)
              DashActions(
                alignEnd: true,
                children: <Widget>[
                  DashAction(
                    key: const Key('dash-ratings-more'),
                    label: showMoreWords(found),
                    onTap: () => unawaited(showMore(found)),
                  ),
                ],
              ),
            if (ratings.isNotEmpty && shown.length < total)
              DashQuiet(
                'Showing ${countWords(shown.length)} of ${plural(total, 'rating')}.',
                key: const Key('dash-ratings-count'),
              ),
          ];
        }),
      ],
    );
  }
}

// ─── Remove… ──────────────────────────────────────────────────────────────────────────────────────────────────────

/// What the sheet says under the box: who reads the reason.
const String removeRatingReaderWords =
    'Its writer is told it was removed, with this reason. They cannot rate it again unless you restore it.';

/// What the sheet says under its quote.
const String removeRatingAskWords = 'It will no longer be shown or counted. Say why: its writer reads your reason.';

/// The bold line of the quoted rating: "4 stars, Very good · Service: Fade Street · From dov.brenner". "From" and the
/// name are held together, so a line never ends on "From".
String removeRatingQuoteLine(RatingRow r) {
  final String from = ratingFromWords(r).replaceFirst('From ', 'From\u00A0');
  return '${ratingStarsWords(r.stars)} · ${ratingAboutWords(r)} · $from';
}

/// Opens the sheet that removes [rating]. Completes with true once it was removed, or null when the sheet was closed.
/// On the desktop layout it is a dialog. On a phone it rests at about its content's height.
Future<bool?> showRemoveRating(BuildContext context, RatingRow rating) => showDashSheet<bool>(
      context,
      height: _removeRatingHeight(context, rating),
      riseWithKeyboard: true,
      builder: (_) => _RemoveRatingSheet(rating: rating),
    );

/// The height the Remove sheet rests at on a phone: its content's height, part by part, at this phone's width and
/// text size ([SheetMeasure]), with the room other sheets leave under their buttons.
double _removeRatingHeight(BuildContext context, RatingRow r) {
  final SheetMeasure m =
      SheetMeasure(context, maxOuterWidth: dashSheetMaxOuterWidth, maxWordsWidth: dashSheetMaxWidth);
  final double count = m.widthOf('$reviewReasonMax of $reviewReasonMax', AppType.footnote);
  final double content = AppSpace.s20 +
      AppSpace.s16 +
      m.text('Remove this rating?', AppType.title3) +
      AppSpace.s8 +
      QuoteBox.heightIn(m, line: removeRatingQuoteLine(r), text: r.body) +
      AppSpace.s8 +
      m.text(removeRatingAskWords, AppType.subhead) +
      AppSpace.s16 +
      m.label('Reason', required: true) +
      m.textBox(_removeReasonLines) +
      AppSpace.s4 +
      m.text(removeRatingReaderWords, AppType.footnote, width: m.width - AppSpace.s12 - count) +
      AppSpace.s16 +
      m.buttons +
      AppSpace.s24;
  return m.restingHeight(content);
}

/// How many lines tall the reason's box is before anything is typed.
const int _removeReasonLines = 3;

class _RemoveRatingSheet extends ConsumerStatefulWidget {
  const _RemoveRatingSheet({required this.rating});

  final RatingRow rating;

  @override
  ConsumerState<_RemoveRatingSheet> createState() => _RemoveRatingSheetState();
}

class _RemoveRatingSheetState extends ConsumerState<_RemoveRatingSheet> {
  final TextEditingController _reason = TextEditingController();
  AdminProblem? _problem;
  bool _waiting = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  int get _length => tidyReason(_reason.text).length;

  bool get _fits => _length >= reviewReasonMin && _length <= reviewReasonMax;

  Future<void> _send() async {
    if (_waiting || !_fits) return;
    setState(() => _waiting = true);
    final AdminProblem? problem =
        await ref.read(adminApiProvider).removeRating(widget.rating.id, tidyReason(_reason.text));
    if (!mounted) return;
    if (problem == null) {
      playHaptic(ref, Haptic.success);
      Navigator.of(context).pop(true);
      return;
    }
    playHaptic(ref, Haptic.error);
    setState(() {
      _waiting = false;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final RatingRow r = widget.rating;
    final AdminProblem? problem = _problem;
    final bool desktop = DashDesktop.of(context);
    // The server names the reason as the entry at fault; that sentence belongs under the box.
    final bool underBox = problem?.kind == AdminProblemKind.invalid && problem?.field == reasonField;
    final bool tooLong = _length > reviewReasonMax;
    return DashSheetBody(
      children: <Widget>[
        Semantics(
          header: true,
          child: Text('Remove this rating?', key: const Key('dash-remove-rating-title'), style: AppType.title3),
        ),
        const SizedBox(height: AppSpace.s8),
        // The rating in a quiet box, so its words read apart from the sheet's own sentence under it.
        QuoteBox(key: const Key('dash-remove-rating-quote'), line: removeRatingQuoteLine(r), text: r.body),
        const SizedBox(height: AppSpace.s8),
        Text(removeRatingAskWords, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
        const SizedBox(height: AppSpace.s16),
        const FormFieldLabel('Reason', required: true),
        // The box, its count and the two buttons stay in view together above the keyboard.
        DashKeepInView(
          key: const Key('dash-remove-rating-keep-in-view'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DashTextBox(
                key: const Key('dash-remove-rating-reason'),
                controller: _reason,
                placeholder: 'What breaks the rules in it?',
                lines: _removeReasonLines,
                error: underBox || tooLong,
                deskAutofocus: true,
                onChanged: (_) => setState(() => _problem = null),
              ),
              const SizedBox(height: AppSpace.s4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: underBox
                        ? ErrorLine(problem!.sentence, key: const Key('dash-remove-rating-reason-problem'))
                        : const Text(
                            removeRatingReaderWords,
                            key: Key('dash-remove-rating-reader'),
                            style: AppType.footnote,
                          ),
                  ),
                  const SizedBox(width: AppSpace.s12),
                  // How much is typed, of how much may be. A screen reader hears it change.
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      '$_length of $reviewReasonMax',
                      key: const Key('dash-remove-rating-count'),
                      style: AppType.footnote.copyWith(
                        color: tooLong ? AppColors.danger : AppColors.inkSecondary,
                        fontWeight: tooLong ? FontWeight.w600 : null,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s16),
              if (problem != null && !underBox) ...<Widget>[
                if (desktop)
                  ErrorLine(problem.sentence, key: const Key('dash-remove-rating-problem'))
                else
                  Center(
                    child: ErrorLine(problem.sentence, key: const Key('dash-remove-rating-problem'), centred: true),
                  ),
                const SizedBox(height: AppSpace.s12),
              ],
              DashSheetButtons(
                mainKey: const Key('dash-remove-rating-confirm'),
                label: _waiting ? 'Working…' : 'Remove',
                danger: true,
                onPressed: _fits && !_waiting && problem?.kind != AdminProblemKind.notAllowed
                    ? () => unawaited(_send())
                    : null,
                cancelKey: const Key('dash-remove-rating-cancel'),
                onCancel: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The desktop table's cells for one rating, shared so its page stays a drawing only: the stars, and under them
/// the stars in words ("4 stars, Very good").
Widget deskRatingStars(RatingRow r) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        StarRow(stars: r.stars, size: AppSpace.s12 + AppSpace.s2),
        const SizedBox(height: AppSpace.s2),
        DeskClip(ratingStarsWords(r.stars), style: DeskClip.strong),
      ],
    );
