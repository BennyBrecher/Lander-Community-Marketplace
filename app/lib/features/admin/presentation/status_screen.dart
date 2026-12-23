// The public status page (/status): "Is LCM up?". Open to everyone in every sign-in state, signed out included.
//
// It answers two questions, and asks them again by itself every ten seconds while it is open:
//   - does LCM's server answer?
//   - does the server reach its database?
//
// Why this page must work without a sign-in: LCM's own tables and the sign-in server's tables live in the same
// database. When a developer stops the database (to save money overnight, say), nobody can sign in, so no sign-in
// could guard the Start button. The server therefore takes a START PASSPHRASE instead: a secret kept on the
// machine, not in the database. All it can do is switch the database back on.
//
// The passphrase is typed into a box that shows dots. It is sent once, then the box is emptied. It is never kept in
// the app's memory beyond that, never saved on the device and never written to a log.
//
// TWO LAYOUTS, the same facts and the same passphrase flow. On a phone: a pushed page, the "Right now" card and
// under it what it means. In a laptop or desktop window (from [AppDesk.from] wide): a page of its own with the
// answer in large type at the left (and the Start form under it when the database is off) and the "Right now"
// panel at the right, with a box and buttons a keyboard can reach.
import 'dart:async';

import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_info.dart';
import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../auth/data/server_session.dart';
import '../../auth/data/session.dart';
import '../data/admin_models.dart';
import '../data/admin_providers.dart';
import '../data/admin_words.dart';
import '../data/demo_admin_api.dart' show demoStartPassphrase;
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/dashboard/dashboard_parts.dart';

/// How often the page asks again while it is open.
const Duration statusCheckEvery = Duration(seconds: 10);

/// The widest the page's column grows on a laptop.
const double statusMaxWidth = 640;

class StatusScreen extends ConsumerStatefulWidget {
  const StatusScreen({super.key});

  @override
  ConsumerState<StatusScreen> createState() => _StatusScreenState();
}

class _StatusScreenState extends ConsumerState<StatusScreen> {
  final TextEditingController _passphrase = TextEditingController();

  /// The last check's answer; null until the first one arrives.
  AdminAnswer<SystemStatus>? _status;
  Timer? _again;
  bool _checking = false;

  /// True between pressing "Start database" and the answer.
  bool _starting = false;

  /// Why the last Start was refused, or null.
  AdminProblem? _startProblem;

  /// AWS's word for the database after a Start that worked ("starting"), or null.
  String? _awsWord;

  /// True once this page has seen the database not answering: when it answers again, the page says so.
  bool _wasDown = false;

  @override
  void initState() {
    super.initState();
    unawaited(_check());
    _again = Timer.periodic(statusCheckEvery, (_) => unawaited(_check()));
  }

  @override
  void dispose() {
    _again?.cancel();
    _passphrase.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    // One question at a time: a slow answer is not overtaken by the next tick.
    if (_checking) return;
    _checking = true;
    final AdminAnswer<SystemStatus> answer = await ref.read(adminApiProvider).systemStatus();
    _checking = false;
    if (!mounted) return;
    setState(() {
      _status = answer;
      final SystemStatus? status = answer.valueOrNull;
      if (status != null && !status.databaseOk) _wasDown = true;
      // Once the database answers, AWS's "starting" is old news.
      if (status != null && status.databaseOk) _awsWord = null;
    });
  }

  Future<void> _start() async {
    final String typed = _passphrase.text;
    if (_starting || typed.isEmpty) return;
    playHaptic(ref, Haptic.selection);
    // The box is emptied before the request leaves: from here the passphrase lives only in this one call.
    _passphrase.clear();
    setState(() {
      _starting = true;
      _startProblem = null;
    });
    final AdminAnswer<String> answer = await ref.read(adminApiProvider).startDatabase(typed);
    if (!mounted) return;
    playHaptic(ref, answer is AdminGot<String> ? Haptic.success : Haptic.error);
    setState(() {
      _starting = false;
      _startProblem = answer.problemOrNull;
      _awsWord = answer.valueOrNull ?? _awsWord;
    });
    unawaited(_check());
  }

  void _leave() {
    // In the server build a sign-in that gave up while LCM was down ("unreachable") is tried again on the way out,
    // so the sign-in screen does not still show the old failure.
    if (usesServer && ref.read(serverSessionProvider).step == SignInStep.unreachable) {
      unawaited(ref.read(serverSessionProvider.notifier).retry());
    }
    // Home for someone signed in; the router sends anyone else to the sign-in screen.
    context.go(RoutePaths.home);
  }

  void _back() => context.canPop() ? context.pop() : _leave();

  @override
  Widget build(BuildContext context) {
    final AdminAnswer<SystemStatus>? answer = _status;
    final SystemStatus? status = answer?.valueOrNull;
    final AdminProblem? unreachable = answer?.problemOrNull;
    final bool signedIn = ref.watch(currentAccountProvider) != null;
    final DateTime now = ref.read(demoClockProvider)();
    final bool desktop = isDesktopWidth(context);

    // The two questions and their answers. On the desktop layout the card draws itself as a panel.
    final Widget rightNow = DashCard(
      key: const Key('status-card'),
      label: 'Right now',
      note: 'This page checks again by itself every ${statusCheckEvery.inSeconds} seconds while it is open.',
      children: <Widget>[
        _StatusRow(
          key: const Key('status-server'),
          label: "LCM's server",
          words: answer == null ? 'Checking…' : (status != null ? 'Answering' : 'Not answering'),
          tone: answer == null ? DashTone.quiet : (status != null ? DashTone.good : DashTone.bad),
        ),
        _StatusRow(
          key: const Key('status-database'),
          label: 'Database',
          words: answer == null
              ? 'Checking…'
              : (status == null ? 'Unknown' : (status.databaseOk ? 'Answering' : 'Not answering')),
          tone: status == null ? DashTone.quiet : (status.databaseOk ? DashTone.good : DashTone.bad),
        ),
        if (status != null) DashFact(label: 'Last checked', value: exactTime(status.checkedAt)),
        DashActions(
          alignEnd: true,
          children: <Widget>[
            DashAction(
              key: const Key('status-check-now'),
              label: 'Check now',
              icon: AppIcons.retry,
              onTap: () => unawaited(_check()),
            ),
          ],
        ),
      ],
    );
    // What the answers mean, and what to do: nothing yet while the first check is on its way.
    final Widget? meaning = unreachable != null
        ? _Words(
            key: const Key('status-unreachable'),
            title: "LCM's server did not answer",
            desktop: desktop,
            lines: <String>[
              unreachable.sentence,
              'Without the server this page cannot tell whether the database is on.',
            ],
          )
        : (status != null && !status.databaseOk)
        ? _down(now, desktop)
        : (status != null ? _up(signedIn, desktop) : null);

    if (desktop) return _forDesktop(rightNow, meaning);

    return PushedPage(
      title: 'Is LCM up?',
      leading: LcmGlassIconButton(key: const Key('page-back'), label: 'Back', icon: AppIcons.back, onPressed: _back),
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: statusMaxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  rightNow,
                  const SizedBox(height: AppSpace.groupGap),
                  ?meaning,
                ],
              ),
            ),
          ),
        ),
        // While the passphrase is typed the keyboard covers the bottom of the page: this much more room at the end
        // lets the box and the Start button scroll clear of it.
        SliverPadding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom)),
      ],
    );
  }

  /// The desktop layout: a page of its own. A slim bar with the way back; then, in the middle of the window, what
  /// the answers mean in large type at the left (with the Start form under it when the database is off) and the
  /// "Right now" panel at the right.
  Widget _forDesktop(Widget rightNow, Widget? meaning) => DashDesktop(
    child: ColoredBox(
      color: AppColors.canvas,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(AppDesk.gutter, AppSpace.s16, AppDesk.gutter, 0),
              child: Row(
                children: <Widget>[
                  DeskButton(
                    key: const Key('page-back'),
                    label: 'Back',
                    icon: AppIcons.back,
                    kind: DeskButtonKind.plain,
                    colour: AppColors.ink,
                    onTap: _back,
                  ),
                  const Spacer(),
                  Text(
                    'LCM',
                    style: AppType.title2.copyWith(color: AppColors.brandBlue, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            Expanded(
              child: DeskSelectable(
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints window) => DeskScroll(
                    // In the middle of the window from side to side, and starting a fixed share of the way down it:
                    // the words then stay where they are when the answer changes and the block gets taller or
                    // shorter. It scrolls when the window is short.
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: AppDesk.statusWidth),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            AppSpace.s32,
                            (window.maxHeight * 0.18).clamp(AppSpace.s32, 200),
                            AppSpace.s32,
                            AppSpace.s32,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    // The page's name: on a phone it is the title in the header's pill.
                                    Semantics(
                                      header: true,
                                      child: Text(
                                        'IS LCM UP?',
                                        key: const Key('status-title'),
                                        style: AppType.kicker.copyWith(color: AppColors.brandBlue),
                                      ),
                                    ),
                                    const SizedBox(height: AppSpace.s8),
                                    meaning ?? const DashLoading(words: 'Checking…'),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpace.s56),
                              SizedBox(width: 380, child: rightNow),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// What stays in view under the passphrase box while it is typed in, above the keyboard: the line under it, the
  /// Start button, and a little air.
  static const double _underPassphrase = AppSpace.s8 + AppSpace.s40 + AppSpace.s16 + 56 + AppSpace.s24;

  /// The database does not answer: what that means, and the Start form. On the [desktop] layout the same pieces
  /// sit against the column's left edge, the box has the keyboard at once, and the button is one a keyboard reaches.
  Widget _down(DateTime now, bool desktop) {
    final String? aws = _awsWord;
    final double inset = desktop ? 0 : AppSpace.chromeInset;
    // After a Start that AWS accepted there is nothing more to type: the page waits and keeps checking.
    final bool waiting = aws == 'starting' || aws == 'available';
    final AdminProblem? problem = _startProblem;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _Words(
          key: const Key('status-down'),
          title: 'The database is not answering',
          desktop: desktop,
          lines: const <String>[
            'Nobody can sign in or use LCM while it is off.',
            'A developer can start it here with the start passphrase.',
          ],
        ),
        if (aws != null)
          Padding(
            padding: EdgeInsets.fromLTRB(desktop ? 0 : AppSpace.gutter, AppSpace.s12, desktop ? 0 : AppSpace.gutter, 0),
            child: Text(
              waiting
                  ? 'AWS says the database is ${statusChipWords(aws).toLowerCase()}. That takes a few minutes. This '
                        'page keeps checking.'
                  : 'AWS says the database is ${statusChipWords(aws).toLowerCase()}, so nothing was started. It can '
                        'be started once it has fully stopped. Try again in a minute.',
              key: const Key('status-aws-word'),
              style: AppType.subheadStrong,
            ),
          ),
        if (!waiting)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, AppSpace.s24, inset, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // The label and the line under the box start 4 points in from the box, level with the words above
                // (a panel's own label and note do the same). On the desktop layout the words above start at the
                // box's own edge, so these do too.
                Padding(
                  padding: EdgeInsets.only(left: desktop ? 0 : AppSpace.s4),
                  child: const FormFieldLabel('Start passphrase', required: true),
                ),
                DashTextBox(
                  key: const Key('status-passphrase'),
                  controller: _passphrase,
                  placeholder: 'The start passphrase',
                  obscure: true,
                  error: problem != null,
                  action: TextInputAction.done,
                  clearBelow: _underPassphrase,
                  deskAutofocus: true,
                  onChanged: (_) => setState(() => _startProblem = null),
                  onSubmitted: (_) => unawaited(_start()),
                ),
                const SizedBox(height: AppSpace.s8),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: desktop ? 0 : AppSpace.s4),
                  child: Text(
                    appIsDemo
                        ? 'This is the demo build. Nothing real is started, and its made-up passphrase is '
                              '"$demoStartPassphrase".'
                        : 'It is sent once to start the database and is not kept on this device.',
                    key: const Key('status-passphrase-note'),
                    style: AppType.footnote,
                  ),
                ),
                const SizedBox(height: AppSpace.s16),
                if (problem != null) ...<Widget>[
                  if (desktop)
                    ErrorLine(problem.sentence, key: const Key('status-start-problem'))
                  else
                    Center(child: ErrorLine(problem.sentence, key: const Key('status-start-problem'), centred: true)),
                  const SizedBox(height: AppSpace.s12),
                ],
                _button(
                  key: const Key('status-start'),
                  label: _starting ? 'Starting…' : 'Start database',
                  desktop: desktop,
                  // Grey until something is typed; the box shows dots, so the button is the only sign it is filled.
                  onPressed: _starting || _passphrase.text.isEmpty ? null : () => unawaited(_start()),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// The page's one main button: the app's blue pill across the page on a phone; on the desktop layout a button of
  /// its own width that shows the mouse and the keyboard.
  Widget _button({required Key key, required String label, required bool desktop, required VoidCallback? onPressed}) =>
      desktop
      ? Align(
          alignment: Alignment.centerLeft,
          child: DeskButton(
            key: key,
            label: label,
            kind: DeskButtonKind.filled,
            colour: AppColors.brandBlue,
            height: DeskButton.dialogHeight,
            onTap: onPressed,
          ),
        )
      : MainButton(key: key, label: label, onPressed: onPressed);

  /// Both answer: say so, and offer the way on.
  Widget _up(bool signedIn, bool desktop) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      _Words(
        key: const Key('status-up'),
        title: 'LCM is up',
        desktop: desktop,
        lines: <String>[
          if (_wasDown) 'The database is answering again.' else 'The server and its database both answer.',
          // The practice copy has no server of its own (2026-12-17: the page said so nowhere).
          if (appIsDemo) 'This practice copy has no server, so these answers are made up.',
          if (!signedIn) 'You can sign in now.',
        ],
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(
          desktop ? 0 : AppSpace.chromeInset,
          AppSpace.s24,
          desktop ? 0 : AppSpace.chromeInset,
          0,
        ),
        child: _button(
          key: const Key('status-leave'),
          label: signedIn ? 'Back to LCM' : 'Go to sign in',
          desktop: desktop,
          onPressed: _leave,
        ),
      ),
    ],
  );
}

/// One line of the status card: what is being checked, and a chip with the answer in a word.
class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, required this.words, required this.tone, super.key});

  final String label;
  final String words;
  final DashTone tone;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppCards.factRow),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: AppType.subheadStrong)),
          const SizedBox(width: AppSpace.s8),
          DashChip(words, tone: tone),
        ],
      ),
    ),
  );
}

/// A title and one or two plain sentences under it, read out as soon as they appear.
///
/// On the [desktop] layout the title is the page's largest words, and nothing is set in from the column's edge.
class _Words extends StatelessWidget {
  const _Words({required this.title, required this.lines, this.desktop = false, super.key});

  final String title;
  final List<String> lines;
  final bool desktop;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: desktop ? 0 : AppSpace.gutter),
    child: Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(header: true, child: Text(title, style: desktop ? AppType.display : AppType.title2)),
          for (final String line in lines)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s8),
              child: Text(line, style: AppType.subhead.copyWith(color: AppColors.inkSecondary)),
            ),
        ],
      ),
    ),
  );
}
