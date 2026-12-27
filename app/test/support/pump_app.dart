// Test helper: builds the whole app on a pretend iPhone, so every widget test starts the same way.
//
// A widget test builds the app inside a pretend screen (no phone, no simulator) and lets the test tap and read it.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/app.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The reference phone from the design spec: 440 x 956 points, 3 real pixels per point, with 62 points kept
/// clear at the top for the clock and camera and 34 at the bottom for the home bar.
const Size phoneSize = Size(440, 956);
const double phonePixelRatio = 3;
const double phoneSafeTop = 62;
const double phoneSafeBottom = 34;

/// The demo student's school email (made up, like him). He is who [pumpApp] signs in with `signedIn: true`.
final String testEmail = demoStudent.email;

/// The moment every widget test runs at: noon on 29 September 2026. The demo listings' times are measured from
/// when the app started, so with the clock frozen here a countdown reads the same on every run ("1h 12m").
final DateTime appTestNow = DateTime(2026, 9, 29, 12);

/// A widget test that runs as if on an iPhone. (A plain `testWidgets` pretends to be an Android phone, which
/// lays a few things out differently: for one, it lifts the tab bar above Android's own navigation bar.)
void testOnPhone(String description, Future<void> Function(WidgetTester tester) body) {
  testWidgets(description, body, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}

/// Makes the pretend screen the size and shape of the reference phone.
void usePhoneScreen(WidgetTester tester) {
  tester.view.devicePixelRatio = phonePixelRatio;
  tester.view.physicalSize = phoneSize * phonePixelRatio;
  tester.view.padding = const FakeViewPadding(
    top: phoneSafeTop * phonePixelRatio,
    bottom: phoneSafeBottom * phonePixelRatio,
  );
  tester.view.viewPadding = tester.view.padding;
  addTearDown(tester.view.reset);
}

/// Builds the app with pretend storage. [signedIn] makes the phone "remember" that the demo student, Yoni Adler
/// (features/auth/data/people.dart), signed in last time, so the app opens on Home; [sessionId] remembers some
/// other account id instead (one made on the "phone" through [stored], or one that no longer exists).
/// [overrides] swaps in pretend versions of other providers (a photo library that hands back a test picture).
///
/// Glass is drawn in [mode], `solid` unless a test asks otherwise: a test has no graphics chip to run the glass
/// shader on (spec 3.3, "always in tests"). [stillness] turns on the iPhone's Reduce Motion, which stops the
/// animations that never end (a pulsing "Live" dot), so `pumpAndSettle` can finish.
Future<void> pumpApp(
  WidgetTester tester, {
  bool signedIn = false,
  String? sessionId,
  GlassMode mode = GlassMode.solid,
  bool stillness = true,
  Map<String, Object> stored = const <String, Object>{},
  DateTime? now,
  DateTime Function()? clock,
  List<Override> overrides = const <Override>[],
}) async {
  final DateTime launched = now ?? appTestNow;
  // [clock] lets a test move time forward: it hands in a function that reads a variable the test changes.
  final DateTime Function() tellTime = clock ?? () => launched;
  usePhoneScreen(tester);
  if (stillness) {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  // `?session` means "add this entry only when session is not null".
  final String? session = sessionId ?? (signedIn ? demoStudentId : null);
  SharedPreferences.setMockInitialValues(<String, Object>{sessionKey: ?session, ...stored});
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        glassModeProvider.overrideWithValue(mode),
        // The clock is frozen, so "posted 5h ago" and "ends in 1h 12m" never change between runs. It is the WALL
        // clock that is frozen, so the demo clock's "Jump ahead 31 days" still moves the app's time in a test.
        listingsLaunchTimeProvider.overrideWithValue(launched),
        wallClockProvider.overrideWithValue(tellTime),
        // Anything else a test swaps in, such as a pretend photo library.
        ...overrides,
      ],
      child: const LcmApp(),
    ),
  );
  if (stillness) {
    await tester.pumpAndSettle();
  } else {
    // With motion on, something is always moving (a pulsing dot), so "wait until still" would never end.
    // One second of frames is enough for the first page to arrive.
    await pumpFor(tester, const Duration(seconds: 1));
  }
}

/// Draws frames for [time], one every 50 ms, the way a phone would. For tests that keep motion on.
Future<void> pumpFor(WidgetTester tester, Duration time) async {
  const Duration frame = Duration(milliseconds: 50);
  for (Duration spent = Duration.zero; spent < time; spent += frame) {
    await tester.pump(frame);
  }
}

/// Files the Looking For form's request under the category [slug] of the shared list, as a student does: the row, then the
/// category on the list it opens.
Future<void> pickBountyCategory(WidgetTester tester, String slug) async {
  for (final String key in <String>['bounty-category', 'bounty-category-$slug']) {
    // To the middle: at an edge the form's own foot would lie over it.
    await Scrollable.ensureVisible(tester.element(find.byKey(Key(key)).last), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)).last);
    await tester.pumpAndSettle();
  }
}

/// Finds the page title [title] inside the glass title pill, so a page name is not confused with a tab label
/// of the same word.
Finder titlePill(String title) => find.descendant(of: find.byKey(const Key('title-pill')), matching: find.text(title));

/// Finds one tab of the tab bar by its word. (Its key keeps the tab's own name: "Looking For" is `tab-bounties`.)
Finder tab(String label) => find.byKey(Key('tab-${tabName(label)}'));

/// The name in the keys of the tab whose word is [label].
String tabName(String label) => label == 'Looking For' ? 'bounties' : label.toLowerCase();

/// The Riverpod container the running app keeps its values in, so a test can read a provider directly.
ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(LcmApp)));
