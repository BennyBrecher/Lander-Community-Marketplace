// The maintenance notice: one slim strip across the top of the signed-in app while LCM's database is stopped (the
// developers stop it to save money) or LCM cannot be reached at all. It says so calmly, offers "Check again" and the
// public status page, and goes away by itself once LCM answers again.
//
// WHEN IT SHOWS. Two things must both be true:
//   1. a request failed because LCM did not answer (server_trouble.dart hears of every one), and
//   2. the public status call then says the server cannot reach its database, or cannot be made at all.
// So one request that failed while the status call says all is well never shows it.
//
// WHAT IT SAYS depends on which of the two it was ([LcmReach]):
//   - the server ANSWERED and says it cannot reach its database: LCM is paused for maintenance;
//   - the status call itself COULD NOT BE MADE: the phone may simply be offline, so the notice does not claim
//     maintenance. It says LCM cannot be reached and to check the connection. While it shows, the status call
// is asked again every [maintenanceRecheckEvery] and on "Check again"; the first answer that says all is well hides
// it. The demo build has no real failures, so there [MaintenanceNoticeHost.checkOnStart] and
// [MaintenanceNoticeHost.changes] make it follow the practice dashboard's made-up database instead.
//
// WHERE. app.dart wraps every page of the app in [MaintenanceNoticeHost], so the strip sits above the phone layout
// and the desktop layout alike. It takes the top of the screen (the clock strip included) and the page below it is
// told the strip is there, so nothing is covered: every header moves down by the strip's height.
//
// This file imports no feature: app.dart hands in who is signed in, how to ask the status call, and how to open the
// status page.
import 'dart:async';

import 'package:flutter/widgets.dart';

import '../backend/server_trouble.dart';
import '../demo/outcome.dart';
import '../theme/app_tokens.dart';

/// What the public status call came to.
enum LcmReach {
  /// The server answered, and it reaches its database: nothing to show.
  fine,

  /// The server answered, and says it cannot reach its database (the developers stopped it).
  paused,

  /// The status call itself could not be made: no connection on this phone, or LCM's server is not answering.
  unreachable,
}

/// What the notice says when the server answers and cannot reach its database.
const String maintenanceWords =
    'LCM is paused for maintenance. Your posts and messages are safe. Try again in a little while.';

/// What it says when the status call itself cannot be made. It does not say "maintenance": the phone may simply be
/// offline.
const String unreachableWords = "Can't reach LCM right now. Check your connection, or try again in a little while.";

/// The notice's words for [reach]; null when there is nothing to say.
String? noticeWordsFor(LcmReach reach) => switch (reach) {
  LcmReach.fine => null,
  LcmReach.paused => maintenanceWords,
  LcmReach.unreachable => unreachableWords,
};

/// How often the status call is asked again while the notice shows.
const Duration maintenanceRecheckEvery = Duration(seconds: 20);

/// After the status call says all is well, further failed requests are not checked for this long, so a burst of
/// failures asks once, not once each.
const Duration maintenanceQuietAfterAllWell = Duration(seconds: 15);

/// Asks the public status call, and says which of the three it came to.
typedef MaintenanceCheck = Future<LcmReach> Function();

class MaintenanceNoticeHost extends StatefulWidget {
  const MaintenanceNoticeHost({
    required this.child,
    required this.watching,
    required this.check,
    required this.onOpenStatus,
    this.checkOnStart = false,
    this.changes,
    super.key,
  });

  /// The app underneath.
  final Widget child;

  /// True while someone is signed in. Nobody signed in: no notice, and nothing is asked.
  final bool watching;

  /// The status call.
  final MaintenanceCheck check;

  /// Opens the public status page.
  final VoidCallback onOpenStatus;

  /// Ask once as soon as someone is signed in (the demo build, where no request ever fails).
  final bool checkOnStart;

  /// Ticks when something may have changed the answer (the demo dashboard stopping or starting its database).
  final Listenable? changes;

  @override
  State<MaintenanceNoticeHost> createState() => _MaintenanceNoticeHostState();
}

class _MaintenanceNoticeHostState extends State<MaintenanceNoticeHost> {
  LcmReach _reach = LcmReach.fine;
  bool _checking = false;

  bool get _paused => _reach != LcmReach.fine;
  StreamSubscription<FailureReason>? _trouble;
  Timer? _recheck;
  Timer? _quiet;

  /// Counts the times watching started again, so an answer to a question asked before then is ignored.
  int _round = 0;

  @override
  void initState() {
    super.initState();
    widget.changes?.addListener(_changed);
    _start();
  }

  @override
  void didUpdateWidget(MaintenanceNoticeHost old) {
    super.didUpdateWidget(old);
    if (old.changes != widget.changes) {
      old.changes?.removeListener(_changed);
      widget.changes?.addListener(_changed);
    }
    if (old.watching != widget.watching) {
      // Signed out (or someone else signed in): start again from nothing. The build that follows draws it.
      _stop();
      _start();
    }
  }

  @override
  void dispose() {
    widget.changes?.removeListener(_changed);
    _stop();
    super.dispose();
  }

  void _changed() => unawaited(_check());

  void _start() {
    if (!widget.watching) return;
    _trouble = ServerTrouble.reports.listen((_) {
      // Already showing (it checks on its own), already asking, or just told all is well: nothing to do.
      if (_paused || _checking || _quiet != null) return;
      unawaited(_check());
    });
    // Just after this frame: a widget may not redraw while it is still being set up.
    if (widget.checkOnStart) unawaited(Future<void>.microtask(_check));
  }

  /// Stops listening and asking, and forgets the last answer. It does not redraw: the callers are about to.
  void _stop() {
    unawaited(_trouble?.cancel());
    _trouble = null;
    _recheck?.cancel();
    _recheck = null;
    _quiet?.cancel();
    _quiet = null;
    _reach = LcmReach.fine;
    _checking = false;
    _round += 1;
  }

  Future<void> _check() async {
    if (!mounted || !widget.watching || _checking) return;
    final int round = _round;
    setState(() => _checking = true);
    LcmReach reach;
    try {
      reach = await widget.check();
    } on Object {
      // The status call could not even be asked.
      reach = LcmReach.unreachable;
    }
    if (!mounted || !widget.watching || round != _round) return;
    setState(() {
      _checking = false;
      _reach = reach;
    });
    if (reach != LcmReach.fine) {
      _recheck ??= Timer.periodic(maintenanceRecheckEvery, (_) => unawaited(_check()));
    } else {
      _recheck?.cancel();
      _recheck = null;
      _quiet?.cancel();
      _quiet = Timer(maintenanceQuietAfterAllWell, () => _quiet = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool showing = widget.watching && _paused;
    final MediaQueryData media = MediaQuery.of(context);
    // The same two children every time, so the app underneath is never rebuilt from scratch when the strip comes or
    // goes (it would lose every page's place).
    return Column(
      children: <Widget>[
        if (showing)
          MaintenanceNotice(
            words: noticeWordsFor(_reach) ?? maintenanceWords,
            topInset: media.padding.top,
            checking: _checking,
            onCheckAgain: () => unawaited(_check()),
            onOpenStatus: widget.onOpenStatus,
          )
        else
          const SizedBox.shrink(),
        Expanded(
          child: MediaQuery(
            // The strip covers the clock strip, so the page below starts under it with no top inset of its own.
            data: showing ? media.removePadding(removeTop: true).removeViewPadding(removeTop: true) : media,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}

/// The strip itself: solid paper (a sentence never sits on glass), the words, then "Check again" and "Status page".
class MaintenanceNotice extends StatelessWidget {
  const MaintenanceNotice({
    required this.words,
    required this.topInset,
    required this.checking,
    required this.onCheckAgain,
    required this.onOpenStatus,
    super.key = const Key('maintenance-notice'),
  });

  /// What it says: [maintenanceWords] or [unreachableWords].
  final String words;

  /// The height of the clock strip it covers.
  final double topInset;

  /// True while the status call is being asked: "Check again" then says "Checking…" and does nothing.
  final bool checking;
  final VoidCallback onCheckAgain;
  final VoidCallback onOpenStatus;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: ColoredBox(
        color: AppColors.statusPendingFill,
        child: Padding(
          padding: EdgeInsets.fromLTRB(AppSpace.s16, topInset + AppSpace.s8, AppSpace.s16, AppSpace.s4),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.s16,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s4),
                  child: Text(
                    words,
                    key: const Key('maintenance-words'),
                    style: AppType.footnote.copyWith(color: AppColors.ink),
                  ),
                ),
                _StripAction(
                  key: const Key('maintenance-check-again'),
                  label: checking ? 'Checking…' : 'Check again',
                  onTap: checking ? null : onCheckAgain,
                ),
                _StripAction(key: const Key('maintenance-status'), label: 'Status page', onTap: onOpenStatus),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A word button on the strip, at least 44 points tall to tap.
class _StripAction extends StatelessWidget {
  const _StripAction({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            child: Text(
              label,
              style: AppType.footnoteStrong.copyWith(
                color: onTap == null ? AppColors.inkSecondary : AppColors.brandBlueBright,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
