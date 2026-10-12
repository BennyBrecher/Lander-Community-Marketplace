// Who is signed in: the accepted Lander email, remembered on the phone so the app opens signed-in next time.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences.dart';
import 'lander_email.dart';

/// The storage key the accepted email is saved under. Only this file reads or writes it.
const String sessionEmailKey = 'lcm.auth.email';

/// The signed-in email, or null when nobody is signed in. The router watches this to decide whether to show the
/// sign-in gate.
///
/// A Notifier is Riverpod's "a value plus the methods allowed to change it" class: screens call
/// `ref.read(sessionProvider.notifier).signIn(...)`, and everything that watches `sessionProvider` updates.
class SessionNotifier extends Notifier<String?> {
  @override
  String? build() {
    final String? saved = ref.watch(sharedPreferencesProvider).getString(sessionEmailKey);
    // A saved address that would not pass today's rule counts as signed out.
    if (saved == null || !isLanderEmail(saved)) return null;
    return saved;
  }

  /// Accepts [email] if it is a Lander address, remembers it, and returns true. Returns false (and changes
  /// nothing) for any other address.
  bool signIn(String email) {
    if (!isLanderEmail(email)) return false;
    final String accepted = email.trim().toLowerCase();
    // setString updates the in-memory copy at once and writes the file in the background; `unawaited` says we
    // are choosing not to wait for the file write.
    unawaited(ref.read(sharedPreferencesProvider).setString(sessionEmailKey, accepted));
    state = accepted;
    return true;
  }

  /// Forgets the email; the router sends the app back to the sign-in gate.
  void signOut() {
    unawaited(ref.read(sharedPreferencesProvider).remove(sessionEmailKey));
    state = null;
  }
}

final NotifierProvider<SessionNotifier, String?> sessionProvider =
    NotifierProvider<SessionNotifier, String?>(SessionNotifier.new);
