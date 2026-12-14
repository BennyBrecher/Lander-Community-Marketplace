// The dashboard pieces that show an ADMIN call's answer: the red sentence with "Try again" (or "Sign in again"), the
// toast after a quick action, the line under a list the server cut short, and the State of a card that fetches one
// answer. They are typed on the staff and developer dashboards' own answers (data/admin_models.dart), so they live
// here; the pieces that know nothing of a dashboard's data are in core/widgets/dashboard/dashboard_parts.dart.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/haptics.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';

/// What went wrong, in the server's own sentence, and the one thing to do about it: "Try again" when trying again
/// could work, "Sign in again" when the server asked for a fresh password.
class DashProblem extends ConsumerWidget {
  const DashProblem(this.problem, {this.onRetry, this.keyPrefix = 'dash', super.key});

  final AdminProblem problem;
  final VoidCallback? onRetry;

  /// The start of the keys on the sentence and its buttons, for tests: "dash-students" gives
  /// `dash-students-problem`, `dash-students-retry` and `dash-students-sign-in-again`.
  final String keyPrefix;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool again = problem.kind == AdminProblemKind.signInAgain;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ErrorLine(problem.sentence, key: Key('$keyPrefix-problem')),
          if (again)
            DashAction(
              key: Key('$keyPrefix-sign-in-again'),
              label: 'Sign in again',
              onTap: () => unawaited(signInAgain(ref)),
            )
          else if (onRetry != null && problem.kind == AdminProblemKind.failed)
            DashAction(key: Key('$keyPrefix-retry'), label: 'Try again', icon: AppIcons.retry, onTap: onRetry),
        ],
      ),
    );
  }
}

/// "Sign in again", wherever it is pressed: comes back to the page the browser is on.
Future<void> signInAgain(WidgetRef ref) {
  playHaptic(ref, Haptic.selection);
  return ref.read(signInAgainProvider)(Uri.base);
}

/// The tone for one of AWS's status words: green for "available", red for a stop, yellow for anything in between.
DashTone toneForDatabase(String status) => switch (status) {
  'available' => DashTone.good,
  'stopped' || 'failed' || 'storage-full' => DashTone.bad,
  _ => DashTone.waiting,
};

/// The line under a list the server cut short: "Showing 50 of 213. Narrow the search to see the rest." ONE piece for
/// every capped list in both layouts (students, listings, services, Looking For posts, the review queue, sign-ins).
/// A list adds it only while more match than are shown (`if (found.hidden > 0)`): an empty row would still get the
/// card's dividing line above it.
class DashCapNote extends StatelessWidget {
  const DashCapNote({required this.shown, required this.total, required this.keyPrefix, super.key});

  /// How many rows the server sent, and how many match in all.
  final int shown;
  final int total;

  /// The start of its key, for tests: "dash-services" gives `dash-services-capped`.
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final bool desktop = DashDesktop.of(context);
    return Padding(
      // Under a table's last row it lines up with the cells; on a phone the card already keeps its own margin.
      padding: EdgeInsets.symmetric(horizontal: desktop ? AppDesk.tableSide : 0, vertical: AppSpace.s12),
      child: Semantics(
        liveRegion: true,
        child: Text(
          cappedListWords(shown, total),
          key: Key('$keyPrefix-capped'),
          style: AppType.footnote.copyWith(color: AppColors.ink),
        ),
      ),
    );
  }
}

/// Says [problem] in a toast when a quick action (Approve, Refresh) did not work, or [done] when it did. When the
/// server asked for a fresh sign-in, the toast carries "Sign in again".
void dashToast(BuildContext context, WidgetRef ref, {required AdminProblem? problem, required String done}) {
  if (!context.mounted) return;
  playHaptic(ref, problem == null ? Haptic.success : Haptic.error);
  final bool again = problem?.kind == AdminProblemKind.signInAgain;
  showDashToast(
    context,
    message: problem?.sentence ?? done,
    actionLabel: again ? 'Sign in again' : null,
    onAction: again ? () => unawaited(signInAgain(ref)) : null,
  );
}

/// The State of a card that fetches ONE answer when it appears and can fetch it again: it keeps the answer, shows
/// "loading" until the first one arrives, and keeps the last one on screen while a newer one is on its way.
abstract class DashLoadState<W extends ConsumerStatefulWidget, T> extends ConsumerState<W> {
  /// The last answer; null until the first one arrives.
  AdminAnswer<T>? answer;

  /// Asks the server (or the demo stand-in).
  Future<AdminAnswer<T>> fetch();

  @override
  void initState() {
    super.initState();
    unawaited(reload());
  }

  Future<void> reload() async {
    final AdminAnswer<T> next = await fetch();
    if (mounted) setState(() => answer = next);
  }

  /// The card's rows: "loading", the problem with Try again, or [rows] built from the value.
  List<Widget> rowsWhenLoaded(String keyPrefix, List<Widget> Function(T value) rows) => switch (answer) {
    null => <Widget>[DashLoading(key: Key('$keyPrefix-loading'))],
    AdminRefused<T>(:final AdminProblem problem) => <Widget>[
      DashProblem(problem, keyPrefix: keyPrefix, onRetry: () => unawaited(reload())),
    ],
    AdminGot<T>(:final T value) => rows(value),
  };
}
