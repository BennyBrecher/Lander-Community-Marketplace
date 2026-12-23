// "Discard changes?": what an edited form asks before it is left (the listing form, the service form and the Looking
// For form, new and edit; and, since 2026-12-17, the page that settles a Looking For request). Approved by Benny,
// 2026-12-16: leaving an edited form used to throw the edits away without asking.
//
// THE RULE. A form is CHANGED when what it holds differs from what it opened with (the form decides: each compares its
// draft with the draft it started from, so a change put back exactly is no change). Leaving a changed form asks first;
// leaving an unchanged one asks nothing; a save, a post, a delete or a take-down never asks ([AsksBeforeDiscarding.
// release]); and neither does the sign-in ending (the router says so, app_router.dart).
//
// ONE PLACE CATCHES EVERY WAY OUT. Each form's route is an [AsksFirstRoute]: go_router's route whose `onExit` is
// [askBeforeDiscarding]. go_router calls it whenever that route is about to leave the page stack, whatever the cause:
//   - the form's own Cancel (leave_page.dart: a pop, or `go` when the form is the only page open);
//   - the phone's back swipe and Android's back button (a pop);
//   - the browser's Back and Forward (the browser hands the router another address);
//   - a line of the laptop frame's rail, a tab or one at its foot (`go`, or a replace: student_frame.dart). A tab
//     asks before its `go` instead ([goAskingFirst]): a `go` that `onExit` refuses leaves a second history entry.
// It answers at once (go on) when the form is unchanged, or released, and otherwise asks, and the route leaves only on
// "Discard". So the frame needed no hook of its own.
//
// ONLY WHILE THERE IS SOMETHING TO ASK. go_router makes every pop of a route that has an `onExit` wait a moment (until
// the answer), even when the answer is "go on" at once. Code that opens a sheet just after leaving a form ("Did it
// sell?" after a delete) relies on the form being gone at once, so a form's route has its `onExit` only while some
// open form must ask: unchanged or saved, it leaves exactly as it did before this file existed.
//
// The question is the app's own confirm (confirm_sheet.dart): a sheet on a phone, a dialog in the middle of a laptop's
// window, with "Keep editing" as the safe choice: the keyboard starts on it there, and Escape or a click outside the
// dialog (or a tap above the sheet, or pulling it down) keeps editing.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../demo/outcome.dart';
import 'confirm_sheet.dart';
import 'dashboard/dashboard_layout.dart';

/// Put around a form's page. [changed] is the form's own answer, given each time it is drawn: true when what is
/// typed or chosen differs from what the form opened with.
class AsksBeforeDiscarding extends StatefulWidget {
  const AsksBeforeDiscarding({required this.changed, required this.child, super.key});

  final bool changed;
  final Widget child;

  /// Lets the form that [context] is in be left without asking: called just before a successful save, post, delete or
  /// take-down closes it.
  static void release(BuildContext context) => _AsksBeforeDiscardingState._open[_pageKeyOf(context)]?._released = true;

  @override
  State<AsksBeforeDiscarding> createState() => _AsksBeforeDiscardingState();
}

/// The key of the page (go_router's page key) that [context] is drawn in, or null outside a page.
LocalKey? _pageKeyOf(BuildContext context) {
  final RouteSettings? settings = ModalRoute.of(context)?.settings;
  return settings is Page<Object?> ? settings.key : null;
}

class _AsksBeforeDiscardingState extends State<AsksBeforeDiscarding> {
  /// Every form now open, by the key of its page: how [askBeforeDiscarding], which go_router hands only the leaving
  /// route's state, finds the form on it.
  static final Map<LocalKey, _AsksBeforeDiscardingState> _open = <LocalKey, _AsksBeforeDiscardingState>{};

  LocalKey? _page;

  /// True once the form was saved (or deleted, or taken down), or "Discard" was pressed: it goes without asking.
  bool _released = false;

  /// True while the question is on screen: a second way out tried meanwhile (the browser's Back over the dialog)
  /// does nothing.
  bool _asking = false;

  bool get _mustAsk => mounted && widget.changed && !_released;

  /// True while some open form must ask before it is left.
  static bool get _anyMustAsk => _open.values.any((_AsksBeforeDiscardingState form) => form._mustAsk);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final LocalKey? page = _pageKeyOf(context);
    if (page == _page) return;
    _forget();
    _page = page;
    if (page != null) _open[page] = this;
  }

  void _forget() {
    if (_page != null && identical(_open[_page], this)) _open.remove(_page);
  }

  @override
  void dispose() {
    _forget();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A form's route: go_router's [GoRoute], with [askBeforeDiscarding] as its `onExit` while an open form must ask, and
/// none otherwise (see the top of this file). [leaveQuietly] true lets every form go unasked: the sign-in has ended.
class AsksFirstRoute extends GoRoute {
  AsksFirstRoute({required super.path, required super.pageBuilder, required this.leaveQuietly});

  final bool Function() leaveQuietly;

  @override
  ExitCallback? get onExit => !leaveQuietly() && _AsksBeforeDiscardingState._anyMustAsk ? askBeforeDiscarding : null;
}

/// A form route's `onExit` (go_router): true lets the route go. Unchanged or released: true at once. Changed: asks
/// "Discard changes?" over the form, and answers true only for "Discard".
FutureOr<bool> askBeforeDiscarding(BuildContext context, GoRouterState state) {
  final _AsksBeforeDiscardingState? form = _AsksBeforeDiscardingState._open[state.pageKey];
  if (form == null || !form._mustAsk) return true;
  if (form._asking) return false;
  return _ask(form);
}

Future<bool> _ask(_AsksBeforeDiscardingState form) async {
  form._asking = true;
  _settleSwipe(form.context);
  final bool discard = await askDiscardChanges(form.context);
  form._asking = false;
  if (discard) form._released = true;
  return discard;
}

/// Goes to [path] with go_router's `go` (the laptop rail's tabs do), asking "Discard changes?" FIRST when the page in
/// front is a form that must ask, and going only on "Discard".
///
/// Why not leave it to the route's `onExit`, as every other way out does: when `onExit` refuses a `go`, go_router puts
/// the form back by reporting its address to the browser as a NEW history entry. The form was then in the browser's
/// history twice, so the next Back landed on the form's second entry, and "Discard" there left the student on the
/// form (the laptop review of 2026-12-17). Asked first, a kept form is never navigated away from, and the history is
/// untouched.
Future<void> goAskingFirst(GoRouter router, String path) async {
  RouteMatchBase? top = router.routerDelegate.currentConfiguration.matches.lastOrNull;
  while (top is ShellRouteMatch && top.matches.isNotEmpty) {
    top = top.matches.last;
  }
  final _AsksBeforeDiscardingState? form = top == null ? null : _AsksBeforeDiscardingState._open[top.pageKey];
  if (form != null && form._mustAsk && top?.route is AsksFirstRoute) {
    final AsksFirstRoute route = top!.route as AsksFirstRoute;
    if (!route.leaveQuietly()) {
      if (form._asking) return;
      if (!await _ask(form)) return;
    }
  }
  router.go(path);
}

/// The question itself: "Discard changes?", "Keep editing" or "Discard". Completes with true for "Discard".
Future<bool> askDiscardChanges(BuildContext context) => showConfirmSheet(
      context,
      title: 'Discard changes?',
      message: 'The changes you made on this form will be lost.',
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
      notDone: 'Not discarded',
      onConfirm: () => const Succeeded(),
      confirmKey: const Key('discard-confirm'),
      cancelKey: const Key('discard-keep'),
      // In a laptop-width window a dialog in the middle of it, as the listing form's delete question is.
      asDialog: isDesktopWidth(context),
      safeFirst: true,
    );

/// A back swipe let go past half way pops the page, and the pop is refused while the question is asked: the page would
/// stay where the finger left it, half off the screen. The phone's page route slides it back into place
/// (student_frame.dart, [SettlesAfterRefusedPop]).
void _settleSwipe(BuildContext context) {
  final Object? route = ModalRoute.of(context);
  if (route is SettlesAfterRefusedPop) route.settle();
}

/// A page route that can slide its page back into place after a back swipe whose pop was refused.
abstract interface class SettlesAfterRefusedPop {
  void settle();
}
