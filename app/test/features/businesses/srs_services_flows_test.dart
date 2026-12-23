// Widget tests for SRS slice 3, driven the way a student or an admin would on the phone: Create Service on Account
// (SRS 3.4) with the form's feedback (SRS 4.1.1); the service waiting for review; signing in as the demo Lander
// College staff member, whose dashboard names the role and the college and shows that college only (SRS 2.3 C,
// 4.1.4), and approving it or turning it down; a developer's view of every college; the owner then a Business Owner;
// editing a service so the Hub, search and Bookmarks all change (SRS 3.4); delisting it (asked again; off the Hub
// and search; "Service No Longer Available" in Bookmarks for 30 days; then gone); bookmarking a service and an item,
// each in its own Bookmarks tab, and unbookmarking (SRS 3.3, 3.6); and Home's search results with services in their
// own section.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/admin/presentation/admin_screen.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/bookmarks/presentation/bookmarks_screen.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/service_draft.dart';
import 'package:lcm/features/businesses/data/service_writes.dart';
import 'package:lcm/features/businesses/presentation/business_flyer.dart';
import 'package:lcm/features/businesses/presentation/service_form_screen.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/bookmarked_items_tab.dart';
import 'package:lcm/features/businesses/presentation/bookmarked_services_tab.dart';

import '../../support/accounts.dart';
import '../../support/pump_app.dart';
import '../account/account_screen_test.dart' show scrollAccountTo;
import '../listings/home_screen_test.dart' show search;

/// Fade Street's owner (demo_businesses.dart) as an account on the phone, so a test can sign in as the student who
/// runs a business that is already on the Hub.
final StoredAccount fadeStreetOwner = testAccount(id: 'owner-b01', username: 'ari_t', email: 'ari@student.touro.edu');

/// A finished service draft.
const ServiceDraft laundry = ServiceDraft(
  name: 'Dorm Laundry Fold',
  category: BusinessCategory.tailoring,
  description: 'Washes, dries and folds your laundry by Thursday night.',
  priceNote: r'$12 a load',
  hours: 'Sun–Wed drop off',
  area: 'Dorm laundry room',
);

ProviderContainer container(WidgetTester tester) => containerOf(tester);

Future<void> settle(WidgetTester tester) => tester.pumpAndSettle();

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Signs in as [accountId] the way the app would after a sign-in, and lets the router move.
Future<void> signInAs(WidgetTester tester, String accountId) async {
  expect(container(tester).read(sessionProvider.notifier).signInAs(accountId), isTrue);
  await tester.pumpAndSettle();
}

Finder formScroll() => find.descendant(of: find.byType(ServiceFormScreen), matching: find.byType(Scrollable)).first;

/// Scrolls the service form until [target] is on the screen, clear of the header and the bar at the bottom.
Future<void> scrollFormTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 200, scrollable: formScroll());
  await tester.pumpAndSettle();
  const double headerBottom = phoneSafeTop + 52 + 16;
  final double barTop = phoneSize.height - phoneSafeBottom - 160;
  final Rect rect = tester.getRect(target);
  double nudge = 0;
  if (rect.bottom > barTop) nudge = barTop - rect.bottom - 24;
  if (rect.top < headerBottom) nudge = headerBottom - rect.top + 24;
  if (nudge != 0) {
    await tester.drag(formScroll(), Offset(0, nudge), warnIfMissed: false);
    await tester.pumpAndSettle();
  }
}

Future<void> typeInto(WidgetTester tester, String key, String text) async {
  await scrollFormTo(tester, find.byKey(Key(key)));
  await tester.enterText(find.byKey(Key(key)), text);
  await tester.pumpAndSettle();
}

Finder adminScroll() => find.descendant(of: find.byType(AdminScreen), matching: find.byType(Scrollable)).first;

Future<void> scrollAdminTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 200, scrollable: adminScroll());
  await tester.pumpAndSettle();
  // Clear of the glass header and the bottom edge, so a tap lands on it (the queue is three rows long now).
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
}

/// Opens the Account page from the shell.
Future<void> openAccount(WidgetTester tester) => tapKey(tester, 'shell-account');

/// Goes to [location] the way a typed address or a notification would.
Future<void> goTo(WidgetTester tester, String location) async {
  GoRouter.of(tester.element(find.byType(Navigator).first)).go(location);
  await tester.pumpAndSettle();
}

/// Yoni's new service, sent through the pretend server and approved by Lander staff, Yoni signed in again.
Future<String> approvedServiceOfYoni(WidgetTester tester) async {
  final ProviderContainer c = container(tester);
  final String id = (await c.read(serviceWritesProvider).create(laundry) as Succeeded).id!;
  expect(c.read(sessionProvider.notifier).signInAs(demoStaffId), isTrue);
  expect(c.read(serviceWritesProvider).approve(id), isA<Succeeded>());
  expect(c.read(sessionProvider.notifier).signInAs(demoStudentId), isTrue);
  await tester.pumpAndSettle();
  return id;
}

void main() {
  testOnPhone('Create Service on Account: "Required" on every field, a sentence under each empty one, entries kept; '
      'sent, it waits for review on Account and is not on the Service Hub', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await openAccount(tester);
    await scrollAccountTo(tester, find.byKey(const Key('account-create-service')));
    expect(find.byKey(const Key('account-no-services')), findsOneWidget);
    await tapKey(tester, 'account-create-service');
    expect(titlePill('New service'), findsOneWidget);
    // SRS 4.1.1: the fields that must be filled say so before anything is pressed.
    expect(find.textContaining('Required', findRichText: true), findsNWidgets(6));
    expect(find.text('Still needed: name, kind of service, what you do, price, hours and where.'), findsOneWidget);

    // Pressing Send with everything empty sends nothing and names each field in plain words.
    await tapKey(tester, 'service-submit');
    expect(find.text('Fix the 6 fields marked in red. Everything else you typed is kept.'), findsOneWidget);
    expect(find.byKey(const Key('service-error-name')), findsOneWidget);
    expect(find.text('Give the service a name.'), findsOneWidget);

    // Typing a name takes its sentence away at once; the rest stay until fixed.
    await typeInto(tester, 'service-name', laundry.name);
    expect(find.byKey(const Key('service-error-name')), findsNothing);
    await scrollFormTo(tester, find.byKey(const Key('service-category-tailoring')));
    await tapKey(tester, 'service-category-tailoring');
    await typeInto(tester, 'service-description', laundry.description);
    await typeInto(tester, 'service-price', laundry.priceNote);
    await typeInto(tester, 'service-hours', laundry.hours);
    // One field still empty: pressing Send names just that one, and keeps everything typed.
    await tapKey(tester, 'service-submit');
    expect(find.text('Fix the field marked in red. Everything else you typed is kept.'), findsOneWidget);
    expect(find.byKey(const Key('service-error-area')), findsOneWidget);
    expect(container(tester).read(serviceStoreProvider), isEmpty);
    await typeInto(tester, 'service-area', laundry.area);
    expect(find.text('Ready to send. College staff review it before it goes on the Service Hub.'), findsOneWidget);
    await tapKey(tester, 'service-submit');

    // Back on Account: the confirmation, and the service with its status word (SRS 4.1.4).
    expect(find.text(serviceSentWords), findsOneWidget);
    expect(titlePill('Account'), findsOneWidget);
    await scrollAccountTo(tester, find.byKey(const Key('account-service-svc-1')));
    expect(find.descendant(of: find.byKey(const Key('account-service-status-svc-1')), matching: find.text('Waiting for review')),
        findsOneWidget);
    expect(find.byKey(const Key('account-business-owner')), findsNothing);

    // Not on the Service Hub until it is approved.
    await tapKey(tester, 'page-back');
    await tester.tap(tab('Services'));
    await settle(tester);
    expect(find.byKey(const Key('business-svc-1')), findsNothing);
  });

  testOnPhone('"Try the demo" → Lander College staff: the dashboard names the role and the college, holds Lander\'s '
      'queue only, and Approve puts the service on the Hub; its owner is then a Business Owner', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    final String id = (await container(tester).read(serviceWritesProvider).create(laundry) as Succeeded).id!;
    container(tester).read(sessionProvider.notifier).signOut();
    await settle(tester);

    // The login screen's demo sheet offers the two admins (SRS 2.3 C).
    await tapKey(tester, 'login-demo');
    expect(find.text('Lander College staff'), findsOneWidget);
    expect(find.text('Developer (all colleges)'), findsOneWidget);
    await tapKey(tester, 'demo-sign-in-$demoStaffId');

    // SRS 4.1.4: the dashboard says who and for which college, and shows that college's data only.
    expect(titlePill('Admin'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('admin-context')), matching: find.text('College staff · Lander College')),
        findsOneWidget);
    expect(find.text("You see Lander College's services and listings only."), findsOneWidget);
    expect(find.byKey(const Key('admin-college-switcher')), findsNothing);
    await scrollAdminTo(tester, find.byKey(Key('admin-queue-$id')));
    // Lander's queue: the demo's waiting service, the demo business owner's, and Yoni's new one.
    expect(find.byKey(const Key('admin-queue-b25'), skipOffstage: false), findsOneWidget);
    expect(find.byKey(const Key('admin-queue-p03'), skipOffstage: false), findsOneWidget);
    expect(find.byKey(const Key('admin-queue-s03')), findsNothing, reason: "Sample College's queue is not Lander's");
    expect(find.text('SERVICES WAITING FOR REVIEW · 3', skipOffstage: false), findsOneWidget);

    await scrollAdminTo(tester, find.byKey(Key('admin-approve-$id')));
    await tapKey(tester, 'admin-approve-$id');
    expect(find.text('Approved. Dorm Laundry Fold is on the Lander College Service Hub.'), findsOneWidget);
    expect(find.byKey(Key('admin-queue-$id')), findsNothing);
    expect(find.text('SERVICES WAITING FOR REVIEW · 2', skipOffstage: false), findsOneWidget);

    // Yoni again: his service is on the Hub, and he is a Business Owner.
    await signInAs(tester, demoStudentId);
    expect(titlePill('Home'), findsOneWidget);
    await tester.tap(tab('Services'));
    await settle(tester);
    expect(find.byKey(Key('business-$id')), findsOneWidget);
    await openAccount(tester);
    expect(find.byKey(const Key('account-business-owner')), findsOneWidget);
    expect(find.text('Business Owner'), findsOneWidget);
    await scrollAccountTo(tester, find.byKey(Key('account-service-status-$id')));
    expect(find.descendant(of: find.byKey(Key('account-service-status-$id')), matching: find.text('Available')),
        findsOneWidget);
  });

  testOnPhone('Turn down asks for a reason (an empty one is named under the box), and the owner reads it on Account',
      (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    final String id = (await container(tester).read(serviceWritesProvider).create(laundry) as Succeeded).id!;
    await signInAs(tester, demoStaffId);
    await scrollAdminTo(tester, find.byKey(Key('admin-reject-$id')));
    await tapKey(tester, 'admin-reject-$id');
    expect(find.text('Turn down Dorm Laundry Fold?'), findsOneWidget);
    await tapKey(tester, 'admin-reject-confirm');
    expect(find.text('Say why, so the owner knows what to fix.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('admin-reject-reason')), 'Say which dorm.');
    await settle(tester);
    await tapKey(tester, 'admin-reject-confirm');
    expect(find.text('Dorm Laundry Fold was turned down. Its owner sees your reason on their Account page.'),
        findsOneWidget);

    await signInAs(tester, demoStudentId);
    await openAccount(tester);
    await scrollAccountTo(tester, find.byKey(Key('account-service-status-$id')));
    expect(find.descendant(of: find.byKey(Key('account-service-status-$id')), matching: find.text('Not approved')),
        findsOneWidget);
    expect(find.text('Not approved: Say which dorm. Edit it to send it again.'), findsOneWidget);
    // Its edit form shows the reason above the fields.
    await tapKey(tester, 'account-service-edit-$id');
    expect(find.byKey(const Key('service-review-note')), findsOneWidget);
    expect(find.text('Say which dorm.'), findsOneWidget);
  });

  testOnPhone('a developer sees every college, and narrows the dashboard to one; the header says which', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: demoDeveloperId);
    // A developer is a student with the dashboards added (2026-12-17): they land on Home, and the practice admin page
    // still opens by its address.
    expect(titlePill('Home'), findsOneWidget);
    await goTo(tester, RoutePaths.admin);
    expect(titlePill('Admin'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('admin-context')), matching: find.text('Developer · All colleges')),
        findsOneWidget);
    // Both colleges' waiting services are on the dashboard.
    expect(find.byKey(const Key('admin-queue-b25')), findsOneWidget);
    expect(find.byKey(const Key('admin-queue-s03')), findsOneWidget);
    await tapKey(tester, 'admin-college-sample');
    expect(find.descendant(
            of: find.byKey(const Key('admin-context')), matching: find.text('Developer · Sample College (demo)')),
        findsOneWidget);
    expect(find.byKey(const Key('admin-queue-b25')), findsNothing);
    await scrollAdminTo(tester, find.byKey(const Key('admin-queue-s03')));
    expect(find.byKey(const Key('admin-queue-s03')), findsOneWidget);
  });

  testOnPhone('a student sent to the dashboard lands on Home; an admin sent to Home lands on the dashboard', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await goTo(tester, RoutePaths.admin);
    expect(titlePill('Home'), findsOneWidget);
    expect(find.byType(AdminScreen), findsNothing);
    await signInAs(tester, demoStaffId);
    expect(find.byType(AdminScreen), findsOneWidget);
    await goTo(tester, RoutePaths.home);
    expect(find.byType(AdminScreen), findsOneWidget);
    await goTo(tester, RoutePaths.newService);
    expect(find.byType(ServiceFormScreen), findsNothing);
  });

  testOnPhone('Edit from Account: the new name shows at once on the Hub, in search, and in Bookmarks', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: fadeStreetOwner.account.id, stored: <String, Object>{
      ...storedAccounts(<StoredAccount>[fadeStreetOwner]),
      // Since slice 5 a bookmark belongs to one student: here the owner has bookmarked their own service.
      bookmarkedBusinessIdsKeyFor(fadeStreetOwner.account.id): <String>['b01'],
    });
    await openAccount(tester);
    expect(find.byKey(const Key('account-business-owner')), findsOneWidget);
    await scrollAccountTo(tester, find.byKey(const Key('account-service-edit-b01')));
    await tapKey(tester, 'account-service-edit-b01');
    expect(titlePill('Edit service'), findsOneWidget);
    await typeInto(tester, 'service-name', 'Fade Avenue');
    await tapKey(tester, 'service-submit');
    expect(find.text('Saved. Your service shows the change everywhere at once.'), findsOneWidget);
    await tapKey(tester, 'page-back');

    // The Hub.
    await tester.tap(tab('Services'));
    await settle(tester);
    expect(find.descendant(of: find.byKey(const Key('business-b01')), matching: find.text('Fade Avenue')),
        findsOneWidget);
    // Search.
    await tester.tap(tab('Home'));
    await settle(tester);
    await search(tester, 'fade avenue');
    expect(find.byKey(const Key('result-service-b01')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('results-services')), matching: find.text('Fade Avenue')),
        findsOneWidget);
    // Bookmarks.
    await tester.tap(tab('Bookmarks'));
    await settle(tester);
    await tapKey(tester, 'bookmarks-tab-services');
    expect(find.descendant(of: find.byKey(const Key('bookmarked-service-b01')), matching: find.text('Fade Avenue')),
        findsOneWidget);
  });

  testOnPhone('Unlist asks again, then the service leaves the Hub and search; Bookmarks covers it with "Service No '
      'Longer Available" for 30 days, its flyer offers no contact; 31 days later it is gone', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: fadeStreetOwner.account.id, stored: <String, Object>{
      ...storedAccounts(<StoredAccount>[fadeStreetOwner]),
      // Since slice 5 a bookmark belongs to one student: here the owner has bookmarked their own service.
      bookmarkedBusinessIdsKeyFor(fadeStreetOwner.account.id): <String>['b01'],
    });
    await openAccount(tester);
    await scrollAccountTo(tester, find.byKey(const Key('account-service-delete-b01')));
    // "Keep it" changes nothing.
    await tapKey(tester, 'account-service-delete-b01');
    expect(find.text('Unlist Fade Street?'), findsOneWidget);
    // The one confirmation says plainly what Unlist does (the business dashboard asks the same one).
    expect(find.textContaining('It comes off the Service Hub and out of search now.'), findsOneWidget);
    await tapKey(tester, 'service-delete-cancel');
    expect(container(tester).read(businessByIdProvider('b01'))?.status, BusinessStatus.available);
    // The Unlist button unlists it.
    await tapKey(tester, 'account-service-delete-b01');
    await tapKey(tester, 'service-delete-confirm');
    expect(find.text('Fade Street is unlisted. It is deleted for good in 30 days.'), findsOneWidget);
    expect(find.byKey(const Key('account-service-b01')), findsNothing);
    expect(find.byKey(const Key('account-business-owner')), findsNothing);
    await tapKey(tester, 'page-back');

    await tester.tap(tab('Services'));
    await settle(tester);
    expect(find.byKey(const Key('business-b01')), findsNothing);
    await tester.tap(tab('Home'));
    await settle(tester);
    await search(tester, 'skin fades');
    expect(find.byKey(const Key('results-services')), findsNothing);

    await tester.tap(tab('Bookmarks'));
    await settle(tester);
    await tapKey(tester, 'bookmarks-tab-services');
    expect(find.byKey(const Key('service-unavailable-veil')), findsOneWidget);
    expect(find.text('Service No Longer Available'), findsOneWidget);
    expect(find.text('Gone from bookmarks in 30 days'), findsOneWidget);
    // Still openable, with no way to contact the owner (SRS 4.1.2).
    await tapKey(tester, 'bookmarked-service-b01');
    expect(find.byType(BusinessFlyer), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('flyer-status')), matching: find.text('Service No Longer Available')),
        findsOneWidget);
    expect(find.byKey(const Key('flyer-message-button')), findsNothing);
    expect(find.byKey(const Key('flyer-message')), findsNothing);
    await tapKey(tester, 'flyer-close');

    // The demo clock jumps 31 days: gone without a trace.
    container(tester).read(demoClockOffsetProvider.notifier).jumpAhead();
    await settle(tester);
    expect(find.byKey(const Key('bookmarked-service-b01')), findsNothing);
    expect(find.byKey(const Key('bookmarks-services-empty')), findsOneWidget);
  });

  testOnPhone('the edit form\'s Unlist button asks the same question, and only the owner gets the form', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await goTo(tester, RoutePaths.home);
    GoRouter.of(tester.element(find.byType(Navigator).first)).push(RoutePaths.editService('b01'));
    await settle(tester);
    expect(find.byKey(const Key('service-not-yours')), findsOneWidget);
    expect(find.text('Not your service'), findsOneWidget);
    await tapKey(tester, 'page-back');

    final String id = await approvedServiceOfYoni(tester);
    GoRouter.of(tester.element(find.byType(Navigator).first)).push(RoutePaths.editService(id));
    await settle(tester);
    await tapKey(tester, 'service-delete');
    expect(find.text('Unlist Dorm Laundry Fold?'), findsOneWidget);
    await tapKey(tester, 'service-delete-confirm');
    expect(find.byType(ServiceFormScreen), findsNothing);
    expect(container(tester).read(businessByIdProvider(id))?.status, BusinessStatus.unlisted);
  });

  testOnPhone('the Bookmarks frame: a bookmarked item shows in Items only, a bookmarked service in Services only; '
      'its bookmark removes it, with Undo', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    // Bookmark a service from its flyer (SRS 3.3), opened at its address.
    GoRouter.of(tester.element(find.byType(Navigator).first)).push(RoutePaths.service('b13'));
    await settle(tester);
    await tapKey(tester, 'flyer-bookmark');
    await tapKey(tester, 'flyer-close');
    // And an item from its page.
    GoRouter.of(tester.element(find.byType(Navigator).first)).push(RoutePaths.listing('e3'));
    await settle(tester);
    await tapKey(tester, 'detail-save');
    await tapKey(tester, 'page-back');

    await tester.tap(tab('Bookmarks'));
    await settle(tester);
    // The frame imports neither world: the router handed it the two tabs.
    final BookmarksScreen frame = tester.widget<BookmarksScreen>(find.byType(BookmarksScreen));
    expect(frame.itemsTab(const SizedBox()), isA<BookmarkedItemsTab>());
    expect(frame.servicesTab(const SizedBox()), isA<BookmarkedServicesTab>());
    // Items: listings only.
    expect(find.byType(BookmarkedItemsTab), findsOneWidget);
    expect(find.byKey(const Key('card-saved-e3')), findsOneWidget);
    expect(find.byKey(const Key('bookmarked-service-b13')), findsNothing);
    // Services: businesses only.
    await tapKey(tester, 'bookmarks-tab-services');
    expect(find.byType(BookmarkedServicesTab), findsOneWidget);
    expect(find.byKey(const Key('bookmarked-service-b13')), findsOneWidget);
    expect(find.byKey(const Key('card-saved-e3')), findsNothing);
    expect(find.text('1 bookmarked service'), findsOneWidget);
    expect(container(tester).read(savedListingIdsProvider), <String>{'e3'});
    expect(container(tester).read(bookmarkedBusinessIdsProvider), <String>{'b13'});

    // The same bookmark button takes it off (SRS 3.6), and the toast offers it back.
    await tapKey(tester, 'bookmarked-service-disc-b13');
    expect(find.byKey(const Key('bookmarked-service-b13')), findsNothing);
    expect(find.text('Removed from Bookmarks'), findsOneWidget);
    await tapKey(tester, 'toast-action');
    expect(find.byKey(const Key('bookmarked-service-b13')), findsOneWidget);
  });

  testOnPhone('Home\'s search results show matching services in their own section; a tap opens the flyer; a service '
      'waiting for review never shows', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await search(tester, 'screen');
    expect(find.byKey(const Key('results-services')), findsOneWidget);
    expect(find.text('1 SERVICE MATCHES “SCREEN”'), findsOneWidget);
    // Listings that match are still there, under it.
    expect(find.byKey(const Key('results-count')), findsOneWidget);
    await tapKey(tester, 'result-service-b13');
    expect(find.byType(BusinessFlyer), findsOneWidget);
    expect(find.text('Screen Doctor'), findsWidgets);
    await tapKey(tester, 'flyer-close');

    // "Orgo Office Hours" is waiting for review: no match at all.
    await search(tester, 'orgo');
    expect(find.byKey(const Key('results-services')), findsNothing);
    expect(find.text('Nothing matches'), findsOneWidget);
    // Words that match a service but no listing: the services, and a short line instead of "Nothing matches".
    await search(tester, 'barbers');
    expect(find.byKey(const Key('results-services')), findsOneWidget);
    expect(find.byKey(const Key('results-no-listings')), findsOneWidget);
    expect(find.text('Nothing matches'), findsNothing);
  });
}
