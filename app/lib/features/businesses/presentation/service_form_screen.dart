// The service form: a full page over the tabs, opened by "Create Service" on the Account page (SRS 3.4, Creating A
// Service) and by Edit on one of the student's own services (SRS 3.4, Editing A Service). Spec 4.7's form, with the
// service's own fields: its name, what kind of service it is, what it does, the price, the hours and where.
//
// FORM FEEDBACK (SRS 4.1.1): the fields that must be filled say "Required" before anything is pressed, and the line
// above the button says what is still needed. Pressing the button with something wrong sends nothing: each wrong
// field gets a red outline and a plain sentence under it, the form scrolls to the first one, and everything else
// typed stays as it was.
//
// THERE IS NO BACKEND YET. The button sends the draft through ServiceWrites (service_writes.dart), the pretend
// server, which answers with an Outcome. A new service does not go on the Service Hub at once: it waits for college
// staff to approve it, and the Account page shows it as "Waiting for review". An edit shows everywhere at once.
// Failed (Settings → Demo controls → Connection): a red sentence above the button says so, the button becomes "Try
// again", and nothing typed is lost (SRS 4.4).
//
// DELISTING (SRS 3.4, Delisting A Service): editing shows a delete button top right, like the listing form. It asks
// once more, then the service turns Unlisted.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/outcome.dart';
import '../../../core/glass/glass.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/chrome_backing.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/session.dart';
import '../data/business.dart';
import '../data/businesses_providers.dart';
import '../data/my_business_words.dart';
import '../data/service_draft.dart';
import '../data/service_writes.dart';

/// The sentence a toast says once a new service is sent (SRS 4.1.1, request feedback: confirm success).
const String serviceSentWords = 'Sent for review. It goes on the Service Hub once college staff approve it.';

class ServiceFormScreen extends ConsumerStatefulWidget {
  const ServiceFormScreen({this.editingId, super.key});

  /// The id of the service being edited, or null for a new one.
  final String? editingId;

  @override
  ConsumerState<ServiceFormScreen> createState() => _ServiceFormScreenState();
}

/// Why the form refuses to open for editing.
enum _CannotEdit { notYours, gone }

class _ServiceFormScreenState extends ConsumerState<ServiceFormScreen> {
  ServiceDraft _draft = const ServiceDraft();

  /// The service being edited, read once when the form opens. Null for a new service.
  Business? _editing;

  /// Set when the service asked for may not be edited here (another student's, or delisted).
  _CannotEdit? _cannotEdit;

  /// True once the button was pressed with something wrong: from then on each wrong field shows its sentence.
  bool _tried = false;

  /// Sentences the pretend server sent back for fields (an Invalid outcome). Cleared by the next change.
  Map<ServiceField, String> _serverProblems = const <ServiceField, String>{};

  /// The red sentence above the button after a request did not go through, or null.
  String? _failure;

  /// False when the failure was "not allowed": pressing again would fail the same way.
  bool _canRetry = true;

  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _price = TextEditingController();
  final TextEditingController _hours = TextEditingController();
  final TextEditingController _area = TextEditingController();

  /// One marker per field, so the form can scroll the first wrong one into view.
  final Map<ServiceField, GlobalKey> _fieldKeys = <ServiceField, GlobalKey>{
    for (final ServiceField field in ServiceField.values) field: GlobalKey(debugLabel: 'service-${field.name}'),
  };

  @override
  void initState() {
    super.initState();
    final String? id = widget.editingId;
    if (id == null) return;
    final Business? b = ref.read(businessByIdProvider(id));
    if (b == null || b.status == BusinessStatus.unlisted) {
      _cannotEdit = _CannotEdit.gone;
      return;
    }
    if (b.ownerId != ref.read(currentAccountProvider)?.id) {
      _cannotEdit = _CannotEdit.notYours;
      return;
    }
    _editing = b;
    _draft = ServiceDraft.fromBusiness(b);
    _name.text = _draft.name;
    _description.text = _draft.description;
    _price.text = _draft.priceNote;
    _hours.text = _draft.hours;
    _area.text = _draft.area;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _hours.dispose();
    _area.dispose();
    super.dispose();
  }

  bool get _isEdit => _editing != null;

  void _change(ServiceDraft next) => setState(() {
        _draft = next;
        _serverProblems = const <ServiceField, String>{};
      });

  Map<ServiceField, String> get _shownProblems => <ServiceField, String>{
        if (_tried) ..._draft.problems(),
        ..._serverProblems,
      };

  void _scrollTo(ServiceField field) {
    final BuildContext? target = _fieldKeys[field]?.currentContext;
    if (target == null) return;
    unawaited(
      Scrollable.ensureVisible(
        target,
        alignment: 0.25,
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.move,
        curve: AppMotion.moveCurve,
      ),
    );
  }

  void _submit() {
    final Map<ServiceField, String> problems = _draft.problems();
    if (problems.isNotEmpty) {
      // Rejected here, before anything is sent: every wrong field gets its sentence, nothing typed is touched.
      playHaptic(ref, Haptic.error);
      setState(() {
        _tried = true;
        _failure = null;
      });
      _scrollTo(problems.keys.first);
      return;
    }
    final ServiceWrites writes = ref.read(serviceWritesProvider);
    final Business? editing = _editing;
    final Outcome outcome = editing == null ? writes.create(_draft) : writes.saveEdit(editing.id, _draft);
    switch (outcome) {
      case Succeeded():
        playHaptic(ref, Haptic.success);
        // The toast lives above every page, so it stays while the form goes back to Account, where the service
        // now shows with its status.
        showLcmToast(
          context,
          message: editing == null
              ? serviceSentWords
              : editing.status == BusinessStatus.notApproved
                  ? 'Saved and sent back for review.'
                  : 'Saved. Your service shows the change everywhere at once.',
        );
        leavePage(context);
      case Invalid(:final Map<String, String> problems):
        playHaptic(ref, Haptic.error);
        final Map<ServiceField, String> byField = <ServiceField, String>{
          for (final ServiceField field in ServiceField.values)
            if (problems[field.name] != null) field: problems[field.name]!,
        };
        setState(() {
          _tried = true;
          _serverProblems = byField;
          _failure = null;
        });
        if (byField.isNotEmpty) _scrollTo(byField.keys.first);
      case NotAllowed(:final String reason):
        playHaptic(ref, Haptic.error);
        setState(() {
          _failure = reason;
          _canRetry = false;
        });
      case final Failed failed:
        playHaptic(ref, Haptic.error);
        setState(() {
          _failure = failed.sentence(_isEdit ? 'Not saved' : 'Not sent');
          _canRetry = true;
        });
    }
  }

  /// The delete button (edit only). SRS 3.4: delisting turns the service Unlisted, after one more question.
  Future<void> _delist() async {
    final Business? editing = _editing;
    if (editing == null) return;
    playHaptic(ref, Haptic.selection);
    final bool delisted = await showDelistSheet(context, ref, editing);
    if (!delisted || !mounted) return;
    leavePage(context);
  }

  /// The line above the button.
  String? _barLine(Map<ServiceField, String> problems) {
    if (_failure != null) return null;
    if (_tried && problems.isNotEmpty) {
      final int n = problems.length;
      return 'Fix the ${n == 1 ? 'field' : '$n fields'} marked in red. Everything else you typed is kept.';
    }
    if (_draft.problems().isNotEmpty) return _draft.missingSentence();
    return switch (_editing?.status) {
      null => 'Ready to send. College staff review it before it goes on the Service Hub.',
      BusinessStatus.available => 'Ready to save. The Service Hub, search and bookmarks change at once.',
      BusinessStatus.notApproved => 'Ready to send back for review.',
      _ => 'Ready to save. It stays in the review queue.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final _CannotEdit? cannot = _cannotEdit;
    if (cannot != null) {
      // SRS 5.2: only the student who runs a service may change it.
      return PushedPage(
        title: 'Edit service',
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: EmptyState(
              key: const Key('service-not-yours'),
              icon: AppIcons.edit,
              title: cannot == _CannotEdit.notYours ? 'Not your service' : 'This service was delisted',
              message: cannot == _CannotEdit.notYours
                  ? 'Only the student who runs a service can edit it.'
                  : 'A delisted service cannot be edited.',
            ),
          ),
        ],
      );
    }

    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final ServiceDraft d = _draft;
    final Map<ServiceField, String> problems = _shownProblems;
    final String? barLine = _barLine(problems);
    final double barHeight = FormSubmitBar.heightFor(context, line: barLine, failure: _failure);
    final String? reviewNote = _editing?.status == BusinessStatus.notApproved ? _editing?.reviewNote : null;

    /// The red sentence for [field], under it, or nothing.
    List<Widget> errorFor(ServiceField field) => <Widget>[
          if (problems[field] != null) ...<Widget>[
            const SizedBox(height: AppSpace.s8),
            ErrorLine(problems[field]!, key: Key('service-error-${field.name}')),
          ],
        ];

    /// One labelled box.
    List<Widget> box(
      ServiceField field,
      String label,
      TextEditingController controller,
      String placeholder, {
      int lines = 1,
      int maxLength = serviceShortFieldMaxLength,
    }) =>
        <Widget>[
          FormFieldLabel(label, required: true, key: _fieldKeys[field]),
          FormTextBox(
            key: Key('service-${field.name}'),
            controller: controller,
            placeholder: placeholder,
            lines: lines,
            maxLength: maxLength,
            capitalization: TextCapitalization.sentences,
            error: problems.containsKey(field),
            onChanged: (String text) => _change(switch (field) {
              ServiceField.name => d.copyWith(name: text),
              ServiceField.description => d.copyWith(description: text),
              ServiceField.price => d.copyWith(priceNote: text),
              ServiceField.hours => d.copyWith(hours: text),
              ServiceField.area => d.copyWith(area: text),
              ServiceField.category => d,
            }),
          ),
          ...errorFor(field),
        ];

    return GlassSchemeScope(
      scheme: GlassScheme.light,
      child: GlassScaffold(
        backgroundColor: AppColors.canvas,
        statusBarStyle: GlassStatusBarStyle.dark,
        edgeFade: false,
        bodyOverlays: <Widget>[
          Positioned.fill(
            child: ChromeBacking(
              topCover: PushedPage.headerBottom(context),
              bottomCover: safe.bottom + barHeight,
            ),
          ),
        ],
        appBar: LcmGlassHeader(
          title: _isEdit ? 'Edit service' : 'New service',
          leading: LcmGlassTextButton(
            key: const Key('service-cancel'),
            label: 'Cancel',
            onPressed: () => leavePage(context),
          ),
          // The same place as the listing form's delete button (SRS 3.2's "top right corner of the form").
          trailing: _isEdit
              ? LcmGlassIconButton(
                  key: const Key('service-delete'),
                  label: 'Delist service',
                  icon: AppIcons.delete,
                  onPressed: () => unawaited(_delist()),
                )
              : null,
        ),
        bottomBar: FormSubmitBar(
          height: barHeight,
          line: barLine,
          failure: _failure,
          label: _failure != null && _canRetry
              ? 'Try again'
              : _isEdit
                  ? 'Save changes'
                  : 'Send for review',
          onPost: _failure != null && !_canRetry ? null : _submit,
          keyPrefix: 'service',
        ),
        bottomBarHeight: barHeight,
        body: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          // The whole form is built even off screen (it is short), so a rejected field can always be scrolled to.
          scrollCacheExtent: const ScrollCacheExtent.pixels(3000),
          slivers: <Widget>[
            SliverPadding(
              padding: EdgeInsets.only(
                top: PushedPage.headerBottom(context) + AppMetrics.chromeFade,
                bottom: safe.bottom + barHeight + AppMetrics.chromeFade,
              ),
              sliver: SliverList.list(
                children: <Widget>[
                  if (reviewNote != null) ...<Widget>[
                    GroupedPanel(
                      key: const Key('service-review-note'),
                      label: 'Why it was not approved',
                      note: 'Fix it here and save: it goes back to college staff for review.',
                      children: <Widget>[Text(reviewNote, style: AppType.body)],
                    ),
                    const SizedBox(height: AppSpace.groupGap),
                  ] else if (!_isEdit) ...<Widget>[
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: AppSpace.gutter),
                      child: Text(
                        'College staff check every new service before it goes on the Service Hub. Students reach '
                        'you through LCM messages, so leave phone numbers out.',
                        key: Key('service-intro'),
                        style: AppType.footnote,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s16),
                  ],
                  GroupedPanel(
                    label: 'Your service',
                    children: <Widget>[
                      ...box(ServiceField.name, 'Name', _name, 'Fade Street', maxLength: serviceNameMaxLength),
                      const SizedBox(height: AppSpace.s16),
                      FormFieldLabel('Kind of service', required: true, key: _fieldKeys[ServiceField.category]),
                      InsetChipWrap(
                        children: <Widget>[
                          for (final BusinessCategory category in BusinessCategory.values)
                            InsetChip(
                              key: Key('service-category-${category.name}'),
                              label: category.label,
                              selected: d.category == category,
                              onTap: () {
                                playHaptic(ref, Haptic.selection);
                                _change(d.copyWith(category: category));
                              },
                            ),
                        ],
                      ),
                      ...errorFor(ServiceField.category),
                      const SizedBox(height: AppSpace.s16),
                      ...box(
                        ServiceField.description,
                        'What you do',
                        _description,
                        'Skin fades and beard line-ups in the dorm basement.',
                        lines: 4,
                        maxLength: serviceDescriptionMaxLength,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.groupGap),
                  GroupedPanel(
                    label: 'Price, hours and where',
                    note: 'Where: a campus spot or a neighborhood, never a home address.',
                    children: <Widget>[
                      ...box(ServiceField.price, 'Price', _price, r'$15 a cut'),
                      const SizedBox(height: AppSpace.s16),
                      ...box(ServiceField.hours, 'Hours', _hours, 'Sun–Thu 8–11 pm'),
                      const SizedBox(height: AppSpace.s16),
                      ...box(ServiceField.area, 'Where', _area, 'Dorm lobby, 150th St'),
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

/// Asks once more before deleting the student's own service [name] (SRS 3.4), saying plainly what Delete does, and
/// deletes it on Confirm ([onDelete] does the work and answers with an Outcome). Completes with true once it is done.
/// On a phone it is the app's confirm sheet; opened from the business dashboard's desktop layout, the same question
/// is a dialog.
///
/// The ONE delete confirmation for a service: Account's row and this form ask it through [showDelistSheet], and the
/// business dashboard asks it with its own call.
Future<bool> showDeleteServiceSheet(
  BuildContext context, {
  required String name,
  required int days,
  required FutureOr<Outcome> Function() onDelete,
  bool? asDialog,
}) =>
    showConfirmSheet(
      context,
      asDialog: asDialog,
      title: 'Delete $name?',
      message: deleteServiceWords(days),
      confirmLabel: 'Confirm',
      cancelLabel: 'Keep it',
      notDone: 'Not deleted',
      onConfirm: onDelete,
      confirmKey: const Key('service-delete-confirm'),
      cancelKey: const Key('service-delete-cancel'),
    );

/// Asks once more before deleting [b], and delists it on Confirm: it turns Unlisted, and is gone for good after its
/// 30 days. Completes with true once it is delisted. Used by the form's delete button and by Delete on the Account
/// page's row.
Future<bool> showDelistSheet(BuildContext context, WidgetRef ref, Business b) async {
  final int days = serviceBookmarkWindow.inDays;
  final bool delisted = await showDeleteServiceSheet(
    context,
    name: b.name,
    days: days,
    onDelete: () => ref.read(serviceWritesProvider).delist(b.id),
  );
  if (delisted && context.mounted) showLcmToast(context, message: deletedServiceWords(b.name, days));
  return delisted;
}
