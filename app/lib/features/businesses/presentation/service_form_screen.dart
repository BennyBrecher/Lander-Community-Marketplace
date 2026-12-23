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
// UNLISTING (SRS 3.4, Delisting A Service): editing shows "Unlist service" top right, where the listing form has its
// delete button. It asks once more, in words that fit the service's state, then the service turns Unlisted. The one
// word for it everywhere is "Unlist": the row on Account, this form, the question and its button.
//
// EDITING WAITS FOR THE SERVICE. The service to edit is asked for when the form opens (serviceToEditProvider). The
// practice copy answers at once. The server build may have to fetch it first, and until it answers the page says
// "Loading your service…" under its bar: it must not say "This service was delisted" about one that has not arrived.
//
// THE BUTTON SENDS ONCE. Sending is asked of the server and takes a moment there; until it answers the button is
// greyed out and says "Sending…" (or "Saving…"), so a second press cannot send the service twice.
//
// IN THE STUDENTS' LAPTOP FRAME (core/router/student_frame.dart) the form is laid out like the listing form: the
// fields in a column at a width a form reads well at, and beside them a PREVIEW of the note as it will hang on the
// Service Hub (a small piece of the corkboard with the card pinned to it, filled in as the student types). The
// preview STAYS PUT while the fields scroll (BoardBeside), so it is beside whichever field is being typed in. The bar
// has Back (the phone's "Cancel") and, when editing, "Unlist service"; the foot has the sentence and the one main
// button, as wide as its words. The question before unlisting is a dialog there.
//
// Under every box of the laptop's form there is ONE LINE that is always there ([_FieldFoot]): the red sentence when
// the field is wrong, a standing hint otherwise (where to say a service is), and at its right end how much of the
// box's room is used ("12 of 40"), so a box never stops taking letters without saying why. Because the line is
// always there, a sentence coming or going moves nothing under it.
//
// A CHANGE READS THE DRAFT AS IT IS NOW. Each box's change is built from the draft held at that moment, never from
// the one the page was last drawn with: two changes before the next redraw (type in one box, Tab, type in the next)
// used to lose the first, and the box then showed words the form did not have.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/outcome.dart';
import '../../../core/glass/glass.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/chrome_backing.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/corkboard/board_desk.dart';
import '../../../core/widgets/corkboard/cork_painters.dart';
import '../../../core/widgets/corkboard/paper_sheet.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/discard_changes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/keep_in_view.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/toast.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import '../data/business.dart';
import '../data/businesses_providers.dart';
import '../data/my_business_words.dart';
import '../data/server_services.dart';
import '../data/service_draft.dart';
import '../data/service_writes.dart';
import 'board_layout.dart';
import 'business_card.dart';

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

  /// What the form opened with: empty for a new service, the service for an edit (once it has arrived). The form is
  /// changed while [_draft] differs from it, and leaving it then asks first (discard_changes.dart).
  ServiceDraft _start = const ServiceDraft();

  /// The service being edited, read once when the form opens. Null for a new service.
  Business? _editing;

  /// Set when the service asked for may not be edited here (another student's, or delisted).
  _CannotEdit? _cannotEdit;

  /// True while the service to edit has not answered yet: the page says it is loading, and shows no form.
  bool _loading = false;

  /// True once the button was pressed with something wrong: from then on each wrong field shows its sentence.
  bool _tried = false;

  /// Sentences the pretend server sent back for fields (an Invalid outcome). Cleared by the next change.
  Map<ServiceField, String> _serverProblems = const <ServiceField, String>{};

  /// The red sentence above the button after a request did not go through, or null.
  String? _failure;

  /// False when the failure was "not allowed": pressing again would fail the same way.
  bool _canRetry = true;

  /// True from the press that sends the service until the answer comes: the button is greyed out meanwhile, so a
  /// second press cannot send it twice.
  bool _sending = false;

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
    // The service to edit is asked for (serviceToEditProvider): the practice copy answers at once; the server build
    // may have to fetch it first (a student's own service that is not on the hub, or an edit address opened before
    // anything else). Until it answers the page says it is loading; it never says "delisted" about a service that
    // has simply not arrived yet.
    _loading = true;
    // Listened to while the form waits, so the fetch is not thrown away half way (nothing else may be watching it).
    final ProviderSubscription<Future<Business?>> waiting =
        ref.listenManual<Future<Business?>>(serviceToEditProvider(id).future, (_, _) {});
    unawaited(
      waiting.read().then(_startEditing, onError: (Object _) => _startEditing(null)).whenComplete(waiting.close),
    );
  }

  /// The service to edit has answered: [b], or null when it is not there for this student. Fills the form in, or
  /// says why it cannot be edited.
  void _startEditing(Business? b) {
    if (!mounted) return;
    setState(() {
      _loading = false;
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
      _start = _draft;
      _name.text = _draft.name;
      _description.text = _draft.description;
      _price.text = _draft.priceNote;
      _hours.text = _draft.hours;
      _area.text = _draft.area;
    });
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

  Future<void> _submit() async {
    if (_sending) return;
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
    setState(() => _sending = true);
    final Outcome outcome;
    try {
      outcome = await (editing == null ? writes.create(_draft) : writes.saveEdit(editing.id, _draft));
    } finally {
      // Whatever the answer (or none at all), the button works again.
      if (mounted) setState(() => _sending = false);
    }
    if (!mounted) return;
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
          // In a laptop-width window no page has a tab bar: the toast sits low, as the dashboards' do.
          bottomGap: isDesktopWidth(context) ? toastGapWithoutTabBar : null,
        );
        // Saved: the form goes without asking.
        AsksBeforeDiscarding.release(context);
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

  /// "Unlist service" (edit only). SRS 3.4: it turns the service Unlisted, after one more question.
  Future<void> _delist() async {
    final Business? editing = _editing;
    if (editing == null) return;
    playHaptic(ref, Haptic.selection);
    final bool delisted = await showDelistSheet(context, ref, editing);
    if (!delisted || !mounted) return;
    AsksBeforeDiscarding.release(context);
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
    if (_editing != null && _draft == _start) return nothingChangedYetWords;
    return switch (_editing?.status) {
      null => 'Ready to send. College staff review it before it goes on the Service Hub.',
      BusinessStatus.available => 'Ready to save. The Service Hub, search and bookmarks change at once.',
      BusinessStatus.notApproved => 'Ready to send back for review.',
      _ => 'Ready to save. It stays in the review queue.',
    };
  }

  /// The page, which asks before it is left while the form is changed.
  @override
  Widget build(BuildContext context) => AsksBeforeDiscarding(changed: _draft != _start, child: _page(context));

  Widget _page(BuildContext context) {
    if (_loading) {
      // A calm line under the page's own bar, on a phone and in the laptop's frame alike (there at the form's width,
      // so the bar does not move when the form arrives).
      return PushedPage(
        title: 'Edit service',
        deskWidth: _deskWidth,
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter, vertical: AppSpace.s24),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  'Loading your service…',
                  key: const Key('service-loading'),
                  style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                ),
              ),
            ),
          ),
        ],
      );
    }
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
              title: cannot == _CannotEdit.notYours ? 'Not your service' : 'This service was unlisted',
              message: cannot == _CannotEdit.notYours
                  ? 'Only the student who runs a service can edit it.'
                  : 'An unlisted service cannot be edited.',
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

    // The laptop's layout (see the top of this file).
    final bool desk = StudentDesk.of(context);

    /// What goes under [field]. On a phone: its red sentence, or nothing. In the laptop's form: the one line that is
    /// always there, with the red sentence, or [hint], and (with [max]) how much of the box's room is used.
    List<Widget> errorFor(ServiceField field, {String? hint, int? max}) {
      if (!desk) {
        return <Widget>[
          if (problems[field] != null) ...<Widget>[
            const SizedBox(height: AppSpace.s8),
            ErrorLine(problems[field]!, key: Key('service-error-${field.name}')),
          ],
        ];
      }
      final int typed = switch (field) {
        ServiceField.name => d.name,
        ServiceField.description => d.description,
        ServiceField.price => d.priceNote,
        ServiceField.hours => d.hours,
        ServiceField.area => d.area,
        ServiceField.category => '',
      }
          .characters
          .length;
      return <Widget>[
        _FieldFoot(
          field: field,
          problem: problems[field],
          hint: hint,
          typed: typed,
          // A long box always says how full it is; a short one only as it nears its end.
          max: max != null && (max != serviceShortFieldMaxLength || typed >= max - _FieldFoot.nearEnd) ? max : null,
        ),
      ];
    }

    /// [typed] (a box) and the line under it; on a laptop, marked as a box with what belongs under it ([KeepInView]), so Tab to
    /// the box brings the line into view too (core/widgets/student_desk.dart). The phone's is unchanged.
    List<Widget> deskKept(Widget typed, List<Widget> under) => desk
        ? <Widget>[
            KeepInView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[typed, ...under],
              ),
            ),
          ]
        : <Widget>[typed, ...under];

    /// One labelled box.
    List<Widget> box(
      ServiceField field,
      String label,
      TextEditingController controller,
      String placeholder, {
      int lines = 1,
      int maxLength = serviceShortFieldMaxLength,
      String? hint,
    }) =>
        <Widget>[
          FormFieldLabel(label, required: true, key: _fieldKeys[field]),
          ...deskKept(
            FormTextBox(
              key: Key('service-${field.name}'),
              controller: controller,
              placeholder: placeholder,
              lines: lines,
              maxLength: maxLength,
              capitalization: TextCapitalization.sentences,
              error: problems.containsKey(field),
              // From the draft as it is NOW (see the top of this file), not from the one this build drew.
              onChanged: (String text) => _change(switch (field) {
                ServiceField.name => _draft.copyWith(name: text),
                ServiceField.description => _draft.copyWith(description: text),
                ServiceField.price => _draft.copyWith(priceNote: text),
                ServiceField.hours => _draft.copyWith(hours: text),
                ServiceField.area => _draft.copyWith(area: text),
                ServiceField.category => _draft,
              }),
            ),
            errorFor(field, hint: hint, max: maxLength),
          ),
        ];

    // The sentence at the top of a new service's form (the laptop sets it across both of its columns).
    final List<Widget> intro = <Widget>[
      if (reviewNote == null && !_isEdit) ...<Widget>[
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
    ];
    // The form's panels, the same in both layouts.
    final List<Widget> fields = <Widget>[
      if (reviewNote != null) ...<Widget>[
        GroupedPanel(
          key: const Key('service-review-note'),
          label: 'Why it was not approved',
          note: 'Fix it here and save: it goes back to college staff for review.',
          children: <Widget>[Text(reviewNote, style: AppType.body)],
        ),
        const SizedBox(height: AppSpace.groupGap),
      ],
      GroupedPanel(
        label: 'Your service',
        children: <Widget>[
          ...box(ServiceField.name, 'Name', _name, 'Fade Street', maxLength: serviceNameMaxLength),
          const SizedBox(height: AppSpace.s16),
          FormFieldLabel('Kind of service', required: true, key: _fieldKeys[ServiceField.category]),
          InsetChipWrap(
            children: <Widget>[
              for (final BusinessCategory category in ref.watch(serviceCategoriesProvider))
                InsetChip(
                  key: Key('service-category-${category.name}'),
                  label: category.label,
                  selected: d.category == category,
                  oneOf: true,
                  onTap: () {
                    playHaptic(ref, Haptic.selection);
                    _change(_draft.copyWith(category: category));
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
        // The laptop says it once, on the line under Where, where the red sentence about the same thing takes its
        // place; the phone keeps it under the panel.
        note: desk ? null : 'Where: a campus spot or a neighborhood, never a home address.',
        children: <Widget>[
          ...box(ServiceField.price, 'Price', _price, r'$15 a cut'),
          const SizedBox(height: AppSpace.s16),
          ...box(ServiceField.hours, 'Hours', _hours, 'Sun–Thu 8–11 pm'),
          const SizedBox(height: AppSpace.s16),
          ...box(ServiceField.area, 'Where', _area, 'Dorm lobby, 150th St', hint: whereHintWords),
        ],
      ),
    ];

    final FormSubmitBar submitBar = FormSubmitBar(
      height: barHeight,
      line: barLine,
      failure: _failure,
      label: _sending
          ? (_isEdit ? 'Saving…' : 'Sending…')
          : _failure != null && _canRetry
              ? 'Try again'
              : _isEdit
                  ? 'Save changes'
                  : 'Send for review',
      // Greyed out while the service is being sent (a second press must not send it twice), and after "not allowed".
      onPost: _sending || (_failure != null && !_canRetry) ? null : () => unawaited(_submit()),
      keyPrefix: 'service',
    );

    if (desk) {
      final Account? me = ref.watch(currentAccountProvider);
      return StudentDeskPage(
        title: _isEdit ? 'Edit service' : 'New service',
        // The back control is the phone's "Cancel": it leaves the form.
        lead: DeskIconButton(
          key: const Key('service-cancel'),
          icon: AppIcons.back,
          label: 'Cancel',
          size: AppDesk.control,
          onTap: () => leavePage(context),
        ),
        actions: <Widget>[
          if (_isEdit)
            DeskButton(
              key: const Key('service-delete'),
              label: 'Unlist service',
              icon: AppIcons.delete,
              colour: AppColors.danger,
              onTap: () => unawaited(_delist()),
            ),
        ],
        maxWidth: _deskWidth,
        foot: submitBar,
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              // The panels set themselves in by 16; 4 more makes the page's 20.
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter - AppSpace.chromeInset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  ...intro,
                  // The preview stays put beside the fields while they scroll, just under the bar's soft edge.
                  BoardBeside(
                    sideWidth: _deskPreviewWidth,
                    restAt: AppMetrics.chromeFade,
                    main: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: fields,
                    ),
                    side: GroupedPanel(
                      label: 'Preview',
                      note: 'How your card looks on the Service Hub.',
                      children: <Widget>[
                        ServiceNotePreview(draft: d, ownerLine: me == null ? '' : _ownerLineFor(me)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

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
                  label: 'Unlist service',
                  icon: AppIcons.delete,
                  onPressed: () => unawaited(_delist()),
                )
              : null,
        ),
        bottomBar: submitBar,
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
              sliver: SliverList.list(children: <Widget>[...intro, ...fields]),
            ),
          ],
        ),
      ),
    );
  }

  /// The laptop's two columns together: the fields at a width a form reads well at, and the preview beside them (the
  /// listing form's sizes).
  static const double _deskPreviewWidth = 360;
  static const double _deskWidth = AppDesk.readingWidth + _deskPreviewWidth + 2 * AppSpace.gutter;

  /// The standing hint on the line under Where in the laptop's form.
  static const String whereHintWords = 'A campus spot or a neighborhood, never a home address.';

  /// "Ari Tennenbaum · '27": the line a card ends with, for the student filling the form in.
  static String _ownerLineFor(Account me) {
    final int? year = me.classYear;
    return year == null ? me.displayName : "${me.displayName} · '${year % 100}";
  }
}

/// The laptop form's preview: the card as it will hang on the Service Hub, on a small piece of the corkboard, filled
/// in from [draft] as the student types. A part not typed yet shows in grey what goes there. For looking at only: a
/// screen reader reads the form itself.
class ServiceNotePreview extends StatelessWidget {
  const ServiceNotePreview({required this.draft, required this.ownerLine, super.key});

  final ServiceDraft draft;

  /// "Ari Tennenbaum · '27".
  final String ownerLine;

  @override
  Widget build(BuildContext context) {
    final ServiceDraft d = draft;
    final BusinessCategory? category = d.category;
    final Color quiet = AppColors.inkTertiary;
    // The words typed, or in grey what goes there.
    Widget words(String typed, String instead, TextStyle style, int maxLines) => typed.trim().isEmpty
        ? Text(instead, maxLines: 1, overflow: TextOverflow.ellipsis, style: style.copyWith(color: quiet))
        : WholeWordText(typed.trim(), style: style, maxLines: maxLines);

    return ExcludeSemantics(
      child: CorkSwatch(
        // The card grows with its words, as on the board.
        paper: PaperSheet(
          key: const Key('service-preview'),
          colour: AppBoard.paperWhite,
          tilt: degreesToRadians(-0.8),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              BusinessPaperCard.sidePadding,
              BoardMetrics.clearBand,
              BusinessPaperCard.sidePadding,
              BusinessPaperCard.sidePadding,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (category != null)
                  CategoryEmblem(category: category, size: 32, iconSize: 18)
                else
                  const SizedBox.square(
                    dimension: 32,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(color: AppColors.emblemFill, shape: CircleBorder()),
                      child: Icon(AppIcons.services, size: 18, color: AppColors.brandBlue),
                    ),
                  ),
                const SizedBox(height: AppSpace.s8),
                words(d.name, 'Your service', BusinessPaperCard.nameStyle, BusinessPaperCard.nameMaxLines),
                const SizedBox(height: AppSpace.s4),
                words(d.description, 'What you do', AppType.footnote, BusinessPaperCard.descriptionMaxLines),
                const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                const DottedRule(),
                const SizedBox(height: AppSpace.s8 + AppSpace.s2),
                words(d.priceNote, 'Price', BusinessPaperCard.priceStyle, BusinessPaperCard.priceMaxLines),
                const SizedBox(height: AppSpace.s2),
                words(d.hours, 'Hours', AppType.caption, BusinessPaperCard.hoursMaxLines),
                const SizedBox(height: AppSpace.s16),
                Text(ownerLine, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.caption),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What unlisting a service does, said before it is done, in words that fit where the service stands: one that is
/// on the Service Hub comes off it and stays in bookmarks for its days; one that never got there (still waiting for
/// review, or not approved) has no hub to leave and nobody who bookmarked it. [days] is how long an unlisted service
/// is kept before it is deleted for good.
String unlistServiceWords(BusinessStatus status, int days) => switch (status) {
      BusinessStatus.available =>
        'It comes off the Service Hub and out of search now. Students who bookmarked it can still open it for '
            '${plural(days, 'more day')}. After that it is deleted for good. You cannot put it\u00A0back.',
      BusinessStatus.waiting =>
        'College staff have not reviewed it yet, so it is not on the Service Hub. Once unlisted it leaves the review '
            'queue, and it is deleted for good in ${plural(days, 'day')}. You cannot put it\u00A0back.',
      BusinessStatus.notApproved || BusinessStatus.unlisted =>
        'It is not on the Service Hub. Once unlisted it cannot be edited or sent for review again, and it is deleted '
            'for good in ${plural(days, 'day')}. You cannot put it\u00A0back.',
    };

/// Asks once more before unlisting the student's own service [name] (SRS 3.4), saying plainly what "Unlist" does to
/// a service in [status] ([unlistServiceWords]), and unlists it on the button that says so ([onDelete] does the work
/// and answers with an Outcome). Completes with true once it is done. On a phone it is the app's confirm sheet;
/// opened from the business dashboard's desktop layout, the same question is a dialog.
///
/// The ONE question before a service is unlisted: Account's row and this form ask it through [showDelistSheet], and
/// the business dashboard asks it with its own call.
Future<bool> showDeleteServiceSheet(
  BuildContext context, {
  required String name,
  required BusinessStatus status,
  required int days,
  required FutureOr<Outcome> Function() onDelete,
  bool? asDialog,
}) =>
    showConfirmSheet(
      context,
      asDialog: asDialog,
      title: 'Unlist $name?',
      message: unlistServiceWords(status, days),
      confirmLabel: 'Unlist',
      cancelLabel: 'Keep it',
      notDone: 'Not unlisted',
      onConfirm: onDelete,
      confirmKey: const Key('service-delete-confirm'),
      cancelKey: const Key('service-delete-cancel'),
    );

/// Asks once more before unlisting [b], and unlists it on "Unlist": it turns Unlisted, and is gone for good after its
/// 30 days. Completes with true once it is unlisted. Used by the form's "Unlist service" and by Unlist on the Account
/// page's row.
Future<bool> showDelistSheet(BuildContext context, WidgetRef ref, Business b) async {
  final int days = serviceBookmarkWindow.inDays;
  // In a laptop-width window the question is a dialog in the middle of it, and the toast sits low (the pages it is
  // asked from have no tab bar).
  final bool laptop = isDesktopWidth(context);
  final bool delisted = await showDeleteServiceSheet(
    context,
    name: b.name,
    status: b.status,
    days: days,
    onDelete: () => ref.read(serviceWritesProvider).delist(b.id),
    asDialog: laptop,
  );
  if (delisted && context.mounted) {
    showLcmToast(
      context,
      message: deletedServiceWords(b.name, days),
      bottomGap: laptop ? toastGapWithoutTabBar : null,
    );
  }
  return delisted;
}

/// The one line under a box (or under the chips) of the laptop's form: the red sentence when the field is wrong,
/// else a standing [hint] when it has one; and at its right end, with [max], how much of the box's room is used.
/// It is always a line tall, whatever it holds, so a sentence that comes or goes moves nothing under it.
class _FieldFoot extends StatelessWidget {
  const _FieldFoot({required this.field, required this.problem, required this.hint, required this.typed, this.max});

  final ServiceField field;
  final String? problem;
  final String? hint;

  /// How many characters the box holds, and the most it takes (null shows no count).
  final int typed;
  final int? max;

  /// A short box starts to show its count this many characters before it is full.
  static const int nearEnd = 10;

  /// The room between the box and the line.
  static const double gap = AppSpace.s4 + AppSpace.s2;

  @override
  Widget build(BuildContext context) {
    final String? problem = this.problem;
    final String? hint = this.hint;
    final int? max = this.max;
    final double line = MediaQuery.textScalerOf(context).scale(AppType.footnote.fontSize!) * AppType.footnote.height!;
    final bool full = max != null && typed >= max;
    return Padding(
      padding: const EdgeInsets.only(top: gap),
      child: ConstrainedBox(
        key: Key('service-foot-${field.name}'),
        constraints: BoxConstraints(minHeight: line),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: problem != null
                  ? ErrorLine(problem, key: Key('service-error-${field.name}'))
                  : hint != null
                      ? Text(hint, key: Key('service-hint-${field.name}'), style: AppType.footnote)
                      : const SizedBox.shrink(),
            ),
            if (max != null) ...<Widget>[
              const SizedBox(width: AppSpace.s12),
              // How much is typed, of how much may be. A screen reader hears it change.
              Semantics(
                liveRegion: true,
                child: Text(
                  '$typed of $max',
                  key: Key('service-count-${field.name}'),
                  // Full: the count stands out, so the box that has stopped taking letters says why.
                  style: AppType.footnote.copyWith(
                    color: full ? AppColors.ink : AppColors.inkSecondary,
                    fontWeight: full ? FontWeight.w600 : null,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
