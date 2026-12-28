// The list of majors in the PRACTICE copy (export F's additions, spec-addendum.md A3): the built-in copy and the
// server's starting list, the rule that settles a name, the store with the server's rules and sentences, and what a
// practice rename does to accounts, sign-up, the listing form, the filters and Home, on a phone and in a laptop's
// window. The dashboard's page is in ../admin/dashboard_majors_test.dart; the server build in test_server/.
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/core/widgets/inset_chip.dart';
import 'package:lcm/features/account/presentation/account_screen.dart' show majorLeftTheListWords;
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/demo_major_store.dart';
import 'package:lcm/features/auth/data/major_providers.dart';
import 'package:lcm/features/auth/data/majors.dart';
import 'package:lcm/features/auth/data/my_major.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/listings/data/home_feed.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';

import '../../support/accounts.dart';
import '../../support/dashboard_driver.dart' show laptopWindow, openAddress, testOnDesktop, useWindow;
import '../../support/pump_app.dart';
import '../../support/test_container.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Presses the thing with [key] on the page in front (the pages under it are still there).
Future<void> _press(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key).last);
  await tester.pumpAndSettle();
}

/// The same test on a phone and in a laptop's window.
void _onBoth(String description, Future<void> Function(WidgetTester tester, bool laptop) body) {
  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)('$description, ${laptop ? 'laptop' : 'phone'}', (WidgetTester tester) async {
      await body(tester, laptop);
      expect(tester.takeException(), isNull);
    });
  }
}

/// The filters sheet's own scrolling list, on the phone.
final Finder _sheetList =
    find.ancestor(of: _keyed('filter-price-any'), matching: find.byType(Scrollable)).first;

/// What the phone holds with [account] made on it and signed in.
Map<String, Object> _signedInAs(StoredAccount account) => <String, Object>{
      sessionKey: account.account.id,
      ...storedAccounts(<StoredAccount>[account]),
    };

DemoMajorStore _store(ProviderContainer c) => c.read(demoMajorStoreProvider.notifier);

String _idOf(ProviderContainer c, String name) =>
    c.read(demoMajorStoreProvider).firstWhere((PracticeMajor m) => m.name == name).id;

List<String> _majorsOf(ProviderContainer c, String listingId) =>
    c.read(allListingsProvider).firstWhere((Listing l) => l.id == listingId).majors;

/// The chips whose keys start with [prefix], in order.
List<String> _chips(WidgetTester tester, String prefix) => <String>[
      for (final InsetChip chip in tester.widgetList<InsetChip>(find.byType(InsetChip, skipOffstage: false)))
        if (chip.key case ValueKey<String>(:final String value) when value.startsWith(prefix)) chip.label,
    ];

void main() {
  test('MA A3.1: the built-in majors are the server\'s starting list, row for row', () {
    final File seed = File('../lcm_server/lib/src/accounts/major_seed.dart');
    if (!seed.existsSync()) {
      markTestSkipped('lcm_server is not beside app/, so its list of majors cannot be read');
      return;
    }
    final RegExp row = RegExp(r"\(\s*name: '([^']*)',\s*formerNames: \[([^\]]*)\],?\s*\)");
    final List<Major> fromSeed = <Major>[
      for (final RegExpMatch m in row.allMatches(seed.readAsStringSync()))
        Major(
          m.group(1)!,
          formerNames: <String>[for (final RegExpMatch f in RegExp("'([^']*)'").allMatches(m.group(2)!)) f.group(1)!],
        ),
    ];
    expect(fromSeed, hasLength(9));
    expect(builtInMajors, fromSeed);
  });

  test('MA A3.2: a name is known by what it is called now, and a name off the list only by whoever has it', () {
    const MajorCatalog c = MajorCatalog(<Major>[
      Major('Life Sciences', formerNames: <String>['Biology']),
      Major('Finance'),
      Major('Nursing', formerNames: <String>['Care'], retired: true),
    ]);
    expect(c.open, <String>['Life Sciences', 'Finance']);
    expect(c.nowCalled('Biology'), 'Life Sciences');
    expect(c.nowCalled('Care'), 'Nursing');
    expect(c.nowCalled('Demo seller'), 'Demo seller');
    expect(c.nowCalled(''), '');
    expect(c.allNowCalled(<String>['Biology', 'Finance', 'Life Sciences']), <String>['Life Sciences', 'Finance']);
    expect(c.settled('Biology'), 'Life Sciences');
    expect(c.settled('Nursing'), isNull);
    expect(c.settled('Nursing', saved: <String>['Nursing']), 'Nursing');
    expect(c.settled('Speech Pathology'), isNull);
  });

  group('MA A3.2: the practice store', () {
    test('adds last, renames, moves, retires, brings back and merges, and remembers former names', () async {
      final ProviderContainer c = await makeContainer(signedIn: true);
      expect(_store(c).add('  Nursing   Studies ').done, isTrue);
      expect(c.read(majorCatalogProvider).open.last, 'Nursing Studies');
      expect(_store(c).rename(_idOf(c, 'Biology'), 'Life Sciences').done, isTrue);
      expect(c.read(majorCatalogProvider).nowCalled('Biology'), 'Life Sciences');
      final List<String> ids = <String>[for (final PracticeMajor m in c.read(demoMajorStoreProvider)) m.id];
      expect(_store(c).reorder(ids.reversed.toList()).done, isTrue);
      expect(c.read(majorCatalogProvider).open.first, 'Nursing Studies');
      expect(_store(c).setRetired(_idOf(c, 'Finance'), retired: true).done, isTrue);
      expect(c.read(majorCatalogProvider).offers('Finance'), isFalse);
      expect(_store(c).setRetired(_idOf(c, 'Finance'), retired: false).done, isTrue);
      expect(_store(c).merge(_idOf(c, 'Life Sciences'), intoId: _idOf(c, 'Psychology')).done, isTrue);
      expect(c.read(majorCatalogProvider).open, isNot(contains('Life Sciences')));
      expect(c.read(majorCatalogProvider).nowCalled('Life Sciences'), 'Psychology');
      expect(c.read(majorCatalogProvider).nowCalled('Biology'), 'Psychology');
      // A former name used again belongs to the new major alone.
      expect(_store(c).add('Marketing').done, isTrue);
      expect(c.read(majorCatalogProvider).nowCalled('Marketing'), 'Marketing');
      expect(c.read(majorCatalogProvider).nowCalled('Business Management'), 'Management/Marketing');
    });

    test('refuses in the server\'s sentences, and changes nothing', () async {
      final ProviderContainer c = await makeContainer(signedIn: true);
      final List<PracticeMajor> before = c.read(demoMajorStoreProvider);
      final String biology = _idOf(c, 'Biology');
      void refused(MajorChange change, String sentence, String? field) {
        expect((change.sentence, change.field), (sentence, field));
        expect(c.read(demoMajorStoreProvider), same(before));
      }

      refused(_store(c).add('x'), 'A major name is 2 to 60 characters.', 'name');
      refused(_store(c).add('a' * 61), 'A major name is 2 to 60 characters.', 'name');
      refused(_store(c).add('!!!'), 'A major name needs a letter or a digit.', 'name');
      refused(_store(c).add('biology'), 'A major already has that name.', 'name');
      refused(_store(c).rename(biology, 'FINANCE'), 'A major already has that name.', 'name');
      refused(
        _store(c).reorder(<String>[biology]),
        'The list must name every major exactly once. Reload the page and try again.',
        'ids',
      );
      refused(
        _store(c).merge(biology, intoId: biology),
        'A major cannot be merged into itself. Pick another one.',
        'intoId',
      );
      refused(_store(c).setRetired('99', retired: true), 'No such major.', null);
    });

    test('keeps the last open major, and merges nothing into a retired one', () async {
      final ProviderContainer c = await makeContainer(signedIn: true);
      final String biology = _idOf(c, 'Biology');
      final String finance = _idOf(c, 'Finance');
      for (final PracticeMajor m in c.read(demoMajorStoreProvider)) {
        if (m.id != biology) _store(c).setRetired(m.id, retired: true);
      }
      expect(
        _store(c).setRetired(biology, retired: true).sentence,
        'This is the last open major. Add or reopen another before retiring it.',
      );
      expect(
        _store(c).merge(biology, intoId: finance).sentence,
        'This is the last open major. Add or reopen another before merging it.',
      );
      final MajorChange change = _store(c).merge(_idOf(c, 'Education'), intoId: finance);
      expect((change.sentence, change.field),
          ('"Finance" is retired. Bring it back first, or pick another one.', 'intoId'));
    });
  });

  test('MA A3.7: the practice people and listings carry the nine names only, a merged one once', () async {
    final ProviderContainer c = await makeContainer(signedIn: true);
    final Set<String> nine = <String>{...MajorCatalog.builtIn.open};
    expect(nine, hasLength(9));
    for (final Account person in demoPeople) {
      expect(nine.contains(person.major) || person.major.isEmpty, isTrue, reason: person.username);
    }
    for (final Listing l in c.read(listingsRepositoryProvider).all()) {
      expect(nine, containsAll(l.majors), reason: l.id);
      expect(l.majors.toSet(), hasLength(l.majors.length), reason: l.id);
      expect(nine, contains(l.seller.major), reason: l.id);
    }
    expect(demoOwner.major, 'Management/Marketing');
    expect(demoPersonById('s4')!.major, 'Management/Marketing');
    expect(demoPersonById('s10')!.major, 'Management/Marketing');
    expect(demoPersonById('s12')!.major, 'Psychology');
    expect(_majorsOf(c, 't2'), <String>['Accounting', 'Finance', 'Management/Marketing']);
    expect(_majorsOf(c, 't5'), <String>['Finance', 'Management/Marketing', 'Accounting']);
    expect(_majorsOf(c, 't6'), <String>['Psychology', 'Education']);
  });

  test('MA A3.2: a practice rename and merge show at once on the account, the listings, the filter and Home', () async {
    final ProviderContainer c = await makeContainer(signedIn: true);
    c.listen(listingFiltersProvider, (_, _) {});
    c.read(listingFiltersProvider.notifier).toggleMajor('Computer Science');
    HomeRow second() => c.read(homeRowsProvider).firstWhere((HomeRow r) => r.kind == HomeRowKind.major);
    final List<String> rowBefore = <String>[for (final Listing l in second().listings) l.id];
    expect(rowBefore, isNotEmpty);
    _store(c).rename(_idOf(c, 'Computer Science'), 'Computing');
    expect(c.read(currentAccountProvider)!.major, 'Computing');
    expect(<String>[for (final Listing l in second().listings) l.id], rowBefore);
    expect(second().kickerWords, 'Computing');
    expect(c.read(listingMajorsProvider), allOf(contains('Computing'), isNot(contains('Computer Science'))));
    expect(c.read(listingFiltersProvider).majors, <String>{'Computing'});
    expect(c.read(allListingsProvider).where((Listing l) => l.seller.major == 'Computer Science'), isEmpty);

    // t2 carries both of these: the merged name shows once.
    _store(c).merge(_idOf(c, 'Accounting'), intoId: _idOf(c, 'Finance'));
    expect(_majorsOf(c, 't2'), <String>['Finance', 'Management/Marketing']);
  });

  test('MA A3.2: a practice rename is never written to the phone; the next launch reads the first name', () async {
    final StoredAccount sara = testAccount();
    final ProviderContainer c = await makeContainer(stored: _signedInAs(sara));
    _store(c).rename(_idOf(c, 'Finance'), 'Money');
    _store(c).rename(_idOf(c, 'Biology'), 'Life Sciences');
    expect(c.read(currentAccountProvider)!.major, 'Life Sciences');
    expect((await c.read(changeMyMajorProvider)('Money')).succeeded, isTrue);
    expect(c.read(currentAccountProvider)!.major, 'Money');
    // The account is saved again by any change; the phone holds the name the list has when the app opens.
    final String onPhone = c.read(sharedPreferencesProvider).getString(accountsKey)!;
    expect(onPhone, contains('"major":"Finance"'));
    expect(onPhone, isNot(contains('Money')));
    expect(onPhone, isNot(contains('Life Sciences')));

    final ProviderContainer again =
        await makeContainer(stored: <String, Object>{sessionKey: sara.account.id, accountsKey: onPhone});
    expect(again.read(currentAccountProvider)!.major, 'Finance');
    expect(again.read(majorCatalogProvider), MajorCatalog.builtIn);
  });

  test('MA A3.2: an account saved on the phone under a merged name reads the new one', () async {
    final StoredAccount dov = testAccount(major: 'Marketing');
    final ProviderContainer c = await makeContainer(stored: _signedInAs(dov));
    expect(c.read(currentAccountProvider)!.major, 'Management/Marketing');
  });

  test('MA A3.2: the practice copy refuses a listing\'s major, and a student\'s, that is off the list', () async {
    final ProviderContainer c = await makeContainer(signedIn: true);
    const ListingDraft draft = ListingDraft(title: 'Lamp', categorySlug: 'other', priceText: '5');
    final Outcome no =
        await c.read(listingWritesProvider).post(draft.copyWith(majors: <String>{'Biology', 'Speech Pathology'}));
    expect((no as Invalid).problems, <String, String>{'majors': 'Pick majors from the list.'});
    expect(c.read(postedListingsProvider), isEmpty);
    await c.read(listingWritesProvider).post(draft.copyWith(majors: <String>{'Marketing'}));
    final Listing posted = c.read(postedListingsProvider).single;
    expect(posted.majors, <String>['Management/Marketing']);
    // Retired since: the listing keeps it through an edit.
    _store(c).setRetired(_idOf(c, 'Management/Marketing'), retired: true);
    final Outcome kept = await c
        .read(listingWritesProvider)
        .saveEdit(posted.id, ListingDraft.fromListing(posted).copyWith(title: 'Desk lamp'));
    expect(kept.succeeded, isTrue);

    final Outcome mine = await c.read(changeMyMajorProvider)('Speech Pathology');
    expect((mine as Invalid).problems.values.single, 'That major is not on the list. Pick one from the list.');
    expect(c.read(currentAccountProvider)!.major, demoStudent.major);
  });

  _onBoth('MA A3.5: Account\'s Change opens the choices, saves the pick and says so', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final StoredAccount sara = testAccount();
    await pumpApp(tester, sessionId: sara.account.id, stored: storedAccounts(<StoredAccount>[sara]));
    if (laptop) await useWindow(tester, laptopWindow);
    await openAddress(tester, RoutePaths.account);
    expect(find.text(majorLeftTheListWords, skipOffstage: false), findsNothing);
    await _press(tester, 'account-major-change');
    for (final String major in MajorCatalog.builtIn.open) {
      expect(_keyed('change-major-$major'), findsOneWidget, reason: major);
    }
    // The connection is off: nothing changes, and the sheet says so and stays.
    containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
    await tester.pumpAndSettle();
    await _press(tester, 'change-major-Finance');
    expect(find.textContaining('Not saved'), findsOneWidget);
    expect(containerOf(tester).read(currentAccountProvider)!.major, 'Biology');
    containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
    await tester.pumpAndSettle();
    await _press(tester, 'change-major-Finance');
    expect(_keyed('change-major-title'), findsNothing, reason: 'it closed');
    expect(find.text('Major changed.'), findsOneWidget);
    expect(find.descendant(of: _keyed('account-major-row'), matching: find.text('Finance', skipOffstage: false)),
        findsOneWidget);
    expect(
      containerOf(tester).read(sharedPreferencesProvider).getString(accountsKey),
      contains('"major":"Finance"'),
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  // Export F's look, P3, P4 and V4: with the nine majors, Cancel was cut by the edge of the sheet or the dialog.
  // (440 by 795 is what Safari leaves of the iPhone 17 Pro Max's 440 by 956, where all nine fit.)
  for (final (Size window, bool laptop, bool refused) in <(Size, bool, bool)>[
    (const Size(440, 795), false, false),
    (const Size(440, 956), false, false),
    (const Size(440, 956), false, true),
    (const Size(375, 553), false, false),
    (const Size(375, 553), false, true),
    (const Size(1280, 768), true, false),
    (const Size(1280, 800), true, true),
    (const Size(1280, 768), true, true),
  ]) {
    (laptop ? testOnDesktop : testOnPhone)(
      'Change your major keeps Cancel and the red line in view at ${window.width.round()} by '
      '${window.height.round()}${refused ? ', with the red line' : ''}, and the last major scrolls into view',
      (WidgetTester tester) async {
        final StoredAccount sara = testAccount();
        await pumpApp(tester, sessionId: sara.account.id, stored: storedAccounts(<StoredAccount>[sara]));
        if (laptop) {
          await useWindow(tester, window);
        } else {
          tester.view.physicalSize = window * phonePixelRatio;
          await tester.pumpAndSettle();
        }
        await openAddress(tester, RoutePaths.account);
        await _press(tester, 'account-major-change');
        final List<String> majors = MajorCatalog.builtIn.open;
        expect(majors, hasLength(9));
        if (refused) {
          containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
          await tester.pumpAndSettle();
          await _press(tester, 'change-major-Finance');
        }
        // The sheet's (or the dialog's) own panel, cut to its round corners.
        final Finder title = _keyed('change-major-title');
        final Rect panel = tester.getRect(find.ancestor(of: title, matching: find.byType(ClipRSuperellipse)).first);
        final Rect whole = Offset.zero & window;
        void inView(String key) {
          final Rect at = tester.getRect(_keyed(key));
          expect(panel.expandToInclude(at), panel, reason: '$key at $at in the panel $panel');
          expect(whole.expandToInclude(at), whole, reason: '$key at $at in the window');
        }

        expect(whole.expandToInclude(panel), whole);
        void footAndHead() {
          inView('change-major-title');
          inView('change-major-cancel');
          if (refused) inView('change-major-problem');
        }

        footAndHead();
        final Rect cancel = tester.getRect(_keyed('change-major-cancel'));
        final String last = 'change-major-${majors.last}';
        final ScrollableState list = Scrollable.of(tester.element(_keyed(last)));
        if (window.height < 900) expect(list.position.maxScrollExtent, greaterThan(0));
        if (laptop) {
          final RawScrollbar bar =
              tester.widget(find.ancestor(of: _keyed(last), matching: find.byType(RawScrollbar)).first);
          expect(bar.thumbVisibility, isTrue);
        }
        list.position.jumpTo(list.position.maxScrollExtent);
        await tester.pumpAndSettle();
        inView(last);
        expect(tester.getRect(_keyed(last)).bottom, lessThanOrEqualTo(cancel.top));
        expect(tester.getRect(_keyed('change-major-cancel')), cancel, reason: 'Cancel does not scroll');
        footAndHead();
        await tester.tap(_keyed('change-major-cancel'));
        await tester.pumpAndSettle();
        expect(title, findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  _onBoth('MA A3.5: a major that left the list stays on Account with its line, until another one is picked', (
    WidgetTester tester,
    bool laptop,
  ) async {
    await pumpApp(tester, signedIn: true);
    if (laptop) await useWindow(tester, laptopWindow);
    final ProviderContainer c = containerOf(tester);
    _store(c).setRetired(_idOf(c, demoStudent.major), retired: true);
    await openAddress(tester, RoutePaths.account);
    expect(find.text('No longer on the list. Pick another one.', skipOffstage: false), findsOneWidget);
    expect(c.read(currentAccountProvider)!.major, demoStudent.major);
    await _press(tester, 'account-major-change');
    expect(_keyed('change-major-${demoStudent.major}'), findsNothing);
    await _press(tester, 'change-major-Mathematics');
    expect(find.text('No longer on the list. Pick another one.', skipOffstage: false), findsNothing);
    expect(c.read(currentAccountProvider)!.major, 'Mathematics');
    // His own listings follow him, though he is written in the code.
    expect(c.read(allListingsProvider).firstWhere((Listing l) => l.seller.id == demoStudentId).seller.major,
        'Mathematics');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testOnPhone('MA A3.5: the Major row fits the smallest phone, and the largest text, with the longest name', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: demoOwnerId);
    _store(containerOf(tester)).setRetired(_idOf(containerOf(tester), demoOwner.major), retired: true);
    tester.view.physicalSize = const Size(320, 568) * phonePixelRatio;
    await openAddress(tester, RoutePaths.account);
    expect(tester.takeException(), isNull);
    Rect at(String key) => tester.getRect(_keyed(key));
    expect(at('account-major-change').right, lessThanOrEqualTo(at('account-major-row').right));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(at('account-major-change').top, greaterThan(at('account-major-gone').top), reason: 'under the value');
  });

  _onBoth('MA A3.3: the listing form offers the open majors, and keeps a saved one that is off the list', (
    WidgetTester tester,
    bool laptop,
  ) async {
    await pumpApp(tester, signedIn: true);
    if (laptop) await useWindow(tester, laptopWindow);
    final ProviderContainer c = containerOf(tester);
    await openAddress(tester, RoutePaths.postListing);
    expect(_chips(tester, 'post-major-'), MajorCatalog.builtIn.open);

    const ListingDraft draft =
        ListingDraft(title: 'Lamp', categorySlug: 'other', priceText: '5', majors: <String>{'Biology'});
    final Succeeded posted = await c.read(listingWritesProvider).post(draft) as Succeeded;
    _store(c).setRetired(_idOf(c, 'Biology'), retired: true);
    await openAddress(tester, RoutePaths.editListing(posted.id!));
    expect(_chips(tester, 'post-major-').toSet(), <String>{...MajorCatalog.builtIn.open});
    final InsetChip kept = tester.widget<InsetChip>(_keyed('post-major-Biology').last);
    expect(kept.selected, isTrue);
  });

  _onBoth('MA A3.3: the wizard offers the practice store\'s list', (WidgetTester tester, bool laptop) async {
    await pumpApp(tester);
    if (laptop) await useWindow(tester, laptopWindow);
    _store(containerOf(tester)).rename(_idOf(containerOf(tester), 'Biology'), 'Life Sciences');
    expect(containerOf(tester).read(majorCatalogProvider).open, contains('Life Sciences'));
    await _press(tester, 'login-create');
    await _press(tester, 'college-lander');
    await _press(tester, 'onboarding-continue');
    await tester.enterText(_keyed('onboarding-email'), 'new.student@student.touro.edu');
    await _press(tester, 'onboarding-continue');
    await tester.enterText(_keyed('onboarding-username'), 'new.student');
    await tester.enterText(_keyed('onboarding-password'), 'correct-horse-9');
    await tester.enterText(_keyed('onboarding-repeat'), 'correct-horse-9');
    await _press(tester, 'onboarding-continue');
    expect(_keyed('major-Biology'), findsNothing);
    await _press(tester, 'major-Life Sciences');
    await _press(tester, 'onboarding-continue');
    await _press(tester, 'onboarding-continue');
    expect(containerOf(tester).read(currentAccountProvider)!.major, 'Life Sciences');
    // The phone holds the name the list has when the app opens.
    expect(containerOf(tester).read(accountsProvider).single.account.major, 'Biology');
  });

  _onBoth('MA A3.3: the filters show no MAJOR heading while no listing carries one', (
    WidgetTester tester,
    bool laptop,
  ) async {
    await pumpApp(
      tester,
      signedIn: true,
      overrides: [listingMajorsProvider.overrideWithValue(const <String>[])],
    );
    if (laptop) await useWindow(tester, laptopWindow);
    await tester.tap(find.byKey(const Key('home-filters')).first);
    await tester.pumpAndSettle();
    // The heading under it is in sight, so this one would be too. (The phone's sheet is long.)
    if (!laptop) {
      await tester.scrollUntilVisible(find.text('CONDITION'), 200, scrollable: _sheetList);
      await tester.pumpAndSettle();
    }
    expect(find.text('CONDITION', skipOffstage: false), findsOneWidget);
    expect(find.text('MAJOR', skipOffstage: false), findsNothing);
  });
}
