// "Useful for these majors" in the PRACTICE copy (export F, spec 4.4 and 5.6), on a phone and in a laptop's window: the
// form offers the list the sign-up asks from, the one ticked is on the listing's page, and Home's row for that
// major shows it to a student who studies it. (The server build's form is in test_server/listing_majors_test.dart.)
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/listings/data/home_feed.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';

import '../../support/dashboard_driver.dart' show laptopWindow, openAddress, testOnDesktop, useWindow;
import '../../support/pump_app.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

void main() {
  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)(
        'FA 4.4: a listing tagged with a major is in the Home row of a student of that major, '
        '${laptop ? 'laptop' : 'phone'}', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoOwnerId);
      if (laptop) await useWindow(tester, laptopWindow);
      containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
      await openAddress(tester, RoutePaths.postListing);
      Future<void> show(String key) async {
        await Scrollable.ensureVisible(tester.element(_keyed(key)), alignment: 0.5);
        await tester.pumpAndSettle();
      }

      Future<void> tap(String key) async {
        await show(key);
        await tester.tap(_keyed(key));
        await tester.pumpAndSettle();
      }

      Future<void> type(String key, String words) async {
        await show(key);
        await tester.enterText(
          find.descendant(of: _keyed(key), matching: find.byType(EditableText, skipOffstage: false)),
          words,
        );
        await tester.pumpAndSettle();
      }

      await type('post-title', 'Mechanical keyboard');
      await tap('post-category-other');
      await tap('post-condition-good');
      await type('post-price', '20');
      expect(find.text('Useful for these majors', skipOffstage: false), findsOneWidget);
      await tap('post-major-${demoStudent.major}');
      await tester.tap(_keyed('post-submit'));
      await tester.pumpAndSettle();
      final Listing posted = containerOf(tester).read(postedListingsProvider).single;
      expect(posted.majors, <String>[demoStudent.major]);

      containerOf(tester).read(sessionProvider.notifier).signInAs(demoStudentId);
      // Row 2 leaves out what row 1 shows, and row 1 shows the newest until he has looked at something else.
      containerOf(tester).read(viewingHistoryProvider.notifier).record('p2');
      await tester.pumpAndSettle();
      final HomeRow forMajor = containerOf(tester)
          .read(homeRowsProvider)
          .firstWhere((HomeRow row) => row.kind == HomeRowKind.major);
      expect(forMajor.listings.map((Listing l) => l.id), contains(posted.id));
      await openAddress(tester, RoutePaths.listing(posted.id));
      expect(find.text('Useful for'), findsOneWidget);
      expect(find.text(demoStudent.major, skipOffstage: false), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}
