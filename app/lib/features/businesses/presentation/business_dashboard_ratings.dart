// "Ratings" on a student's BUSINESS DASHBOARD: the ratings students gave the service the picker shows (the charts'
// service menu), or, with "All services" picked, the ratings of every service of theirs with each one's service named;
// newest first, each with its stars in words, its text and the month it was given, and Report ("Reported" once sent).
// No names: a rating is shown without its writer's name (rules approved 2026-12-14).
//
// One card, both layouts: on a phone a card of rows; inside the desktop layout a table with the same keys. It reads
// the ratings itself (the dashboard's own answer carries only each service's rating in all), a page at a time per
// service, and again whenever the picked service changes. Report asks once before it reports, and a reported row
// keeps the height it had.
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
import '../../../core/widgets/star_picker.dart';
import '../../auth/data/ratings.dart';
import '../data/my_business.dart';
import '../data/service_ratings.dart';
import '../data/service_ratings_providers.dart';
import 'business_dashboard_cards.dart';

/// The card's title and quiet sentence.
const String bizRatingsTitle = 'Ratings';
const String bizRatingsNoteWords =
    "A rating is shown without its writer's name. Report one that breaks the rules: college staff\u00A0decide.";

/// What it says for a service (or services) nobody rated yet.
const String bizRatingsEmptyWords = 'No ratings yet.';

/// The card's title: "Ratings" for every service, "Ratings of Fade Street" for one.
String bizRatingsTitleOf(MyService? service) => service == null ? bizRatingsTitle : 'Ratings of ${service.name}';

/// One rating in the card, with the service it is about.
typedef _Row = ({MyService service, ServiceRating rating});

class BizRatingsCard extends ConsumerStatefulWidget {
  const BizRatingsCard({required this.board, super.key = const Key('biz-ratings')});

  final BizBoard board;

  @override
  ConsumerState<BizRatingsCard> createState() => _BizRatingsCardState();
}

class _BizRatingsCardState extends ConsumerState<BizRatingsCard> {
  /// Each listed service's first page, by service id; a service still on its way is missing.
  final Map<String, ServiceRatingsAnswer> _answers = <String, ServiceRatingsAnswer>{};

  /// The pages after the first, as "Show more" brought them, and where each service's next page starts.
  final Map<String, List<ServiceRating>> _more = <String, List<ServiceRating>>{};
  final Map<String, String> _cursors = <String, String>{};
  bool _loadingMore = false;
  final Set<String> _reported = <String>{};
  int _asked = 0;

  /// The one service picked, or null for every service.
  MyService? get _picked => widget.board.charted;

  /// The services listed: the picked one, or every one that has been on the Service Hub (one that never was has no
  /// ratings).
  List<MyService> get _services => _picked == null ? chartableServices(widget.board.business) : <MyService>[_picked!];

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(BizRatingsCard old) {
    super.didUpdateWidget(old);
    if (old.board.charted?.id != _picked?.id) {
      setState(_answers.clear);
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final int mine = ++_asked;
    final List<MyService> services = _services;
    final ServiceRatingsApi api = ref.read(serviceRatingsApiProvider);
    final List<ServiceRatingsAnswer> answers =
        await Future.wait(<Future<ServiceRatingsAnswer>>[for (final MyService s in services) api.load(s.id)]);
    if (!mounted || mine != _asked) return;
    setState(() {
      _answers.clear();
      _more.clear();
      _cursors.clear();
      for (int i = 0; i < services.length; i++) {
        _answers[services[i].id] = answers[i];
        if (answers[i].pageOrNull?.nextCursor case final String next) _cursors[services[i].id] = next;
      }
    });
  }

  Future<void> _showMore() async {
    if (_cursors.isEmpty || _loadingMore) return;
    final int mine = _asked;
    final Map<String, String> from = Map<String, String>.of(_cursors);
    setState(() => _loadingMore = true);
    final ServiceRatingsApi api = ref.read(serviceRatingsApiProvider);
    final List<String> ids = from.keys.toList();
    final List<ServiceRatingsAnswer> pages = await Future.wait(<Future<ServiceRatingsAnswer>>[
      for (final String id in ids) api.load(id, cursor: from[id]),
    ]);
    if (!mounted || mine != _asked) return;
    setState(() {
      _loadingMore = false;
      for (int i = 0; i < ids.length; i++) {
        if (pages[i] case ServiceRatingsLoaded(:final ServiceRatingsPage page)) {
          (_more[ids[i]] ??= <ServiceRating>[]).addAll(page.ratings);
          if (page.nextCursor case final String next) {
            _cursors[ids[i]] = next;
          } else {
            _cursors.remove(ids[i]);
          }
        }
      }
    });
  }

  /// Asks once, then reports. A refusal or a failure is said in the question's own sheet, with "Try again".
  Future<void> _report(ServiceRating r) async {
    playHaptic(ref, Haptic.selection);
    final ServiceRatingsApi api = ref.read(serviceRatingsApiProvider);
    final bool done = await showConfirmSheet(
      context,
      title: reportRatingQuestion,
      message: reportRatingExplained,
      quoteLine: '${starsInWords(r.stars)} · ${monthWords(r.updatedAt)}',
      quoteText: r.body,
      confirmLabel: reportRatingConfirm,
      cancelLabel: reportRatingKeep,
      notDone: reportRatingNotDone,
      onConfirm: () => api.report(r.id),
      confirmKey: const Key('biz-rating-report-confirm'),
      cancelKey: const Key('biz-rating-report-cancel'),
    );
    if (!done || !mounted) return;
    setState(() => _reported.add(r.id));
    showDashToast(context, message: ratingReportedWords, onDesktop: DashDesktop.at(context));
  }

  DashDo _reportAction(ServiceRating r) => DashDo(
        key: Key('biz-rating-report-${r.id}'),
        label: 'Report',
        semantics: 'Report the rating of ${starsInWords(r.stars)} from ${monthWords(r.updatedAt)}',
        onTap: () => unawaited(_report(r)),
      );

  Widget _reportedChip(ServiceRating r) =>
      DashChip('Reported', key: Key('biz-rating-reported-${r.id}'), tone: DashTone.waiting);

  bool _isReported(ServiceRating r) => r.reported || _reported.contains(r.id);

  /// Every rating read so far, of every listed service, newest first.
  List<_Row> get _rows {
    final List<_Row> rows = <_Row>[
      for (final MyService s in _services)
        if (_answers[s.id]?.pageOrNull case final ServiceRatingsPage page)
          for (final ServiceRating r in <ServiceRating>[...page.ratings, ...?_more[s.id]]) (service: s, rating: r),
    ];
    // One service's are newest first already; several are put in one order by when each was given.
    if (_picked == null) rows.sort((_Row a, _Row b) => b.rating.createdAt.compareTo(a.rating.createdAt));
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<Object?>(serviceRatingsChangedProvider, (_, _) => unawaited(_load()));
    final List<MyService> services = _services;
    final bool all = _picked == null;
    final List<_Row> rows = _rows;
    RatingsProblem? problem;
    for (final MyService s in services) {
      if (_answers[s.id] case ServiceRatingsNotLoaded(problem: final RatingsProblem p)) problem ??= p;
    }
    final bool waiting = services.any((MyService s) => !_answers.containsKey(s.id));
    // What shows in place of the ratings: "loading", the problem, or the empty sentence.
    final Widget? instead = problem != null
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ErrorLine(problem.sentence, key: const Key('biz-ratings-problem')),
                if (problem.canRetry)
                  DashAction(
                    key: const Key('biz-ratings-retry'),
                    label: 'Try again',
                    icon: AppIcons.retry,
                    onTap: () => unawaited(_load()),
                  ),
              ],
            ),
          )
        : waiting
            ? const DashLoading(key: Key('biz-ratings-loading'))
            : rows.isEmpty
                ? const DashQuiet(bizRatingsEmptyWords, key: Key('biz-ratings-empty'))
                : null;
    final Widget? more = _cursors.isEmpty || instead != null
        ? null
        : DashAction(
            key: const Key('biz-ratings-more'),
            label: _loadingMore ? 'Loading…' : 'Show more',
            onTap: () => unawaited(_showMore()),
          );
    final String title = bizRatingsTitleOf(_picked);
    final RatingSummary? summary = widget.board.business.ratingOf(_picked?.id);
    if (DashDesktop.of(context)) return _table(title, summary, all, rows, instead, more);
    return DashCard(
      label: title,
      note: bizRatingsNoteWords,
      children: <Widget>[
        ?instead,
        if (instead == null)
          for (final _Row row in rows) _phoneRow(row, all),
        ?more,
      ],
    );
  }

  /// One rating on a phone: its stars in words, its text, the service (with every service listed) and the month,
  /// then Report, or "Reported" on a line of the same height, so nothing moves when it is reported.
  Widget _phoneRow(_Row row, bool all) {
    final ServiceRating r = row.rating;
    return Padding(
      key: Key('biz-rating-${r.id}'),
      padding: dashRowEndingInActions,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              StarRow(stars: r.stars),
              const SizedBox(width: AppSpace.s8),
              Expanded(child: Text(starsInWords(r.stars), style: AppType.subheadStrong)),
            ],
          ),
          if (r.body != null) Text(keepLastTwo(r.body!), style: AppType.subhead),
          Text(
            all ? '${row.service.name} · ${monthWords(r.updatedAt)}' : monthWords(r.updatedAt),
            key: Key('biz-rating-when-${r.id}'),
            style: AppType.footnote,
          ),
          if (_isReported(r))
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
              child: Align(alignment: Alignment.centerLeft, child: _reportedChip(r)),
            )
          else
            DashActions(children: <Widget>[_reportAction(r).asAction()]),
        ],
      ),
    );
  }

  Widget _table(
    String title,
    RatingSummary? summary,
    bool all,
    List<_Row> rows,
    Widget? instead,
    Widget? more,
  ) =>
      KeyedSubtree(
        key: const Key('biz-ratings-table'),
        child: DeskTable<_Row>(
          fill: false,
          top: true,
          rows: instead == null ? rows : const <_Row>[],
          rowKey: (_Row row) => Key('biz-rating-${row.rating.id}'),
          above: DeskToolbar(
            count: summary?.words,
            children: <Widget>[
              Text(title, style: AppType.subheadStrong),
              Text(bizRatingsNoteWords, style: AppType.footnote),
            ],
          ),
          instead: instead,
          below: more,
          columns: <DeskColumn<_Row>>[
            DeskColumn<_Row>(
              label: 'Stars',
              width: 132,
              cell: (_, _Row row) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  StarRow(stars: row.rating.stars, size: AppSpace.s12 + AppSpace.s2),
                  const SizedBox(height: AppSpace.s2),
                  DeskClip(starsInWords(row.rating.stars), style: DeskClip.strong),
                ],
              ),
            ),
            // The service's whole name, on two lines where it needs them: the month takes only what "Sep 2026" needs,
            // and the rest goes to the service and the text.
            if (all)
              DeskColumn<_Row>(
                label: 'Service',
                flex: 3,
                cell: (_, _Row row) => DeskClip(row.service.name, style: DeskClip.plain, maxLines: 2),
              ),
            DeskColumn<_Row>(
              label: 'What they wrote',
              flex: 5,
              cell: (_, _Row row) =>
                  Text(keepLastTwo(row.rating.body ?? 'Stars only, no words.'), style: AppType.footnote),
            ),
            DeskColumn<_Row>(
              label: 'Month',
              width: 68,
              cell: (_, _Row row) => DeskClip(monthWords(row.rating.updatedAt), style: DeskClip.plain),
            ),
            DeskColumn<_Row>(
              label: 'Report',
              width: 120,
              end: true,
              cell: (_, _Row row) =>
                  _isReported(row.rating) ? _reportedChip(row.rating) : _reportAction(row.rating).asButton(),
            ),
          ],
        ),
      );
}
