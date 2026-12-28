// Account's "Change" beside the Major row: the same choices as at sign-up, in a sheet on a phone and in a dialog on a
// laptop. A tap on a major saves it and closes. A refusal is said over the choices and the sheet stays open. Only the
// choices scroll when they do not all fit: the title, the refusal and "Cancel" stay in view.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_sheets.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/fade_mask.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/major_providers.dart';
import '../../auth/data/my_major.dart';
import '../../auth/data/session.dart';
import '../../auth/presentation/onboarding/onboarding_frame.dart' show OnboardingChoice;

/// Opens the choices, and says so once another major was saved.
Future<void> changeMyMajor(BuildContext context, WidgetRef ref) async {
  playHaptic(ref, Haptic.selection);
  Widget sheet(BuildContext _) => const _ChangeMajorSheet();
  final bool? changed = StudentDesk.at(context)
      ? await showDeskDialog<bool>(context, builder: sheet)
      : await showDashSheet<bool>(context, builder: sheet);
  if (changed != true || !context.mounted) return;
  showLcmToast(context, message: 'Major changed.', bottomGap: toastGapWithoutTabBar);
}

class _ChangeMajorSheet extends ConsumerStatefulWidget {
  const _ChangeMajorSheet();

  @override
  ConsumerState<_ChangeMajorSheet> createState() => _ChangeMajorSheetState();
}

class _ChangeMajorSheetState extends ConsumerState<_ChangeMajorSheet> {
  /// The major on its way to being saved, or null.
  String? _saving;

  /// Why the last try did not go through, or null.
  String? _problem;

  /// The phone's list of choices (the laptop's scrolling area keeps its own).
  final ScrollController _list = ScrollController();

  @override
  void dispose() {
    _list.dispose();
    super.dispose();
  }

  Future<void> _choose(String major) async {
    if (_saving != null) return;
    if (major == ref.read(currentAccountProvider)?.major) {
      Navigator.of(context).pop(false);
      return;
    }
    playHaptic(ref, Haptic.selection);
    setState(() {
      _saving = major;
      _problem = null;
    });
    final Outcome outcome = await ref.read(changeMyMajorProvider)(major);
    if (!mounted) return;
    final String? problem = switch (outcome) {
      Succeeded() => null,
      Invalid(:final Map<String, String> problems) => problems.values.first,
      NotAllowed(:final String reason) => reason,
      final Failed failed => failed.confirmSentence('Not saved'),
    };
    if (problem == null) {
      playHaptic(ref, Haptic.success);
      Navigator.of(context).pop(true);
      return;
    }
    playHaptic(ref, Haptic.error);
    // Refused because it left the list: the list is asked for again, so the choices are right for the next try.
    if (usesServer && outcome is Invalid) unawaited(ref.read(serverMajorsProvider.notifier).refresh());
    setState(() {
      _saving = null;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final String chosen = _saving ?? ref.watch(currentAccountProvider)?.major ?? '';
    final String? problem = _problem;
    void cancel() => Navigator.of(context).pop(false);
    final bool desk = DashDesktop.of(context);
    final double side = desk ? AppDesk.dialogPadding : AppSpace.s24;
    // The room above the first row is inside the list, so on a phone nothing is faded there at rest.
    final EdgeInsets listPadding = EdgeInsets.fromLTRB(side, AppSpace.s16, side, 0);
    final Widget choices = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final String major in ref.watch(majorCatalogProvider).open) ...<Widget>[
          OnboardingChoice(
            key: Key('change-major-$major'),
            title: major,
            selected: major == chosen,
            onTap: () => unawaited(_choose(major)),
          ),
          const SizedBox(height: AppSpace.s8),
        ],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          // On a phone the top 20 points hold the sheet's drag handle, and the title starts 16 under them.
          padding: EdgeInsets.fromLTRB(side, desk ? side : AppSpace.s20 + AppSpace.s16, side, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                header: true,
                child: const Text('Change your major', key: Key('change-major-title'), style: AppType.title3),
              ),
              if (problem != null) ...<Widget>[
                const SizedBox(height: AppSpace.s16),
                ErrorLine(problem, key: const Key('change-major-problem')),
              ],
            ],
          ),
        ),
        // On a laptop the scrollbar shows that there is more; on a phone the last row in view fades out.
        Flexible(
          child: desk
              ? DeskScroll(padding: listPadding, child: choices)
              : FadeMask(
                  end: false,
                  child: FadeWhenMore(
                    controller: _list,
                    child: SingleChildScrollView(controller: _list, padding: listPadding, child: choices),
                  ),
                ),
        ),
        if (desk)
          Padding(
            padding: EdgeInsets.fromLTRB(side, AppSpace.s8, side, side),
            child: Align(
              alignment: Alignment.centerRight,
              child: DeskButton(
                key: const Key('change-major-cancel'),
                label: 'Cancel',
                kind: DeskButtonKind.plain,
                height: DeskButton.dialogHeight,
                onTap: cancel,
              ),
            ),
          )
        else
          Padding(
            padding: EdgeInsets.fromLTRB(side, 0, side, side),
            child: DashSheetLink(key: const Key('change-major-cancel'), label: 'Cancel', onTap: cancel),
          ),
      ],
    );
  }
}
