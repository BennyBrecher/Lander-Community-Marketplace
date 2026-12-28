// Unit tests for SRS slice 3's service rules, with no screen: the service form's rules and a sentence per wrong
// field (SRS 3.4, 4.1.1); the pretend server's writes (create, edit, delist, approve, turn down), each answering with
// an Outcome (SRS 4.4) and checking who is asking (SRS 5.2, 2.3 C); a new service waiting in the review queue until
// college staff approve it, its owner then a Business Owner (SRS 3.4); a delisted service off the Hub and search,
// kept in bookmarks for 30 days, then gone (SRS 3.4); colleges kept apart (SRS 1.2), staff seeing their own college
// and a developer every college (SRS 2.3 C, 4.1.4); and service search.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/demo_businesses.dart';
import 'package:lcm/features/businesses/data/service_draft.dart';
import 'package:lcm/features/businesses/data/service_search.dart';
import 'package:lcm/features/businesses/data/service_writes.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/accounts.dart';
import '../../support/test_container.dart';

/// A draft with every field filled in and nothing wrong.
const ServiceDraft _good = ServiceDraft(
  name: 'Dorm Laundry Fold',
  category: BusinessCategory.tailoring,
  description: 'Washes, dries and folds your laundry by Thursday night.',
  priceNote: r'$12 a load',
  hours: 'Sun–Wed drop off',
  area: 'Dorm laundry room',
);

List<String> _ids(Iterable<Business> businesses) => <String>[for (final Business b in businesses) b.id];

/// A container with the demo student, Yoni Adler, signed in (and, with [stored], more on the phone).
Future<ProviderContainer> _asYoni({Map<String, Object> stored = const <String, Object>{}}) async {
  final ProviderContainer c = await makeContainer(stored: <String, Object>{sessionKey: demoStudentId, ...stored});
  return c;
}

void _signInAs(ProviderContainer c, String accountId) =>
    expect(c.read(sessionProvider.notifier).signInAs(accountId), isTrue, reason: 'sign in as $accountId');

ServiceWrites _writes(ProviderContainer c) => c.read(serviceWritesProvider);

Business _byId(ProviderContainer c, String id) => c.read(allBusinessesProvider).singleWhere((Business b) => b.id == id);

void main() {
  group('the service form\'s rules (SRS 3.4, 4.1.1)', () {
    test('an empty draft names every field in plain words, in the form\'s order', () {
      final Map<ServiceField, String> problems = const ServiceDraft().problems();
      expect(problems.keys, ServiceField.values);
      expect(problems[ServiceField.name], 'Give the service a name.');
      expect(problems[ServiceField.category], 'Choose what kind of service it is.');
      expect(problems[ServiceField.description], 'Say in a sentence or two what you do.');
      expect(problems[ServiceField.price], 'Say what it costs, even "Free" or "Ask me".');
      expect(problems[ServiceField.hours], 'Say when you work, like "Sun–Thu 8–11 pm".');
      expect(problems[ServiceField.area], 'Say roughly where: a campus spot, never a home address.');
      expect(const ServiceDraft().missingSentence(),
          'Still needed: name, kind of service, what you do, price, hours and where.');
    });

    test('a full draft passes; spaces alone do not count; too long and phone numbers are refused under their field',
        () {
      expect(_good.problems(), isEmpty);
      expect(_good.copyWith(name: '   ').problems().keys, <ServiceField>[ServiceField.name]);
      expect(_good.copyWith(name: 'x' * (serviceNameMaxLength + 1)).problems()[ServiceField.name],
          'Keep it to $serviceNameMaxLength characters.');
      expect(_good.copyWith(description: 'Call me on 718 555 0199').problems()[ServiceField.description],
          'Leave phone numbers out: students reach you through LCM messages.');
      expect(_good.copyWith(name: 'Fix').missingSentence(), '');
    });

    test('every demo business passes the same rules a student\'s new service must pass', () {
      for (final Business b in demoBusinesses) {
        expect(ServiceDraft.fromBusiness(b).problems(), isEmpty, reason: b.id);
      }
    });
  });

  group('create → review queue → approved → on the Hub (SRS 3.4)', () {
    test('a new service waits for review: on the owner\'s Account, never on the Hub or in search', () async {
      final ProviderContainer c = await _asYoni();
      final Outcome made = await _writes(c).create(_good);
      expect(made, isA<Succeeded>());
      final String id = (made as Succeeded).id!;
      final Business b = _byId(c, id);
      expect(b.status, BusinessStatus.waiting);
      expect(b.ownerId, demoStudentId);
      expect(b.ownerName, 'Yoni Adler');
      expect(b.tenantId, landerCollegeId);
      expect(b.createdAt, testNow);
      expect(_ids(c.read(myServicesProvider)), <String>[id]);
      expect(c.read(isBusinessOwnerProvider), isFalse);
      expect(_ids(c.read(browsableBusinessesProvider)), isNot(contains(id)));
      expect(c.read(serviceSearchProvider('laundry')), isEmpty);
      // The owner can open it (to look at it waiting); another student cannot.
      expect(c.read(businessByIdProvider(id)), isNotNull);
      _signInAs(c, demoDeveloperId);
      expect(c.read(businessByIdProvider(id)), isNotNull, reason: 'an admin previews it from the queue');
    });

    test('college staff approve it: it goes on the Hub and in search at once, and its owner is a Business Owner',
        () async {
      final ProviderContainer c = await _asYoni();
      final String id = (await _writes(c).create(_good) as Succeeded).id!;
      _signInAs(c, demoStaffId);
      expect(_ids(c.read(reviewQueueProvider(null))), containsAllInOrder(<String>['b25', id]));
      expect(_writes(c).approve(id), isA<Succeeded>());
      expect(_ids(c.read(reviewQueueProvider(null))), isNot(contains(id)));
      expect(_writes(c).approve(id), isA<NotAllowed>(), reason: 'it was already reviewed');

      _signInAs(c, demoStudentId);
      expect(_byId(c, id).status, BusinessStatus.available);
      expect(_ids(c.read(browsableBusinessesProvider)), contains(id));
      expect(_ids(c.read(serviceSearchProvider('laundry fold'))), <String>[id]);
      expect(c.read(isBusinessOwnerProvider), isTrue);
    });

    test('turning one down needs a reason; the owner sees it, and editing sends the service back for review',
        () async {
      final ProviderContainer c = await _asYoni();
      final String id = (await _writes(c).create(_good) as Succeeded).id!;
      _signInAs(c, demoStaffId);
      final Outcome empty = _writes(c).reject(id, '   ');
      expect(empty, isA<Invalid>());
      expect((empty as Invalid).problems[reviewReasonField], 'Say why, so the owner knows what to fix.');
      expect(_byId(c, id).status, BusinessStatus.waiting, reason: 'an empty reason changes nothing');
      expect(_writes(c).reject(id, 'Please add your hours.'), isA<Succeeded>());

      _signInAs(c, demoStudentId);
      final Business turnedDown = _byId(c, id);
      expect(turnedDown.status, BusinessStatus.notApproved);
      expect(turnedDown.reviewNote, 'Please add your hours.');
      expect(_ids(c.read(myServicesProvider)), <String>[id]);
      expect(c.read(isBusinessOwnerProvider), isFalse);
      expect(await _writes(c).saveEdit(id, _good.copyWith(hours: 'Sun–Thu 8–10 pm')), isA<Succeeded>());
      final Business again = _byId(c, id);
      expect(again.status, BusinessStatus.waiting);
      expect(again.reviewNote, isNull);
      expect(again.hours, 'Sun–Thu 8–10 pm');
    });

    test('only admins review, only students create (SRS 5.2, 2.3)', () async {
      final ProviderContainer c = await _asYoni();
      expect(_writes(c).approve('b25'), isA<NotAllowed>());
      expect(_writes(c).reject('b25', 'no'), isA<NotAllowed>());
      expect(_byId(c, 'b25').status, BusinessStatus.waiting);
      _signInAs(c, demoStaffId);
      expect(await _writes(c).create(_good), isA<NotAllowed>());
    });
  });

  group('who sees which college (SRS 1.2, 2.3 C, 4.1.4)', () {
    test('college staff see and review their own college only; a developer sees every college, or one', () async {
      final ProviderContainer c = await makeContainer(stored: <String, Object>{sessionKey: demoStaffId});
      final Set<String> staffColleges = <String>{for (final Business b in c.read(adminServicesProvider(null))) b.tenantId};
      expect(staffColleges, <String>{landerCollegeId});
      expect(_ids(c.read(reviewQueueProvider(null))), <String>['b25', 'p03']);
      // Even asked for Sample College, staff get nothing of it.
      expect(c.read(adminServicesProvider(sampleCollegeId)), isEmpty);
      expect(_writes(c).approve('s03'), isA<NotAllowed>());
      expect(_byId(c, 's03').status, BusinessStatus.waiting);

      _signInAs(c, demoDeveloperId);
      expect(<String>{for (final Business b in c.read(adminServicesProvider(null))) b.tenantId},
          <String>{landerCollegeId, sampleCollegeId});
      expect(_ids(c.read(reviewQueueProvider(null))), unorderedEquals(<String>['b25', 'p03', 's03']));
      expect(_ids(c.read(reviewQueueProvider(sampleCollegeId))), <String>['s03']);
      expect(_writes(c).approve('s03'), isA<Succeeded>());
    });

    test('a student never sees an admin view, and browses only their own college\'s services', () async {
      final ProviderContainer c = await _asYoni();
      expect(c.read(adminServicesProvider(null)), isEmpty);
      expect(c.read(reviewQueueProvider(null)), isEmpty);
      expect(c.read(browsableBusinessesProvider).every((Business b) => b.tenantId == landerCollegeId), isTrue);
      // The 24 of the board and the demo business owner's approved one.
      expect(c.read(browsableBusinessesProvider), hasLength(25));
      expect(c.read(serviceSearchProvider('sample')), isEmpty);
      expect(c.read(businessByIdProvider('s01')), isNull);

      final ProviderContainer sample = await makeContainer(stored: <String, Object>{
        sessionKey: 'acct-sample',
        ...storedAccounts(<StoredAccount>[
          testAccount(id: 'acct-sample', username: 'sam', tenantId: sampleCollegeId, email: 'sam@student.sample.test'),
        ]),
      });
      expect(_ids(sample.read(browsableBusinessesProvider)), unorderedEquals(<String>['s01', 's02']));
    });
  });

  group('edit and delist: only the owner, and the change shows everywhere (SRS 3.4, 5.2)', () {
    /// Yoni's service, approved by staff, then Yoni signed in again.
    Future<(ProviderContainer, String)> approved({Map<String, Object> stored = const <String, Object>{}}) async {
      final ProviderContainer c = await _asYoni(stored: stored);
      final String id = (await _writes(c).create(_good) as Succeeded).id!;
      _signInAs(c, demoStaffId);
      expect(_writes(c).approve(id), isA<Succeeded>());
      _signInAs(c, demoStudentId);
      return (c, id);
    }

    test('an edit keeps the id, so the Hub, search and bookmarks all show the new words at once', () async {
      final (ProviderContainer c, String id) = await approved();
      c.read(bookmarkedBusinessIdsProvider.notifier).toggle(id);
      expect(await _writes(c).saveEdit(id, _good.copyWith(name: 'Fold Club')), isA<Succeeded>());
      expect(_byId(c, id).status, BusinessStatus.available, reason: 'an approved service is not reviewed again');
      expect(c.read(browsableBusinessesProvider).singleWhere((Business b) => b.id == id).name, 'Fold Club');
      expect(c.read(serviceSearchProvider('fold club')).single.name, 'Fold Club');
      expect(c.read(bookmarkedBusinessesProvider).single.name, 'Fold Club');
      expect(c.read(allBusinessesProvider).where((Business b) => b.name == 'Dorm Laundry Fold'), isEmpty,
          reason: 'one record: the old name is gone everywhere');
    });

    test('another student may neither edit nor delist it, and a bad edit is refused with the field\'s sentence',
        () async {
      final ProviderContainer c = await _asYoni();
      expect(await _writes(c).saveEdit('b01', _good), isA<NotAllowed>());
      expect(await _writes(c).delist('b01'), isA<NotAllowed>());
      expect(_byId(c, 'b01').name, 'Fade Street');
      final (ProviderContainer mine, String id) = await approved();
      final Outcome bad = await _writes(mine).saveEdit(id, _good.copyWith(name: ''));
      expect((bad as Invalid).problems, <String, String>{'name': 'Give the service a name.'});
    });

    test('delisted: off the Hub, search and the owner\'s list; covered in bookmarks for 30 days; then gone', () async {
      final (ProviderContainer c, String id) = await approved();
      c.read(bookmarkedBusinessIdsProvider.notifier).toggle(id);
      expect(await _writes(c).delist(id), isA<Succeeded>());
      final Business gone = _byId(c, id);
      expect(gone.status, BusinessStatus.unlisted);
      expect(gone.unlistedAt, testNow);
      expect(_ids(c.read(browsableBusinessesProvider)), isNot(contains(id)));
      expect(c.read(serviceSearchProvider('laundry')), isEmpty);
      expect(c.read(myServicesProvider), isEmpty);
      expect(c.read(isBusinessOwnerProvider), isFalse);
      // Still in bookmarks, still openable, with its days counted down.
      expect(_ids(c.read(bookmarkedBusinessesProvider)), <String>[id]);
      expect(c.read(businessByIdProvider(id))?.status, BusinessStatus.unlisted);
      expect(gone.daysLeftInBookmarks(testNow), 30);
      expect(gone.daysLeftInBookmarks(testNow.add(const Duration(days: 29, hours: 12))), 1);
      expect(await _writes(c).delist(id), isA<NotAllowed>(), reason: 'already delisted');
      expect(await _writes(c).saveEdit(id, _good), isA<NotAllowed>(), reason: 'a delisted service cannot be edited');

      // The demo clock jumps 31 days: gone from bookmarks without a trace, and nothing opens it.
      c.read(demoClockOffsetProvider.notifier).jumpAhead();
      expect(c.read(bookmarkedBusinessesProvider), isEmpty);
      expect(c.read(businessByIdProvider(id)), isNull);
      _signInAs(c, demoDeveloperId);
      expect(_ids(c.read(adminServicesProvider(null))), isNot(contains(id)));
    });

    test('tracer bullet (SRS 6.1): a service is created, appears in search once listed, and disappears when unlisted',
        () async {
      final (ProviderContainer c, String id) = await approved();
      expect(_ids(c.read(serviceSearchProvider('laundry'))), <String>[id]);
      expect(await _writes(c).delist(id), isA<Succeeded>());
      expect(c.read(serviceSearchProvider('laundry')), isEmpty);
    });
  });

  group('outcomes when the request does not get through (SRS 4.4, 6.2)', () {
    test('no connection: every write fails with the no-connection sentence and nothing changes', () async {
      final ProviderContainer c = await _asYoni();
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      final List<Outcome> outcomes = <Outcome>[
        await _writes(c).create(_good),
        await _writes(c).saveEdit('b01', _good),
        await _writes(c).delist('b01'),
      ];
      for (final Outcome o in outcomes) {
        expect(o, isA<Failed>());
        expect((o as Failed).sentence('Not sent'),
            "Not sent: LCM can't reach its server from this network. Your entries are kept. Try again.");
      }
      _signInAs(c, demoStaffId);
      expect(_writes(c).approve('b25'), isA<Failed>());
      expect(_writes(c).reject('b25', 'why'), isA<Failed>());
      expect(c.read(serviceStoreProvider), isEmpty);
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.filtered);
      expect((_writes(c).approve('b25') as Failed).sentence('Not approved yet'),
          'Not approved yet: this network appears to block LCM. Try another network, such as mobile data.');
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      expect(_writes(c).approve('b25'), isA<Succeeded>());
    });
  });

  group('search and bookmarks', () {
    test('every word typed must be found; the name counts most, so a name match comes first', () {
      final List<Business> all = demoBusinesses;
      expect(searchServices(all, ''), isEmpty);
      expect(_ids(searchServices(all, 'screen')).first, 'b13');
      expect(searchServices(all, 'screen nonsenseword'), isEmpty);
      // "barbers" is a kind of service: every barber matches, through the category.
      expect(searchServices(all, 'barbers').map((Business b) => b.category).toSet(),
          <BusinessCategory>{BusinessCategory.barbers});
    });

    test('a bookmark whose service is not in the catalogue when the app opens is dropped from the phone', () async {
      final ProviderContainer c = await _asYoni(stored: <String, Object>{
        bookmarkedBusinessIdsKeyFor(demoStudentId): <String>['svc-1', 'b03'],
      });
      expect(c.read(bookmarkedBusinessIdsProvider), <String>{'b03'});
      await Future<void>.delayed(Duration.zero);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(bookmarkedBusinessIdsKeyFor(demoStudentId)), <String>['b03']);
    });
  });
}
