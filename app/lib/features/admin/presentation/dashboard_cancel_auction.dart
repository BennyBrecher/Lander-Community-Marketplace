// "Cancel auction…" on the developer's Listings page: ends an auction that still takes bids, at its seller's request.
// Only LCM staff can once it has bids, because every student who bid is told and the auction does not come back.
//
// The sheet (a dialog on the desktop layout) says so, and holds a box for the reason with a count of what is typed.
// The button stays grey until the reason has 3 to 300 characters, measured the way the server measures it. The reason
// goes to the activity log; no student reads it. What the server answers when it refuses lands under the box.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/dashboard/dashboard_sheets.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/haptics.dart';
import '../data/admin_api.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import 'dashboard_turn_down.dart' show tidyReason;

/// What the sheet says under its title: who is told, and that it is for good.
const String cancelAuctionWords =
    'Every student who bid is told it was canceled, and so is the seller. It cannot be opened again.';

/// What it says under the box: who reads the reason.
const String cancelAuctionReaderWords = 'Kept in the activity log. Students are not shown it.';

/// How many lines tall the box is on a phone before more is typed. With a third (and the usual 16 points over the
/// buttons), the box, its count and both buttons do not fit in what Safari leaves above an iPhone SE's keyboard.
const int _phoneLines = 2;

/// Opens the sheet for [listing]'s auction. Completes with true once it was canceled, or null when the sheet was
/// closed without canceling it.
Future<bool?> showCancelAuction(BuildContext context, ListingRow listing) =>
    showDashSheet<bool>(context, builder: (_) => _CancelAuctionSheet(listing: listing));

class _CancelAuctionSheet extends ConsumerStatefulWidget {
  const _CancelAuctionSheet({required this.listing});

  final ListingRow listing;

  @override
  ConsumerState<_CancelAuctionSheet> createState() => _CancelAuctionSheetState();
}

class _CancelAuctionSheetState extends ConsumerState<_CancelAuctionSheet> {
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
        await ref.read(adminApiProvider).cancelAuction(widget.listing.id, tidyReason(_reason.text));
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
    final bool tooLong = _length > reviewReasonMax;
    return DashSheetBody(
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            'Cancel the auction "${widget.listing.title}"?',
            key: const Key('dash-cancel-auction-title'),
            style: AppType.title3,
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(cancelAuctionWords, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
        const SizedBox(height: AppSpace.s16),
        const FormFieldLabel('Reason', required: true),
        // The box, its count and the two buttons stay in view together above the keyboard.
        DashKeepInView(
          key: const Key('dash-cancel-auction-keep-in-view'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DashTextBox(
                key: const Key('dash-cancel-auction-reason'),
                controller: _reason,
                placeholder: '',
                semanticsLabel: 'Reason',
                lines: desktop ? 3 : _phoneLines,
                error: tooLong || problem?.field == reasonField,
                deskAutofocus: true,
                onChanged: (_) => setState(() => _problem = null),
                // The box's own scroll clears the keyboard only where the keyboard covers the sheet. A solid sheet
                // already stands above it: counted a second time, each letter typed pushed the box out at the top.
                clearBelow: AppSpace.s20 + dashSheetKeyboard(context, ref) - MediaQuery.viewInsetsOf(context).bottom,
              ),
              const SizedBox(height: AppSpace.s4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: problem != null
                        ? ErrorLine(problem.sentence, key: const Key('dash-cancel-auction-problem'))
                        : const Text(
                            cancelAuctionReaderWords,
                            key: Key('dash-cancel-auction-reader'),
                            style: AppType.footnote,
                          ),
                  ),
                  const SizedBox(width: AppSpace.s12),
                  // How much is typed, of how much may be. A screen reader hears it change.
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      '$_length of $reviewReasonMax',
                      key: const Key('dash-cancel-auction-count'),
                      style: AppType.footnote.copyWith(
                        color: tooLong ? AppColors.danger : AppColors.inkSecondary,
                        fontWeight: tooLong ? FontWeight.w600 : null,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: desktop ? AppSpace.s16 : AppSpace.s8),
              DashSheetButtons(
                mainKey: const Key('dash-cancel-auction-confirm'),
                label: _waiting ? 'Working…' : 'Cancel auction',
                danger: true,
                onPressed: _fits && !_waiting && problem?.kind != AdminProblemKind.notAllowed
                    ? () => unawaited(_send())
                    : null,
                cancelKey: const Key('dash-cancel-auction-cancel'),
                // "Cancel" beside "Cancel auction" would not say which of the two keeps it.
                cancelLabel: 'Keep it',
                onCancel: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
