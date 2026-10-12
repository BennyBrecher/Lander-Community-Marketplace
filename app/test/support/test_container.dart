// Test helper: a Riverpod container with pretend phone storage and a frozen clock, so provider tests are repeatable.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The fixed "now" every provider test uses.
final DateTime testNow = DateTime(2026, 9, 29, 12);

/// A ProviderContainer (the place Riverpod keeps provider values, without any screen) whose storage starts with
/// [stored] and whose clock is frozen at [testNow]. It is disposed automatically when the test ends.
Future<ProviderContainer> makeContainer({Map<String, Object> stored = const <String, Object>{}}) async {
  SharedPreferences.setMockInitialValues(stored);
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final ProviderContainer container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      listingsLaunchTimeProvider.overrideWithValue(testNow),
      listingsClockProvider.overrideWithValue(() => testNow),
    ],
  );
  addTearDown(container.dispose);
  return container;
}
