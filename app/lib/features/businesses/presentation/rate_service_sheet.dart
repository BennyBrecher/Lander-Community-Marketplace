// "Rate this service": the sheet (on a laptop-width window, a dialog in the middle of the window) where a student
// gives a service its stars and, if they like, a few words (rules approved 2026-12-14).
//
// Five stars, said in words under them ("4 stars, Very good", as a rating reads everywhere); an optional text with a
// count toward 300 characters; Save. A student who rated the service already sees their stars and words filled in,
// and a line saying the new rating replaces the earlier one (one voice). Save stays grey until a star is chosen and
// the text fits, and, when changing a rating, until its stars or its words differ from the rating it replaces. What
// LCM says back lands in plain words: a refused rating ("You can rate a service once you and its owner have both
// written in a chat about it.") under the button, a refused entry under its own box, a failure with "Try again" and
// the entries kept.
//
// The sheet says who will see the rating, and promises only what is true: students see its stars and words, the
// writer's name is not shown with it, and college staff can see who wrote it. (The owner chatted with the writer, so
// the sheet never promises the owner cannot tell.)
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/outcome.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/dashboard/dashboard_sheets.dart';
import '../../../core/widgets/discard_changes.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/sheet_measure.dart';
import '../../../core/widgets/star_picker.dart';
import '../../auth/data/ratings.dart';
import '../data/service_ratings.dart';
import '../data/service_ratings_providers.dart';

/// The sentence under the sheet's title: who sees a rating, and the one promise about the writer's name.
const String rateWhoSeesWords =
    'Students see the stars and your words. Your name is not shown with them. College staff can see who wrote it.';

/// The line shown when the student rated the service before (one voice).
const String rateReplacesWords = 'This replaces your earlier rating of this service.';

/// What the stars line says before a star is chosen.
const String rateTapAStarWords = 'Pick a star: 1 is poor, 5 is excellent.';

/// Opens the sheet for the service [serviceId] called [serviceName]. [mine] is the student's earlier rating of it,
/// if any. Completes with true once a rating was saved, and false when the sheet was closed without saving. On a
/// laptop-width window it is a dialog, like the other desktop dialogs in the app.
Future<bool> showRateServiceSheet(
  BuildContext context, {
  required String serviceId,
  required String serviceName,
  ServiceRating? mine,
}) async {
  Widget sheet(BuildContext _) => RateServiceSheet(serviceId: serviceId, serviceName: serviceName, mine: mine);
  final bool? saved = isDesktopWidth(context)
      ? await showDeskDialog<bool>(context, builder: sheet)
      : await showLcmGlassSheet<bool>(
          context: context,
          // At its content's height, ending one margin under Cancel as the confirm sheets do.
          panelHeight: RateServiceSheet.fittedHeight(context, serviceName: serviceName, mine: mine),
          maxWidth: dashSheetMaxOuterWidth,
          // Up to its full height while the keyboard is up, so the box and the buttons have room above it.
          riseWithKeyboard: true,
          builder: sheet,
        );
  return saved ?? false;
}

/// The line under the box while nothing is wrong with what is typed.
const String rateEmptyIsFineWords = 'Leave it empty to give stars only.';

class RateServiceSheet extends ConsumerStatefulWidget {
  const RateServiceSheet({required this.serviceId, required this.serviceName, this.mine, super.key});

  final String serviceId;
  final String serviceName;
  final ServiceRating? mine;

  /// The sheet's title.
  static String titleFor(String serviceName, {required bool replaces}) =>
      replaces ? 'Change your rating of $serviceName' : 'Rate $serviceName';

  /// The height of the sheet's panel on a phone: its content's height, part by part, at this phone's width and text
  /// size ([SheetMeasure]), ending one margin under "Cancel" as the confirm sheets do. Its parts are those [build]
  /// lays out as it opens, with the student's earlier words in the box when they rated it before ([mine]).
  static double fittedHeight(BuildContext context, {required String serviceName, ServiceRating? mine}) {
    final bool replaces = mine != null;
    final SheetMeasure m =
        SheetMeasure(context, maxOuterWidth: dashSheetMaxOuterWidth, maxWordsWidth: dashSheetMaxWidth);
    final double count = m.widthOf('$ratingTextMax of $ratingTextMax', AppType.footnote);
    final double content = AppSpace.s20 +
        AppSpace.s16 +
        m.text(titleFor(serviceName, replaces: replaces), AppType.title3) +
        AppSpace.s8 +
        m.text(rateWhoSeesWords, AppType.subhead) +
        (replaces ? AppSpace.s8 + m.text(rateReplacesWords, AppType.subheadStrong) : 0) +
        AppSpace.s16 +
        m.label('Stars', required: true) +
        StarPicker.height +
        AppSpace.s4 +
        m.text(rateTapAStarWords, AppType.subhead) +
        AppSpace.s16 +
        m.label('Your words') +
        m.textBox(_linesFor(m, mine?.body)) +
        AppSpace.s4 +
        m.text(rateEmptyIsFineWords, AppType.footnote, width: m.width - AppSpace.s12 - count) +
        AppSpace.s16 +
        m.buttons +
        AppSpace.s24;
    return m.fittedHeight(content);
  }

  /// How many lines tall the box is before anything is typed.
  static const int _boxLines = 3;

  /// How many lines the box shows [words] in: at least [_boxLines], and at most the 3 more it grows by.
  static int _linesFor(SheetMeasure m, String? words) {
    if (words == null || words.isEmpty) return _boxLines;
    // The box's words run inside its 16-point margins and its 1-point outline.
    final double inside = m.width - 2 * AppSpace.s16 - 2;
    final int lines = (m.text(words, AppType.body, width: inside) / m.line(AppType.body)).ceil();
    return lines.clamp(_boxLines, _boxLines + 3);
  }

  @override
  ConsumerState<RateServiceSheet> createState() => _RateServiceSheetState();
}

class _RateServiceSheetState extends ConsumerState<RateServiceSheet> {
  late int? _stars = widget.mine?.stars;
  late final TextEditingController _text = TextEditingController(text: widget.mine?.body ?? '');

  /// Sentences LCM sent back about one entry ("stars", "body").
  Map<String, String> _entryProblems = const <String, String>{};

  /// A refusal or a failure, said under the button.
  String? _problem;

  /// False once LCM said no for good: trying again would only fail the same way.
  bool _canRetry = true;
  bool _waiting = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// "Cancel": with words typed that differ from what the box opened with, asks "Discard changes?" first, as the
  /// forms do (core/widgets/discard_changes.dart); stars alone close without a question.
  Future<void> _cancel() async {
    final bool typed = _text.text.trim() != (widget.mine?.body ?? '').trim();
    if (typed && !await askDiscardChanges(context)) return;
    if (mounted) Navigator.of(context).pop(false);
  }

  int get _length => ratingTextLength(_text.text);

  bool get _tooLong => _length > ratingTextMax;

  /// True once the sheet holds something other than the rating it opened with. A first rating always does; a
  /// "Change your rating" sheet does only after its stars or its words were changed, so Save cannot send the same
  /// rating back.
  bool get _changed {
    final ServiceRating? mine = widget.mine;
    return mine == null || _stars != mine.stars || tidyRatingText(_text.text) != tidyRatingText(mine.body);
  }

  bool get _ready => _stars != null && !_tooLong && !_waiting && _canRetry && _changed;

  Future<void> _save() async {
    final int? stars = _stars;
    if (stars == null || !_ready) return;
    setState(() {
      _waiting = true;
      _problem = null;
      _entryProblems = const <String, String>{};
    });
    final Outcome outcome = await ref
        .read(serviceRatingsApiProvider)
        .rate(widget.serviceId, stars: stars, body: tidyRatingText(_text.text));
    if (!mounted) return;
    switch (outcome) {
      case Succeeded():
        playHaptic(ref, Haptic.success);
        Navigator.of(context).pop(true);
        return;
      case Invalid(:final Map<String, String> problems):
        playHaptic(ref, Haptic.error);
        final bool known = problems.keys.any((String f) => f == ratingStarsField || f == ratingBodyField);
        setState(() {
          _entryProblems = problems;
          _problem = known ? null : problems.values.first;
        });
      case NotAllowed(:final String reason):
        playHaptic(ref, Haptic.error);
        setState(() {
          _problem = reason;
          _canRetry = false;
        });
      case final Failed failed:
        playHaptic(ref, Haptic.error);
        setState(() => _problem = failed.sentence('Not saved'));
    }
    if (mounted) setState(() => _waiting = false);
  }

  @override
  Widget build(BuildContext context) {
    final bool desktop = DashDesktop.of(context);
    final int? stars = _stars;
    final String? starsProblem = _entryProblems[ratingStarsField];
    final String? textProblem = _entryProblems[ratingBodyField] ?? (_tooLong ? ratingTextTooLongWords : null);
    final String? problem = _problem;
    return DashSheetBody(
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            RateServiceSheet.titleFor(widget.serviceName, replaces: widget.mine != null),
            key: const Key('rate-title'),
            style: AppType.title3,
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(rateWhoSeesWords, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
        if (widget.mine != null) ...<Widget>[
          const SizedBox(height: AppSpace.s8),
          Text(rateReplacesWords, key: const Key('rate-replaces'), style: AppType.subheadStrong),
        ],
        const SizedBox(height: AppSpace.s16),
        const FormFieldLabel('Stars', required: true),
        StarPicker(
          key: const Key('rate-stars'),
          stars: stars,
          words: starWords,
          keyPrefix: 'rate-star',
          size: desktop ? AppSpace.s32 : AppSpace.s40,
          onPick: (int n) {
            playHaptic(ref, Haptic.selection);
            setState(() {
              _stars = n;
              _entryProblems = const <String, String>{};
            });
          },
        ),
        const SizedBox(height: AppSpace.s4),
        Text(
          stars == null ? rateTapAStarWords : starsInWords(stars),
          key: const Key('rate-stars-words'),
          style: AppType.subhead,
        ),
        if (starsProblem != null) ...<Widget>[
          const SizedBox(height: AppSpace.s4),
          ErrorLine(starsProblem, key: const Key('rate-error-stars')),
        ],
        const SizedBox(height: AppSpace.s16),
        const FormFieldLabel('Your words'),
        // The box, its count and the two buttons stay in view together above the keyboard.
        DashKeepInView(
          key: const Key('rate-keep-in-view'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DashTextBox(
                key: const Key('rate-text'),
                controller: _text,
                placeholder: 'Optional. What was it like?',
                lines: RateServiceSheet._boxLines,
                // In a laptop's window, as tall as it can grow from the start: a box that grew would make the dialog
                // grow and re-centre, moving its title and stars with each new line.
                deskFullHeight: true,
                error: textProblem != null,
                onChanged: (_) => setState(() {
                  _entryProblems = const <String, String>{};
                  if (_canRetry) _problem = null;
                }),
              ),
              const SizedBox(height: AppSpace.s4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: textProblem != null
                        ? ErrorLine(textProblem, key: const Key('rate-error-text'))
                        : const Text(rateEmptyIsFineWords, key: Key('rate-text-note'), style: AppType.footnote),
                  ),
                  const SizedBox(width: AppSpace.s12),
                  // How much is typed, of how much may be. A screen reader hears it change.
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      '$_length of $ratingTextMax',
                      key: const Key('rate-count'),
                      style: AppType.footnote.copyWith(
                        color: _tooLong ? AppColors.danger : AppColors.inkSecondary,
                        fontWeight: _tooLong ? FontWeight.w600 : null,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s16),
              if (problem != null) ...<Widget>[
                if (desktop)
                  ErrorLine(problem, key: const Key('rate-problem'))
                else
                  Center(child: ErrorLine(problem, key: const Key('rate-problem'), centred: true)),
                const SizedBox(height: AppSpace.s12),
              ],
              DashSheetButtons(
                mainKey: const Key('rate-save'),
                label: _waiting ? 'Saving…' : (problem != null && _canRetry ? 'Try again' : 'Save'),
                onPressed: _ready ? () => unawaited(_save()) : null,
                cancelKey: const Key('rate-cancel'),
                onCancel: () => unawaited(_cancel()),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
