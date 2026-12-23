// "Rate <seller>": the sheet (on a laptop-width window, a dialog in the middle of the window) where the buyer of a
// listing gives its seller stars and, if they like, a few words (rules approved by Benny). It is opened from the
// buyer's banner in their chat about the listing, and on the listing's own page.
//
// It is laid out like the service's rating sheet (features/businesses/presentation/rate_service_sheet.dart), with
// the same star picker, box, count and buttons, so the two read alike. What differs is the promise: a rating of a
// seller is a rating of a person, and the seller sees it and knows who gave it, so the sheet says so plainly. When
// the buyer rated this seller before (for anything), the new rating replaces that one (one voice), and it says so.
// It imports no listing: the chat page, which may not reach listings, opens it too.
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
import '../data/ratings.dart';
import '../data/seller_ratings.dart';

/// The sentence under the sheet's title: who sees the rating, and that the seller knows it is from the buyer.
String rateSellerWhoSeesWords(String seller) =>
    '$seller will see your stars and words, and will know they are from you. College staff can see them\u00A0too.';

/// The line shown when the buyer rated this seller before (one voice).
String rateSellerReplacesWords(String seller) => 'This replaces your earlier rating of $seller.';

/// What the stars line says before a star is chosen, and under the box while nothing is wrong (the service sheet's
/// words).
const String rateSellerTapAStarWords = 'Pick a star: 1 is poor, 5 is excellent.';
const String rateSellerEmptyIsFineWords = 'Leave it empty to give stars only.';

/// Opens the sheet for the seller of the listing [listingId], called [sellerName]. [mine] is the buyer's earlier
/// rating of that seller, if any. Completes with true once a rating was saved, false when it was closed without.
Future<bool> showRateSellerSheet(
  BuildContext context, {
  required String listingId,
  required String sellerName,
  MyRatingOfSeller? mine,
}) async {
  Widget sheet(BuildContext _) => RateSellerSheet(listingId: listingId, sellerName: sellerName, mine: mine);
  final bool? saved = isDesktopWidth(context)
      ? await showDeskDialog<bool>(context, builder: sheet)
      : await showLcmGlassSheet<bool>(
          context: context,
          // At its content's height, measured before it opens, ending one margin under Cancel as the confirm sheets do.
          panelHeight: RateSellerSheet.fittedHeight(context, sellerName: sellerName, mine: mine),
          maxWidth: dashSheetMaxOuterWidth,
          // Up to its full height while the keyboard is up, so the box and the buttons have room above it.
          riseWithKeyboard: true,
          builder: sheet,
        );
  return saved ?? false;
}

class RateSellerSheet extends ConsumerStatefulWidget {
  const RateSellerSheet({required this.listingId, required this.sellerName, this.mine, super.key});

  final String listingId;
  final String sellerName;
  final MyRatingOfSeller? mine;

  /// The sheet's title.
  static String titleFor(String sellerName, {required bool replaces}) =>
      replaces ? 'Change your rating of $sellerName' : 'Rate $sellerName';

  /// The height of the sheet's panel on a phone: its content's height, part by part ([SheetMeasure]), as [build] lays
  /// it out when it opens, with the buyer's earlier words in the box when they rated this seller before, ending one
  /// margin under "Cancel" as the confirm sheets do.
  static double fittedHeight(BuildContext context, {required String sellerName, MyRatingOfSeller? mine}) {
    final bool replaces = mine != null;
    final SheetMeasure m =
        SheetMeasure(context, maxOuterWidth: dashSheetMaxOuterWidth, maxWordsWidth: dashSheetMaxWidth);
    final double count = m.widthOf('$ratingTextMax of $ratingTextMax', AppType.footnote);
    final double content = AppSpace.s20 +
        AppSpace.s16 +
        m.text(titleFor(sellerName, replaces: replaces), AppType.title3) +
        AppSpace.s8 +
        m.text(rateSellerWhoSeesWords(sellerName), AppType.subhead) +
        (replaces ? AppSpace.s8 + m.text(rateSellerReplacesWords(sellerName), AppType.subheadStrong) : 0) +
        AppSpace.s16 +
        m.label('Stars', required: true) +
        StarPicker.height +
        AppSpace.s4 +
        m.text(rateSellerTapAStarWords, AppType.subhead) +
        AppSpace.s16 +
        m.label('Your words') +
        m.textBox(_linesFor(m, mine?.body)) +
        AppSpace.s4 +
        m.text(rateSellerEmptyIsFineWords, AppType.footnote, width: m.width - AppSpace.s12 - count) +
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
    final double inside = m.width - 2 * AppSpace.s16 - 2;
    final int lines = (m.text(words, AppType.body, width: inside) / m.line(AppType.body)).ceil();
    return lines.clamp(_boxLines, _boxLines + 3);
  }

  @override
  ConsumerState<RateSellerSheet> createState() => _RateSellerSheetState();
}

class _RateSellerSheetState extends ConsumerState<RateSellerSheet> {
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

  bool get _ready => _stars != null && !_tooLong && !_waiting && _canRetry;

  Future<void> _save() async {
    final int? stars = _stars;
    if (stars == null || !_ready) return;
    setState(() {
      _waiting = true;
      _problem = null;
      _entryProblems = const <String, String>{};
    });
    final Outcome outcome = await ref
        .read(sellerRatingsApiProvider)
        .rate(widget.listingId, stars: stars, body: tidyRatingText(_text.text));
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
            RateSellerSheet.titleFor(widget.sellerName, replaces: widget.mine != null),
            key: const Key('seller-rate-title'),
            style: AppType.title3,
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(
          rateSellerWhoSeesWords(widget.sellerName),
          key: const Key('seller-rate-who-sees'),
          style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
        ),
        if (widget.mine != null) ...<Widget>[
          const SizedBox(height: AppSpace.s8),
          Text(
            rateSellerReplacesWords(widget.sellerName),
            key: const Key('seller-rate-replaces'),
            style: AppType.subheadStrong,
          ),
        ],
        const SizedBox(height: AppSpace.s16),
        const FormFieldLabel('Stars', required: true),
        StarPicker(
          key: const Key('seller-rate-stars'),
          stars: stars,
          words: starWords,
          keyPrefix: 'seller-rate-star',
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
          stars == null ? rateSellerTapAStarWords : starsInWords(stars),
          key: const Key('seller-rate-stars-words'),
          style: AppType.subhead,
        ),
        if (starsProblem != null) ...<Widget>[
          const SizedBox(height: AppSpace.s4),
          ErrorLine(starsProblem, key: const Key('seller-rate-error-stars')),
        ],
        const SizedBox(height: AppSpace.s16),
        const FormFieldLabel('Your words'),
        // The box, its count and the two buttons stay in view together above the keyboard.
        DashKeepInView(
          key: const Key('seller-rate-keep-in-view'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DashTextBox(
                key: const Key('seller-rate-text'),
                controller: _text,
                placeholder: 'Optional. How did it go?',
                lines: RateSellerSheet._boxLines,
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
                        ? ErrorLine(textProblem, key: const Key('seller-rate-error-text'))
                        : const Text(
                            rateSellerEmptyIsFineWords,
                            key: Key('seller-rate-text-note'),
                            style: AppType.footnote,
                          ),
                  ),
                  const SizedBox(width: AppSpace.s12),
                  // How much is typed, of how much may be. A screen reader hears it change.
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      '$_length of $ratingTextMax',
                      key: const Key('seller-rate-count'),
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
                  ErrorLine(problem, key: const Key('seller-rate-problem'))
                else
                  Center(child: ErrorLine(problem, key: const Key('seller-rate-problem'), centred: true)),
                const SizedBox(height: AppSpace.s12),
              ],
              DashSheetButtons(
                mainKey: const Key('seller-rate-save'),
                label: _waiting ? 'Saving…' : (problem != null && _canRetry ? 'Try again' : 'Save'),
                onPressed: _ready ? () => unawaited(_save()) : null,
                cancelKey: const Key('seller-rate-cancel'),
                onCancel: () => unawaited(_cancel()),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
