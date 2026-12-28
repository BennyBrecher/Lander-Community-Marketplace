// The student-facing service calls: the Service Hub's browse and search, one service's page and who may open it,
// creating a service and the owner's edit. Each group works in a college of its own, so no other test's services
// can turn up in its answers.
import 'package:lcm_server/src/businesses/business_service.dart';
import 'package:lcm_server/src/businesses/services_service.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/shared/rule_failure.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

/// A short unique tag for names, slugs and colleges.
String tag() => requestId().substring(0, 8);

/// The practice copy's search (app/lib/features/businesses/data/service_search.dart, searchServices), written
/// again here over plain records so the server's order can be compared with it on the same data.
List<int> practiceSearch(List<PracticeService> from, String query) {
  final words = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return const [];
  final phrase = words.join(' ');
  final scored = <(PracticeService, int)>[];
  for (final b in from) {
    final name = b.name.toLowerCase();
    final fields = [
      (name, 16),
      (b.categoryName.toLowerCase(), 8),
      (b.description.toLowerCase(), 4),
      (b.priceNote.toLowerCase(), 2),
      (b.ownerName.toLowerCase(), 1),
      (b.area.toLowerCase(), 1),
    ];
    var score = 0;
    var everyWord = true;
    for (final word in words) {
      var found = 0;
      for (final (text, weight) in fields) {
        if (text.contains(word)) found += weight;
      }
      if (found == 0) {
        everyWord = false;
        break;
      }
      score += found;
    }
    if (!everyWord) continue;
    if (name.contains(phrase)) score += 8;
    if (name.startsWith(words.first)) score += 4;
    scored.add((b, score));
  }
  scored.sort((a, b) {
    final byScore = b.$2.compareTo(a.$2);
    return byScore != 0 ? byScore : a.$1.name.compareTo(b.$1.name);
  });
  return [for (final (b, _) in scored) b.id];
}

class PracticeService {
  const PracticeService({
    required this.id,
    required this.name,
    required this.categoryName,
    required this.description,
    required this.priceNote,
    required this.ownerName,
    required this.area,
  });

  final int id;
  final String name;
  final String categoryName;
  final String description;
  final String priceNote;
  final String ownerName;
  final String area;
}

/// A draft that passes every rule.
ServiceDraft goodDraft(
  int categoryId, {
  String name = 'Dorm haircuts',
  String description = 'Fades and trims in the lounge.',
  String priceNote = r'$10 a cut',
  String hours = 'Sun-Thu 8-11 pm',
  String area = 'Dorm B lounge',
}) => ServiceDraft(
  name: name,
  categoryId: categoryId,
  description: description,
  priceNote: priceNote,
  hours: hours,
  area: area,
);

void main() {
  withServerpod(
    'Given the Service Hub',
    (sessionBuilder, endpoints) {
      late Session session;
      late Category barbers;
      late Category tutoring;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        barbers = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('barber-grooming'),
        ))!;
        tutoring = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('tutoring-lessons'),
        ))!;
      });
      setUp(resetRateLimits);

      Future<College> newCollege() {
        final t = tag();
        return College.db.insertRow(
          session,
          College(
            name: 'Service College $t',
            shortName: 'svc-$t',
            emailDomains: ['svc-$t.test'],
          ),
        );
      }

      Future<Service> service(
        TestStudent owner, {
        required String name,
        Category? category,
        String description = 'Good work, fair prices.',
        String? priceNote = r'$10',
        String? hours = 'Evenings',
        String? area = 'Library',
        ServiceStatus status = ServiceStatus.available,
        int ratingSum = 0,
        int ratingCount = 0,
        DateTime? createdAt,
        DateTime? unlistedAt,
        DateTime? deleteAfter,
        String? reviewNote,
      }) => Service.db.insertRow(
        session,
        Service(
          collegeId: owner.row.collegeId,
          ownerId: owner.id,
          categoryId: (category ?? barbers).id!,
          name: name,
          description: description,
          priceNote: priceNote,
          hours: hours,
          area: area,
          status: status,
          ratingSum: ratingSum,
          ratingCount: ratingCount,
          createdAt: createdAt,
          unlistedAt: unlistedAt,
          deleteAfter: deleteAfter,
          reviewNote: reviewNote,
        ),
      );

      Future<ServiceSearchResult> search(
        TestStudent who, {
        String? query,
        int? categoryId,
        String? cursor,
        int pageSize = 20,
      }) async {
        final result = await endpoints.business.searchServices(
          who.calls,
          query: query,
          categoryId: categoryId,
          cursor: cursor,
          pageSize: pageSize,
        );
        expect(result.outcome.code, OutcomeCode.success);
        return result;
      }

      // -----------------------------------------------------------------------------------------------------
      group('when a student browses the hub', () {
        late TestStudent owner;
        late TestStudent viewer;
        late List<Service> available;
        late Service bestRated;
        late Service tutor;

        setUpAll(() async {
          final college = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          viewer = await makeStudent(sessionBuilder, collegeId: college.id);
          final base = DateTime.now().toUtc().subtract(const Duration(days: 9));
          // 53 plain services, one minute apart, none rated: newest first among themselves.
          available = await Service.db.insert(session, [
            for (var i = 0; i < 53; i++)
              Service(
                collegeId: college.id!,
                ownerId: owner.id,
                categoryId: barbers.id!,
                name: 'Cuts $i',
                description: 'Plain cuts.',
                status: ServiceStatus.available,
                createdAt: base.add(Duration(minutes: i)),
              ),
          ]);
          // Rated ones lead the browse: most ratings first. The 5-star one with 3 ratings has the best average.
          bestRated = await service(
            owner,
            name: 'Five star fades',
            ratingSum: 15,
            ratingCount: 3,
            createdAt: base,
          );
          await service(
            owner,
            name: 'Many ratings',
            ratingSum: 12,
            ratingCount: 4,
            createdAt: base,
          );
          tutor = await service(
            owner,
            name: 'Calculus help',
            category: tutoring,
            createdAt: base,
          );
          // Never on the hub: waiting, turned down, taken off, and another college's.
          for (final status in [
            ServiceStatus.pending_review,
            ServiceStatus.rejected,
            ServiceStatus.unlisted,
          ]) {
            await service(owner, name: 'Hidden ${status.name}', status: status);
          }
          final elsewhere = await makeStudent(
            sessionBuilder,
            collegeId: (await newCollege()).id,
          );
          await service(elsewhere, name: 'Cuts elsewhere', ratingCount: 9);
        });

        test('then a page holds at most 50 and the cursor brings the rest, '
            'with nothing twice and nothing hidden', () async {
          final first = await search(viewer, pageSize: 500);
          expect(first.items, hasLength(50));
          expect(first.nextCursor, isNotNull);
          final second = await search(
            viewer,
            cursor: first.nextCursor,
            pageSize: 500,
          );
          expect(second.items, hasLength(6));
          expect(second.nextCursor, isNull);
          final ids = [...first.items, ...second.items].map((c) => c.id);
          expect(ids.toSet(), hasLength(56));
          final names = [...first.items, ...second.items].map((c) => c.name);
          expect(names.where((n) => n.startsWith('Hidden')), isEmpty);
          expect(names, isNot(contains('Cuts elsewhere')));
        });

        test('then most ratings come first, then the newest', () async {
          final page = await search(viewer, pageSize: 5);
          expect(page.items.map((c) => c.name), [
            'Many ratings',
            'Five star fades',
            'Cuts 52',
            'Cuts 51',
            'Cuts 50',
          ]);
          expect(page.items.first.ratingAverage, 3.0);
          expect(page.items.first.ratingCount, 4);
          expect(page.items[2].ratingAverage, isNull);
        });

        test(
          'then each card carries what a hub card and the page need',
          () async {
            final page = await search(viewer, categoryId: tutoring.id);
            final card = page.items.single;
            expect(card.id, tutor.id);
            expect(card.name, 'Calculus help');
            expect(card.categoryId, tutoring.id);
            expect(card.description, 'Good work, fair prices.');
            expect(card.priceNote, r'$10');
            expect(card.hours, 'Evenings');
            expect(card.area, 'Library');
            expect(card.ownerId, owner.id);
            expect(card.ownerUsername, owner.row.username);
            expect(card.status, ServiceStatus.available);
            expect(card.ratingCount, 0);
          },
        );

        // The hub's spotlight card was withdrawn, so the answer names no best service; the best-rated one is an
        // ordinary card in the list. The rule about averages still travels with every answer.
        test(
          'FS33: then no answer of the hub names a spotlight service',
          () async {
            final plain = await search(viewer, pageSize: 10);
            expect(plain.items.map((card) => card.id), contains(bestRated.id));
            for (final page in [
              plain,
              await search(viewer, query: 'cuts'),
              await search(viewer, categoryId: barbers.id),
              await search(viewer, cursor: plain.nextCursor, pageSize: 10),
            ]) {
              expect(page.toJson().containsKey('spotlight'), isFalse);
              expect(page.spotlightMinRatings, 3);
            }
          },
        );

        test('then a category narrows the hub to it', () async {
          final page = await search(
            viewer,
            categoryId: barbers.id,
            pageSize: 50,
          );
          expect(page.items.every((c) => c.categoryId == barbers.id), isTrue);
          expect(page.items.map((c) => c.id), isNot(contains(tutor.id)));
        });

        test('then a search of more than 100 characters or a broken cursor is '
            'refused', () async {
          final long = await endpoints.business.searchServices(
            viewer.calls,
            query: 'a' * 101,
            pageSize: 20,
          );
          expect(long.outcome.code, OutcomeCode.invalid_input);
          expect(long.outcome.field, 'query');
          final broken = await endpoints.business.searchServices(
            viewer.calls,
            cursor: 'not ours',
            pageSize: 20,
          );
          expect(broken.outcome.code, OutcomeCode.invalid_input);
          expect(broken.outcome.field, 'cursor');
          expect(available, hasLength(53));
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a student searches the hub by words', () {
        late TestStudent owner;
        late TestStudent other;
        late TestStudent viewer;
        late List<PracticeService> practice;

        setUpAll(() async {
          final college = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          other = await makeStudent(sessionBuilder, collegeId: college.id);
          viewer = await makeStudent(sessionBuilder, collegeId: college.id);
          final made = [
            await service(owner, name: 'Haircut and shave'),
            await service(owner, name: 'Fast haircuts', description: 'Fades.'),
            await service(owner, name: 'Beta haircut'),
            await service(owner, name: 'Alpha haircut'),
            await service(
              other,
              name: 'Calculus',
              category: tutoring,
              description: 'I also do a haircut now and then.',
            ),
            await service(
              other,
              name: 'Laptop repair',
              description: 'Screens.',
              priceNote: 'Free haircut with every repair',
              area: 'Dorm C',
            ),
            await service(
              other,
              name: 'Essay review',
              category: tutoring,
              area: 'Haircut corner',
            ),
            await service(
              owner,
              name: 'Waiting haircut',
              status: ServiceStatus.pending_review,
            ),
          ];
          final names = {barbers.id: barbers.name, tutoring.id: tutoring.name};
          practice = [
            for (final s in made)
              if (s.status == ServiceStatus.available)
                PracticeService(
                  id: s.id!,
                  name: s.name,
                  categoryName: names[s.categoryId]!,
                  description: s.description,
                  priceNote: s.priceNote ?? '',
                  ownerName: s.ownerId == owner.id
                      ? owner.row.username
                      : other.row.username,
                  area: s.area ?? '',
                ),
          ];
        });

        Future<List<int>> ids(String query) async => (await search(
          viewer,
          query: query,
          pageSize: 50,
        )).items.map((c) => c.id).toList();

        test(
          'then every word must be found, best match first, and the order is '
          'the practice copy\'s',
          () async {
            for (final query in [
              'haircut',
              'HAIRCUT',
              '  fast   cuts ',
              'haircut alpha',
              'tutoring',
              'free repair',
              'dorm',
              'calculus haircut',
              'nothing like this',
            ]) {
              expect(
                await ids(query),
                practiceSearch(practice, query),
                reason: 'search "$query"',
              );
            }
          },
        );

        test('then a name holding the whole search and starting with it ranks '
            'first, and a tie goes to the name', () async {
          final found = (await search(
            viewer,
            query: 'haircut',
            pageSize: 50,
          )).items.map((c) => c.name).toList();
          expect(found.take(4), [
            'Haircut and shave',
            'Alpha haircut',
            'Beta haircut',
            'Fast haircuts',
          ]);
          expect(found, isNot(contains('Waiting haircut')));
        });

        test('then the owner\'s username finds their services', () async {
          final found = await ids(owner.row.username);
          expect(found, hasLength(4));
        });

        test('then search and a category together narrow both ways', () async {
          final found = (await search(
            viewer,
            query: 'haircut',
            categoryId: tutoring.id,
          )).items.map((c) => c.name);
          expect(found, unorderedEquals(['Calculus', 'Essay review']));
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when someone opens one service', () {
        late TestStudent owner;
        late TestStudent stranger;
        late TestStudent newcomer;
        late TestStudent bookmarker;
        late TestStudent foreigner;
        late TestStudent staff;
        late TestStudent otherStaff;
        late TestStudent developer;
        late TestStudent developerWithoutKey;
        late Service open;
        late Service waiting;
        late Service turnedDown;
        late Service unlisted;
        late Service expired;

        setUpAll(() async {
          final college = await newCollege();
          final elsewhere = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          stranger = await makeStudent(sessionBuilder, collegeId: college.id);
          newcomer = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
            onboarded: false,
          );
          bookmarker = await makeStudent(sessionBuilder, collegeId: college.id);
          foreigner = await makeStudent(
            sessionBuilder,
            collegeId: elsewhere.id,
          );
          staff = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder, collegeId: college.id),
            StudentRole.college_staff,
          );
          otherStaff = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder, collegeId: elsewhere.id),
            StudentRole.college_staff,
          );
          developer = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder, collegeId: elsewhere.id),
            StudentRole.developer,
          );
          developerWithoutKey = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder, collegeId: elsewhere.id),
            StudentRole.developer,
            withToken: false,
          );
          final now = DateTime.now().toUtc();
          open = await service(owner, name: 'Open shop');
          waiting = await service(
            owner,
            name: 'Waiting shop',
            status: ServiceStatus.pending_review,
          );
          turnedDown = await service(
            owner,
            name: 'Turned down shop',
            status: ServiceStatus.rejected,
            reviewNote: 'Say where you work.',
          );
          unlisted = await service(
            owner,
            name: 'Closed shop',
            status: ServiceStatus.unlisted,
            unlistedAt: now.subtract(const Duration(days: 2)),
            deleteAfter: now.add(const Duration(days: 28)),
          );
          expired = await service(
            owner,
            name: 'Long gone shop',
            status: ServiceStatus.unlisted,
            unlistedAt: now.subtract(const Duration(days: 31)),
            deleteAfter: now.subtract(const Duration(days: 1)),
          );
          await Bookmark.db.insert(session, [
            for (final s in [open, unlisted, expired])
              Bookmark(
                studentId: bookmarker.id,
                targetKind: BookmarkTargetKind.service,
                targetId: s.id!,
              ),
          ]);
        });

        Future<ServiceResult> openAs(TestStudent who, int id) =>
            endpoints.business.getService(who.calls, id);

        Future<void> allowed(TestStudent who, Service s) async {
          final result = await openAs(who, s.id!);
          expect(result.outcome.code, OutcomeCode.success, reason: s.name);
          expect(result.service!.id, s.id);
        }

        Future<void> refused(TestStudent who, Service s) async {
          final result = await openAs(who, s.id!);
          expect(result.outcome.code, OutcomeCode.forbidden, reason: s.name);
          expect(result.outcome.reason, Reasons.notAllowedHere);
          expect(result.service, isNull);
        }

        test('then an available service opens for any onboarded student of its '
            'college, and nobody else', () async {
          await allowed(stranger, open);
          await allowed(owner, open);
          await refused(newcomer, open);
          await refused(foreigner, open);
          await refused(otherStaff, open);
        });

        test('then a waiting or turned-down service opens for its owner, its '
            'college\'s staff and a developer only', () async {
          for (final s in [waiting, turnedDown]) {
            await allowed(owner, s);
            await allowed(staff, s);
            await allowed(developer, s);
            await refused(stranger, s);
            await refused(bookmarker, s);
            await refused(otherStaff, s);
            await refused(developerWithoutKey, s);
          }
        });

        test(
          'then the review note is told to the owner and staff only',
          () async {
            expect(
              (await openAs(owner, turnedDown.id!)).service!.reviewNote,
              'Say where you work.',
            );
            expect(
              (await openAs(staff, turnedDown.id!)).service!.reviewNote,
              'Say where you work.',
            );
            final asOwner = (await openAs(owner, turnedDown.id!)).service!;
            expect(asOwner.status, ServiceStatus.rejected);
            expect(asOwner.isMine, isTrue);
          },
        );

        test('then an unlisted service opens for a student who bookmarked it, '
            'until its delete_after passes', () async {
          await allowed(bookmarker, unlisted);
          await allowed(owner, unlisted);
          await refused(stranger, unlisted);
          final page = (await openAs(bookmarker, unlisted.id!)).service!;
          expect(page.status, ServiceStatus.unlisted);
          expect(page.bookmarked, isTrue);
          expect(page.unlistedAt, isNotNull);
          expect(page.isMine, isFalse);
          expect(page.reviewNote, isNull);

          await refused(bookmarker, expired);
          await refused(owner, expired);
        });

        test(
          'then a service that does not exist is refused in the same words',
          () async {
            final result = await openAs(stranger, 1 << 30);
            expect(result.outcome.code, OutcomeCode.forbidden);
            expect(result.outcome.reason, Reasons.notAllowedHere);
          },
        );

        test('then the page says whether the caller bookmarked it', () async {
          expect(
            (await openAs(bookmarker, open.id!)).service!.bookmarked,
            isTrue,
          );
          expect(
            (await openAs(stranger, open.id!)).service!.bookmarked,
            isFalse,
          );
        });

        test('then a view is counted once a day, never for the owner and never '
            'for a service off the hub', () async {
          final viewer = await makeStudent(
            sessionBuilder,
            collegeId: owner.row.collegeId,
          );
          Future<int> views(Service s) => ServiceView.db.count(
            session,
            where: (t) => t.serviceId.equals(s.id!),
          );
          final before = await views(open);
          await openAs(viewer, open.id!);
          await openAs(viewer, open.id!);
          await openAs(owner, open.id!);
          expect(await views(open), before + 1);
          final interest = await UserCategoryInterest.db.findFirstRow(
            session,
            where: (t) =>
                t.studentId.equals(viewer.id) &
                t.categoryId.equals(open.categoryId),
          );
          expect(interest?.score, closeTo(1.0, 0.001));

          await openAs(staff, waiting.id!);
          await openAs(bookmarker, unlisted.id!);
          expect(await views(waiting), 0);
          expect(await views(unlisted), 0);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a student creates a service', () {
        late TestStudent owner;
        late TestStudent viewer;

        setUpAll(() async {
          final college = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          viewer = await makeStudent(sessionBuilder, collegeId: college.id);
        });

        test('then it waits for review, off the hub, and its owner sees it on '
            'their dashboard', () async {
          final result = await endpoints.business.submitService(
            owner.calls,
            goodDraft(
              barbers.id!,
              name: '  Dorm haircuts  ',
              area: ' Dorm B lounge ',
            ),
            requestId(),
          );
          expect(result.outcome.code, OutcomeCode.success);
          final saved = (await Service.db.findById(
            session,
            result.serviceId!,
          ))!;
          expect(saved.status, ServiceStatus.pending_review);
          expect(saved.name, 'Dorm haircuts');
          expect(saved.area, 'Dorm B lounge');
          expect(saved.collegeId, owner.row.collegeId);
          expect(saved.ownerId, owner.id);
          expect(saved.categoryId, barbers.id);

          expect(
            (await search(viewer)).items.map((c) => c.id),
            isNot(contains(saved.id)),
          );
          final mine = await endpoints.business.getMyBusiness(owner.calls);
          final row = mine.business!.services.singleWhere(
            (s) => s.id == saved.id,
          );
          expect(row.status, ServiceStatus.pending_review);
        });

        test(
          'then a retry with the same request ID returns the first answer and '
          'saves nothing twice',
          () async {
            final id = requestId();
            final first = await endpoints.business.submitService(
              owner.calls,
              goodDraft(barbers.id!, name: 'Once only'),
              id,
            );
            final again = await endpoints.business.submitService(
              owner.calls,
              goodDraft(barbers.id!, name: 'Once only'),
              id,
            );
            expect(again.outcome.code, OutcomeCode.success);
            expect(again.serviceId, first.serviceId);
            expect(
              await Service.db.count(
                session,
                where: (t) =>
                    t.ownerId.equals(owner.id) & t.name.equals('Once only'),
              ),
              1,
            );
            final missing = await endpoints.business.submitService(
              owner.calls,
              goodDraft(barbers.id!),
              ' ',
            );
            expect(missing.outcome.code, OutcomeCode.invalid_input);
            expect(missing.outcome.field, 'requestId');
          },
        );

        test('then every box is checked with the practice copy\'s limits and '
            'words', () async {
          final c = barbers.id!;
          final cases = <(ServiceDraft, String, String)>[
            (goodDraft(c, name: '  '), 'name', 'Give the service a name.'),
            (goodDraft(c, name: 'n' * 41), 'name', 'Keep it to 40 characters.'),
            (
              goodDraft(c, name: 'Call 555 123 4567'),
              'name',
              'Leave phone numbers out: students reach you through LCM '
                  'messages.',
            ),
            (
              ServiceDraft(
                name: 'Cuts',
                description: 'Cuts.',
                priceNote: r'$5',
                hours: 'Now',
                area: 'Here',
              ),
              'categoryId',
              'Choose what kind of service it is.',
            ),
            (
              goodDraft(c, description: ''),
              'description',
              'Say in a sentence or two what you do.',
            ),
            (
              goodDraft(c, description: 'd' * 241),
              'description',
              'Keep it to 240 characters.',
            ),
            (
              goodDraft(c, priceNote: ' '),
              'priceNote',
              'Say what it costs, even "Free" or "Ask me".',
            ),
            (
              goodDraft(c, priceNote: 'p' * 61),
              'priceNote',
              'Keep it to 60 characters.',
            ),
            (
              goodDraft(c, hours: ''),
              'hours',
              'Say when you work, like "Sun–Thu 8–11 pm".',
            ),
            (
              goodDraft(c, hours: 'h' * 61),
              'hours',
              'Keep it to 60 characters.',
            ),
            (
              goodDraft(c, area: ''),
              'area',
              'Say roughly where: a campus spot, never a home address.',
            ),
            (goodDraft(c, area: 'a' * 61), 'area', 'Keep it to 60 characters.'),
            (
              goodDraft(c, area: 'Text (212) 555-0199'),
              'area',
              'Leave phone numbers out: students reach you through LCM '
                  'messages.',
            ),
            // The first wrong box in the form's order is the one named.
            (
              goodDraft(c, name: '', area: ''),
              'name',
              'Give the service a name.',
            ),
          ];
          for (final (draft, field, reason) in cases) {
            final result = await endpoints.business.submitService(
              owner.calls,
              draft,
              requestId(),
            );
            expect(
              result.outcome.code,
              OutcomeCode.invalid_input,
              reason: field,
            );
            expect(result.outcome.field, field);
            expect(result.outcome.reason, reason);
            expect(result.serviceId, isNull);
          }

          final atLimits = await endpoints.business.submitService(
            owner.calls,
            goodDraft(
              c,
              name: 'n' * 40,
              description: 'd' * 240,
              priceNote: 'p' * 60,
              hours: 'h' * 60,
              area: 'a' * 60,
            ),
            requestId(),
          );
          expect(atLimits.outcome.code, OutcomeCode.success);
          // Six digits are not a phone number.
          final sixDigits = await endpoints.business.submitService(
            owner.calls,
            goodDraft(c, priceNote: r'$100000 a year'),
            requestId(),
          );
          expect(sixDigits.outcome.code, OutcomeCode.success);
        });

        test('then the category must be an open service category', () async {
          final textbooks = (await Category.db.findFirstRow(
            session,
            where: (t) => t.slug.equals('textbooks'),
          ))!;
          final asItem = await endpoints.business.submitService(
            owner.calls,
            goodDraft(textbooks.id!),
            requestId(),
          );
          expect(asItem.outcome.code, OutcomeCode.invalid_input);
          expect(asItem.outcome.field, 'categoryId');
          final missing = await endpoints.business.submitService(
            owner.calls,
            goodDraft(1 << 30),
            requestId(),
          );
          expect(missing.outcome.field, 'categoryId');

          final sukkah = (await Category.db.findFirstRow(
            session,
            where: (t) => t.slug.equals('sukkah-building-holiday-help'),
          ))!;
          await Category.db.updateRow(
            session,
            sukkah.copyWith(retiredAt: DateTime.now().toUtc()),
            columns: (t) => [t.retiredAt],
          );
          try {
            final retired = await endpoints.business.submitService(
              owner.calls,
              goodDraft(sukkah.id!),
              requestId(),
            );
            expect(retired.outcome.code, OutcomeCode.invalid_input);
            expect(retired.outcome.field, 'categoryId');
          } finally {
            await Category.db.updateRow(
              session,
              sukkah.copyWith(retiredAt: null),
              columns: (t) => [t.retiredAt],
            );
          }
        });

        test('then staff and students still in the wizard may not create one, '
            'and a developer creates one like any student', () async {
          final staff = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder, collegeId: owner.row.collegeId),
            StudentRole.college_staff,
          );
          final asStaff = await endpoints.business.submitService(
            staff.calls,
            goodDraft(barbers.id!),
            requestId(),
          );
          expect(asStaff.outcome.code, OutcomeCode.forbidden);
          expect(asStaff.outcome.reason, ServicesService.studentsOnly);

          final developer = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder, collegeId: owner.row.collegeId),
            StudentRole.developer,
          );
          final asDeveloper = await endpoints.business.submitService(
            developer.calls,
            goodDraft(barbers.id!),
            requestId(),
          );
          expect(
            asDeveloper.outcome.code,
            OutcomeCode.success,
            reason: asDeveloper.outcome.reason,
          );

          final newcomer = await makeStudent(
            sessionBuilder,
            collegeId: owner.row.collegeId,
            onboarded: false,
          );
          final asNewcomer = await endpoints.business.submitService(
            newcomer.calls,
            goodDraft(barbers.id!),
            requestId(),
          );
          expect(asNewcomer.outcome.code, OutcomeCode.forbidden);
          expect(asNewcomer.outcome.reason, Reasons.onboardingNeeded);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when an owner edits their service', () {
        late TestStudent owner;
        late TestStudent rival;

        setUpAll(() async {
          final college = await newCollege();
          owner = await makeStudent(sessionBuilder, collegeId: college.id);
          rival = await makeStudent(sessionBuilder, collegeId: college.id);
        });

        Future<ServiceResult> edit(
          TestStudent who,
          Service s,
          ServiceDraft d,
        ) => endpoints.business.updateMyService(who.calls, s.id!, d);

        test('then a turned-down service goes back to review with its note '
            'cleared', () async {
          final reviewer = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder, collegeId: owner.row.collegeId),
            StudentRole.college_staff,
          );
          final s = await Service.db.insertRow(
            session,
            Service(
              collegeId: owner.row.collegeId,
              ownerId: owner.id,
              categoryId: barbers.id!,
              name: 'Rough cuts',
              description: 'Cuts.',
              status: ServiceStatus.rejected,
              reviewNote: 'Name the place.',
              reviewedBy: reviewer.id,
              reviewedAt: DateTime.now().toUtc(),
            ),
          );
          final result = await edit(
            owner,
            s,
            goodDraft(tutoring.id!, name: 'Better cuts', area: 'Lounge 2'),
          );
          expect(result.outcome.code, OutcomeCode.success);
          expect(result.service!.status, ServiceStatus.pending_review);
          expect(result.service!.reviewNote, isNull);
          expect(result.service!.name, 'Better cuts');
          expect(result.service!.categoryId, tutoring.id);
          final saved = (await Service.db.findById(session, s.id!))!;
          expect(saved.status, ServiceStatus.pending_review);
          expect(saved.reviewNote, isNull);
          expect(saved.reviewedAt, isNull);
          expect(saved.reviewedBy, isNull);
          expect(saved.area, 'Lounge 2');
        });

        test('then an available or waiting service keeps its status', () async {
          for (final status in [
            ServiceStatus.available,
            ServiceStatus.pending_review,
          ]) {
            final s = await service(
              owner,
              name: 'Keep ${status.name}',
              status: status,
            );
            final result = await edit(
              owner,
              s,
              goodDraft(barbers.id!, name: 'Kept ${status.name}'),
            );
            expect(result.outcome.code, OutcomeCode.success);
            expect(result.service!.status, status);
            expect(
              (await Service.db.findById(session, s.id!))!.name,
              'Kept ${status.name}',
            );
          }
        });

        test('then an unlisted service cannot be changed', () async {
          final s = await service(
            owner,
            name: 'Gone shop',
            status: ServiceStatus.unlisted,
            unlistedAt: DateTime.now().toUtc(),
            deleteAfter: DateTime.now().toUtc().add(const Duration(days: 30)),
          );
          final result = await edit(owner, s, goodDraft(barbers.id!));
          expect(result.outcome.code, OutcomeCode.forbidden);
          expect(result.outcome.reason, ServicesService.delistedCannotChange);
          expect(
            (await Service.db.findById(session, s.id!))!.name,
            'Gone shop',
          );
        });

        test(
          'then someone else\'s service and a missing one are refused in the '
          'same words',
          () async {
            final s = await service(owner, name: 'Not yours');
            final theirs = await edit(rival, s, goodDraft(barbers.id!));
            final missing = await endpoints.business.updateMyService(
              rival.calls,
              1 << 30,
              goodDraft(barbers.id!),
            );
            expect(theirs.outcome.code, OutcomeCode.forbidden);
            expect(theirs.outcome.reason, BusinessService.notYours);
            expect(missing.outcome.code, OutcomeCode.forbidden);
            expect(missing.outcome.reason, BusinessService.notYours);
            expect(
              (await Service.db.findById(session, s.id!))!.name,
              'Not yours',
            );
          },
        );

        test(
          'then the edit is checked with the same limits as creating',
          () async {
            final s = await service(owner, name: 'Checked shop');
            final c = barbers.id!;
            final cases = <(ServiceDraft, String)>[
              (goodDraft(c, name: ''), 'name'),
              (goodDraft(c, name: 'n' * 41), 'name'),
              (goodDraft(c, name: 'Ring 5551234567'), 'name'),
              (
                ServiceDraft(
                  name: 'Cuts',
                  description: 'Cuts.',
                  priceNote: r'$5',
                  hours: 'Now',
                  area: 'Here',
                ),
                'categoryId',
              ),
              (goodDraft(c, description: ''), 'description'),
              (goodDraft(c, description: 'd' * 241), 'description'),
              (goodDraft(c, priceNote: ''), 'priceNote'),
              (goodDraft(c, priceNote: 'p' * 61), 'priceNote'),
              (goodDraft(c, hours: ''), 'hours'),
              (goodDraft(c, hours: 'h' * 61), 'hours'),
              (goodDraft(c, area: ''), 'area'),
              (goodDraft(c, area: 'a' * 61), 'area'),
            ];
            for (final (draft, field) in cases) {
              final result = await edit(owner, s, draft);
              expect(
                result.outcome.code,
                OutcomeCode.invalid_input,
                reason: field,
              );
              expect(result.outcome.field, field);
            }
            expect(
              (await Service.db.findById(session, s.id!))!.name,
              'Checked shop',
            );
          },
        );

        test('then a service may stay in a retired category but not move into '
            'one', () async {
          final sukkah = (await Category.db.findFirstRow(
            session,
            where: (t) => t.slug.equals('sukkah-building-holiday-help'),
          ))!;
          final staying = await service(
            owner,
            name: 'Sukkah help',
            category: sukkah,
          );
          final moving = await service(owner, name: 'Moving to sukkah');
          await Category.db.updateRow(
            session,
            sukkah.copyWith(retiredAt: DateTime.now().toUtc()),
            columns: (t) => [t.retiredAt],
          );
          try {
            final stay = await edit(
              owner,
              staying,
              goodDraft(sukkah.id!, name: 'Sukkah help 2'),
            );
            expect(stay.outcome.code, OutcomeCode.success);
            final move = await edit(owner, moving, goodDraft(sukkah.id!));
            expect(move.outcome.code, OutcomeCode.invalid_input);
            expect(move.outcome.field, 'categoryId');
          } finally {
            await Category.db.updateRow(
              session,
              sukkah.copyWith(retiredAt: null),
              columns: (t) => [t.retiredAt],
            );
          }
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
