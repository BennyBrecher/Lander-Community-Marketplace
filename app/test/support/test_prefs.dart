// Test helper: pretend phone storage with nothing in it, for a ProviderContainer a test builds itself (the tests of
// the server build live outside test/, where the storage's test-only switch may not be called directly).
import 'package:shared_preferences/shared_preferences.dart';

/// Empty pretend storage, opened.
Future<SharedPreferences> emptyTestPrefs() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  return SharedPreferences.getInstance();
}
