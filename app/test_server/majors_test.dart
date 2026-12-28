// The list of majors in the SERVER build (export F's additions, spec-addendum.md A3), against fakes (fakes.dart), on
// the phone and in a laptop window: fetched while sign-up is still going on, the built-in copy standing in when the
// call fails, a kept answer that was renamed or that left the list, a major refused at Done, the listing form,
// Account's "Change", and Home's second row right after a rename. And the calls themselves. Run with the command in
// README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/inset_chip.dart';
import 'package:lcm/features/auth/data/major_providers.dart';
import 'package:lcm/features/auth/data/majors.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/auth/data/serverpod_profile_service.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/auth/presentation/onboarding/onboarding_draft.dart';
import 'package:lcm/features/listings/data/home_feed.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/dashboard_driver.dart' show testOnDesktop;
import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import 'auction_sides.dart';
import 'fakes.dart';

const String _refused = 'That major is not on the list. Pick one from the list.';

/// Where the browser keeps sara's unfinished wizard.
final String _progress = onboardingProgressKeyFor('12');

/// The server's list after a developer renamed Biology, added Nursing, retired Finance and merged Accounting away.
const List<Major> _edited = <Major>[
  Major('Nursing'),
  Major('Life Sciences', formerNames: <String>['Biology']),
  Major('Finance', retired: true),
  Major('Management/Marketing', formerNames: <String>['Business Management', 'Marketing', 'Accounting']),
];

const List<String> _offeredNow = <String>['Nursing', 'Life Sciences', 'Management/Marketing'];

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Presses the thing with [key] on the page in front (the pages under it are still there).
Future<void> _press(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key).last);
  await tester.pumpAndSettle();
}

/// The filters sheet's own scrolling list, on the phone.
final Finder _sheetList =
    find.ancestor(of: _keyed('filter-price-any'), matching: find.byType(Scrollable)).first;

/// The majors offered by the choices or chips whose keys start with [prefix], in order.
List<String> _offered(WidgetTester tester, String prefix) => <String>[
      for (final Element e
          in find.byWidgetPredicate((Widget w) => w.key is ValueKey<String>, skipOffstage: false).evaluate())
        if ((e.widget.key! as ValueKey<String>).value case final String key
            when key.startsWith(prefix) && key != 'major-error')
          key.substring(prefix.length),
    ];

Listing _tagged(String id, List<String> majors) => Listing(
      id: id,
      title: 'Anatomy atlas',
      price: 45,
      categorySlug: 'other',
      condition: ListingCondition.good,
      description: 'Works.',
      seller: const Seller(id: '31', name: 'covy', major: '', verified: true),
      pickupSpot: '',
      postedAt: noon,
      photoCount: 0,
      majors: majors,
      tenantId: collegeId,
    );

void _onBoth(String description, Future<void> Function(WidgetTester tester, bool laptop) body) {
  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)(
      '$description, ${laptop ? 'in a laptop window' : 'on the phone'}',
      (WidgetTester tester) async {
        await body(tester, laptop);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

/// The app open in the wizard, with [kept] in the browser from before.
Future<ProviderContainer> _wizard(
  WidgetTester tester,
  FakeProfiles profiles, {
  required bool laptop,
  String? kept,
}) async {
  await startSidesApp(
    tester,
    listings: SellerListings(),
    profiles: profiles..onboarded = false,
    laptop: laptop,
    stored: <String, Object>{_progress: ?kept},
  );
  return containerOf(tester);
}

// ─── The real calls, with a client that keeps what it was sent ────────────────

class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('a fake endpoint tried to reach the network: ${invocation.memberName}');
}

class _Account extends api.EndpointAccount {
  _Account() : super(_NoNetwork());

  final List<({String? major, bool removeAvatar})> sent = <({String? major, bool removeAvatar})>[];
  api.OutcomeCode code = api.OutcomeCode.success;
  bool down = false;

  @override
  Future<api.AccountResult> updateMyProfile({String? major, int? avatarPhotoId, required bool removeAvatar}) async {
    sent.add((major: major, removeAvatar: removeAvatar));
    return api.AccountResult(outcome: api.Outcome(code: code));
  }

  @override
  Future<api.MajorsResult> listMajors() async {
    if (down) throw StateError('no answer');
    return api.MajorsResult(
      outcome: api.Outcome(code: code),
      majors: <api.MajorView>[
        api.MajorView(id: 1, name: 'Nursing', retired: false, formerNames: <String>[]),
        api.MajorView(id: 2, name: 'Finance', retired: true, formerNames: <String>['Money']),
      ],
    );
  }
}

class _Client extends api.Client {
  _Client(this._fake) : super('http://api.test/');

  final _Account _fake;

  @override
  api.EndpointAccount get account => _fake;
}

void main() {
  setUpAll(loadRealFontOnPhone);

  test('MA A3.2: the list comes over with its former names and its retired ones; a failure is no list', () async {
    final _Account server = _Account();
    final ServerpodProfileService real = ServerpodProfileService(_Client(server));
    expect(await real.majors(), const <Major>[
      Major('Nursing'),
      Major('Finance', formerNames: <String>['Money'], retired: true),
    ]);
    server.code = api.OutcomeCode.forbidden;
    expect(await real.majors(), isNull);
    server.down = true;
    expect(await real.majors(), isNull);
  });

  test('MA A3.5: a change of major sends the major alone, and leaves the picture', () async {
    final _Account server = _Account();
    expect((await ServerpodProfileService(_Client(server)).changeMajor('Nursing')).succeeded, isTrue);
    expect(server.sent, <({String? major, bool removeAvatar})>[(major: 'Nursing', removeAvatar: false)]);
  });

  _onBoth('MA A3.2: the wizard offers the server\'s list before sign-up is finished', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final FakeProfiles profiles = FakeProfiles()..majorList = _edited;
    await _wizard(tester, profiles, laptop: laptop);
    expect(profiles.majorFetches, greaterThanOrEqualTo(1));
    await _press(tester, 'onboarding-continue');
    expect(_offered(tester, 'major-'), _offeredNow);
    await _press(tester, 'major-Nursing');
    await _press(tester, 'onboarding-continue');
    await _press(tester, 'onboarding-continue');
    await _press(tester, 'onboarding-continue');
    expect(profiles.sentMajors, <String>['Nursing']);
    expect(containerOf(tester).read(currentAccountProvider)!.major, 'Nursing');
  });

  _onBoth('MA A3.2: when the call fails the built-in copy stands in, and a list with no open major is ignored', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final FakeProfiles profiles = FakeProfiles();
    final ProviderContainer c = await _wizard(tester, profiles, laptop: laptop);
    await _press(tester, 'onboarding-continue');
    expect(_offered(tester, 'major-'), MajorCatalog.builtIn.open);
    profiles.majorList = const <Major>[Major('Finance', retired: true)];
    await c.read(serverMajorsProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(_offered(tester, 'major-'), MajorCatalog.builtIn.open);
    // A good list, then a failed call: the good one stays.
    profiles.majorList = _edited;
    await c.read(serverMajorsProvider.notifier).refresh();
    profiles.majorList = null;
    await c.read(serverMajorsProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(_offered(tester, 'major-'), _offeredNow);
  });

  _onBoth('MA A3.4: a kept answer that was renamed is taken by its new name, and the wizard goes on', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final FakeProfiles profiles = FakeProfiles()..majorList = _edited;
    await _wizard(tester, profiles, laptop: laptop, kept: '{"tenant":"college-1","major":"Biology","step":"alerts"}');
    expect(find.text('STEP 4 OF 4'), findsOneWidget);
    await _press(tester, 'onboarding-continue');
    expect(profiles.sentMajors, <String>['Life Sciences']);
  });

  _onBoth('MA A3.4: a kept answer that left the list counts as not answered: the wizard opens at Major', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final FakeProfiles profiles = FakeProfiles();
    final ProviderContainer c = await _wizard(
      tester,
      profiles,
      laptop: laptop,
      kept: '{"tenant":"college-1","major":"Speech Pathology","step":"alerts"}',
    );
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
    await _press(tester, 'onboarding-continue');
    expect(find.text('Choose your major to go on.'), findsOneWidget, reason: 'nothing is chosen');
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
    // The browser still has it: a server list that offers it after all brings the answer back.
    profiles.majorList = const <Major>[Major('Speech Pathology'), Major('Biology')];
    await c.read(serverMajorsProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(c.read(onboardingDraftProvider).major, 'Speech Pathology');
  });

  _onBoth('MA A3.4: a major refused at Done sends the student back to Major with the sentence', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final FakeProfiles profiles = FakeProfiles()
      ..nextMajorAnswer = const Invalid(<String, String>{'major': _refused});
    final ProviderContainer c = await _wizard(
      tester,
      profiles,
      laptop: laptop,
      kept: '{"tenant":"college-1","major":"Finance","step":"alerts"}',
    );
    expect(find.text('STEP 4 OF 4'), findsOneWidget);
    profiles.majorList = _edited;
    await _press(tester, 'onboarding-continue');
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
    expect(find.text(_refused), findsOneWidget);
    expect(_offered(tester, 'major-'), _offeredNow, reason: 'the list was asked for again');
    expect(c.read(onboardingDraftProvider).major, isNull);
    expect(c.read(onboardingDraftProvider).tenantId, collegeId);
    await _press(tester, 'onboarding-continue');
    expect(find.text('STEP 2 OF 4'), findsOneWidget, reason: 'the refused one is not sent a second time');
    await _press(tester, 'major-Nursing');
    expect(find.text(_refused), findsNothing);
    await _press(tester, 'onboarding-continue');
    await _press(tester, 'onboarding-continue');
    await _press(tester, 'onboarding-continue');
    expect(profiles.sentMajors, <String>['Finance', 'Nursing']);
    expect(c.read(serverSessionProvider).step, SignInStep.ready);
  });

  _onBoth('MA A3.4: a refused major is not taken for answered even when the list cannot be read again', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final FakeProfiles profiles = FakeProfiles()
      ..nextMajorAnswer = const Invalid(<String, String>{'major': _refused});
    await _wizard(
      tester,
      profiles,
      laptop: laptop,
      kept: '{"tenant":"college-1","major":"Finance","step":"alerts"}',
    );
    await _press(tester, 'onboarding-continue');
    expect(find.text(_refused), findsOneWidget);
    await _press(tester, 'onboarding-continue');
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
    expect(profiles.sentMajors, <String>['Finance']);
  });

  _onBoth('MA A3.2: a rename shows with Home\'s next refresh: the form, the filter, and row 2, without a reload', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final Listing atlas = _tagged('40', <String>['Biology']);
    final SellerListings listings = SellerListings(<Listing>[atlas, lamp(id: '41')])
      ..onRecommended = ((int _) => RecommendedRow(listings: <Listing>[lamp(id: '41')], personal: false))
      ..onDetail = ((String _) => ListingAnswer.found(atlas));
    final FakeProfiles profiles = FakeProfiles()..major = 'Biology';
    await startSidesApp(tester, listings: listings, profiles: profiles, laptop: laptop);
    final ProviderContainer c = containerOf(tester);
    // Opened in full before the rename: that copy wins over the fresh row, and still says Biology.
    await c.read(serverListingsProvider.notifier).load('40');
    await tester.pumpAndSettle();
    c.read(listingFiltersProvider.notifier).toggleMajor('Biology');
    HomeRow second() => c.read(homeRowsProvider)[1];
    expect((second().kind, second().kickerWords, second().listings.single.id), (HomeRowKind.major, 'Biology', '40'));

    // On the server: the list, the student and the listing.
    final int asked = profiles.asked;
    profiles
      ..majorList = _edited
      ..major = 'Life Sciences';
    listings.up[0] = _tagged('40', <String>['Life Sciences']);
    await tester.pump(listingsRefreshEvery);
    await tester.pumpAndSettle();
    expect((second().kind, second().kickerWords, second().listings.single.id),
        (HomeRowKind.major, 'Life Sciences', '40'));
    expect(profiles.asked, asked + 1, reason: 'the list changed, so the profile was read again, once');
    expect(c.read(serverSessionProvider).account!.major, 'Life Sciences');
    expect(c.read(listingFiltersProvider).majors, <String>{'Life Sciences'});
    c.read(listingFiltersProvider.notifier).reset();
    await openPage(tester, RoutePaths.postListing);
    expect(_offered(tester, 'post-major-'), _offeredNow);

    // Nothing new: the profile is not read again.
    await tester.pump(listingsRefreshEvery);
    await tester.pumpAndSettle();
    expect(profiles.asked, asked + 1);
  });

  _onBoth('MA A3.3: a form open during a rename and a retirement keeps what is ticked, under the new name', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final FakeProfiles profiles = FakeProfiles();
    await startSidesApp(tester, listings: SellerListings(), profiles: profiles, laptop: laptop);
    await openPage(tester, RoutePaths.postListing);
    await _press(tester, 'post-major-Biology');
    await _press(tester, 'post-major-Finance');
    profiles.majorList = _edited;
    await containerOf(tester).read(serverMajorsProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(_offered(tester, 'post-major-'), <String>[..._offeredNow, 'Finance']);
    bool ticked(String major) => tester.widget<InsetChip>(_keyed('post-major-$major')).selected;
    expect((ticked('Life Sciences'), ticked('Finance'), ticked('Nursing')), (true, true, false));
    await _press(tester, 'post-major-Finance');
    expect(_keyed('post-major-Finance'), findsNothing, reason: 'taken off, and not offered again');
  });

  testOnPhone('MA A3.2: coming back to the front fetches the list again', (WidgetTester tester) async {
    final FakeProfiles profiles = FakeProfiles();
    await startSidesApp(tester, listings: SellerListings(), profiles: profiles);
    final int before = profiles.majorFetches;
    for (final AppLifecycleState s in <AppLifecycleState>[
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    expect(profiles.majorFetches, before);
    profiles.majorList = _edited;
    for (final AppLifecycleState s in <AppLifecycleState>[
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(majorCatalogProvider).open, _offeredNow);
  });

  _onBoth('MA A3.5: Account\'s Change saves on the server; a refusal stays in the sheet, with the list read again', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final FakeProfiles profiles = FakeProfiles()..major = 'Biology';
    await startSidesApp(tester, listings: SellerListings(), profiles: profiles, laptop: laptop);
    await openPage(tester, RoutePaths.account);
    await _press(tester, 'account-major-change');
    expect(_offered(tester, 'change-major-').where(MajorCatalog.builtIn.open.contains), MajorCatalog.builtIn.open);
    profiles
      ..nextMajorAnswer = const Invalid(<String, String>{'major': _refused})
      ..majorList = const <Major>[Major('Biology'), Major('Nursing'), Major('Finance', retired: true)];
    await _press(tester, 'change-major-Finance');
    expect(find.text(_refused), findsOneWidget);
    expect(_keyed('change-major-Finance'), findsNothing);
    expect(containerOf(tester).read(currentAccountProvider)!.major, 'Biology');
    await _press(tester, 'change-major-Nursing');
    expect(profiles.sentMajors, <String>['Finance', 'Nursing']);
    expect(_keyed('change-major-title'), findsNothing);
    expect(find.text('Major changed.'), findsOneWidget);
    expect(find.descendant(of: _keyed('account-major-row'), matching: find.text('Nursing', skipOffstage: false)),
        findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  _onBoth('MA A3.5: a major that left the list stays, with the line that says so; an empty one has no Change', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final FakeProfiles profiles = FakeProfiles()..major = 'Speech Pathology';
    await startSidesApp(tester, listings: SellerListings(), profiles: profiles, laptop: laptop);
    await openPage(tester, RoutePaths.account);
    final Finder row = _keyed('account-major-row');
    expect(find.descendant(of: row, matching: find.text('Speech Pathology', skipOffstage: false)), findsOneWidget);
    expect(find.text('No longer on the list. Pick another one.', skipOffstage: false), findsOneWidget);
    profiles.major = '';
    await containerOf(tester).read(serverSessionProvider.notifier).refreshProfile();
    await tester.pumpAndSettle();
    expect(_keyed('account-major-change'), findsNothing);
    expect(find.text('No longer on the list. Pick another one.', skipOffstage: false), findsNothing);
  });

  _onBoth('MA A3.3: with no major on any listing the filters show no MAJOR heading', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final SellerListings listings = SellerListings(<Listing>[lamp()]);
    await startSidesApp(tester, listings: listings, laptop: laptop);
    await tester.tap(find.byKey(const Key('home-filters')).first);
    await tester.pumpAndSettle();
    // The heading under it is in sight, so this one would be too. (The phone's sheet is long.)
    if (!laptop) {
      await tester.scrollUntilVisible(find.text('CONDITION'), 200, scrollable: _sheetList);
      await tester.pumpAndSettle();
    }
    expect(find.text('CONDITION', skipOffstage: false), findsOneWidget);
    expect(find.text('MAJOR', skipOffstage: false), findsNothing);
    listings.up[0] = _tagged('40', <String>['Biology']);
    await containerOf(tester).read(serverListingsProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(find.text('MAJOR', skipOffstage: false), findsOneWidget);
    expect(_keyed('filter-major-Biology'), findsOneWidget);
  });
}
