// The header's text button ("Cancel") hugs its label, and the page title keeps its pill beside it.
//
// The fault this guards against (seen on the website for months): with glass drawn solid, which is how every
// browser and every phone with Reduce Transparency draws it, the Cancel pill stretched across the whole header,
// the title pill was squeezed to a thin line, and the form showed no title at all.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';

import '../support/pump_app.dart';
import 'widgets_test.dart' show pumpPiece;

Future<void> _goTo(WidgetTester tester, String location) async {
  containerOf(tester).read(appRouterProvider).go(location);
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(find.byKey(Key(key))), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String key, String text) async {
  await Scrollable.ensureVisible(tester.element(find.byKey(Key(key))), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.enterText(find.descendant(of: find.byKey(Key(key)), matching: find.byType(EditableText)), text);
  await tester.pumpAndSettle();
}

/// Posts a Looking For request as the signed-in student and hands it back: the practice copy starts with no
/// request of the student's own, and only the owner gets the edit and settle forms.
Future<Bounty> _postRequest(WidgetTester tester) async {
  await _goTo(tester, RoutePaths.newBounty);
  await _type(tester, 'bounty-title', 'Shofar for Elul');
  await _tapKey(tester, 'bounty-kind-item');
  await pickBountyCategory(tester, 'judaica');
  await _type(tester, 'bounty-details', "A ram's horn that is kosher.");
  await _type(tester, 'bounty-budget', '40');
  await _tapKey(tester, 'bounty-submit');
  return containerOf(tester).read(openBountiesProvider).first;
}

/// The Cancel pill is no wider than a short word needs, the title pill is at least its smallest size, and the
/// two do not touch.
void _expectHeader(WidgetTester tester, {required String cancelKey, required String title}) {
  final Rect cancel = tester.getRect(find.byKey(Key(cancelKey)));
  final Rect pill = tester.getRect(find.byKey(const Key('title-pill')));
  expect(titlePill(title), findsOneWidget);
  // The test font is wide: "Cancel" plus its padding is about 131 points here, and the phone is 440.
  expect(cancel.width, lessThan(180), reason: 'Cancel stretched across the header');
  expect(pill.width, greaterThanOrEqualTo(AppMetrics.titlePillMinWidth), reason: 'the title pill was squeezed');
  expect(cancel.right, lessThanOrEqualTo(pill.left), reason: 'Cancel covers the title');
}

void main() {
  for (final GlassMode mode in <GlassMode>[GlassMode.solid, GlassMode.frosted]) {
    testWidgets('a text button in a wide row is only as wide as its label (${mode.name})', (
      WidgetTester tester,
    ) async {
      await pumpPiece(
        tester,
        SizedBox(width: 400, child: LcmGlassTextButton(label: 'Cancel', onPressed: () {})),
        mode: mode,
      );
      final Size size = tester.getSize(find.byType(LcmGlassTextButton));
      expect(size.width, 400, reason: 'the SizedBox itself');
      // The drawn pill: the text plus 16 points on each side, never the row.
      final Size text = tester.getSize(find.text('Cancel'));
      final Finder surface = find.ancestor(of: find.text('Cancel'), matching: find.byType(DecoratedBox));
      if (mode == GlassMode.solid) {
        expect(tester.getSize(surface.first).width, closeTo(text.width + 2 * AppSpace.s16, 1));
      }
    });
  }

  testOnPhone('New listing: Cancel hugs its word and the title shows', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await _goTo(tester, RoutePaths.postListing);
    _expectHeader(tester, cancelKey: 'post-cancel', title: 'New listing');
  });

  testOnPhone('New service: Cancel hugs its word and the title shows', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await _goTo(tester, RoutePaths.newService);
    _expectHeader(tester, cancelKey: 'service-cancel', title: 'New service');
  });

  testOnPhone('Looking for: Cancel hugs its word and the title shows', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await _goTo(tester, RoutePaths.newBounty);
    _expectHeader(tester, cancelKey: 'bounty-cancel', title: 'Looking for');
  });

  // The same four forms opened on something that exists. Every header in the app that has a text button is
  // covered by this file: grep for LcmGlassTextButton finds these four screens and the debug glass lab only.
  testOnPhone('Edit listing: Cancel hugs its word and the title shows', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await _goTo(tester, RoutePaths.editListing('e8'));
    _expectHeader(tester, cancelKey: 'post-cancel', title: 'Edit listing');
  });

  testOnPhone('Edit service: Cancel hugs its word and the title shows', (WidgetTester tester) async {
    await pumpApp(tester, sessionId: demoOwnerId);
    await _goTo(tester, RoutePaths.editService('p01'));
    _expectHeader(tester, cancelKey: 'service-cancel', title: 'Edit service');
  });

  testOnPhone('Edit request: Cancel hugs its word and the title shows', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    final Bounty mine = await _postRequest(tester);
    await _goTo(tester, RoutePaths.editBounty(mine.id));
    _expectHeader(tester, cancelKey: 'bounty-cancel', title: 'Edit request');
  });

  testOnPhone('Settle Bounty: Cancel hugs its word and the title shows', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    final Bounty mine = await _postRequest(tester);
    // A simulated student claims it, so there is someone to settle with; then the banner goes away.
    await tester.pump(simulatedClaimDelay);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    await _goTo(tester, RoutePaths.settleBounty(mine.id));
    _expectHeader(tester, cancelKey: 'settle-cancel', title: 'Settle Bounty');
  });
}
