// A new kind of notice in the first moments after an update. The server answers calls before its start-up has put
// the new list of words into the database's check, and the check of the version before refuses the new word. So every
// path that saves one brings the check up to date first (SchemaExtras.ensure), before it opens its transaction.
//
// Each path has a server and an empty database of its own: ensure runs once per server, and after the first call the
// moment is over. So no group here may call lander() or makeStudent(), which run it.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/businesses/looking_for_service.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/notifications/notice_levels.dart';
import 'package:lcm_server/src/shared/housekeeper.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

/// What a path can use: one post of each kind, all of [owner]'s, and a rating of the service that [owner] reported.
class _World {
  _World(this.session, this.endpoints);

  final Session session;
  final TestEndpoints endpoints;
  late TestStudent owner;
  late TestStudent helper;
  late TestStudent developer;
  late int listingId;
  late int serviceId;
  late int postId;
  late int ratingId;
}

final Map<String, Future<Outcome> Function(_World w)> _paths = {
  'a settle': (w) async => (await w.endpoints.lookingFor.settleMyRequest(
    w.owner.calls,
    w.postId,
    w.helper.id,
    5,
  )).outcome,
  'a staff decision on a reported rating': (w) async =>
      (await w.endpoints.admin.keepRating(
        w.developer.calls,
        w.ratingId,
      )).outcome,
  'the take-down of a listing': (w) async =>
      (await w.endpoints.admin.setListingListed(
        w.developer.calls,
        w.listingId,
        false,
        reason: 'Not allowed here.',
      )).outcome,
  'the take-down of a service': (w) async =>
      (await w.endpoints.admin.setServiceListed(
        w.developer.calls,
        w.serviceId,
        false,
        reason: 'Not allowed here.',
      )).outcome,
  'the close of a Looking For post': (w) async =>
      (await w.endpoints.admin.closeRequest(
        w.developer.calls,
        w.postId,
        reason: 'Not allowed here.',
      )).outcome,
  'the delete of a listing': (w) async =>
      (await w.endpoints.admin.deleteListing(
        w.developer.calls,
        w.listingId,
        'The post',
        reason: 'Not allowed here.',
      )).outcome,
  'the delete of a service': (w) async =>
      (await w.endpoints.admin.deleteService(
        w.developer.calls,
        w.serviceId,
        'The post',
        reason: 'Not allowed here.',
      )).outcome,
  'the delete of a Looking For post': (w) async =>
      (await w.endpoints.admin.deleteRequest(
        w.developer.calls,
        w.postId,
        'The post',
        reason: 'Not allowed here.',
      )).outcome,
  'the warning before a post ends': (w) async {
    expect(
      await const LookingForService().warnExpiring(w.session, days: 3),
      1,
    );
    return Outcome(code: OutcomeCode.success);
  },
  // The same warning as the hourly clean-up sends it: a run brings the check up to date as its first step.
  'a run of the hourly clean-up': (w) async {
    // A run that acts: every step is handed over as one whose count was already printed since the start.
    final run = await Housekeeper.runOnce(
      w.session,
      firstSinceStart: false,
      counted: const {
        'the expiry warnings',
        'request ids',
        'listing views',
        'deleted chats',
        'listings',
        'services',
        'old meals',
      },
    );
    expect(run!.counts.warned, 1);
    expect(run.failedSteps, isEmpty);
    return Outcome(code: OutcomeCode.success);
  },
  'a switch': (w) async =>
      (await w.endpoints.notifications.setNotificationSetting(
        w.owner.calls,
        NotificationKind.bounty_claim,
        false,
      )).outcome,
};

void main() {
  for (final MapEntry(key: what, value: run) in _paths.entries) {
    withServerpod(
      'Given a server whose database still has the old list of words',
      (sessionBuilder, endpoints) {
        late _World w;

        setUpAll(() async {
          final session = sessionBuilder.build();
          w = _World(session, endpoints);
          // The check as the version before export F wrote it: the old words, and a fingerprint of its own.
          final old = [
            for (final kind in NotificationKind.values)
              if (NoticeLevels.of(kind) == 0) "'${kind.name}'",
          ].join(', ');
          for (final table in ['notification', 'notification_setting']) {
            await session.db.unsafeExecute(
              'ALTER TABLE $table ADD CONSTRAINT '
              '"lcm_ck_${table}_kind_words__00000000" CHECK (kind IN ($old))',
            );
          }

          final college = await College.db.insertRow(
            session,
            College(
              name: 'Update College',
              shortName: 'update',
              emailDomains: ['update.test'],
            ),
          );
          final category = await Category.db.insertRow(
            session,
            Category(
              slug: 'update-test',
              name: 'Update test',
              kind: CategoryKind.service,
              sortOrder: 1,
            ),
          );
          w.owner = await makeStudent(sessionBuilder, collegeId: college.id);
          w.helper = await makeStudent(sessionBuilder, collegeId: college.id);
          w.developer = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder, collegeId: college.id),
            StudentRole.developer,
          );
          w.listingId = (await Listing.db.insertRow(
            session,
            Listing(
              collegeId: college.id!,
              sellerId: w.owner.id,
              categoryId: category.id!,
              title: 'The post',
              description: 'Works fine.',
              condition: ListingCondition.good,
              saleFormat: SaleFormat.fixed,
              priceCents: 500,
              status: ListingStatus.available,
            ),
          )).id!;
          w.serviceId = (await Service.db.insertRow(
            session,
            Service(
              collegeId: college.id!,
              ownerId: w.owner.id,
              categoryId: category.id!,
              name: 'The post',
              description: 'Dorm haircuts.',
              status: ServiceStatus.available,
            ),
          )).id!;
          w.postId = (await LookingForPost.db.insertRow(
            session,
            LookingForPost(
              collegeId: college.id!,
              requesterId: w.owner.id,
              categoryId: category.id!,
              title: 'The post',
              details: 'Friday afternoon.',
              status: LookingForStatus.open,
              expiresAt: DateTime.now().toUtc().add(const Duration(days: 2)),
            ),
          )).id!;
          final claimed = await endpoints.lookingFor.claimRequest(
            w.helper.calls,
            w.postId,
            'I can help.',
            requestId(),
          );
          expect(claimed.outcome.code, OutcomeCode.success);
          w.ratingId = (await Rating.db.insertRow(
            session,
            Rating(
              collegeId: college.id!,
              raterId: w.helper.id,
              serviceId: w.serviceId,
              stars: 1,
              basedOnKind: RatingBasisKind.service_chat,
              basedOnId: 0,
              reportedAt: DateTime.now().toUtc(),
              reportedBy: w.owner.id,
            ),
          )).id!;
          final now = DateTime.now().toUtc();
          AdminGate.settings = const OpsSettings();
          AdminGate.clock = () => now;
          AdminGate.signInTimeForTests = (_) => now;
        });
        tearDownAll(() {
          AdminGate.clock = DateTime.now;
          AdminGate.signInTimeForTests = null;
          AdminGate.settings = OpsSettings.fromEnvironment();
        });

        test('FN50: when $what saves a new word then it succeeds', () async {
          // The old check is really there: it refuses a new word.
          await expectLater(
            Notification.db.insertRow(
              w.session,
              Notification(
                recipientId: w.owner.id,
                kind: NotificationKind.staff_took_down,
                subjectKind: NotificationSubjectKind.listing,
                subjectId: w.listingId,
              ),
            ),
            throwsA(isA<DatabaseException>()),
          );
          expect((await run(w)).code, OutcomeCode.success);
        });
      },
      rollbackDatabase: RollbackDatabase.disabled,
      configOverride: testDatabase,
    );
  }
}
