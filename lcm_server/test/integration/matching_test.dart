// Meaning-based matching with a fake embedder (no network): the embedding table, vectors made after writes and
// not made twice, an embedder that is down never failing a write and the filler catching up, purges removing
// vectors, who is a candidate, the bar keeping and dropping, the category head start, the spread, the request's
// floor, the beside-the-point rule, the strict word fallback with the reviewer's two examples, the developer
// calls and their gate, and the record of what was shown. The match alert and the seller's list have their own
// file, match_alerts_test.dart.
import 'dart:math' as math;

import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/matching/embedder.dart';
import 'package:lcm_server/src/matching/embedding_store.dart';
import 'package:lcm_server/src/matching/embedding_texts.dart';
import 'package:lcm_server/src/matching/match_words.dart';
import 'package:lcm_server/src/matching/yardstick.dart';
import 'package:lcm_server/src/settings/settings_registry.dart';
import 'package:lcm_server/src/settings/settings_service.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'fake_embedder.dart';
import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

String tag() => requestId().substring(0, 8);

void main() {
  withServerpod(
    'Given meaning-based matching',
    (sessionBuilder, endpoints) {
      late Session session;
      late Category textbooks;
      late Category tutoring;
      late Category food;
      late TestStudent developer;
      late FakeEmbedder fake;
      const bar = defaultAnswerBar;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        Future<Category> bySlug(String slug) async =>
            (await Category.db.findFirstRow(
              session,
              where: (t) => t.slug.equals(slug),
            ))!;
        textbooks = await bySlug('textbooks');
        tutoring = await bySlug('tutoring-lessons');
        food = await bySlug('food-catering');
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
      });
      setUp(() {
        resetRateLimits();
        final now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        fake = FakeEmbedder({
          'zqrequest': at(1.0),
          'zqnear': at(0.9),
          'zqservice': at(0.7),
          'zqabove': at(bar + 0.03),
          'zqbelow': at(bar - 0.03),
          'zqfar': at(0.1),
        });
        Embedders.current = fake;
      });
      tearDown(() async {
        await EmbeddingKeeper.settled();
      });
      tearDownAll(() {
        Embedders.current = TeiEmbedder.fromEnvironment();
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      Future<College> newCollege() {
        final t = tag();
        return College.db.insertRow(
          session,
          College(
            name: 'Match College $t',
            shortName: 'match-$t',
            emailDomains: ['match-$t.test'],
          ),
        );
      }

      Future<Listing> listing(
        TestStudent seller,
        String title, {
        String description = 'Fine.',
        ListingStatus status = ListingStatus.available,
      }) => Listing.db.insertRow(
        session,
        Listing(
          collegeId: seller.row.collegeId,
          sellerId: seller.id,
          categoryId: textbooks.id!,
          title: title,
          description: description,
          condition: ListingCondition.good,
          saleFormat: SaleFormat.free,
          status: status,
        ),
      );

      Future<Service> service(
        TestStudent owner,
        String name, {
        String description = 'Ask me.',
        Category? category,
        ServiceStatus status = ServiceStatus.available,
      }) => Service.db.insertRow(
        session,
        Service(
          collegeId: owner.row.collegeId,
          ownerId: owner.id,
          categoryId: (category ?? tutoring).id!,
          name: name,
          description: description,
          status: status,
        ),
      );

      Future<Embedding?> vectorOf(EmbeddingKind kind, int id) =>
          Embedding.db.findFirstRow(
            session,
            where: (t) => t.kind.equals(kind) & t.targetId.equals(id),
          );

      /// Runs the filler as the developer would and waits for it.
      Future<MatchingFillReport> fill() async {
        final result = await endpoints.admin.runMatchingFill(developer.calls);
        expect(result.outcome.code, OutcomeCode.success);
        return result.report!;
      }

      Future<FindAnswersResult> find(
        TestStudent who,
        String title, {
        String details = '',
        CategoryKind? kind,
        int? categoryId,
      }) async {
        resetRateLimits();
        final result = await endpoints.lookingFor.findAnswers(
          who.calls,
          title,
          details,
          kind,
          categoryId: categoryId,
        );
        expect(result.outcome.code, OutcomeCode.success);
        return result;
      }

      List<String> shown(FindAnswersResult result) => [
        for (final a in result.answers)
          a.kind == AnswerTargetKind.listing
              ? 'item:${a.listing!.title}'
              : 'service:${a.service!.name}',
      ];

      RequestDraft requestDraft(String title, String details) => RequestDraft(
        title: title,
        categoryId: textbooks.id,
        details: details,
        budgetCents: 1000,
      );

      // -----------------------------------------------------------------------------------------------------
      group('the embedding table', () {
        test(
          'then a vector is stored and read back, one per kind and id',
          () async {
            final college = await newCollege();
            final owner = await makeStudent(
              sessionBuilder,
              collegeId: college.id,
            );
            final row = await listing(owner, 'Table check');
            final vector = Vector(fake.vectorOf('zqnear'));
            await Embedding.db.insertRow(
              session,
              Embedding(
                collegeId: college.id!,
                kind: EmbeddingKind.listing,
                targetId: row.id!,
                model: embeddingModel,
                embedding: vector,
                fingerprint: 'abc',
              ),
            );
            final back = (await vectorOf(EmbeddingKind.listing, row.id!))!;
            expect(back.embedding.length, embeddingDimensions);
            expect(back.embedding[0], closeTo(0.9, 1e-6));
            await expectLater(
              Embedding.db.insertRow(
                session,
                Embedding(
                  collegeId: college.id!,
                  kind: EmbeddingKind.listing,
                  targetId: row.id!,
                  model: embeddingModel,
                  embedding: vector,
                  fingerprint: 'def',
                ),
              ),
              throwsA(isA<DatabaseException>()),
            );
            // The same id of another kind is another row.
            await Embedding.db.insertRow(
              session,
              Embedding(
                collegeId: college.id!,
                kind: EmbeddingKind.service,
                targetId: row.id!,
                model: embeddingModel,
                embedding: vector,
                fingerprint: 'abc',
              ),
            );
          },
        );

        test('then the texts are the ones measured, and a fingerprint changes '
            'with the text', () {
          expect(listingText('Desk', 'Oak.'), 'Desk. Oak.');
          expect(
            serviceText('Cuts', 'Barber & grooming', 'Fades.'),
            'Cuts. Barber & grooming. Fades.',
          );
          expect(
            requestText(' Bike ', ''),
            'Represent this sentence for searching relevant passages: Bike',
          );
          expect(
            requestText('Bike', 'Blue'),
            'Represent this sentence for searching relevant passages: '
            'Bike. Blue',
          );
          // A request has two texts, its title alone and its title with its details; one when it has no details.
          expect(requestTexts('Bike', 'Blue'), [
            'Represent this sentence for searching relevant passages: Bike',
            'Represent this sentence for searching relevant passages: '
                'Bike. Blue',
          ]);
          expect(requestTexts('Bike', ' '), hasLength(1));
          expect(
            textsFingerprint(requestTexts('Bike', 'Blue')),
            isNot(textsFingerprint(requestTexts('Bike', 'Red'))),
          );
          expect(textsFingerprint(['a']), textFingerprint('a'));
          expect(textFingerprint('a'), hasLength(16));
          expect(textFingerprint('a'), textFingerprint('a'));
          expect(textFingerprint('a'), isNot(textFingerprint('b')));
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when something is posted or edited', () {
        test('then its vector is stored after the write, and an unchanged '
            'text is not embedded again', () async {
          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final draft = fixedDraft(
            title: 'Zqnear calculus book',
            description: 'Clean.',
          );
          final created = await endpoints.listings.createListing(
            seller.calls,
            draft,
            requestId(),
          );
          expect(created.outcome.code, OutcomeCode.success);
          await EmbeddingKeeper.settled();
          final id = created.listingId!;
          var row = (await vectorOf(EmbeddingKind.listing, id))!;
          expect(row.collegeId, college.id);
          expect(row.model, embeddingModel);
          expect(
            row.fingerprint,
            textFingerprint(listingText(draft.title, draft.description)),
          );
          expect(fake.sent, [listingText(draft.title, draft.description)]);

          // The same text again (only the price changed): nothing is sent.
          final samePrice = await endpoints.listings.updateMyListing(
            seller.calls,
            id,
            fixedDraft(
              title: draft.title,
              description: draft.description,
              priceCents: 900,
            ),
          );
          expect(samePrice.outcome.code, OutcomeCode.success);
          await EmbeddingKeeper.settled();
          expect(fake.sent, hasLength(1));

          // New words: a new vector.
          await endpoints.listings.updateMyListing(
            seller.calls,
            id,
            fixedDraft(title: 'Zqfar lamp', description: 'Bright.'),
          );
          await EmbeddingKeeper.settled();
          row = (await vectorOf(EmbeddingKind.listing, id))!;
          expect(row.fingerprint, textFingerprint('Zqfar lamp. Bright.'));
          expect(row.embedding[0], closeTo(0.1, 1e-6));
          expect(fake.sent, hasLength(2));
        });

        test(
          'then a service waiting for review and a request get theirs too',
          () async {
            final college = await newCollege();
            final owner = await makeStudent(
              sessionBuilder,
              collegeId: college.id,
            );
            final submitted = await endpoints.business.submitService(
              owner.calls,
              ServiceDraft(
                name: 'Zqservice tutoring',
                categoryId: tutoring.id,
                description: 'Any course.',
                priceNote: r'$20 an hour',
                hours: 'Evenings',
                area: 'Library',
              ),
              requestId(),
            );
            expect(submitted.outcome.code, OutcomeCode.success);
            final posted = await endpoints.lookingFor.createRequest(
              owner.calls,
              requestDraft('Zqrequest desk', 'Small one.'),
              requestId(),
            );
            expect(posted.outcome.code, OutcomeCode.success);
            await EmbeddingKeeper.settled();
            final serviceRow = (await vectorOf(
              EmbeddingKind.service,
              submitted.serviceId!,
            ))!;
            expect(
              serviceRow.fingerprint,
              textFingerprint(
                serviceText('Zqservice tutoring', tutoring.name, 'Any course.'),
              ),
            );
            final requestRow = (await vectorOf(
              EmbeddingKind.looking_for,
              posted.postId!,
            ))!;
            expect(
              requestRow.fingerprint,
              textsFingerprint(requestTexts('Zqrequest desk', 'Small one.')),
            );
            // The service's one text, and the request's two (its title, and its title with its details),
            // which are averaged into the request's one vector.
            expect(fake.sent, hasLength(3));
            expect(requestRow.embedding[0], closeTo(1.0, 1e-6));

            // Editing the request's words makes a new vector; the same words do not.
            await endpoints.lookingFor.updateMyRequest(
              owner.calls,
              posted.postId!,
              requestDraft('Zqrequest desk', 'Small one.'),
            );
            await EmbeddingKeeper.settled();
            expect(fake.sent, hasLength(3));
            await endpoints.lookingFor.updateMyRequest(
              owner.calls,
              posted.postId!,
              requestDraft('Zqrequest chair', 'Any colour.'),
            );
            await EmbeddingKeeper.settled();
            expect(fake.sent, hasLength(5));
            expect(
              (await vectorOf(
                EmbeddingKind.looking_for,
                posted.postId!,
              ))!.fingerprint,
              textsFingerprint(requestTexts('Zqrequest chair', 'Any colour.')),
            );
          },
        );

        test('then an embedder that is down never fails the write, and the '
            'filler catches up', () async {
          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          fake.down = true;
          final created = await endpoints.listings.createListing(
            seller.calls,
            fixedDraft(title: 'Zqnear stats book', description: 'Clean.'),
            requestId(),
          );
          expect(created.outcome.code, OutcomeCode.success);
          final posted = await endpoints.lookingFor.createRequest(
            seller.calls,
            requestDraft('Zqrequest lamp', 'Any lamp.'),
            requestId(),
          );
          expect(posted.outcome.code, OutcomeCode.success);
          await EmbeddingKeeper.settled();
          expect(
            await vectorOf(EmbeddingKind.listing, created.listingId!),
            isNull,
          );

          // The filler while it is still down: tried, nothing made, nothing thrown.
          final failed = await fill();
          expect(failed.ran, isTrue);
          expect(
            failed.kinds.fold(0, (sum, k) => sum + k.embedded),
            0,
          );
          expect(
            failed.kinds.fold(0, (sum, k) => sum + k.failed),
            greaterThan(0),
          );

          fake.down = false;
          final report = await fill();
          expect(report.ran, isTrue);
          expect(
            [for (final k in report.kinds) k.kind],
            [
              EmbeddingKind.listing,
              EmbeddingKind.service,
              EmbeddingKind.looking_for,
            ],
          );
          expect(
            await vectorOf(EmbeddingKind.listing, created.listingId!),
            isNotNull,
          );
          expect(
            await vectorOf(EmbeddingKind.looking_for, posted.postId!),
            isNotNull,
          );
          // A second run does not send these texts again. (Other test files may add listings meanwhile, so the
          // run's own count is not checked.)
          final sentBefore = fake.sent.length;
          await fill();
          expect(
            fake.sent
                .skip(sentBefore)
                .where(
                  (t) =>
                      t.contains('Zqnear stats book') ||
                      t.contains('Zqrequest lamp'),
                ),
            isEmpty,
          );
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a developer deletes', () {
        test('then a listing, a service, a request and a student take their '
            'vectors with them', () async {
          final college = await newCollege();
          final owner = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final gone = await makeStudent(sessionBuilder, collegeId: college.id);
          final item = await listing(owner, 'Zqnear purge item');
          final offer = await service(owner, 'Zqservice purge');
          final post = await LookingForPost.db.insertRow(
            session,
            LookingForPost(
              collegeId: college.id!,
              requesterId: owner.id,
              categoryId: textbooks.id!,
              title: 'Zqrequest purge',
              details: '',
              status: LookingForStatus.open,
              expiresAt: DateTime.now().toUtc().add(const Duration(days: 30)),
            ),
          );
          final theirs = await listing(gone, 'Zqfar their item');
          await fill();
          for (final (kind, id) in [
            (EmbeddingKind.listing, item.id!),
            (EmbeddingKind.service, offer.id!),
            (EmbeddingKind.looking_for, post.id!),
            (EmbeddingKind.listing, theirs.id!),
          ]) {
            expect(await vectorOf(kind, id), isNotNull, reason: '$kind $id');
          }

          final l = await endpoints.admin.deleteListing(
            developer.calls,
            item.id!,
            item.title,
            reason: 'Not allowed here.',
          );
          expect(l.outcome.code, OutcomeCode.success);
          expect(
            {for (final c in l.counts) c.what: c.rows}['meaning vectors'],
            1,
          );
          final s = await endpoints.admin.deleteService(
            developer.calls,
            offer.id!,
            offer.name,
            reason: 'Not allowed here.',
          );
          expect(s.outcome.code, OutcomeCode.success);
          final r = await endpoints.admin.deleteRequest(
            developer.calls,
            post.id!,
            post.title,
            reason: 'Not allowed here.',
          );
          expect(r.outcome.code, OutcomeCode.success);
          final st = await endpoints.admin.deleteStudent(
            developer.calls,
            gone.id,
            gone.row.username,
          );
          expect(st.outcome.code, OutcomeCode.success);
          expect(
            {for (final c in st.counts) c.what: c.rows}['meaning vectors'],
            1,
          );
          expect(await vectorOf(EmbeddingKind.listing, item.id!), isNull);
          expect(await vectorOf(EmbeddingKind.service, offer.id!), isNull);
          expect(await vectorOf(EmbeddingKind.looking_for, post.id!), isNull);
          expect(await vectorOf(EmbeddingKind.listing, theirs.id!), isNull);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a student presses post', () {
        late TestStudent seller;
        late TestStudent asker;

        setUpAll(() async {
          final college = await newCollege();
          seller = await makeStudent(sessionBuilder, collegeId: college.id);
          asker = await makeStudent(sessionBuilder, collegeId: college.id);
          Embedders.current = FakeEmbedder({
            'zqrequest': at(1.0),
            'zqnear': at(0.9),
            'zqservice': at(0.7),
            'zqabove': at(bar + 0.03),
            'zqbelow': at(bar - 0.03),
            'zqfar': at(0.1),
          });
          await listing(seller, 'Zqnear item');
          await listing(seller, 'Zqabove item');
          await listing(seller, 'Zqbelow item');
          await listing(seller, 'Zqfar item');
          await listing(
            seller,
            'Zqnear hidden item',
            status: ListingStatus.unbrowsable,
          );
          await service(seller, 'Zqservice one');
          await service(
            seller,
            'Zqnear waiting service',
            status: ServiceStatus.pending_review,
          );
          // The asker's own and another college's close things never show.
          await listing(asker, 'Zqnear own item');
          await service(asker, 'Zqnear own service');
          final stranger = await makeStudent(
            sessionBuilder,
            collegeId: (await newCollege()).id,
          );
          await listing(stranger, 'Zqnear far-away item');
          await service(stranger, 'Zqnear far-away service');
          await const EmbeddingStore().fill(session);
          // The hidden and waiting ones have no vector from the filler (it embeds what can be searched); give
          // them one anyway, to show the status check, not the missing vector, keeps them out.
          final hidden = await Listing.db.findFirstRow(
            session,
            where: (t) => t.title.equals('Zqnear hidden item'),
          );
          final waiting = await Service.db.findFirstRow(
            session,
            where: (t) => t.name.equals('Zqnear waiting service'),
          );
          await const EmbeddingStore().refresh(
            session,
            EmbeddingKind.listing,
            {hidden!.id!},
          );
          await const EmbeddingStore().refresh(
            session,
            EmbeddingKind.service,
            {waiting!.id!},
          );
        });

        /// Runs [body] with the spread rule wide open, so everything at or above the bar is shown.
        Future<void> withNoSpread(Future<void> Function() body) async {
          final set = await endpoints.admin.setSetting(
            developer.calls,
            SettingKeys.answerSpread,
            '1',
          );
          expect(set.outcome.code, OutcomeCode.success);
          try {
            await body();
          } finally {
            await endpoints.admin.resetSetting(
              developer.calls,
              SettingKeys.answerSpread,
            );
          }
        }

        test(
          'then only available posts of the college, not the caller\'s own, '
          'at or above the bar are shown, best first whatever their kind',
          () => withNoSpread(() async {
            // No category and no kind: the score is the closeness (the fake's requests have a floor of 0).
            final result = await find(asker, 'Zqrequest');
            expect(shown(result), [
              'item:Zqnear item',
              'service:Zqservice one',
              'item:Zqabove item',
            ]);
            expect(result.answers.first.closeness, closeTo(0.9, 1e-3));
            expect(result.answers.first.score, 90);
            expect(result.answers[1].closeness, closeTo(0.7, 1e-3));
            expect(result.answers[1].score, 70);
          }),
        );

        test(
          'then the kind asked for handicaps the other kind, and the category '
          'picked gives its own top-level category a head start',
          () => withNoSpread(() async {
            // An item is wanted: the service loses the head start (0.70 to 0.65) and keeps its place.
            final item = await find(
              asker,
              'Zqrequest',
              kind: CategoryKind.item,
            );
            expect(shown(item), [
              'item:Zqnear item',
              'service:Zqservice one',
              'item:Zqabove item',
            ]);
            expect(item.answers[1].score, 65);
            expect(item.answers[1].closeness, closeTo(0.7, 1e-3));
            // A service is wanted: the items lose it, and the one just above the bar drops under it.
            final wanted = await find(
              asker,
              'Zqrequest',
              kind: CategoryKind.service,
            );
            expect(shown(wanted), [
              'item:Zqnear item',
              'service:Zqservice one',
            ]);
            expect(wanted.answers.first.score, 85);
            expect(wanted.answers[1].score, 70);
            // The category picked is Tutoring & lessons, the service's own: it gains the head start (0.75),
            // and the items, the other kind, lose it.
            final tutor = await find(
              asker,
              'Zqrequest',
              categoryId: tutoring.id,
            );
            expect(shown(tutor), ['item:Zqnear item', 'service:Zqservice one']);
            expect(tutor.answers.first.score, 85);
            expect(tutor.answers[1].score, 75);
            // Textbooks, the listings' own category: they gain it (0.95 and bar + 0.08, and the one just under
            // the bar is lifted over it), the service loses it.
            final books = await find(
              asker,
              'Zqrequest',
              categoryId: textbooks.id,
            );
            expect(shown(books), [
              'item:Zqnear item',
              'service:Zqservice one',
              'item:Zqabove item',
              'item:Zqbelow item',
            ]);
            expect(books.answers.first.score, 95);
            expect(books.answers[1].score, 65);
            expect(books.answers[2].score, ((bar + 0.08) * 100).round());
            expect(books.answers[3].score, ((bar + 0.02) * 100).round());
            // A sibling category under the same top-level one counts as the same family; a category that
            // does not exist is treated as none, and the check still answers.
            final sibling = await Category.db.findFirstRow(
              session,
              where: (t) => t.slug.equals('other-books'),
            );
            final family = await find(
              asker,
              'Zqrequest',
              categoryId: sibling!.id,
            );
            expect(family.answers.first.score, 95);
            final unknown = await find(asker, 'Zqrequest', categoryId: 0);
            expect(unknown.answers.first.score, 90);
          }),
        );

        test(
          'then only things near the best match are shown beside it',
          () async {
            // The default spread (0.06): the service at 0.70 and the item just above the bar are far below the
            // best (0.90), so the best is shown alone.
            final alone = await find(asker, 'Zqrequest');
            expect(shown(alone), ['item:Zqnear item']);
            final set = await endpoints.admin.setSetting(
              developer.calls,
              SettingKeys.answerSpread,
              '0.25',
            );
            expect(set.outcome.code, OutcomeCode.success);
            try {
              final wider = await find(asker, 'Zqrequest');
              expect(shown(wider), [
                'item:Zqnear item',
                'service:Zqservice one',
              ]);
            } finally {
              await endpoints.admin.resetSetting(
                developer.calls,
                SettingKeys.answerSpread,
              );
            }
          },
        );

        test('then a thing that only matches what the request is FOR is beside '
            'the point and not shown', () async {
          final college = await newCollege();
          final owner = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          final wants = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          await listing(owner, 'Zqnear airpods');
          await listing(owner, 'Zqabove airpods case');
          await const EmbeddingStore().fill(session);
          // "case for my airpods": the AirPods hold a word of the purpose and none of the subject.
          final cased = await find(wants, 'zqrequest case for my airpods');
          expect(shown(cased), ['item:Zqabove airpods case']);
          // Asked for by name, the AirPods are the answer.
          final pods = await find(wants, 'zqrequest airpods');
          expect(shown(pods).first, 'item:Zqnear airpods');
          // The rule can be switched off on the Rules page.
          await endpoints.admin.setSetting(
            developer.calls,
            SettingKeys.besidePenalty,
            '0',
          );
          try {
            final off = await find(wants, 'zqrequest case for my airpods');
            expect(shown(off), ['item:Zqnear airpods']);
          } finally {
            await endpoints.admin.resetSetting(
              developer.calls,
              SettingKeys.besidePenalty,
            );
          }
        });

        test('then the shape of a request and the same-word rule read as '
            'measured', () {
          final shape = requestShape('screen protector for my iphone 14')!;
          expect(shape.subject, ['screen', 'protector']);
          expect(shape.purpose, ['iphone']);
          expect(besideThePoint(shape, 'iPhone 14'), isTrue);
          expect(besideThePoint(shape, 'iPhone screen protector'), isFalse);
          expect(besideThePoint(shape, 'Desk lamp'), isFalse);
          // A tutor is not the textbook; a service's words are its name and its category's name.
          final tutor = requestShape('tutor for my statistics class')!;
          expect(besideThePoint(tutor, 'Statistics textbook'), isTrue);
          expect(
            besideThePoint(tutor, 'Statistics help Tutoring & lessons'),
            isFalse,
          );
          // Not this shape: no "for" or "to", a sentence before it, or nothing meaningful on one side.
          expect(requestShape('tv wall mount'), isNull);
          expect(requestShape('my laptop is slow, can someone fix it'), isNull);
          expect(requestShape('looking for an air fryer'), isNull);
          expect(requestShape('something to charge my phone'), isNull);
          expect(besideThePoint(null, 'Anything'), isFalse);
          // The same word: equal, one begins or ends the other, or one slip of the keyboard in a long word.
          expect(sameWord('book', 'textbook'), isTrue);
          expect(sameWord('iron', 'ironing'), isTrue);
          expect(sameWord('labtop', 'laptop'), isTrue);
          expect(sameWord('pyhton', 'python'), isTrue);
          expect(sameWord('bag', 'backpack'), isFalse);
          expect(sameWord('poker', 'power'), isFalse);
          // A known weakness of the one-slip rule: two real words one letter apart read as the same word.
          expect(sameWord('racket', 'jacket'), isTrue);
          expect(withinOneSlip('monitor', 'moniter'), isTrue);
          expect(withinOneSlip('matress', 'mattress'), isTrue);
          expect(withinOneSlip('monitor', 'minotaur'), isFalse);
        });

        test('then a request close to posts in general needs to be closer '
            'still: its floor comes off', () async {
          // An embedder under which the ordinary posts sit at 0.3 from every marked request: its floor.
          final floored = _FlooredEmbedder(fake, 0.3);
          Embedders.current = floored;
          try {
            final college = await newCollege();
            final owner = await makeStudent(
              sessionBuilder,
              collegeId: college.id,
            );
            final wants = await makeStudent(
              sessionBuilder,
              collegeId: college.id,
            );
            await listing(owner, 'Zqnear floor item');
            await listing(owner, 'Zqabove floor item');
            await const EmbeddingStore().fill(session);
            // 0.9 less the floor of 0.3 is 0.6; bar + 0.03 less 0.3 is under the bar.
            final result = await find(wants, 'Zqrequest');
            expect(shown(result), ['item:Zqnear floor item']);
            expect(result.answers.single.score, 60);
            expect(result.answers.single.closeness, closeTo(0.9, 1e-3));
          } finally {
            Embedders.current = fake;
          }
        });

        test('then nothing at or above the bar shows nothing and records '
            'nothing', () async {
          final before = await AnswerCheck.db.count(session);
          // No marker: at right angles to everything.
          final none = await find(asker, 'Sailboat');
          expect(none.answers, isEmpty);
          expect(none.checkId, isNull);
          expect(await AnswerCheck.db.count(session), before);
        });

        test('then the bar is the Rules page\'s, and the alert bar is a '
            'separate, stricter rule', () async {
          const settings = SettingsService();
          expect(
            await settings.decimal(session, SettingKeys.answerBar),
            defaultAnswerBar,
          );
          expect(
            await settings.decimal(session, SettingKeys.alertBar),
            defaultAlertBar,
          );
          expect(defaultAlertBar, greaterThan(defaultAnswerBar));
          final set = await endpoints.admin.setSetting(
            developer.calls,
            SettingKeys.answerBar,
            '0.8',
          );
          expect(set.outcome.code, OutcomeCode.success);
          try {
            final strict = await find(asker, 'Zqrequest');
            expect(shown(strict), ['item:Zqnear item']);
            final check = (await AnswerCheck.db.findById(
              session,
              strict.checkId!,
            ))!;
            expect(check.bar, 0.8);
          } finally {
            await endpoints.admin.resetSetting(
              developer.calls,
              SettingKeys.answerBar,
            );
          }
          final refused = await endpoints.admin.setSetting(
            developer.calls,
            SettingKeys.answerBar,
            '1.5',
          );
          expect(refused.outcome.code, OutcomeCode.invalid_input);
        });

        test('then the record says the meaning engine answered, the bar and '
            'each shown item\'s score', () async {
          await endpoints.admin.setSetting(
            developer.calls,
            SettingKeys.answerSpread,
            '1',
          );
          addTearDown(
            () => endpoints.admin.resetSetting(
              developer.calls,
              SettingKeys.answerSpread,
            ),
          );
          final result = await find(
            asker,
            'Zqrequest',
            kind: CategoryKind.item,
          );
          final check = (await AnswerCheck.db.findById(
            session,
            result.checkId!,
          ))!;
          expect(check.engine, AnswerEngine.meaning);
          expect(check.bar, defaultAnswerBar);
          expect(check.listingIds, hasLength(2));
          expect(check.listingScores, hasLength(2));
          expect(check.listingScores![0], closeTo(0.9, 1e-3));
          expect(check.listingScores![1], closeTo(bar + 0.03, 1e-3));
          // The other kind's handicap is in the recorded score.
          expect(check.serviceScores!.single, closeTo(0.65, 1e-3));
          expect(check.words, ['zqrequest']);
          expect(check.wantsKind, CategoryKind.item);
          expect(check.categoryId, isNull);
          // With a category picked, the record keeps it.
          final picked = await find(
            asker,
            'Zqrequest',
            categoryId: textbooks.id,
          );
          final pickedCheck = (await AnswerCheck.db.findById(
            session,
            picked.checkId!,
          ))!;
          expect(pickedCheck.categoryId, textbooks.id);
          expect(pickedCheck.wantsKind, CategoryKind.item);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when the embedder cannot be reached', () {
        late TestStudent asker;

        setUpAll(() async {
          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          asker = await makeStudent(sessionBuilder, collegeId: college.id);
          await service(
            seller,
            'Finals Fuel',
            description: 'Coffee and bagels delivered during finals week.',
            category: food,
          );
          await listing(seller, 'Statistics textbook');
          await listing(seller, 'Folding bike', description: 'Rides well.');
          await listing(
            seller,
            'Wireless keyboard',
            description: 'With a bike-lock-blue cover.',
          );
        });
        setUp(() => fake.down = true);

        test('then the strict word rule answers, and the reviewer\'s two '
            'examples find nothing', () async {
          final calculator = await find(
            asker,
            'graphing calculator, for the stats final next week',
          );
          expect(calculator.answers, isEmpty);
          final lock = await find(asker, 'Bike lock');
          expect(lock.answers, isEmpty);
          // Words of the details alone never match.
          final details = await find(asker, 'Sailboat', details: 'bike');
          expect(details.answers, isEmpty);
          // The bike itself is still found, and recorded as the words engine.
          final bike = await find(asker, 'Bike', details: 'with a lock');
          expect(shown(bike), ['item:Folding bike']);
          expect(bike.answers.single.closeness, isNull);
          expect(bike.answers.single.score, 100);
          final check = (await AnswerCheck.db.findById(
            session,
            bike.checkId!,
          ))!;
          expect(check.engine, AnswerEngine.words);
          expect(check.bar, defaultWordShare);
          expect(check.listingScores, [1.0]);
        });

        test('then the share decides: two of three words pass at 0.6, two of '
            'four and one of two do not', () {
          expect(
            passesWordRule('Statistics textbook', 'Statistics textbook'),
            isTrue,
          );
          expect(
            passesWordRule(
              'statistics textbook for the chem final',
              'Statistics textbook',
            ),
            isFalse,
          );
          // A word counts when it is the same word: stats begins statistics, textbok is one slip from textbook.
          expect(
            passesWordRule('stats textbok', 'Statistics textbook'),
            isTrue,
          );
          expect(
            passesWordRule('stats textbok', 'Statistics textbook', near: false),
            isFalse,
          );
          expect(
            passesWordRule('statistics textbook final', 'Statistics textbook'),
            isTrue,
          );
          expect(passesWordRule('bike lock', 'Folding bike'), isFalse);
          expect(passesWordRule('looking for a bike', 'Folding bike'), isTrue);
          expect(titleWords('Looking for boxes and batteries, anyone?'), [
            'box',
            'battery',
          ]);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when someone asks for the developer calls', () {
        test('then only a developer with both keys gets them, and the run is '
            'written to the dashboard\'s log', () async {
          final student = await makeStudent(sessionBuilder);
          final noToken = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder),
            StudentRole.developer,
            withToken: false,
          );
          final staff = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder),
            StudentRole.college_staff,
          );
          for (final who in [student, noToken, staff]) {
            expect(
              (await endpoints.admin.getMatchingStatus(who.calls)).outcome.code,
              OutcomeCode.forbidden,
            );
            expect(
              (await endpoints.admin.runMatchingFill(who.calls)).outcome.code,
              OutcomeCode.forbidden,
            );
          }

          final college = await newCollege();
          final seller = await makeStudent(
            sessionBuilder,
            collegeId: college.id,
          );
          await listing(seller, 'Zqnear status item');
          final status = await endpoints.admin.getMatchingStatus(
            developer.calls,
          );
          expect(status.outcome.code, OutcomeCode.success);
          expect(status.status!.configured, isTrue);
          expect(status.status!.answering, isTrue);
          expect(status.status!.model, embeddingModel);
          final listings = status.status!.kinds.first;
          expect(listings.kind, EmbeddingKind.listing);
          // At least the listing just written straight into the table has no vector.
          expect(listings.missing, greaterThan(0));
          expect(
            [for (final k in status.status!.kinds) k.kind],
            [
              EmbeddingKind.listing,
              EmbeddingKind.service,
              EmbeddingKind.looking_for,
            ],
          );

          final report = await fill();
          expect(report.kinds.first.embedded, greaterThan(0));
          final made = await Embedding.db.findFirstRow(
            session,
            where: (t) =>
                t.kind.equals(EmbeddingKind.listing) &
                t.fingerprint.equals(
                  textFingerprint(listingText('Zqnear status item', 'Fine.')),
                ),
          );
          expect(made, isNotNull);
          final line = await AdminAudit.db.findFirstRow(
            session,
            where: (t) =>
                t.actorId.equals(developer.id) &
                t.action.equals('matching.fill'),
            orderByList: (t) => [t.id.desc()],
          );
          expect(line!.detail, contains('vectors made'));

          // With no embedder: configured false, and the filler says it did nothing.
          Embedders.current = const NoEmbedder();
          final off = (await endpoints.admin.getMatchingStatus(
            developer.calls,
          )).status!;
          expect(off.configured, isFalse);
          expect(off.answering, isFalse);
          expect((await fill()).ran, isFalse);
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}

/// The [inner] fake with the yardstick's ordinary posts moved to sit at [floor] from every marked request (their
/// vector gets [floor] as its first number), so a marked request has that floor.
class _FlooredEmbedder implements Embedder {
  _FlooredEmbedder(this.inner, this.floor);

  final FakeEmbedder inner;
  final double floor;

  @override
  bool get configured => true;

  @override
  Future<bool> answers() => inner.answers();

  @override
  Future<List<List<double>>?> embed(List<String> texts) async {
    final vectors = await inner.embed(texts);
    if (vectors == null) return null;
    return [
      for (var i = 0; i < texts.length; i++)
        ordinaryPosts.contains(texts[i])
            ? [
                floor,
                ...List.filled(embeddingDimensions - 2, 0.0),
                math.sqrt(1 - floor * floor),
              ]
            : vectors[i],
    ];
  }
}
