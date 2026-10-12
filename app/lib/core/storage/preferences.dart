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
