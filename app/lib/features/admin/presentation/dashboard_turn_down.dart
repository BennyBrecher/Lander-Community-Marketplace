// "Turn down" on the service review queue: the one decision that needs words. The server refuses to turn a service
// down without a reason of 3 to 300 characters, because the reason is what its owner reads on their service, and
// what they go by when they edit it and send it again.
//
// The sheet (a dialog on the desktop layout) holds a box for the reason, a count of what is typed, and five common
// reasons that fill the box at one tap and stay editable. The button stays grey until the reason is long enough and
// not too long, measured the way the server measures it. The server's own refusal, should one come back, lands under
// the box.
//
// College staff and developers both use it: the review queue is the one page they share.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../data/admin_api.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/dashboard/dashboard_sheets.dart';

/// What the sheet says under the box: who reads the reason, and what they can do next.
const String turnDownReaderWords =
    'The student sees this reason on their service. They can edit the service and send it again.';

/// A reason as the server measures it: its ends cut, and each run of spaces or line breaks made one space.
String tidyReason(String typed) => typed.trim().replaceAll(RegExp(r'\s+'), ' ');

/// Opens the sheet for [service]. Completes with true once it was turned down, or null when the sheet was closed
/// without deciding.
Future<bool?> showTurnDown(BuildContext context, ReviewService service) =>
    showDashSheet<bool>(context, builder: (_) => _TurnDownSheet(service: service));

class _TurnDownSheet extends ConsumerStatefulWidget {
  const _TurnDownSheet({required this.service});

  final ReviewService service;

  @override
  ConsumerState<_TurnDownSheet> createState() => _TurnDownSheetState();
}

class _TurnDownSheetState extends ConsumerState<_TurnDownSheet> {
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

  /// One tap on a common reason puts it in the box, with the cursor at its end so it can be added to.
  void _use(String reason) {
    playHaptic(ref, Haptic.selection);
    setState(() {
      _reason.value = TextEditingValue(
        text: reason,
        selection: TextSelection.collapsed(offset: reason.length),
      );
      _problem = null;
    });
  }

  Future<void> _send() async {
    if (_waiting || !_fits) return;
    setState(() => _waiting = true);
    final AdminProblem? problem = await ref
        .read(adminApiProvider)
        .decideService(widget.service.id, approve: false, reason: tidyReason(_reason.text));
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
    final AdminProblem? problem = _problem;
    final bool desktop = DashDesktop.of(context);
    // The server names the reason as the entry at fault; that sentence belongs under the box.
    final bool underBox = problem?.kind == AdminProblemKind.invalid && problem?.field == reasonField;
    final bool tooLong = _length > reviewReasonMax;
    final String typed = tidyReason(_reason.text);
    return DashSheetBody(
      footGap: problem != null && !underBox ? AppSpace.s12 : AppSpace.s16,
      foot: <Widget>[
        DashSheetButtons(
          mainKey: const Key('dash-turn-down-confirm'),
          label: _waiting ? 'Working…' : 'Turn down',
          danger: true,
          onPressed: _fits && !_waiting && problem?.kind != AdminProblemKind.notAllowed
              ? () => unawaited(_send())
              : null,
          cancelKey: const Key('dash-turn-down-cancel'),
          onCancel: () => Navigator.of(context).pop(),
        ),
      ],
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            'Turn down ${widget.service.name}?',
            key: const Key('dash-turn-down-title'),
            style: AppType.title3,
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(
          'It will not go on the Service Hub. Say why, so its owner knows what to change.',
          style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
        ),
        const SizedBox(height: AppSpace.s16),
        const FormFieldLabel('Reason', required: true),
        // The box and its count stay in view together above the keyboard (the two buttons do anyway).
        DashKeepInView(
          key: const Key('dash-turn-down-keep-in-view'),
          boxAndLine: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DashTextBox(
                key: const Key('dash-turn-down-reason'),
                controller: _reason,
                placeholder: 'What should the student change?',
                lines: 3,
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
                        ? ErrorLine(problem!.sentence, key: const Key('dash-turn-down-reason-problem'))
                        : Text(turnDownReaderWords, key: const Key('dash-turn-down-reader'), style: AppType.footnote),
                  ),
                  const SizedBox(width: AppSpace.s12),
                  // How much is typed, of how much may be. A screen reader hears it change.
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      '$_length of $reviewReasonMax',
                      key: const Key('dash-turn-down-count'),
                      style: AppType.footnote.copyWith(
                        color: tooLong ? AppColors.danger : AppColors.inkSecondary,
                        fontWeight: tooLong ? FontWeight.w600 : null,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        const FormFieldLabel('Common reasons'),
        if (desktop)
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: <Widget>[
              for (int i = 0; i < turnDownReasons.length; i++)
                DeskButton(
                  key: Key('dash-turn-down-common-$i'),
                  label: turnDownReasons[i],
                  colour: AppColors.ink,
                  height: AppDesk.rowControl,
                  onTap: () => _use(turnDownReasons[i]),
                ),
            ],
          )
        else
          InsetChipWrap(
            children: <Widget>[
              for (int i = 0; i < turnDownReasons.length; i++)
                InsetChip(
                  key: Key('dash-turn-down-common-$i'),
                  label: turnDownReasons[i],
                  selected: typed == turnDownReasons[i],
                  onTap: () => _use(turnDownReasons[i]),
                ),
            ],
          ),
        if (problem != null && !underBox) ...<Widget>[
          const SizedBox(height: AppSpace.s16),
          DashShowWhenAdded(
            child: ErrorLine(keepLastTwo(problem.sentence), key: const Key('dash-turn-down-problem')),
          ),
        ],
      ],
    );
  }
}
