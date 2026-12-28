// The Settings switches in the SERVER build: kept on LCM's server, one choice per student on every device (export F,
// 2026-12-27). The practice copy never reads this file: its switches stay on the phone
// (features/settings/data/notification_settings.dart).
//
// Until export F a switch lived in the browser only, under a key that names no student. The server now keeps it (a
// switch is off there when any of its kinds is: [serverKindsOfSwitch]), and leaves a switched-off kind out of the
// bell's number. What this browser stores is the copy the Settings page shows.
//
// AT SIGN-IN, once the profile is known, three steps IN THIS ORDER ([ServerSwitches]). In another order the first
// sign-in after the update would wipe every switch a student had off: the server has nothing saved for them yet, so
// writing its empty answer over the browser's values first would leave nothing to send up.
//   1. Ask the server which kinds are off. No answer: change nothing and stop. The browser's values stay, and
//      nothing is said (a server one release behind does not have the call).
//   2. If this browser's values were never taken up ([switchesTakenKey]; the house pattern, takePerPhoneList in
//      core/storage/preferences.dart: the first student to sign in gets what the browser had): when the server has
//      nothing off, send up every switch the browser holds as off, and mark the values as taken only when every one
//      of those calls got through; when the server has something off, mark them as taken and send nothing. A call
//      that did not get through leaves the values and the mark alone and stops: the next sign-in tries again.
//   3. Only then write the server's answer over what the browser holds.
//
// AN UPLOAD THAT STOPS PART-WAY. It is one call per switch, and between two of them a call can fail, the page can be
// reloaded or closed, or the student can sign out. The switches sent before that are then off on the server, so at
// the next sign-in its answer is no longer empty, and the rest would be lost as "send nothing". So before the first
// call leaves, the browser writes down whose upload it is and which switches are still to send
// ([switchesUploadForKey]), and strikes each one off as its call answers. When that student's steps run again they
// send exactly what is left, whatever the server holds by then. Another student's sign-in on the same browser leaves
// the note alone and sends nothing of it: those old values are spoken for.
//
// ASKED AGAIN, when LCM comes back to the front (as the bell is) and when the Settings page opens: a switch flipped on
// the student's phone shows here without a reload. It is the same three steps. With the values taken, that is the
// question and step 3; an upload that stopped is tried again. No answer changes nothing.
//
// A TAP changes the switch at once and tells the server, naming the switch's first kind; the server saves the choice
// for the whole switch. If that did not get through the switch goes back, and the Settings page says so
// ([switchNotSavedWords]). A switch's next call leaves only once the one before it has its answer
// ([ServerSwitches._send]): two calls on their way together could land in the other order, and the server would keep
// the older choice.
import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lcm_client/lcm_client.dart' as api;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/demo/outcome.dart';
import '../../../core/storage/preferences.dart';
import '../../auth/data/session.dart';
import '../../settings/data/notification_settings.dart';
import 'server_notification_words.dart';
import 'server_notifications.dart';

/// Set once this browser's switch values of before export F were taken up to the server, or met a student who
/// already has choices there. From then on the browser's values are only a copy of the signed-in student's.
const String switchesTakenKey = 'lcm.notify.taken';

/// The upload of those values, from just before its first call until it is finished: the student it is for, then the
/// switches still to send, by name ("12|messages,ratings").
const String switchesUploadForKey = 'lcm.notify.upload_for';

/// What [switchesUploadForKey] says, or null when no upload is unfinished.
({String student, Set<NotificationKind> left})? _unfinishedUpload(SharedPreferences prefs) {
  final List<String> parts = (prefs.getString(switchesUploadForKey) ?? '').split('|');
  if (parts.length != 2) return null;
  final List<String> names = parts.last.split(',');
  return (
    student: parts.first,
    left: <NotificationKind>{
      for (final NotificationKind kind in NotificationKind.values)
        if (names.contains(kind.name)) kind,
    },
  );
}

/// Writes down that [student]'s upload still has [left] to send; with nothing left, the note goes.
Future<void> _noteUpload(SharedPreferences prefs, String student, Set<NotificationKind> left) => left.isEmpty
    ? prefs.remove(switchesUploadForKey)
    : prefs.setString(
        switchesUploadForKey,
        '$student|${left.map((NotificationKind kind) => kind.name).join(',')}',
      );

/// The server has [student]'s choice for the switch [kind]: their upload, if one is unfinished, no longer sends it.
Future<void> _strikeOff(SharedPreferences prefs, String student, NotificationKind kind) async {
  final ({String student, Set<NotificationKind> left})? upload = _unfinishedUpload(prefs);
  if (upload == null || upload.student != student || !upload.left.contains(kind)) return;
  await _noteUpload(prefs, student, <NotificationKind>{...upload.left}..remove(kind));
}

/// What the Settings page says when a switch could not be saved; the switch has gone back by then. Nothing was
/// typed, so it is the sentence a one-button question gets, which speaks of no entries.
String switchNotSavedWords(Outcome outcome) => switch (outcome) {
      Succeeded() => '',
      NotAllowed(:final String reason) => reason,
      Invalid(:final Map<String, String> problems) => problems.values.first,
      final Failed failed => failed.confirmSentence('Not saved'),
    };

/// One switch's taps on their way to the server.
class _Taps {
  _Taps(this.saved);

  /// What the server holds, as far as the answers so far say: the value before the first tap, then the choice of
  /// the latest tap that got through.
  bool saved;

  /// The number of the tap [saved] came from (0: none got through yet), and of the latest tap made.
  int savedBy = 0;
  int made = 0;

  /// Calls still without an answer.
  int waiting = 0;
}

/// Keeps the Settings switches in step with the server. Its value is true once the three steps ran to their end for
/// this sign-in, and false until then (they stop at no answer, and at an upload that did not get through).
class ServerSwitches extends Notifier<bool> {
  /// Raised each time this is built afresh (another student signed in, or nobody): an answer to a call made before
  /// that belongs to the earlier student, and is thrown away.
  int _round = 0;

  /// True while the three steps run: they are not started a second time beside themselves.
  bool _running = false;

  /// The switches the student tapped since the steps running now began, or whose taps were still on their way then:
  /// their own calls carry them to the server, so the steps neither send them nor write an older answer over them.
  final Set<NotificationKind> _touched = <NotificationKind>{};

  final Map<NotificationKind, _Taps> _taps = <NotificationKind, _Taps>{};

  /// For each switch, its newest call: done once that call has its answer, whatever the answer was.
  final Map<NotificationKind, Future<void>> _newest = <NotificationKind, Future<void>>{};

  NotificationsApi get _api => ref.read(notificationsApiProvider);

  @override
  bool build() {
    _round += 1;
    _running = false;
    _touched.clear();
    _taps.clear();
    _newest.clear();
    final String? student = ref.watch(signedInStudentIdProvider);
    final int round = _round;
    if (student == null) return false;
    final AppLifecycleListener lifecycle = AppLifecycleListener(onResume: () => unawaited(askAgain()));
    ref.onDispose(lifecycle.dispose);
    unawaited(Future<void>.microtask(() => _inStep(student, round)));
    return false;
  }

  /// Asks the server again which switches are off, and brings this browser's copy in step with the answer: called when
  /// LCM comes back to the front and when the Settings page opens. Nothing happens with no student signed in, or while
  /// the steps are running already.
  Future<void> askAgain() async {
    if (!ref.mounted) return;
    final String? student = ref.read(signedInStudentIdProvider);
    if (student != null) await _inStep(student, _round);
  }

  Future<void> _inStep(String student, int round) async {
    if (!ref.mounted || round != _round || _running) return;
    _running = true;
    _touched
      ..clear()
      ..addAll(_taps.keys);
    try {
      await _steps(student, round);
    } finally {
      if (round == _round) _running = false;
    }
  }

  /// Tells the server that the switch [kind] is on or off, once the switch's call before this one has its answer. Null
  /// when the student signed out meanwhile: the call is then not made, for it would save this student's choice to the
  /// next one.
  Future<Outcome?> _send(NotificationKind kind, {required bool on}) async {
    final int round = _round;
    final Future<void>? before = _newest[kind];
    final Completer<void> answered = Completer<void>();
    _newest[kind] = answered.future;
    try {
      if (before != null) {
        await before;
        if (!ref.mounted || round != _round) return null;
      }
      return await _api.setSwitch(serverKindsOfSwitch[kind]!.first, on: on);
    } finally {
      answered.complete();
    }
  }

  /// The three steps, in the order the top of this file gives. [round] is the sign-in they belong to.
  Future<void> _steps(String student, int round) async {
    bool stale() => !ref.mounted || round != _round;
    final SharedPreferences prefs = ref.read(sharedPreferencesProvider);

    // 1. Which kinds are off on the server. A switch is off when any of its kinds is.
    final List<api.NotificationKind>? answer = await _api.kindsOff();
    if (answer == null || stale()) return;
    final Set<NotificationKind> off = <NotificationKind>{
      for (final api.NotificationKind kind in answer) ?switchOfServerKind(kind),
    };

    // 2. The values this browser kept before export F, taken up once: what this student's unfinished upload has left,
    // or all of them when nobody took them up and the server has nothing off.
    final bool taken = prefs.getBool(switchesTakenKey) ?? false;
    final ({String student, Set<NotificationKind> left})? begun = _unfinishedUpload(prefs);
    Set<NotificationKind> left = const <NotificationKind>{};
    if (begun != null) {
      if (begun.student == student) left = begun.left;
    } else if (!taken && off.isEmpty) {
      left = <NotificationKind>{
        for (final NotificationKind kind in NotificationKind.values)
          if (!_touched.contains(kind) && !ref.read(notificationSwitchProvider(kind))) kind,
      };
      // Written down before the first call leaves: from then on the page may go away at any moment.
      await _noteUpload(prefs, student, left);
      if (stale()) return;
    }
    bool stopped = false;
    for (final NotificationKind kind in left) {
      // A tap's own call takes it off the note once the server has saved it ([set]).
      if (_touched.contains(kind)) continue;
      final Outcome? sent = await _send(kind, on: false);
      // Even when the student has signed out meanwhile: the server has it.
      if (sent is Succeeded) await _strikeOff(prefs, student, kind);
      if (stale()) return;
      if (sent is! Succeeded) {
        stopped = true;
        break;
      }
      off.add(kind);
    }
    // What could not be sent yet still shows off. Stopped: the mark stays as it is, and the next time goes on from
    // here.
    off.addAll(left);
    if (!stopped && !taken) unawaited(prefs.setBool(switchesTakenKey, true));

    // 3. Only now: the server's answer (with what was just sent up) over what the browser holds.
    for (final NotificationKind kind in NotificationKind.values) {
      final bool on = !off.contains(kind);
      if (_touched.contains(kind)) {
        // Not written over. If none of its taps gets through, this is what it goes back to.
        final _Taps? taps = _taps[kind];
        if (taps != null && taps.savedBy == 0) taps.saved = on;
        continue;
      }
      if (ref.read(notificationSwitchProvider(kind)) == on) continue;
      ref.read(notificationSwitchProvider(kind).notifier).set(on: on);
    }
    if (!stopped) state = true;
  }

  /// A tap on the switch [kind]: shown at once, then saved on the server for every kind of the switch. Answers with
  /// what the server said; when it is not a success the switch has gone back to what the server holds. Null when the
  /// tap was still waiting its turn as the student signed out: nothing was sent, and there is nobody to tell.
  Future<Outcome?> set(NotificationKind kind, {required bool on}) async {
    final int round = _round;
    final String? student = ref.read(signedInStudentIdProvider);
    final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
    final NotificationSwitch local = ref.read(notificationSwitchProvider(kind).notifier);
    final _Taps taps = _taps.putIfAbsent(kind, () => _Taps(ref.read(notificationSwitchProvider(kind))));
    final int tap = taps.made += 1;
    taps.waiting += 1;
    _touched.add(kind);
    local.set(on: on);
    final Outcome? outcome = await _send(kind, on: on);
    // Newer than what an unfinished upload would still send for this switch.
    if (outcome is Succeeded && student != null) unawaited(_strikeOff(prefs, student, kind));
    if (!ref.mounted || round != _round) return outcome;
    // Two quick taps make two calls, one after the other: the later tap that got through is what the server holds.
    if (outcome is Succeeded && tap > taps.savedBy) {
      taps.saved = on;
      taps.savedBy = tap;
    }
    taps.waiting -= 1;
    if (taps.waiting > 0) return outcome;
    // Every call has its answer: the switch shows what the server holds.
    _taps.remove(kind);
    if (ref.read(notificationSwitchProvider(kind)) != taps.saved) local.set(on: taps.saved);
    // No tap got through, so nothing of the student's is newer than the server's answer: the sign-in steps, if they
    // are still waiting, may write over this switch after all.
    if (taps.savedBy == 0) _touched.remove(kind);
    // The bell's number leaves a switched-off kind out, so it may have changed with this.
    if (taps.savedBy > 0 && ref.exists(serverNotificationsProvider)) {
      unawaited(ref.read(serverNotificationsProvider.notifier).refresh());
    }
    return outcome;
  }
}

final NotifierProvider<ServerSwitches, bool> serverSwitchesProvider =
    NotifierProvider<ServerSwitches, bool>(ServerSwitches.new);
