// The page that settles a Looking For request asks "Discard changes?" before it is left, as the three forms do
// (features/bounties/presentation/settle_bounty_screen.dart, core/widgets/discard_changes.dart). It used to drop a
// chosen student, the stars and the typed words without a word.
//
// On a 390-wide phone and in a 1280-wide laptop window: a chosen student, a star, or typed words each count as a
// change; every way out then asks (the page's own Cancel, the back swipe, the browser's Back, Android's back button,
// a tab of the laptop's rail); "Keep editing" keeps all three answers; "Discard" leaves; an untouched page leaves at
// once, and so does one whose words were deleted again; a request that was settled never asks.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/star_picker.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/data/bounty_writes.dart';
import 'package:lcm/features/bounties/data/simulated_claims.dart';
import 'package:lcm/features/bounties/presentation/settle_bounty_screen.dart';

import '../../support/dashboard_driver.dart' show testOnDesktop, toastGone, useWindow;
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

GoRouter _router(WidgetTester tester) => containerOf(tester).read(appRouterProvider);

/// The address of the page in front.
String _where(WidgetTester tester) => addressInFront(_router(tester).routerDelegate.currentConfiguration).path;

Finder _keyed(String key) => find.byKey(Key(key));

Finder _question() => find.text('Discard changes?');

Future<void> _tap(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(find.byKey(Key(key), skipOffstage: false).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key).last);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String text) async {
  await Scrollable.ensureVisible(tester.element(_keyed('settle-text')), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.enterText(find.descendant(of: _keyed('settle-text'), matching: find.byType(EditableText)), text);
  await tester.pumpAndSettle();
}

String _typed(WidgetTester tester) =>
    tester.widget<EditableText>(find.descendant(of: _keyed('settle-text'), matching: find.byType(EditableText)))
        .controller
        .text;

/// What the browser was told about its history, so a test can press its Back.
class _Browser {
  _Browser(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.navigation, (MethodCall call) async {
      if (call.method != 'routeInformationUpdated') return null;
      final Map<Object?, Object?> said = call.arguments as Map<Object?, Object?>;
      final RouteInformation entry =
          RouteInformation(uri: Uri.parse((said['uri'] ?? said['location'])! as String), state: said['state']);
      if (said['replace'] == true && entries.isNotEmpty) {
        entries[at] = entry;
      } else {
        entries.removeRange(at + 1, entries.length);
        entries.add(entry);
        at = entries.length - 1;
      }
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.navigation, null),
    );
  }

  final List<RouteInformation> entries = <RouteInformation>[];
  int at = -1;

  Future<void> back(WidgetTester tester) async {
    at -= 1;
    await _router(tester).routeInformationProvider.didPushRouteInformation(entries[at]);
    await tester.pumpAndSettle();
  }
}

/// A way out of the page, and where it lands.
class _Way {
  const _Way(this.name, this.landsOn, this.leave);

  final String name;
  final String landsOn;
  final Future<void> Function(WidgetTester tester, _Browser browser) leave;
}

final _Way _cancel = _Way('Cancel', RoutePaths.account, (WidgetTester t, _Browser _) => _tap(t, 'settle-cancel'));
final _Way _browserBack = _Way('the browser\'s Back', RoutePaths.account, (WidgetTester t, _Browser b) => b.back(t));
final _Way _swipe = _Way('the back swipe', RoutePaths.account, (WidgetTester t, _Browser _) async {
  // From the left edge, past half the screen, and let go.
  final TestGesture finger = await t.startGesture(const Offset(4, 400));
  for (int i = 0; i < 10; i++) {
    await finger.moveBy(const Offset(30, 0));
    await t.pump(const Duration(milliseconds: 16));
  }
  await finger.up();
  await t.pumpAndSettle();
});
final _Way _androidBack = _Way('Android\'s back button', RoutePaths.account, (WidgetTester t, _Browser _) async {
  await t.binding.handlePopRoute();
  await t.pumpAndSettle();
});
final _Way _railTab = _Way('the rail\'s Home', RoutePaths.home, (WidgetTester t, _Browser _) async {
  await t.tap(_keyed('tab-home').last);
  await t.pumpAndSettle();
});

/// Signs in as the demo student, posts a request that a made-up student claimed, and opens its settle page over
/// Account. Hands back the browser, the request's id and the id of the student who claimed it.
Future<(_Browser, String, String)> _open(WidgetTester tester, {required bool laptop}) async {
  await pumpApp(tester, signedIn: true);
  if (laptop) {
    await useWindow(tester, const Size(1280, 900));
  } else {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.padding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
    tester.view.viewPadding = tester.view.padding;
    await tester.pumpAndSettle();
  }
  final _Browser browser = _Browser(tester);
  final ProviderContainer c = containerOf(tester);
  // No simulated claim of its own eight seconds later: the test adds the claim itself.
  c.read(simulatedStudentsProvider.notifier).set(on: false);
  final Outcome posted = c.read(bountyWritesProvider).post(
        const BountyDraft(
          title: 'Someone to hem a suit',
          kind: BountyKind.service, categoryId: 'other-service',
          details: 'Two inches off the trousers before Shabbos.',
          budget: '15',
        ),
      );
  final String id = (posted as Succeeded).id!;
  final Bounty request = c.read(bountyByIdProvider(id))!;
  expect(c.read(bountyWritesProvider).claimAsSimulated(id, SimulatedClaims.helperFor(request)!), isTrue);
  final String helper = c.read(bountyByIdProvider(id))!.claims.single.claimantId;
  _router(tester).go(RoutePaths.account);
  await tester.pumpAndSettle();
  _router(tester).push(RoutePaths.settleBounty(id));
  await tester.pumpAndSettle();
  expect(find.byType(SettleBountyScreen), findsOneWidget);
  return (browser, id, helper);
}

void _settlePage(String size, bool laptop, List<_Way> ways) {
  final void Function(String, Future<void> Function(WidgetTester)) test = laptop ? testOnDesktop : testOnPhone;

  for (final _Way way in ways) {
    test('$size: answered, ${way.name} asks; Keep editing keeps every answer; Discard leaves', (
      WidgetTester tester,
    ) async {
      final (_Browser browser, String id, String helper) = await _open(tester, laptop: laptop);
      await _tap(tester, 'settle-claimant-$helper');
      await _tap(tester, 'settle-star-4');
      await _type(tester, 'Quick and careful.');

      await way.leave(tester, browser);
      expect(_question(), findsOneWidget, reason: '${way.name} asks');
      expect(find.text('Keep editing'), findsOneWidget);
      expect(find.text('Discard'), findsOneWidget);
      await _tap(tester, 'discard-keep');
      expect(_question(), findsNothing);
      expect(_where(tester), RoutePaths.settleBounty(id), reason: 'still on the page');
      // All three answers are as they were.
      expect(_typed(tester), 'Quick and careful.');
      expect(tester.widget<StarPicker>(find.byType(StarPicker)).stars, 4);
      expect(
        find.descendant(of: _keyed('settle-claimant-$helper'), matching: find.byIcon(AppIcons.done)),
        findsOneWidget,
        reason: 'the chosen student is still chosen',
      );

      await way.leave(tester, browser);
      expect(_question(), findsOneWidget, reason: '${way.name} asks again');
      await _tap(tester, 'discard-confirm');
      expect(_question(), findsNothing);
      expect(_where(tester), way.landsOn);
      expect(find.byType(SettleBountyScreen), findsNothing, reason: 'the page is gone');
      expect(containerOf(tester).read(bountyByIdProvider(id))!.isOpen, isTrue, reason: 'nothing was settled');
    });

    test('$size: untouched, ${way.name} leaves at once', (WidgetTester tester) async {
      final (_Browser browser, String _, String _) = await _open(tester, laptop: laptop);
      await way.leave(tester, browser);
      expect(_question(), findsNothing);
      expect(_where(tester), way.landsOn);
    });
  }

  test('$size: a chosen student alone, a star alone and typed words alone each ask', (WidgetTester tester) async {
    final (_Browser _, String id, String helper) = await _open(tester, laptop: laptop);
    await _tap(tester, 'settle-claimant-$helper');
    await _tap(tester, 'settle-cancel');
    expect(_question(), findsOneWidget, reason: 'a chosen student');
    await _tap(tester, 'discard-confirm');
    expect(_where(tester), RoutePaths.account);

    _router(tester).push(RoutePaths.settleBounty(id));
    await tester.pumpAndSettle();
    await _tap(tester, 'settle-star-2');
    await _tap(tester, 'settle-cancel');
    expect(_question(), findsOneWidget, reason: 'a star');
    await _tap(tester, 'discard-confirm');
    expect(_where(tester), RoutePaths.account);

    _router(tester).push(RoutePaths.settleBounty(id));
    await tester.pumpAndSettle();
    await _type(tester, 'On time.');
    await _tap(tester, 'settle-cancel');
    expect(_question(), findsOneWidget, reason: 'typed words');
    await _tap(tester, 'discard-confirm');
    expect(_where(tester), RoutePaths.account);
  });

  test('$size: words typed and deleted again, with nothing chosen, leave at once', (WidgetTester tester) async {
    await _open(tester, laptop: laptop);
    await _type(tester, 'On time.');
    await _type(tester, '');
    await _tap(tester, 'settle-cancel');
    expect(_question(), findsNothing);
    expect(_where(tester), RoutePaths.account);
  });

  test('$size: settling never asks', (WidgetTester tester) async {
    final (_Browser _, String id, String helper) = await _open(tester, laptop: laptop);
    await _tap(tester, 'settle-claimant-$helper');
    await _tap(tester, 'settle-star-5');
    await _type(tester, 'Quick and careful.');
    await _tap(tester, 'settle-submit');
    expect(_question(), findsNothing);
    expect(find.byType(SettleBountyScreen), findsNothing, reason: 'the page is gone');
    expect(_where(tester), RoutePaths.account);
    expect(containerOf(tester).read(bountyByIdProvider(id))!.status, BountyStatus.settled);
    await toastGone(tester);
  });

  test('$size: after settling, the browser\'s Back goes to the page it was opened from, never to the settled form', (
    WidgetTester tester,
  ) async {
    final (_Browser browser, String id, String helper) = await _open(tester, laptop: laptop);
    // Opened from the request's own page this time: Account, the request, its settle page.
    await _tap(tester, 'settle-cancel');
    _router(tester).push(RoutePaths.bounty(id));
    await tester.pumpAndSettle();
    _router(tester).push(RoutePaths.settleBounty(id));
    await tester.pumpAndSettle();
    await _tap(tester, 'settle-claimant-$helper');
    await _tap(tester, 'settle-star-5');
    await _tap(tester, 'settle-submit');
    expect(_where(tester), RoutePaths.bounty(id));
    await browser.back(tester);
    expect(_question(), findsNothing);
    expect(find.byType(SettleBountyScreen), findsNothing);
    expect(find.text('Already closed'), findsNothing);
    expect(_where(tester), anyOf(RoutePaths.bounty(id), RoutePaths.account));
    await browser.back(tester);
    expect(find.byType(SettleBountyScreen), findsNothing);
    await toastGone(tester);
  });
}

/// The laptop review of 2026-12-17: a rail click kept ("Keep editing"), then the browser's Back, then "Discard" left
/// the student on the form. The kept click must leave no history entry behind (core/widgets/discard_changes.dart,
/// goAskingFirst).
void _keptRailThenBack() {
  testOnDesktop('1280 wide: the rail\'s Home kept, then the browser\'s Back asks, and Discard leaves', (
    WidgetTester tester,
  ) async {
    final (_Browser browser, String id, String helper) = await _open(tester, laptop: true);
    final int entries = browser.at;
    await _tap(tester, 'settle-claimant-$helper');
    await _railTab.leave(tester, browser);
    expect(_question(), findsOneWidget);
    await _tap(tester, 'discard-keep');
    expect(_where(tester), RoutePaths.settleBounty(id));
    expect(browser.at, entries, reason: 'keeping on the page added no history entry');
    await _browserBack.leave(tester, browser);
    expect(_question(), findsOneWidget);
    await _tap(tester, 'discard-confirm');
    expect(find.byType(SettleBountyScreen), findsNothing, reason: 'the page is gone');
    expect(_where(tester), RoutePaths.account);
  });
}

void main() {
  // The laptop's words in the browser's font (a test's stand-in letters are twice as wide, and overflow rows that fit).
  setUpAll(loadRealFontOnPhone);
  _settlePage('390 wide', false, <_Way>[_cancel, _swipe, _browserBack, _androidBack]);
  _settlePage('1280 wide', true, <_Way>[_cancel, _browserBack, _railTab]);
  _keptRailThenBack();
}
