// The developer dashboard's record tools for the two other kinds of post: student SERVICES and LOOKING FOR posts.
// They work the way the Listings card does (dashboard_records.dart): a search, the filters, a list, and on each row
// the soft action first and "Delete for good" last, set apart, in red.
//
// SERVICES. An approved service can be TAKEN DOWN from the Service Hub and PUT BACK; one that is waiting for review
// or was turned down is neither (the review queue decides those). A turned-down service shows the reason its owner
// was given.
// LOOKING FOR. An open post can be CLOSED: it leaves the board at once, and nothing of it is removed.
// Both can be DELETED FOR GOOD: the sheet first shows what would be removed, then asks for the name or title typed,
// and the server asks for a password typed in the last few minutes.
//
// ONE CORE, TWO LAYOUTS. [ServicesCore] and [RequestsCore] hold the search, the filters, the answer and what each
// action does and asks. The phone's cards (this file) and the desktop layout's tables
// (dashboard_desktop_records.dart) stand on them and only draw.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/haptics.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import 'dashboard_parts.dart';
import 'dashboard_records.dart';
import 'dashboard_sheets.dart';

/// What each list says when it has nothing to show, and the words in its search box while it is empty.
const String servicesEmptyWords = 'No service matches.';
const String servicesSearchWords = 'Words from a name';
const String requestsEmptyWords = 'No Looking For post matches.';

// ─── Services ─────────────────────────────────────────────────────────────────────────────────────────────────────

/// What both layouts of the Services list share.
abstract class ServicesCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, AdminList<ServiceRow>> {
  final TextEditingController query = TextEditingController();
  String? collegeId;

  /// Null shows every kind.
  ServiceState? state;

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Future<AdminAnswer<AdminList<ServiceRow>>> fetch() =>
      ref.read(adminApiProvider).findServices(query: query.text, collegeId: collegeId, state: state);

  /// Narrows the list to one college (null = all of them) and reads it again.
  void chooseCollege(String? id) {
    setState(() => collegeId = id);
    unawaited(reload());
  }

  /// Shows every kind (null) or one, and reads the list again.
  void show(ServiceState? which) {
    setState(() => state = which);
    unawaited(reload());
  }

  /// The choices of [show], with the key and the words each has in both layouts. "On the Hub" comes first of the
  /// kinds: it is the one the actions here are mostly for.
  static const List<({ServiceState? value, String key, String label})> kinds =
      <({ServiceState? value, String key, String label})>[
        (value: null, key: 'dash-services-any', label: 'Every kind'),
        (value: ServiceState.available, key: 'dash-services-available', label: 'On the Hub'),
        (value: ServiceState.unlisted, key: 'dash-services-unlisted', label: 'Taken down'),
        (value: ServiceState.pendingReview, key: 'dash-services-pending', label: 'Waiting for review'),
        (value: ServiceState.rejected, key: 'dash-services-rejected', label: 'Turned down'),
      ];

  /// The chip that says where a service stands.
  Widget chipOf(ServiceRow s) => DashChip(
    s.state.label,
    key: Key('dash-service-status-${s.id}'),
    tone: switch (s.state) {
      ServiceState.available => DashTone.good,
      ServiceState.pendingReview => DashTone.waiting,
      ServiceState.rejected || ServiceState.unlisted => DashTone.quiet,
    },
  );

  /// "Turned down: The price or hours are missing." for a turned-down service with a reason; null for the others.
  static String? reasonWords(ServiceRow s) =>
      s.state == ServiceState.rejected && (s.reviewNote ?? '').isNotEmpty ? 'Turned down: ${s.reviewNote}' : null;

  /// The soft action: "Take down" for one on the Hub, "Put back" for one taken down. Null for a service that is
  /// waiting for review or was turned down: the server would refuse both.
  DashDo? takeDownOrPutBack(ServiceRow s) => switch (s.state) {
    ServiceState.available => DashDo(
      key: Key('dash-service-unlist-${s.id}'),
      label: 'Take down',
      semantics: 'Take ${s.name} down',
      onTap: () => unawaited(_takeDown(s)),
    ),
    ServiceState.unlisted => DashDo(
      key: Key('dash-service-restore-${s.id}'),
      label: 'Put back',
      semantics: 'Put ${s.name} back on the Service Hub',
      onTap: () => unawaited(_putBack(s)),
    ),
    ServiceState.pendingReview || ServiceState.rejected => null,
  };

  /// The permanent one.
  DashDo deleteAction(ServiceRow s) => DashDo(
    key: Key('dash-service-delete-${s.id}'),
    label: 'Delete for good…',
    semantics: 'Delete ${s.name} for good',
    icon: AppIcons.delete,
    colour: AppColors.danger,
    onTap: () => unawaited(_delete(s)),
  );

  void _changed() {
    ref.read(dashChangesProvider.notifier).note();
    unawaited(reload());
  }

  Future<void> _takeDown(ServiceRow s) async {
    playHaptic(ref, Haptic.selection);
    final bool? done = await showDashActionSheet<bool>(
      context,
      keyPrefix: 'dash-unlist-service',
      reasonReader: serviceReasonReaderWords,
      title: 'Take "${s.name}" down?',
      lines: const <String>[
        'It leaves the Service Hub at once.',
        'It can be put back from here until it is deleted: 30 days from now, unless the Rules page says otherwise.',
      ],
      confirmLabel: 'Take down',
      danger: true,
      onConfirm: (String _, String reason) async =>
          answerOf(await ref.read(adminApiProvider).setServiceListed(s.id, listed: false, reason: reason)),
    );
    if (done != true || !mounted) return;
    dashToast(context, ref, problem: null, done: 'Took "${s.name}" down. It can be put back.');
    _changed();
  }

  Future<void> _putBack(ServiceRow s) async {
    final AdminProblem? problem = await ref.read(adminApiProvider).setServiceListed(s.id, listed: true);
    if (!mounted) return;
    dashToast(context, ref, problem: problem, done: '"${s.name}" is back on the Service Hub.');
    if (problem == null) _changed();
  }

  Future<void> _delete(ServiceRow s) async {
    playHaptic(ref, Haptic.selection);
    final PurgeReport? report = await showDashActionSheet<PurgeReport>(
      context,
      keyPrefix: 'dash-delete-service',
      reasonReader: serviceReasonReaderWords,
      title: 'Delete "${s.name}" for good?',
      lines: <String>[
        'This removes the service with its chats, its bookmarks and everything else that points at it.',
        if (s.state == ServiceState.available)
          'To only take it off the Service Hub, take it down instead: that can be put back.',
      ],
      preview: () => ref.read(adminApiProvider).previewDeleteService(s.id),
      typeThis: s.name,
      typeWhat: "the service's name",
      confirmLabel: 'Delete for good',
      permanent: true,
      emailsDevelopers: true,
      doneLines: purgeDoneLines,
      onConfirm: (String typed, String reason) =>
          ref.read(adminApiProvider).deleteService(s.id, typed, reason: reason),
    );
    if (report != null && mounted) _changed();
  }
}

class ServicesCard extends ConsumerStatefulWidget {
  const ServicesCard({super.key});

  @override
  ConsumerState<ServicesCard> createState() => _ServicesCardState();
}

class _ServicesCardState extends ServicesCore<ServicesCard> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    return DashCard(
      key: const Key('dash-services'),
      label: 'Services',
      children: <Widget>[
        DashFilters(
          search: DashSearch(
            controller: query,
            placeholder: servicesSearchWords,
            keyPrefix: 'dash-services',
            onSearch: () => unawaited(reload()),
          ),
          chips: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
              child: DashChoice<ServiceState?>(options: ServicesCore.kinds, selected: state, onChanged: show),
            ),
            DashCollegeChips(keyPrefix: 'dash-services', selected: collegeId, onChanged: chooseCollege),
          ],
        ),
        ...rowsWhenLoaded('dash-services', (AdminList<ServiceRow> found) {
          final List<ServiceRow> services = found.rows;
          final List<ServiceRow> shown = _showAll ? services : services.take(dashRowsAtFirst).toList();
          return <Widget>[
            if (services.isEmpty) const DashQuiet(servicesEmptyWords, key: Key('dash-services-empty')),
            for (final ServiceRow s in shown)
              Padding(
                key: Key('dash-service-${s.id}'),
                padding: dashRowEndingInActions,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: Text(s.name, style: AppType.subheadStrong)),
                        const SizedBox(width: AppSpace.s8),
                        chipOf(s),
                      ],
                    ),
                    Text(
                      '${s.categoryName} · ${s.collegeName} · from ${s.ownerUsername} · '
                      '${plural(s.conversations, 'chat')}',
                      style: AppType.footnote,
                    ),
                    Text(
                      s.unlistedAt == null
                          ? 'Sent ${agoWords(s.createdAt, now)}'
                          : 'Sent ${agoWords(s.createdAt, now)} · taken down ${agoWords(s.unlistedAt!, now)}',
                      style: AppType.footnote,
                    ),
                    if (ServicesCore.reasonWords(s) case final String reason?)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpace.s4),
                        child: Text(
                          reason,
                          key: Key('dash-service-reason-${s.id}'),
                          style: AppType.footnote.copyWith(color: AppColors.ink),
                        ),
                      ),
                    if (takeDownOrPutBack(s) case final DashDo soft?) DashActions(children: <Widget>[soft.asAction()]),
                    deleteAction(s).asDangerLine(),
                  ],
                ),
              ),
            if (services.length > shown.length)
              DashShowMore(hidden: services.length - shown.length, onTap: () => setState(() => _showAll = true))
            // Once every row the server sent is on the screen: whether more match than it sent.
            else if (found.hidden > 0)
              DashCapNote(shown: services.length, total: found.total, keyPrefix: 'dash-services'),
          ];
        }),
      ],
    );
  }
}

// ─── Looking For posts ────────────────────────────────────────────────────────────────────────────────────────────

/// What both layouts of the Looking For list share.
abstract class RequestsCore<W extends ConsumerStatefulWidget> extends DashLoadState<W, AdminList<RequestRow>> {
  final TextEditingController query = TextEditingController();
  String? collegeId;

  /// Null shows every kind.
  RequestState? state;

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Future<AdminAnswer<AdminList<RequestRow>>> fetch() =>
      ref.read(adminApiProvider).findRequests(query: query.text, collegeId: collegeId, state: state);

  /// Narrows the list to one college (null = all of them) and reads it again.
  void chooseCollege(String? id) {
    setState(() => collegeId = id);
    unawaited(reload());
  }

  /// Shows every kind (null) or one, and reads the list again.
  void show(RequestState? which) {
    setState(() => state = which);
    unawaited(reload());
  }

  /// The choices of [show], with the key and the words each has in both layouts.
  static const List<({RequestState? value, String key, String label})> kinds =
      <({RequestState? value, String key, String label})>[
        (value: null, key: 'dash-requests-any', label: 'Every kind'),
        (value: RequestState.open, key: 'dash-requests-open', label: 'Open'),
        (value: RequestState.settled, key: 'dash-requests-settled', label: 'Settled'),
        (value: RequestState.expired, key: 'dash-requests-closed', label: 'Closed'),
      ];

  /// The chip that says where a post stands.
  Widget chipOf(RequestRow r) => DashChip(
    r.state.label,
    key: Key('dash-request-status-${r.id}'),
    tone: r.state == RequestState.open ? DashTone.good : DashTone.quiet,
  );

  /// What the student offers to pay: "$15", or that they named no amount.
  static String budgetWords(RequestRow r) =>
      r.budgetCents == null ? 'No amount named' : dollarsFromCents(r.budgetCents!);

  /// When an open post leaves the board by itself, or when a closed one left it. Null for a settled one. [short]
  /// leaves "the board" out, for a table column that is about the board already.
  static String? boardWords(RequestRow r, DateTime now, {bool short = false}) => switch (r.state) {
    RequestState.open => '${short ? 'leaves' : 'leaves the board'} ${whenWords(r.expiresAt, now)}',
    RequestState.expired => '${short ? 'left' : 'left the board'} ${agoWords(r.expiresAt, now)}',
    RequestState.settled => null,
  };

  /// The soft action: "Close", for an open post only. Null for one that is settled or closed already.
  DashDo? closeAction(RequestRow r) => r.state != RequestState.open
      ? null
      : DashDo(
          key: Key('dash-request-close-${r.id}'),
          label: 'Close',
          semantics: 'Close ${r.title}',
          onTap: () => unawaited(_close(r)),
        );

  /// The permanent one.
  DashDo deleteAction(RequestRow r) => DashDo(
    key: Key('dash-request-delete-${r.id}'),
    label: 'Delete for good…',
    semantics: 'Delete ${r.title} for good',
    icon: AppIcons.delete,
    colour: AppColors.danger,
    onTap: () => unawaited(_delete(r)),
  );

  void _changed() {
    ref.read(dashChangesProvider.notifier).note();
    unawaited(reload());
  }

  Future<void> _close(RequestRow r) async {
    playHaptic(ref, Haptic.selection);
    final bool? done = await showDashActionSheet<bool>(
      context,
      keyPrefix: 'dash-close-request',
      reasonReader: requestReasonReaderWords,
      title: 'Close "${r.title}"?',
      lines: const <String>[
        'It leaves the Looking For board at once, as if its time had run out.',
        'Nothing is removed: its offers and chats are kept. It cannot be opened again from here.',
      ],
      confirmLabel: 'Close the post',
      danger: true,
      onConfirm: (String _, String reason) async =>
          answerOf(await ref.read(adminApiProvider).closeRequest(r.id, reason: reason)),
    );
    if (done != true || !mounted) return;
    dashToast(context, ref, problem: null, done: 'Closed "${r.title}". Nothing was removed.');
    _changed();
  }

  Future<void> _delete(RequestRow r) async {
    playHaptic(ref, Haptic.selection);
    final PurgeReport? report = await showDashActionSheet<PurgeReport>(
      context,
      keyPrefix: 'dash-delete-request',
      reasonReader: requestReasonReaderWords,
      title: 'Delete "${r.title}" for good?',
      lines: <String>[
        'This removes the post with its offers, its chats and everything else that points at it.',
        if (r.state == RequestState.open) 'To only take it off the board, close it instead: that removes nothing.',
      ],
      preview: () => ref.read(adminApiProvider).previewDeleteRequest(r.id),
      typeThis: r.title,
      typeWhat: "the post's title",
      confirmLabel: 'Delete for good',
      permanent: true,
      emailsDevelopers: true,
      doneLines: purgeDoneLines,
      onConfirm: (String typed, String reason) =>
          ref.read(adminApiProvider).deleteRequest(r.id, typed, reason: reason),
    );
    if (report != null && mounted) _changed();
  }
}

class RequestsCard extends ConsumerStatefulWidget {
  const RequestsCard({super.key});

  @override
  ConsumerState<RequestsCard> createState() => _RequestsCardState();
}

class _RequestsCardState extends RequestsCore<RequestsCard> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(demoClockProvider)();
    return DashCard(
      key: const Key('dash-requests'),
      label: 'Looking For posts',
      children: <Widget>[
        DashFilters(
          search: DashSearch(
            controller: query,
            placeholder: listingsSearchWords,
            keyPrefix: 'dash-requests',
            onSearch: () => unawaited(reload()),
          ),
          chips: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
              child: DashChoice<RequestState?>(options: RequestsCore.kinds, selected: state, onChanged: show),
            ),
            DashCollegeChips(keyPrefix: 'dash-requests', selected: collegeId, onChanged: chooseCollege),
          ],
        ),
        ...rowsWhenLoaded('dash-requests', (AdminList<RequestRow> found) {
          final List<RequestRow> posts = found.rows;
          final List<RequestRow> shown = _showAll ? posts : posts.take(dashRowsAtFirst).toList();
          return <Widget>[
            if (posts.isEmpty) const DashQuiet(requestsEmptyWords, key: Key('dash-requests-empty')),
            for (final RequestRow r in shown)
              Padding(
                key: Key('dash-request-${r.id}'),
                padding: dashRowEndingInActions,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: Text(r.title, style: AppType.subheadStrong)),
                        const SizedBox(width: AppSpace.s8),
                        chipOf(r),
                      ],
                    ),
                    Text(
                      '${RequestsCore.budgetWords(r)} · ${r.categoryName} · ${r.collegeName} · from '
                      '${r.requesterUsername}',
                      style: AppType.footnote,
                    ),
                    Text('${plural(r.claims, 'offer')} · ${plural(r.conversations, 'chat')}', style: AppType.footnote),
                    Text(
                      <String>['Posted ${agoWords(r.createdAt, now)}', ?RequestsCore.boardWords(r, now)].join(' · '),
                      style: AppType.footnote,
                    ),
                    if (closeAction(r) case final DashDo close?) DashActions(children: <Widget>[close.asAction()]),
                    deleteAction(r).asDangerLine(),
                  ],
                ),
              ),
            if (posts.length > shown.length)
              DashShowMore(hidden: posts.length - shown.length, onTap: () => setState(() => _showAll = true))
            else if (found.hidden > 0)
              DashCapNote(shown: posts.length, total: found.total, keyPrefix: 'dash-requests'),
          ];
        }),
      ],
    );
  }
}
