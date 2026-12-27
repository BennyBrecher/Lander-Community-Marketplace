// "Demo controls" on the Account page: the practice build's one-press switch between the two demo students, and the
// whole story one presenter shows with it, on a phone and in a laptop's window: Yoni asks for a compact refrigerator,
// Noam posts a mini fridge and is shown the request, and Yoni's bell says a new listing may match. The embedder is a
// fake with fixed vectors.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_shell.dart';
import 'package:lcm/core/router/student_frame.dart';
import 'package:lcm/features/account/presentation/demo_person_switch.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/bounties/data/practice_embedder.dart';
import 'package:lcm/features/bounties/data/practice_meaning_texts.dart';

import '../../support/pump_app.dart';
import '../../support/real_font.dart';

/// Only a request for a refrigerator is close to a fridge; every other request is close to nothing.
class FridgeEmbedder implements PracticeEmbedder {
  @override
  bool get configured => true;

  @override
  Future<List<List<double>>?> embed(List<String> texts) async => <List<double>>[
        for (final String t in texts)
          if (t.startsWith(requestPrefix))
            t.contains('refrigerator') ? <double>[1, 0, 0, 0] : <double>[0, 0, 0, 1]
          else if (!ordinaryPosts.contains(t) && t.toLowerCase().contains('fridge'))
            <double>[0.6, 0.8, 0, 0]
          else
            <double>[0, 0, 1, 0],
      ];
}

Finder keyed(String key) => find.byKey(Key(key));

Future<void> tap(WidgetTester tester, Finder what) async {
  // To the middle of whatever scrolls it, clear of the bars over the page's top and bottom.
  await Scrollable.ensureVisible(tester.element(what), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(what);
  await tester.pumpAndSettle();
}

Future<void> type(WidgetTester tester, String key, String words) async {
  final Finder box = find.descendant(of: keyed(key), matching: find.byType(EditableText));
  await Scrollable.ensureVisible(tester.element(box), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.enterText(box, words);
  await tester.pumpAndSettle();
}

void useLaptop(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.padding = FakeViewPadding.zero;
  tester.view.viewPadding = FakeViewPadding.zero;
}

/// Opens the Account page from the picture: the header's on a phone, the rail's on a laptop.
Future<void> openAccount(WidgetTester tester, {required bool laptop}) =>
    tap(tester, laptop ? find.byKey(StudentRail.keyOf(RailSpot.account)) : keyed('shell-account'));

/// The button's words.
String switchWords(WidgetTester tester) =>
    tester.widget<Text>(find.descendant(of: keyed('account-demo-switch'), matching: find.byType(Text))).data!;

void main() {
  // Real letters: the square test font is wider than any real one, and a laptop's rows overflow in it.
  setUpAll(loadRealFontOnPhone);

  for (final bool laptop in <bool>[false, true]) {
    final String where = laptop ? 'laptop 1440 x 900' : 'phone';

    testWidgets('one presenter shows both sides: the request, the listing, the notice ($where)', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        signedIn: true,
        overrides: <Override>[practiceEmbedderProvider.overrideWithValue(FridgeEmbedder())],
      );
      if (laptop) {
        useLaptop(tester);
        await tester.pumpAndSettle();
      }

      // Yoni asks for a compact refrigerator and posts it anyway.
      await tap(tester, laptop ? find.byKey(StudentRail.keyOf(RailSpot.bounties)) : tab('Looking For'));
      await tap(tester, keyed('bounty-post'));
      await tap(tester, keyed('bounty-kind-item'));
      await pickBountyCategory(tester, 'appliances');
      await type(tester, 'bounty-title', 'Compact refrigerator');
      await type(tester, 'bounty-details', 'Something small for my dorm room.');
      await type(tester, 'bounty-budget', '40');
      await tap(tester, keyed('bounty-submit'));
      expect(find.textContaining('Mini fridge, 3.2'), findsOneWidget, reason: 'already on LCM');
      await tap(tester, keyed('bounty-post-anyway'));

      // One press, and he is Noam, on Home, with no sign-in page between.
      await openAccount(tester, laptop: laptop);
      expect(switchWords(tester), 'Switch to Noam Sternberg');
      final Rect button = tester.getRect(keyed('account-demo-switch'));
      expect(button.bottom, lessThan(laptop ? 900 : phoneSize.height - 100), reason: 'seen without scrolling');
      await tester.tap(keyed('account-demo-switch'));
      await tester.pump();
      expect(keyed('login-demo'), findsNothing);
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(sessionProvider), demoOwnerId);
      expect(find.text('You are now Noam Sternberg.'), findsOneWidget);
      expect(keyed('home-row-history'), findsOneWidget);

      // Noam posts a mini fridge, and is shown Yoni's request.
      await tap(tester, keyed('shell-post'));
      await type(tester, 'post-title', 'Mini fridge for a dorm room');
      await tap(tester, keyed('post-category-home-furniture-kitchen'));
      await type(tester, 'post-price', '45');
      await tap(tester, keyed('post-submit'));
      expect(find.text('One student is looking for this'), findsOneWidget);
      expect(find.text(r'Up to $40 · Asked by Yoni Adler'), findsOneWidget);
      await tap(tester, keyed('requests-not-now'));
      await tap(tester, find.bySemanticsLabel('Back').first);

      // One press back, and Yoni's bell has it.
      await openAccount(tester, laptop: laptop);
      expect(switchWords(tester), 'Switch to Yoni Adler');
      await tap(tester, keyed('account-demo-switch'));
      expect(containerOf(tester).read(sessionProvider), demoStudentId);
      expect(find.text('You are now Yoni Adler.'), findsOneWidget);
      await tap(tester, laptop ? find.byKey(StudentRail.keyOf(RailSpot.notifications)) : keyed('shell-notifications'));
      expect(find.text('A new listing may match your request “Compact refrigerator”'), findsOneWidget);
      expect(find.text('Mini fridge for a dorm room'), findsWidgets);
      await pumpFor(tester, const Duration(seconds: 12));
    }, variant: TargetPlatformVariant.only(laptop ? TargetPlatform.macOS : TargetPlatform.iOS));
  }

  testOnPhone('its words: anyone but Yoni is offered Yoni; the line under it says what stays', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: demoDeveloperId);
    await openAccount(tester, laptop: false);
    expect(find.text('DEMO CONTROLS'), findsOneWidget);
    expect(find.text(demoSwitchNote), findsOneWidget);
    expect(switchWords(tester), 'Switch to Yoni Adler');
    await tap(tester, keyed('account-demo-switch'));
    expect(containerOf(tester).read(sessionProvider), demoStudentId);
    expect(find.byType(AppShell), findsOneWidget);
  });
}
