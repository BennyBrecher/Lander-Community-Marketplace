// What the create-an-account wizard has collected so far, and the wizard's steps in order. SRS 3.1, Account
// Creation: "a multistage onboarding wizard" asking 1. the college, 2. a unique username and password, 3. the
// major, 4. a profile picture. The school email step sits after the college, because SRS 2.2 lets only verified
// students in, and the college decides which email endings count.
//
// The SERVER build's wizard is shorter and ends differently (SDD 7.4). Keycloak's own pages already took the school
// email, the username and the password, and verified the email, before the wizard opens. So its four screens are:
// College (confirm the one matched from the email), Major, Profile picture, Alerts. [OnboardingStep.inOrder] is the
// list for the build that is running.
//
// The draft lives in a Riverpod Notifier, not in each screen, so going Back to a step finds everything typed
// there still in place (SRS 4.1.1: entries are kept). In the demo build it lives only in memory: the password in it
// is never saved. In the server build there is no password in it, and the answers so far and the screen reached are
// kept in the browser, so a student who closes LCM mid-wizard comes back to the screen they left (SDD 7.4).
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/backend/backend.dart';
import '../../../../core/storage/preferences.dart';
import '../../data/account_rules.dart';
import '../../data/lander_email.dart';
import '../../data/major_providers.dart';
import '../../data/server_session.dart';
import '../../data/tenants.dart';

/// Every step either build's wizard can have. Each step's [name] is the last part of its address
/// (/onboarding/college). A build uses only the steps in [inOrder].
enum OnboardingStep {
  college,
  email,
  account,
  major,
  photo,
  alerts;

  /// The steps of the wizard in THIS build, first to last.
  static const List<OnboardingStep> inOrder = usesServer
      ? <OnboardingStep>[college, major, photo, alerts]
      : <OnboardingStep>[college, email, account, major, photo];

  /// 1 to 5 (1 to 4 in the server build), for "Step 2 of 5".
  int get number => inOrder.indexOf(this) + 1;

  /// The step after this one, or null after the last.
  OnboardingStep? get next {
    final int at = inOrder.indexOf(this);
    return at >= 0 && at + 1 < inOrder.length ? inOrder[at + 1] : null;
  }

  /// The step called [name] in this build's wizard, or null when there is none.
  static OnboardingStep? byName(String name) {
    for (final OnboardingStep step in inOrder) {
      if (step.name == name) return step;
    }
    return null;
  }
}

@immutable
class OnboardingDraft {
  const OnboardingDraft({
    this.tenantId,
    this.email = '',
    this.username = '',
    this.password = '',
    this.passwordRepeat = '',
    this.major,
    this.photo,
  });

  /// The chosen college's id, or null before one is chosen.
  final String? tenantId;
  final String email;
  final String username;
  final String password;
  final String passwordRepeat;
  final String? major;

  /// The chosen profile picture, or null for initials.
  final Uint8List? photo;

  /// A copy with some fields replaced. [clearPhoto] removes the picture (null alone means "keep it").
  OnboardingDraft copyWith({
    String? tenantId,
    String? email,
    String? username,
    String? password,
    String? passwordRepeat,
    String? major,
    Uint8List? photo,
    bool clearPhoto = false,
  }) =>
      OnboardingDraft(
        tenantId: tenantId ?? this.tenantId,
        email: email ?? this.email,
        username: username ?? this.username,
        password: password ?? this.password,
        passwordRepeat: passwordRepeat ?? this.passwordRepeat,
        major: major ?? this.major,
        photo: clearPhoto ? null : (photo ?? this.photo),
      );

  /// The chosen college, or null before one is chosen.
  Tenant? get tenant => tenantId == null ? null : tenantById(tenantId!);

  /// True when [step]'s answer is filled in and passes its rules. (Whether a username or email is already taken
  /// is checked by the step itself, against the accounts on the phone.) The picture is optional, so the last step
  /// is always done.
  bool isDone(OnboardingStep step) => switch (step) {
        OnboardingStep.college => tenant != null,
        OnboardingStep.email => tenant != null && isSchoolEmail(email, tenant!.emailDomains),
        OnboardingStep.account => usernameProblem(username) == null &&
            passwordProblem(password) == null &&
            passwordRepeatProblem(password, passwordRepeat) == null,
        OnboardingStep.major => major != null,
        OnboardingStep.photo => true,
        OnboardingStep.alerts => true,
      };

  /// The first step before [step] that is not done yet, or null when all of them are. The router sends an
  /// address that skips ahead (typed by hand, or left over from an earlier visit) back to that step.
  OnboardingStep? firstUnfinishedBefore(OnboardingStep step) {
    for (final OnboardingStep earlier in OnboardingStep.inOrder) {
      if (earlier == step) break;
      if (!isDone(earlier)) return earlier;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is OnboardingDraft &&
      other.tenantId == tenantId &&
      other.email == email &&
      other.username == username &&
      other.password == password &&
      other.passwordRepeat == passwordRepeat &&
      other.major == major &&
      identical(other.photo, photo);

  @override
  int get hashCode =>
      Object.hash(tenantId, email, username, password, passwordRepeat, major, identityHashCode(photo));
}

/// The storage key the server build keeps the student [accountId]'s unfinished wizard under: the college once
/// confirmed, the major once chosen, and the screen reached. Only this file reads or writes it.
String onboardingProgressKeyFor(String accountId) => 'lcm.auth.onboarding.$accountId';

/// The wizard's entries. In the demo build the login screen resets it each time the wizard is opened and the last
/// step resets it once the account is made. In the server build it belongs to the student who is signed in and
/// still onboarding: it starts from what that student answered before, and every change is saved.
class OnboardingDraftNotifier extends Notifier<OnboardingDraft> {
  @override
  OnboardingDraft build() {
    if (!usesServer) return const OnboardingDraft();
    // Watching the student makes the draft start again, from that student's kept answers, when someone else signs
    // in on this browser.
    ref.watch(serverSessionProvider.select(_onboardingStudent));
    // And again when the list of majors changes: the kept major may have a new name, or have left the list.
    ref.watch(majorCatalogProvider);
    return _kept();
  }

  /// The id of the student whose wizard this is: the one signed in and still onboarding (server build), or null.
  static String? _onboardingStudent(ServerSessionState s) => s.step == SignInStep.onboarding ? s.account?.id : null;

  /// Read fresh every time, never remembered from the last build: the router asks "which screen do they belong
  /// at?" in the same instant the session says "onboarding", before this provider has been rebuilt for them.
  /// Always null in the demo build, which has no server session to ask (and keeps nothing between visits).
  String? get _studentId => usesServer ? _onboardingStudent(ref.read(serverSessionProvider)) : null;

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  /// The answers the browser kept for this student, as a draft. The major is given by the name it has now. One that is
  /// not on the list counts as not answered, so the wizard asks for it again; the browser still keeps it, for a list
  /// that has it after all (the server's, when the built-in copy stood in until now).
  OnboardingDraft _kept() {
    final Map<String, Object?> saved = _saved();
    final String? major = saved['major'] as String?;
    return OnboardingDraft(
      tenantId: saved['tenant'] as String?,
      major: major == null ? null : ref.read(majorCatalogProvider).settled(major),
    );
  }

  /// What the browser kept for this student, or an empty map (nothing kept, nobody onboarding, unreadable text).
  Map<String, Object?> _saved() {
    final String? id = _studentId;
    final String? text = id == null ? null : _prefs.getString(onboardingProgressKeyFor(id));
    if (text == null) return const <String, Object?>{};
    try {
      return jsonDecode(text) as Map<String, Object?>;
    } on Object {
      return const <String, Object?>{};
    }
  }

  /// Keeps [answers] in the browser, beside what is there already. (`setString` updates the in-memory copy at once and
  /// writes the file in the background.)
  void _keep(Map<String, Object?> answers) {
    final String? id = _studentId;
    if (!usesServer || id == null) return;
    unawaited(_prefs.setString(onboardingProgressKeyFor(id), jsonEncode(answers)));
  }

  void update(OnboardingDraft Function(OnboardingDraft draft) change) {
    state = change(state);
    _keep(<String, Object?>{..._saved(), 'tenant': ?state.tenantId, 'major': ?state.major});
  }

  /// Server build: LCM refused the major at Done. It counts as not answered from now on, whatever the app's own list
  /// says of it.
  void forgetMajor() {
    _keep(_saved()..remove('major'));
    state = OnboardingDraft(tenantId: state.tenantId);
  }

  void reset() {
    state = const OnboardingDraft();
    final String? id = _studentId;
    if (usesServer && id != null) unawaited(_prefs.remove(onboardingProgressKeyFor(id)));
  }

  /// Server build: notes that the student is on [step] now, so the next sign-in comes back to it. The answers kept
  /// so far are written back as they are.
  void reached(OnboardingStep step) => _keep(<String, Object?>{..._saved(), 'step': step.name});

  /// Server build: the screen to open the wizard at. It is the one the student left, unless an earlier one is
  /// still unanswered (then that one), and the first screen for a student who never started.
  OnboardingStep resumeStep() {
    final OnboardingStep left =
        OnboardingStep.byName(_saved()['step'] as String? ?? '') ?? OnboardingStep.inOrder.first;
    return _kept().firstUnfinishedBefore(left) ?? left;
  }

  /// The first step before [step] that is still unanswered, or null when [step] may open. The router asks this
  /// before showing a wizard screen. In the server build it is answered from the kept answers (every change is
  /// kept at once), for the same reason [_studentId] is read fresh.
  OnboardingStep? unfinishedBefore(OnboardingStep step) =>
      (usesServer ? _kept() : state).firstUnfinishedBefore(step);
}

final NotifierProvider<OnboardingDraftNotifier, OnboardingDraft> onboardingDraftProvider =
    NotifierProvider<OnboardingDraftNotifier, OnboardingDraft>(OnboardingDraftNotifier.new);

/// Why LCM refused the major at Done, for the Major step to say, or null. Gone once another major is picked.
class MajorRefusal extends Notifier<String?> {
  @override
  String? build() => null;

  void say(String? sentence) => state = sentence;
}

final NotifierProvider<MajorRefusal, String?> majorRefusalProvider =
    NotifierProvider<MajorRefusal, String?>(MajorRefusal.new);
