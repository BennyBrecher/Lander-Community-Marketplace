// The six notification switches' words on the Settings page of the PRACTICE copy (export F, spec 2.8, second table),
// on a phone and in a laptop's window, and that the practice copy still keeps a switch on the phone and nowhere
// else. The server build's switches, which are saved on LCM's server, are in
// test_server/notification_switches_test.dart.
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/notifications/data/server_notification_switches.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

/// Label, then the one line under it, in the page's order.
const Map<String, String> switchWords = <String, String>{
  'Messages': 'When someone writes to you, and news about a meal you gave, asked for or\u00A0traded',
  'Bookmarks on my posts': 'When someone bookmarks your listing or\u00A0service',
  'Staff decisions': 'When staff review your service, or take down one of your\u00A0posts',
  'Looking For': 'Claims and matches on your posts, a post about to end, and meals given while you wait for\u00A0one',
  'Ratings': 'When you or your service are rated, when you can rate, and what staff decide about a\u00A0rating',
  'Auctions': 'When you are outbid, when an auction you bid on or sell ends, and when one is\u00A0canceled',
};

/// The storage keys, which export F left as they were: a renamed key would switch a student's choice back on.
const Map<NotificationKind, String> keys = <NotificationKind, String>{
  NotificationKind.messages: 'lcm.notify.messages',
  NotificationKind.bookmarks: 'lcm.notify.bookmarks',
  NotificationKind.approvals: 'lcm.notify.approvals',
  NotificationKind.lookingFor: 'lcm.notify.looking_for',
  NotificationKind.ratings: 'lcm.notify.ratings',
  NotificationKind.auctions: 'lcm.notify.auctions',
};

Finder row(NotificationKind kind) => find.byKey(Key('settings-notify-${kind.name}'), skipOffstage: false);

/// [words] with every unbreakable space read as a plain one: the laptop's rows have one more than the words do.
String? plain(String? words) => words?.replaceAll('\u00A0', ' ');

/// What the row of [kind] says, in [plain] spaces.
List<String?> saidIn(WidgetTester tester, NotificationKind kind) => tester
    .widgetList<Text>(find.descendant(of: row(kind), matching: find.byType(Text, skipOffstage: false)))
    .map((Text t) => plain(t.data))
    .toList();

void expectTheSixSwitches(WidgetTester tester) {
  expect(<String>[for (final NotificationKind kind in NotificationKind.values) kind.label], switchWords.keys);
  for (final NotificationKind kind in NotificationKind.values) {
    expect(row(kind), findsOneWidget, reason: kind.name);
    // The description's last two words are held together, so it never ends with a word alone on a line.
    expect(kind.detail, switchWords[kind.label]);
    expect(saidIn(tester, kind), <String?>[kind.label, plain(switchWords[kind.label])], reason: kind.name);
    expect(kind.storageKey, keys[kind]);
  }
  expect(find.text('Service approvals', skipOffstage: false), findsNothing);
  expect(find.text('Replies to my Looking For posts', skipOffstage: false), findsNothing);
}

void main() {
  test('this file is compiled as the practice copy', () => expect(usesServer, isFalse));

  testOnPhone('FA 2.8, phone: the six switches, each with its label and its one line', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await openAddress(tester, RoutePaths.settings);
    expectTheSixSwitches(tester);
  });

  testWidgets('FA 2.8, laptop: the same six, with the same words', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await useWindow(tester, const Size(1280, 800));
    await openAddress(tester, RoutePaths.settings);
    expectTheSixSwitches(tester);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testOnPhone('FA 5.2: the practice copy keeps a switch on the phone; nothing is taken up to a server', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, stored: <String, Object>{'lcm.notify.ratings': false});
    await openAddress(tester, RoutePaths.settings);
    bool shown(NotificationKind kind) => tester
        .widget<CupertinoSwitch>(find.descendant(of: row(kind), matching: find.byType(CupertinoSwitch)))
        .value;
    expect(shown(NotificationKind.ratings), isFalse, reason: 'off in an earlier run, still off');
    await Scrollable.ensureVisible(tester.element(row(NotificationKind.auctions)), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: row(NotificationKind.auctions), matching: find.text('Auctions')));
    await tester.pumpAndSettle();
    expect(shown(NotificationKind.auctions), isFalse);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('lcm.notify.auctions'), isFalse);
    expect(prefs.getBool('lcm.notify.ratings'), isFalse);
    // The server build's marks are never written here, and its keeper of the switches is never started.
    expect(prefs.getBool(switchesTakenKey), isNull);
    expect(prefs.getString(switchesUploadForKey), isNull);
    expect(containerOf(tester).exists(serverSwitchesProvider), isFalse);
    expect(find.textContaining('Not saved'), findsNothing);
  });
}
