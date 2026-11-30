// Accounts: who gets a profile on their first call, and what an account that has not finished onboarding is
// refused (SDD 6.1 Authentication; 7.4).
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lcm_server/src/accounts/accounts_service.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/shared/auth/keycloak_auth.dart';
import 'package:lcm_server/src/shared/auth/keycloak_token_verifier.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:lcm_server/src/shared/rule_failure.dart';
import 'package:pointycastle/export.dart' as pc;
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

const issuer = 'https://lcmarketplace.com/auth/realms/lcm';

void main() {
  // A throwaway realm key, so these tests send real signed tokens through the real sign-in hook.
  final generator = pc.RSAKeyGenerator()
    ..init(
      pc.ParametersWithRandom(
        pc.RSAKeyGeneratorParameters(BigInt.from(65537), 2048, 64),
        pc.FortunaRandom()..seed(
          pc.KeyParameter(
            Uint8List.fromList(
              List.generate(32, (_) => Random.secure().nextInt(256)),
            ),
          ),
        ),
      ),
    );
  final pair = generator.generateKeyPair();
  final privateKey = RSAPrivateKey.raw(pair.privateKey);
  final keySet = jsonEncode({
    'keys': [
      RSAPublicKey.raw(pair.publicKey).toJWK(keyID: 'k1'),
    ],
  });

  String tokenFor(
    String userId, {
    required String email,
    bool verified = true,
    String username = 'moshe',
  }) =>
      JWT(
        {
          'sub': userId,
          'aud': ['lcm-api', 'account'],
          'email': email,
          'email_verified': verified,
          'preferred_username': username,
        },
        issuer: issuer,
        header: {'kid': 'k1'},
      ).sign(
        privateKey,
        algorithm: JWTAlgorithm.RS256,
        expiresIn: const Duration(minutes: 5),
      );

  withServerpod(
    'Given a signed-in Keycloak user with no LCM profile yet',
    (sessionBuilder, endpoints) {
      const accounts = AccountsService();

      setUpAll(() {
        KeycloakAuth.verifier = KeycloakTokenVerifier(
          settings: KeycloakSettings(
            issuer: issuer,
            audience: 'lcm-api',
            jwksUrl: Uri.parse('$issuer/protocol/openid-connect/certs'),
          ),
          httpClient: MockClient((_) async => http.Response(keySet, 200)),
        );
      });
      tearDownAll(() => KeycloakAuth.verifier = null);

      /// Runs the real sign-in hook on a session, then asks Accounts who the caller is.
      Future<Student> firstCall(String userId, String token) async {
        final session = signedInAs(sessionBuilder, userId).build();
        final info = await KeycloakAuth.handle(session, token);
        expect(info?.userIdentifier, userId);
        return accounts.currentStudent(session);
      }

      test('when the email is a verified school address then the profile '
          'is created in that college, not yet onboarded', () async {
        final userId = newUserId();
        final student = await firstCall(
          userId,
          tokenFor(userId, email: 'Moshe.K@student.touro.edu'),
        );
        final college = await lander(sessionBuilder.build());
        expect(student.collegeId, college.id);
        expect(student.email, 'moshe.k@student.touro.edu');
        expect(student.username, 'moshe');
        expect(student.role, StudentRole.student);
        expect(student.onboardingCompletedAt, isNull);

        // The second call finds the same profile instead of making another.
        final again = await firstCall(
          userId,
          tokenFor(userId, email: 'moshe.k@student.touro.edu'),
        );
        expect(again.id, student.id);
      });

      test(
        'when the email is not verified then no profile is created',
        () async {
          final userId = newUserId();
          await expectLater(
            firstCall(
              userId,
              tokenFor(userId, email: 'a@student.touro.edu', verified: false),
            ),
            throwsA(
              isA<RuleFailure>().having(
                (f) => f.outcome.code,
                'code',
                OutcomeCode.forbidden,
              ),
            ),
          );
          expect(
            await Student.db.count(
              sessionBuilder.build(),
              where: (t) =>
                  t.keycloakUserId.equals(UuidValue.fromString(userId)),
            ),
            0,
          );
        },
      );

      test('when the email is not a school address then no profile is '
          'created', () async {
        final userId = newUserId();
        await expectLater(
          firstCall(userId, tokenFor(userId, email: 'someone@gmail.com')),
          throwsA(isA<RuleFailure>()),
        );
        // A look-alike domain is not the school's domain.
        final trickster = newUserId();
        await expectLater(
          firstCall(
            trickster,
            tokenFor(trickster, email: 'x@student.touro.edu.evil.example'),
          ),
          throwsA(isA<RuleFailure>()),
        );
      });

      test('when the address is any of the endings one school uses then the '
          'student joins that same college', () async {
        final session = sessionBuilder.build();
        final landerId = (await lander(session)).id;
        final a = newUserId();
        final b = newUserId();
        final viaStudent = await firstCall(
          a,
          tokenFor(a, email: 'dovid@student.touro.edu', username: 'dovid'),
        );
        final viaPlain = await firstCall(
          b,
          tokenFor(b, email: 'rivka@touro.edu', username: 'rivka'),
        );
        expect(viaStudent.collegeId, landerId);
        expect(viaPlain.collegeId, landerId);
      });

      test(
        'when the address is from a school LCM has no college for then '
        'the student is told so, joins nothing, and no college appears',
        () async {
          final session = sessionBuilder.build();
          final before = await College.db.count(session);
          final userId = newUserId();
          await expectLater(
            firstCall(
              userId,
              tokenFor(userId, email: 'ari@yu.edu', username: 'ari'),
            ),
            throwsA(
              isA<RuleFailure>().having(
                (f) => f.outcome.reason,
                'the sentence shown',
                allOf(
                  contains('not at your college yet'),
                  contains('Lander College for Men'),
                ),
              ),
            ),
          );
          expect(await College.db.count(session), before);
          expect(
            await Student.db.count(
              session,
              where: (t) =>
                  t.keycloakUserId.equals(UuidValue.fromString(userId)),
            ),
            0,
          );
        },
      );

      test('when the team has added a second college then its students '
          'join it, by any ending their school uses, and not Lander', () async {
        final session = sessionBuilder.build();
        final landerId = (await lander(session)).id;
        final yu = await College.db.insertRow(
          session,
          College(
            name: 'Yeshiva University',
            shortName: 'yu',
            emailDomains: ['yu.edu'],
          ),
        );
        final first = newUserId();
        final second = newUserId();
        final one = await firstCall(
          first,
          tokenFor(first, email: 'shira@yu.edu', username: 'shira'),
        );
        final two = await firstCall(
          second,
          tokenFor(second, email: 'noam@mail.yu.edu', username: 'noam'),
        );
        expect(one.collegeId, yu.id);
        expect(two.collegeId, yu.id);
        expect(one.collegeId, isNot(landerId));
      });

      test('when an address only looks like a school address then no '
          'profile is created', () async {
        for (final email in [
          'x@touro.edu.co',
          'x@edu',
          'x@.edu',
          'x@touro..edu',
          'x@fake-edu.com',
        ]) {
          final userId = newUserId();
          await expectLater(
            firstCall(userId, tokenFor(userId, email: email)),
            throwsA(isA<RuleFailure>()),
            reason: email,
          );
        }
      });

      test('when the call carries no verified token claims then getMe '
          'answers forbidden and creates nothing', () async {
        final userId = newUserId();
        final result = await endpoints.account.getMe(
          signedInAs(sessionBuilder, userId),
        );
        expect(result.outcome.code, OutcomeCode.forbidden);
        expect(result.account, isNull);
      });

      test('when nobody is signed in then the call is refused before it '
          'runs', () async {
        await expectLater(
          endpoints.account.getMe(
            sessionBuilder.copyWith(
              authentication: AuthenticationOverride.unauthenticated(),
            ),
          ),
          throwsA(isA<ServerpodUnauthenticatedException>()),
        );
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );

  withServerpod(
    'Given a student who has not finished onboarding',
    (sessionBuilder, endpoints) {
      late TestStudent newcomer;
      late TestStudent seller;
      late int listingId;

      setUpAll(() async {
        resetRateLimits();
        newcomer = await makeStudent(sessionBuilder, onboarded: false);
        seller = await makeStudent(sessionBuilder);
        final created = await endpoints.listings.createListing(
          seller.calls,
          fixedDraft(),
          requestId(),
        );
        listingId = created.listingId!;
      });

      test('when they ask for their profile then they get it, marked not '
          'onboarded', () async {
        final me = await endpoints.account.getMe(newcomer.calls);
        expect(me.outcome.code, OutcomeCode.success);
        expect(me.account!.onboardingCompletedAt, isNull);
        expect(me.account!.collegeName, 'Lander College for Men');
      });

      test('when they browse then it works', () async {
        final found = await endpoints.listings.searchListings(
          newcomer.calls,
          sort: ListingSort.relevance,
          pageSize: 20,
        );
        expect(found.outcome.code, OutcomeCode.success);
        expect(found.items.map((c) => c.id), contains(listingId));
        final one = await endpoints.listings.getListing(
          newcomer.calls,
          listingId,
        );
        expect(one.outcome.code, OutcomeCode.success);
      });

      test('when they try to list or to message then both are forbidden '
          'and nothing is saved', () async {
        final listed = await endpoints.listings.createListing(
          newcomer.calls,
          fixedDraft(title: 'Should not exist'),
          requestId(),
        );
        expect(listed.outcome.code, OutcomeCode.forbidden);
        expect(listed.outcome.reason, Reasons.onboardingNeeded);

        final started = await endpoints.chat.startConversation(
          newcomer.calls,
          ConversationContextKind.listing,
          listingId,
          'Is this still available?',
          requestId(),
        );
        expect(started.outcome.code, OutcomeCode.forbidden);

        final session = sessionBuilder.build();
        expect(
          await Listing.db.count(
            session,
            where: (t) => t.sellerId.equals(newcomer.id),
          ),
          0,
        );
        expect(
          await ConversationParticipant.db.count(
            session,
            where: (t) => t.studentId.equals(newcomer.id),
          ),
          0,
        );
      });

      test('when they finish the wizard then listing and chat unlock, and '
          'finishing twice changes nothing', () async {
        final blank = await endpoints.account.completeOnboarding(
          newcomer.calls,
          '   ',
        );
        expect(blank.outcome.code, OutcomeCode.invalid_input);
        expect(blank.outcome.field, 'major');

        final done = await endpoints.account.completeOnboarding(
          newcomer.calls,
          'Accounting',
        );
        expect(done.outcome.code, OutcomeCode.success);
        expect(done.account!.major, 'Accounting');
        final finishedAt = done.account!.onboardingCompletedAt;
        expect(finishedAt, isNotNull);

        final again = await endpoints.account.completeOnboarding(
          newcomer.calls,
          'Biology',
        );
        expect(again.account!.major, 'Accounting');
        expect(again.account!.onboardingCompletedAt, finishedAt);

        final started = await endpoints.chat.startConversation(
          newcomer.calls,
          ConversationContextKind.listing,
          listingId,
          'Is this still available?',
          requestId(),
        );
        expect(started.outcome.code, OutcomeCode.success);

        final changed = await endpoints.account.updateMyProfile(
          newcomer.calls,
          major: 'Biology',
          removeAvatar: false,
        );
        expect(changed.account!.major, 'Biology');
      });

      test('when a seller asks for their posts then they see their own '
          'listings only', () async {
        final mine = await endpoints.account.listMyPosts(seller.calls);
        expect(mine.outcome.code, OutcomeCode.success);
        expect(mine.listings.map((c) => c.id), [listingId]);
        final theirs = await endpoints.account.listMyPosts(newcomer.calls);
        expect(theirs.listings, isEmpty);
      });

      test('when anyone, signed in or not, asks for the system status '
          'then the API and database are reported up', () async {
        final status = await endpoints.operations.getSystemStatus(
          sessionBuilder.copyWith(
            authentication: AuthenticationOverride.unauthenticated(),
          ),
        );
        expect(status.apiOk, isTrue);
        expect(status.databaseOk, isTrue);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
