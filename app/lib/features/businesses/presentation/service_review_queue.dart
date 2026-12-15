// The admin dashboard's services section (SRS 2.3 C; SRS 3.4: a new service "is sent to the global service queue to
// be reviewed by admins"; SRS 4.1.4, administrative context): the REVIEW QUEUE of services waiting for review, each
// with Approve and Turn down; the services counted by status; and the delisted services still inside their 30 days.
//
// It shows only what the signed-in admin may see: college staff their own college, a developer every college or the
// one chosen in the dashboard's switcher ([tenantFilter]). The providers enforce that (adminServicesProvider), and
// the writes check it again (ServiceWrites.approve / reject), so a screen can never show or change more.
//
// It lives in the businesses world; the admin dashboard (features/admin/) is a frame that imports neither world, and
// the router hands it this section and the listings' one.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/toast.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../auth/data/tenants.dart';
import '../data/business.dart';
import '../data/businesses_providers.dart';
import '../data/service_writes.dart';
import 'bookmarked_services_tab.dart';
import 'business_card.dart';
import 'business_flyer.dart';

/// The college's name for [tenantId] ("Lander College"), or the id itself when it is not a known college.
String _collegeName(String tenantId) => tenantById(tenantId)?.name ?? tenantId;

class AdminServicesSection extends ConsumerWidget {
  const AdminServicesSection({required this.tenantFilter, super.key});

  /// The college the dashboard is narrowed to, or null for every college the admin may see.
  final String? tenantFilter;

  Future<void> _approve(BuildContext context, WidgetRef ref, Business b) async {
    final Outcome outcome = ref.read(serviceWritesProvider).approve(b.id);
    switch (outcome) {
      case Succeeded():
        playHaptic(ref, Haptic.success);
        showLcmToast(
          context,
          message: 'Approved. ${b.name} is on the ${_collegeName(b.tenantId)} Service Hub.',
          bottomGap: toastGapWithoutTabBar,
        );
      case final Failed failed:
        playHaptic(ref, Haptic.error);
        showLcmToast(
          context,
          message: failed.sentence('Not approved yet'),
          bottomGap: toastGapWithoutTabBar,
          actionLabel: 'Try again',
          onAction: () => unawaited(_approve(context, ref, b)),
        );
      case NotAllowed(:final String reason):
        playHaptic(ref, Haptic.error);
        showLcmToast(context, message: reason, bottomGap: toastGapWithoutTabBar);
      case Invalid(:final Map<String, String> problems):
        playHaptic(ref, Haptic.error);
        showLcmToast(context, message: problems.values.first, bottomGap: toastGapWithoutTabBar);
    }
  }

  Future<void> _turnDown(BuildContext context, WidgetRef ref, Business b) async {
    playHaptic(ref, Haptic.selection);
    final bool? done = await showLcmGlassSheet<bool>(
      context: context,
      halfHeight: 0.62,
      builder: (BuildContext sheetContext) => _TurnDownSheet(business: b),
    );
    if (done == true && context.mounted) {
      showLcmToast(
        context,
        message: '${b.name} was turned down. Its owner sees your reason on their Account page.',
        bottomGap: toastGapWithoutTabBar,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Business> queue = ref.watch(reviewQueueProvider(tenantFilter));
    final List<Business> all = ref.watch(adminServicesProvider(tenantFilter));
    final DateTime now = ref.watch(servicesNowProvider);
    int count(BusinessStatus status) => all.where((Business b) => b.status == status).length;
    final List<Business> delisted = all.where((Business b) => b.status == BusinessStatus.unlisted).toList();
    // Shown when the dashboard spans more than one college, so each row says whose it is.
    final bool manyColleges = tenantFilter == null && all.map((Business b) => b.tenantId).toSet().length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GroupedPanel(
          key: const Key('admin-queue'),
          label: 'Services waiting for review · ${queue.length}',
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          dividers: true,
          note: 'Approved services go on their college\'s Service Hub at once. A service turned down goes back to '
              'its owner with your reason.',
          children: <Widget>[
            if (queue.isEmpty)
              const _QuietRow(key: Key('admin-queue-empty'), text: 'Nothing is waiting for review.')
            else
              for (final Business b in queue)
                _QueueRow(
                  business: b,
                  college: _collegeName(b.tenantId),
                  onPreview: () => showBusinessFlyer(context, b),
                  onApprove: () => unawaited(_approve(context, ref, b)),
                  onTurnDown: () => unawaited(_turnDown(context, ref, b)),
                ),
          ],
        ),
        const SizedBox(height: AppSpace.groupGap),
        GroupedPanel(
          key: const Key('admin-services-counts'),
          label: 'Services by status',
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          dividers: true,
          children: <Widget>[
            for (final BusinessStatus status in BusinessStatus.values)
              FactRow(
                key: Key('admin-services-${status.name}'),
                label: status.label,
                value: '${count(status)}',
              ),
          ],
        ),
        if (delisted.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpace.groupGap),
          GroupedPanel(
            key: const Key('admin-services-delisted'),
            label: 'Delisted, still in bookmarks',
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
            dividers: true,
            children: <Widget>[
              for (final Business b in delisted)
                FactRow(
                  key: Key('admin-delisted-${b.id}'),
                  label: manyColleges ? '${b.name} · ${_collegeName(b.tenantId)}' : b.name,
                  value: serviceDaysLeftWords(b.daysLeftInBookmarks(now)),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// One waiting service: its emblem and name, its kind, college and owner, what it does, and three actions.
class _QueueRow extends StatelessWidget {
  const _QueueRow({
    required this.business,
    required this.college,
    required this.onPreview,
    required this.onApprove,
    required this.onTurnDown,
  });

  final Business business;
  final String college;
  final VoidCallback onPreview;
  final VoidCallback onApprove;
  final VoidCallback onTurnDown;

  @override
  Widget build(BuildContext context) {
    final Business b = business;
    return Padding(
      key: Key('admin-queue-${b.id}'),
      padding: const EdgeInsets.only(top: AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                CategoryEmblem(category: b.category, size: 40, iconSize: 22),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      WholeWordText(b.name, maxLines: 2, style: AppType.subheadStrong),
                      const SizedBox(height: AppSpace.s2),
                      Text('${b.category.label} · $college', style: AppType.footnote),
                      Text('Run by ${b.ownerName}', style: AppType.footnote),
                      const SizedBox(height: AppSpace.s4),
                      Text(b.description, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpace.s16,
            children: <Widget>[
              _TextAction(
                key: Key('admin-preview-${b.id}'),
                label: 'Preview',
                semantics: 'Preview the flyer of ${b.name}',
                colour: AppColors.brandBlueBright,
                onTap: onPreview,
              ),
              _TextAction(
                key: Key('admin-reject-${b.id}'),
                label: 'Turn down',
                semantics: 'Turn down ${b.name}',
                colour: AppColors.danger,
                onTap: onTurnDown,
              ),
              _TextAction(
                key: Key('admin-approve-${b.id}'),
                label: 'Approve',
                semantics: 'Approve ${b.name}',
                colour: AppColors.success,
                icon: AppIcons.approve,
                onTap: onApprove,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A word you can tap, with a 44 tap area: Preview, Turn down, Approve.
class _TextAction extends StatelessWidget {
  const _TextAction({
    required this.label,
    required this.semantics,
    required this.colour,
    required this.onTap,
    this.icon,
    super.key,
  });

  final String label;
  final String semantics;
  final Color colour;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: AppMetrics.minTapTarget),
          child: Center(
            widthFactor: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: AppSpace.s16, color: colour),
                  const SizedBox(width: AppSpace.s4),
                ],
                Text(label, style: AppType.subheadStrong.copyWith(color: colour)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One quiet sentence filling a panel row.
class _QuietRow extends StatelessWidget {
  const _QuietRow({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppCards.formRow),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
        child: Text(text, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
      ),
    );
  }
}

/// "Turn down Fade Street?": a box for the reason (required: the owner reads it), the red button, and Cancel. Nothing on it
/// is glass (it sits ON glass, spec 3.4). A failed request keeps the reason typed and offers Try again.
class _TurnDownSheet extends ConsumerStatefulWidget {
  const _TurnDownSheet({required this.business});

  final Business business;

  @override
  ConsumerState<_TurnDownSheet> createState() => _TurnDownSheetState();
}

class _TurnDownSheetState extends ConsumerState<_TurnDownSheet> {
  final TextEditingController _reason = TextEditingController();

  /// The sentence under the box (an empty reason), or null.
  String? _fieldProblem;

  /// The red sentence above the button after a request did not go through, or null.
  String? _failure;

  bool _canRetry = true;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _send() {
    final Outcome outcome = ref.read(serviceWritesProvider).reject(widget.business.id, _reason.text);
    switch (outcome) {
      case Succeeded():
        playHaptic(ref, Haptic.success);
        Navigator.of(context).pop(true);
      case Invalid(:final Map<String, String> problems):
        playHaptic(ref, Haptic.error);
        setState(() {
          _fieldProblem = problems[reviewReasonField] ?? problems.values.first;
          _failure = null;
        });
      case final Failed failed:
        playHaptic(ref, Haptic.error);
        setState(() => _failure = failed.sentence('Not sent'));
      case NotAllowed(:final String reason):
        playHaptic(ref, Haptic.error);
        setState(() {
          _failure = reason;
          _canRetry = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? failure = _failure;
    final String? fieldProblem = _fieldProblem;
    return SingleChildScrollView(
      // The top 20 points of a sheet hold its drag handle.
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: Text('Turn down ${widget.business.name}?', style: AppType.title3)),
          const SizedBox(height: AppSpace.s8),
          Text(
            'Its owner sees your reason on their Account page, can fix the service and send it again.',
            style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
          ),
          const SizedBox(height: AppSpace.s16),
          const FormFieldLabel('Reason', required: true),
          FormTextBox(
            key: const Key('admin-reject-reason'),
            controller: _reason,
            placeholder: 'Add your hours and where you work.',
            lines: 3,
            maxLength: 200,
            capitalization: TextCapitalization.sentences,
            error: fieldProblem != null,
            onChanged: (_) {
              if (_fieldProblem != null) setState(() => _fieldProblem = null);
            },
          ),
          if (fieldProblem != null) ...<Widget>[
            const SizedBox(height: AppSpace.s8),
            ErrorLine(fieldProblem, key: const Key('admin-reject-error')),
          ],
          const SizedBox(height: AppSpace.s24),
          if (failure != null) ...<Widget>[
            Center(child: ErrorLine(failure, key: const Key('admin-reject-failure'), centred: true)),
            const SizedBox(height: AppSpace.s12),
          ],
          MainButton(
            key: const Key('admin-reject-confirm'),
            label: failure != null && _canRetry ? 'Try again' : 'Turn down',
            danger: true,
            onPressed: _canRetry ? _send : null,
          ),
          const SizedBox(height: AppSpace.s8),
          Semantics(
            button: true,
            label: 'Cancel',
            excludeSemantics: true,
            child: GestureDetector(
              key: const Key('admin-reject-cancel'),
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pop(false),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                child: Center(
                  child: Text('Cancel', style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
