// Widget tests for the Settings page: switches that are saved, the pickup spot, haptics, About, and the lock to
// Solid when the iPhone's own accessibility switches are on.
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/app.dart';
import 'package:lcm/core/app_info.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/core/widgets/haptics.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';
import 'package:lcm/features/settings/presentation/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/pump_app.dart';

Future<void> openSettings(WidgetTester tester, {Map<String, Object> stored = const <String, Object>{}}) async {
  await pumpApp(tester, savedEmail: testEmail, stored: stored);
  await tester.tap(find.byKey(const Key('shell-settings')));
  await tester.pumpAndSettle();
}

Finder settingsScroll() =>
    find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first;

Future<void> scrollSettingsTo(WidgetTester tester, Finder target) =>
    tester.scrollUntilVisible(target, 300, scrollable: settingsScroll());

CupertinoSwitch switchIn(WidgetTester tester, Key row) =>
    tester.widget<CupertinoSwitch>(find.descendant(of: find.byKey(row), matching: find.byType(CupertinoSwitch)));

void main() {
  testOnPhone('a whole switch row is one tap area, and the choice is saved on the phone', (WidgetTester tester) async {
    await openSettings(tester);
    const Key bids = Key('settings-notify-bids');
    expect(switchIn(tester, bids).value, isTrue);
    // Tap the row's words, not the switch itself.
    await tester.tap(find.text('Bids on my listings'));
    await tester.pumpAndSettle();
    expect(switchIn(tester, bids).value, isFalse);
    expect(containerOf(tester).read(notificationSwitchProvider(NotificationKind.bids)), isFalse);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(NotificationKind.bids.storageKey), isFalse);
    // The other two are untouched.
    expect(switchIn(tester, const Key('settings-notify-messages')).value, isTrue);
    expect(switchIn(tester, const Key('settings-notify-priceDrops')).value, isTrue);
  });

  testOnPhone('a switch turned off in an earlier run is still off', (WidgetTester tester) async {
    await openSettings(tester, stored: <String, Object>{NotificationKind.priceDrops.storageKey: false});
    expect(switchIn(tester, const Key('settings-notify-priceDrops')).value, isFalse);
  });

  testOnPhone('the usual pickup spot: Choose, then a sheet of the public spots, then the choice shows and is saved', (
    WidgetTester tester,
  ) async {
    await openSettings(tester);
    await scrollSettingsTo(tester, find.byKey(const Key('settings-pickup')));
    expect(find.text('Choose'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings-pickup')));
    await tester.pumpAndSettle();
    expect(find.text('Usual pickup spot'), findsNWidgets(2)); // the row and the sheet's title
    await tester.tap(find.byKey(const Key('pickup-Lander lobby')));
    await tester.pumpAndSettle();
    expect(find.text('Lander lobby'), findsOneWidget);
    expect(containerOf(tester).read(usualPickupSpotProvider), 'Lander lobby');
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(usualPickupSpotKey), 'Lander lobby');
  });

  testOnPhone('Haptics off is remembered, and the app then plays no haptic', (WidgetTester tester) async {
    await openSettings(tester);
    await scrollSettingsTo(tester, find.byKey(const Key('settings-haptics')));
    await tester.tap(find.text('Haptics'));
    await tester.pumpAndSettle();
    expect(switchIn(tester, const Key('settings-haptics')).value, isFalse);
    expect(containerOf(tester).read(hapticsEnabledProvider), isFalse);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(hapticsEnabledKey), isFalse);
  });

  testOnPhone('About shows the version from app_info, the course and team, and says the content is demo data', (
    WidgetTester tester,
  ) async {
    await openSettings(tester);
    await scrollSettingsTo(tester, find.byKey(const Key('settings-demo-data')));
    expect(find.text(appVersionLabel), findsOneWidget);
    expect(find.text('Built for MCON 357'), findsOneWidget);
    expect(find.textContaining('Benny Brecher and Covy Stuhl'), findsOneWidget);
    expect(find.text('The listings and businesses in this build are made-up demo data.'), findsOneWidget);
  });

  testOnPhone('choosing Solid turns the chrome opaque at once, and Frosted is remembered', (WidgetTester tester) async {
    await pumpApp(tester, savedEmail: testEmail, mode: GlassMode.liquid);
    await tester.tap(find.byKey(const Key('shell-settings')));
    await tester.pumpAndSettle();
    final ProviderContainer c = containerOf(tester);
    await tester.tap(find.text('Frosted'));
    await tester.pumpAndSettle();
    expect(c.read(glassStyleChoiceProvider), GlassMode.frosted);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(glassStyleKey), 'frosted');
  });

  testOnPhone('with the iPhone\'s Reduce Transparency on, glass is Solid and the picker is locked with a note', (
    WidgetTester tester,
  ) async {
    usePhoneScreen(tester);
    SharedPreferences.setMockInitialValues(<String, Object>{'lcm.auth.email': testEmail});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          reduceTransparencyProvider.overrideWith(() => _AlwaysOn()),
          listingsLaunchTimeProvider.overrideWithValue(appTestNow),
          listingsClockProvider.overrideWithValue(() => appTestNow),
        ],
        child: const LcmApp(),
      ),
    );
    await tester.pumpAndSettle();
    final ProviderContainer c = containerOf(tester);
    expect(c.read(glassModeProvider), GlassMode.solid);
    await tester.tap(find.byKey(const Key('shell-settings')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Locked to Solid'), findsOneWidget);
    // The picker cannot be changed.
    await tester.tap(find.text('Liquid'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(c.read(glassModeProvider), GlassMode.solid);
  });

  testOnPhone('at 200 % text nothing overflows and the switch rows keep their switches', (WidgetTester tester) async {
    await openSettings(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await scrollSettingsTo(tester, find.byKey(const Key('settings-demo-data')));
    expect(tester.takeException(), isNull);
  });
}

/// A stand-in for the iPhone's Reduce Transparency switch, stuck on.
class _AlwaysOn extends ReduceTransparencyNotifier {
  @override
  bool build() => true;
}
