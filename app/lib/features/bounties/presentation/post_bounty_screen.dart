// The Looking For form: a full page over the tabs, opened by "Post what you're looking for" on the Bounty Board or on
// the Account page (SRS 3.7, Post A Bounty: "a popup form onscreen with the required fields to enter to create his
// LFL"), and by Edit on one of the student's own requests (SRS 4.1.4). Spec 4.7's form shape, with the request's own
// fields: what they are looking for, item or service, the details, and the most they would pay.
//
// FORM FEEDBACK (SRS 4.1.1): every field says "Required" before anything is pressed; pressing Confirm with something
// wrong sends nothing, gives each wrong field a red outline and one sentence, and keeps everything typed.
//
// THE SUGGESTIONS STEP (SRS 2.2: "before allowing them to confirm their LFL draft to post after pressing the confirm
// checkmark we can show them the top 5 items/services already in our database that they may have missed"): pressing
// Confirm on a new request first looks for up to five items and services that may already be it. If there are any, a
// sheet shows them, each one opens its page, and "Post anyway" posts the request; with none, it is posted at once.
// This page knows neither listings nor services: the router hands it two finders, one from each world.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/demo/outcome.dart';
import '../../../core/glass/glass.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/chrome_backing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/session.dart';
import '../data/bounties_providers.dart';
import '../data/bounty.dart';
import '../data/bounty_draft.dart';
import '../data/bounty_suggestions.dart';
import '../data/bounty_writes.dart';
import 'suggestions_sheet.dart';

/// What a toast says once a request is posted (SRS 4.1.1, request feedback: confirm success).
const String bountyPostedWords = 'Posted. Your request is on the Bounty Board.';

class PostBountyScreen extends ConsumerStatefulWidget {
  const PostBountyScreen({this.editingId, this.findItems, this.findServices, super.key});

  /// The id of the request being edited, or null for a new one.
  final String? editingId;

  /// The two finders for the suggestions step, handed in by the router (one from each world). Left out, a new
  /// request is posted without suggestions.
  final SuggestionFinder? findItems;
  final SuggestionFinder? findServices;

  @override
  ConsumerState<PostBountyScreen> createState() => _PostBountyScreenState();
}

/// Why the form refuses to open for editing.
enum _CannotEdit { notYours, closed }

class _PostBountyScreenState extends ConsumerState<PostBountyScreen> {
  BountyDraft _draft = const BountyDraft();
  Bounty? _editing;
  _CannotEdit? _cannotEdit;

  /// True once Confirm was pressed with something wrong: from then on each wrong field shows its sentence.
  bool _tried = false;

  /// Sentences the pretend server sent back for fields (an Invalid outcome). Cleared by the next change.
  Map<BountyField, String> _serverProblems = const <BountyField, String>{};

  /// The red sentence above the button after a request did not go through, or null.
  String? _failure;
  bool _canRetry = true;

  final TextEditingController _title = TextEditingController();
  final TextEditingController _details = TextEditingController();
  final TextEditingController _budget = TextEditingController();

  final Map<BountyField, GlobalKey> _fieldKeys = <BountyField, GlobalKey>{
    for (final BountyField field in BountyField.values) field: GlobalKey(debugLabel: 'bounty-${field.name}'),
  };

  @override
  void initState() {
    super.initState();
    final String? id = widget.editingId;
    if (id == null) return;
    final Bounty? b = ref.read(bountyByIdProvider(id));
    if (b == null || b.ownerId != ref.read(currentAccountProvider)?.id) {
      _cannotEdit = _CannotEdit.notYours;
      return;
    }
    if (!b.isOpen) {
      _cannotEdit = _CannotEdit.closed;
      return;
    }
    _editing = b;
    _draft = BountyDraft.fromBounty(b);
    _title.text = _draft.title;
    _details.text = _draft.details;
    _budget.text = _draft.budget;
  }

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    _budget.dispose();
    super.dispose();
  }

  bool get _isEdit => _editing != null;

  void _change(BountyDraft next) => setState(() {
        _draft = next;
        _serverProblems = const <BountyField, String>{};
      });

  Map<BountyField, String> get _shownProblems => <BountyField, String>{
        if (_tried) ..._draft.problems(),
        ..._serverProblems,
      };

  void _scrollTo(BountyField field) {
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

  /// Confirm: check the form; for a new request, look for things already on LCM first; then post (or save).
  Future<void> _confirm() async {
    final Map<BountyField, String> problems = _draft.problems();
    if (problems.isNotEmpty) {
      playHaptic(ref, Haptic.error);
      setState(() {
        _tried = true;
        _failure = null;
      });
      _scrollTo(problems.keys.first);
      return;
    }
    final Bounty? editing = _editing;
    if (editing != null) {
      _send(ref.read(bountyWritesProvider).saveEdit(editing.id, _draft));
      return;
    }
    final List<KindedSuggestion> found = _suggestions();
    if (found.isNotEmpty) {
      playHaptic(ref, Haptic.selection);
      FocusScope.of(context).unfocus();
      final SuggestionChoice? choice = await showSuggestionsSheet(context, suggestions: found);
      if (!mounted) return;
      switch (choice) {
        case SuggestionChoice(postAnyway: true):
          break; // on to posting
        case SuggestionChoice(:final String route):
          // Open what was suggested; the form keeps everything typed for when the student comes back.
          unawaited(context.push(route));
          return;
        case null:
          return; // "Keep editing"
      }
    }
    _send(ref.read(bountyWritesProvider).post(_draft));
  }

  /// The things already on LCM that may answer this request: words from what they need and the details.
  List<KindedSuggestion> _suggestions() {
    final List<String> words = suggestionWords('${_draft.title} ${_draft.details}');
    final SuggestionFinder? items = widget.findItems;
    final SuggestionFinder? services = widget.findServices;
    return topSuggestions(
      items: items == null ? const <MatchSuggestion>[] : items(ref, words),
      services: services == null ? const <MatchSuggestion>[] : services(ref, words),
      kind: _draft.kind,
    );
  }

  void _send(Outcome outcome) {
    switch (outcome) {
      case Succeeded():
        playHaptic(ref, Haptic.success);
        showLcmToast(
          context,
          message: _isEdit ? 'Saved. The note on the Bounty Board shows the change.' : bountyPostedWords,
        );
        leavePage(context);
      case Invalid(:final Map<String, String> problems):
        playHaptic(ref, Haptic.error);
        final Map<BountyField, String> byField = <BountyField, String>{
          for (final BountyField field in BountyField.values)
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
          _failure = failed.sentence(_isEdit ? 'Not saved' : 'Not posted');
          _canRetry = true;
        });
    }
  }

  String? _barLine(Map<BountyField, String> problems) {
    if (_failure != null) return null;
    if (_tried && problems.isNotEmpty) {
      final int n = problems.length;
      return 'Fix the ${n == 1 ? 'field' : '$n fields'} marked in red. Everything else you typed is kept.';
    }
    if (_draft.problems().isNotEmpty) return _draft.missingSentence();
    return _isEdit
        ? 'Ready to save. The note on the Bounty Board changes at once.'
        : 'Ready. First LCM checks whether something already listed is what you need.';
  }

  @override
  Widget build(BuildContext context) {
    final _CannotEdit? cannot = _cannotEdit;
    if (cannot != null) {
      // SRS 5.2: only the student who posted a request may change it.
      return PushedPage(
        title: 'Edit request',
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: EmptyState(
              key: const Key('bounty-not-yours'),
              icon: AppIcons.edit,
              title: cannot == _CannotEdit.notYours ? 'Not your request' : 'This request is closed',
              message: cannot == _CannotEdit.notYours
                  ? 'Only the student who posted a request can edit it.'
                  : 'A settled or taken-down request cannot be edited.',
            ),
          ),
        ],
      );
    }

    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final BountyDraft d = _draft;
    final Map<BountyField, String> problems = _shownProblems;
    final String? barLine = _barLine(problems);
    final double barHeight = FormSubmitBar.heightFor(context, line: barLine, failure: _failure);

    List<Widget> errorFor(BountyField field) => <Widget>[
          if (problems[field] != null) ...<Widget>[
            const SizedBox(height: AppSpace.s8),
            ErrorLine(problems[field]!, key: Key('bounty-error-${field.name}')),
          ],
        ];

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
          title: _isEdit ? 'Edit request' : 'Looking for',
          leading: LcmGlassTextButton(
            key: const Key('bounty-cancel'),
            label: 'Cancel',
            onPressed: () => leavePage(context),
          ),
        ),
        bottomBar: FormSubmitBar(
          height: barHeight,
          line: barLine,
          failure: _failure,
          label: _failure != null && _canRetry
              ? 'Try again'
              : _isEdit
                  ? 'Save changes'
                  : 'Confirm',
          onPost: _failure != null && !_canRetry ? null : () => unawaited(_confirm()),
          keyPrefix: 'bounty',
        ),
        bottomBarHeight: barHeight,
        body: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          scrollCacheExtent: const ScrollCacheExtent.pixels(3000),
          slivers: <Widget>[
            SliverPadding(
              padding: EdgeInsets.only(
                top: PushedPage.headerBottom(context) + AppMetrics.chromeFade,
                bottom: safe.bottom + barHeight + AppMetrics.chromeFade,
              ),
              sliver: SliverList.list(
                children: <Widget>[
                  if (!_isEdit) ...<Widget>[
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: AppSpace.gutter),
                      child: Text(
                        'Your request goes on the Bounty Board as a note. Students who can help claim it and message '
                        'you. Students reach you through LCM messages, so leave phone numbers out.',
                        key: Key('bounty-intro'),
                        style: AppType.footnote,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s16),
                  ],
                  GroupedPanel(
                    label: 'What you need',
                    children: <Widget>[
                      FormFieldLabel('What are you looking for?', required: true, key: _fieldKeys[BountyField.title]),
                      FormTextBox(
                        key: const Key('bounty-title'),
                        controller: _title,
                        placeholder: 'Mini fridge for my dorm room',
                        maxLength: bountyTitleMaxLength,
                        capitalization: TextCapitalization.sentences,
                        error: problems.containsKey(BountyField.title),
                        onChanged: (String text) => _change(d.copyWith(title: text)),
                      ),
                      ...errorFor(BountyField.title),
                      const SizedBox(height: AppSpace.s16),
                      FormFieldLabel('An item or a service?', required: true, key: _fieldKeys[BountyField.kind]),
                      InsetChipWrap(
                        children: <Widget>[
                          for (final BountyKind kind in BountyKind.values)
                            InsetChip(
                              key: Key('bounty-kind-${kind.name}'),
                              label: kind.label,
                              selected: d.kind == kind,
                              onTap: () {
                                playHaptic(ref, Haptic.selection);
                                _change(d.copyWith(kind: kind));
                              },
                            ),
                        ],
                      ),
                      ...errorFor(BountyField.kind),
                      const SizedBox(height: AppSpace.s16),
                      FormFieldLabel('Details', required: true, key: _fieldKeys[BountyField.details]),
                      FormTextBox(
                        key: const Key('bounty-details'),
                        controller: _details,
                        placeholder: 'Size, edition, when you need it.',
                        lines: 4,
                        maxLength: bountyDetailsMaxLength,
                        capitalization: TextCapitalization.sentences,
                        error: problems.containsKey(BountyField.details),
                        onChanged: (String text) => _change(d.copyWith(details: text)),
                      ),
                      ...errorFor(BountyField.details),
                    ],
                  ),
                  const SizedBox(height: AppSpace.groupGap),
                  GroupedPanel(
                    label: "What you'd pay",
                    note: r'Whole dollars. $0 is fine if you hope to get it free or swap.',
                    children: <Widget>[
                      FormFieldLabel("The most you'd pay", required: true, key: _fieldKeys[BountyField.budget]),
                      FormTextBox(
                        key: const Key('bounty-budget'),
                        controller: _budget,
                        placeholder: '40',
                        prefix: r'$',
                        keyboard: TextInputType.number,
                        formatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(5),
                        ],
                        error: problems.containsKey(BountyField.budget),
                        onChanged: (String text) => _change(d.copyWith(budget: text)),
                      ),
                      ...errorFor(BountyField.budget),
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
