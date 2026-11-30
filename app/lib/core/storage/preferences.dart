// The one shared_preferences handle the whole app uses: small key/value storage on the phone that survives a restart.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opening the storage is asynchronous (it reads a file), so main() opens it ONCE before the first frame and hands
/// it in with `sharedPreferencesProvider.overrideWithValue(prefs)`. A test hands in a fake the same way.
///
/// If nobody hands one in, reading this provider throws on purpose, so a forgotten override shows up as a clear
/// error instead of data silently not being saved.
///
/// Each feature keeps its OWN storage key next to the code that uses it, so no feature needs to know another's keys.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (Ref ref) => throw StateError(
    'sharedPreferencesProvider was not overridden. main() and every test must pass '
    'sharedPreferencesProvider.overrideWithValue(prefs) to ProviderScope / ProviderContainer.',
  ),
);

/// Moves a list an earlier build kept ONCE for the whole phone, under [perPhoneKey], into one student's own list
/// under [accountKey], and removes the phone-wide copy, so no other student on the phone ever sees it. Nothing
/// happens once the phone-wide copy is gone. Returns the student's list, the moved entries added at the end.
///
/// Used in SRS slice 5, when bookmarks and recent searches became each student's own (SRS 3.3: a bookmark is kept
/// "in the user's archive collection"): the student signed in when the new build first opens gets what the phone
/// had, or, if nobody is signed in then, the first student to sign in.
List<String> takePerPhoneList(SharedPreferences prefs, {required String perPhoneKey, required String accountKey}) {
  final List<String> own = prefs.getStringList(accountKey) ?? const <String>[];
  final List<String>? perPhone = prefs.getStringList(perPhoneKey);
  if (perPhone == null) return own;
  final List<String> merged = <String>{...own, ...perPhone}.toList();
  // Both writes finish in the background; the list returned is already the merged one.
  prefs.setStringList(accountKey, merged).ignore();
  prefs.remove(perPhoneKey).ignore();
  return merged;
}
