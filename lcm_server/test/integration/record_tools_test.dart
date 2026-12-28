// The developer's record tools for services and Looking For posts: finding them, taking them down, and
// deleting them with everything that points at them. Same shape as the student and listing tools.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given a service and a Looking For post that others have answered',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent developer;
      late TestStudent staff;
      late TestStudent owner;
      late TestStudent customer;
      late Category serviceCategory;
      late Category requestCategory;
      var now = DateTime.now().toUtc();

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
        staff = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.college_staff,
        );
        owner = await makeStudent(sessionBuilder);
        customer = await makeStudent(sessionBuilder);
        serviceCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('tech-repair'),
        ))!;
        requestCategory = (await Category.db.findFirstRow(
          session,
          where: (t) => t.slug.equals('rides'),
        ))!;
      });
      setUp(() {
        resetRateLimits();
        now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
      });
      tearDownAll(() {
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      String tag() => requestId().substring(0, 6);

      /// An approved service with a poster photo, a chat about it, a bookmark, a rating and a notification.
      Future<Service> busyService() async {
        final poster = await Photo.db.insertRow(
          session,
          Photo(
            ownerId: owner.id,
            purpose: PhotoPurpose.service_poster,
            objectKey: 'posters/${newUserId()}.webp',
            contentType: 'image/webp',
            bytes: 2000,
            status: PhotoStatus.ready,
          ),
        );
        final service = await Service.db.insertRow(
          session,
          Service(
            collegeId: owner.row.collegeId,
            ownerId: owner.id,
            categoryId: serviceCategory.id!,
            name: 'Laptop fixes ${tag()}',
            description: 'Screens and batteries.',
            posterPhotoId: poster.id,
            status: ServiceStatus.available,
          ),
        );
        final chat = await endpoints.chat.startConversation(
          customer.calls,
          ConversationContextKind.service,
          service.id!,
          'Can you fix a cracked screen?',
          requestId(),
        );
        expect(chat.outcome.code, OutcomeCode.success);
        await Bookmark.db.insertRow(
          session,
          Bookmark(
            studentId: customer.id,
            targetKind: BookmarkTargetKind.service,
            targetId: service.id!,
          ),
        );
        await ServiceView.db.insertRow(
          session,
          ServiceView(
            studentId: customer.id,
            serviceId: service.id!,
            viewedOn: DateTime.utc(2026, 12, 1),
          ),
        );
        await Rating.db.insertRow(
          session,
          Rating(
            collegeId: service.collegeId,
            raterId: customer.id,
            serviceId: service.id,
            stars: 5,
            basedOnKind: RatingBasisKind.service_chat,
            basedOnId: chat.conversationId!,
          ),
        );
        await Notification.db.insertRow(
          session,
          Notification(
            recipientId: owner.id,
            actorId: staff.id,
            kind: NotificationKind.service_reviewed,
            subjectKind: NotificationSubjectKind.service,
            subjectId: service.id!,
          ),
        );
        return service;
      }

      /// An open post with a chat about it and a claim made by that chat's message.
      Future<LookingForPost> busyRequest() async {
        final post = await LookingForPost.db.insertRow(
          session,
          LookingForPost(
            collegeId: owner.row.collegeId,
            requesterId: owner.id,
            categoryId: requestCategory.id!,
            title: 'Ride to the airport ${tag()}',
            details: 'Friday morning.',
            expiresAt: now.add(const Duration(days: 7)),
          ),
        );
        final chat = await endpoints.chat.startConversation(
          customer.calls,
          ConversationContextKind.looking_for,
          post.id!,
          'I can drive you.',
          requestId(),
        );
        expect(chat.outcome.code, OutcomeCode.success);
        final message = (await Message.db.findFirstRow(
          session,
          where: (t) => t.senderId.equals(customer.id),
          orderBy: (t) => t.id.desc(),
        ))!;
        await BountyClaim.db.insertRow(
          session,
          BountyClaim(
            postId: post.id!,
            claimantId: customer.id,
            messageId: message.id!,
          ),
        );
        await Notification.db.insertRow(
          session,
          Notification(
            recipientId: owner.id,
            actorId: customer.id,
            kind: NotificationKind.bounty_claim,
            subjectKind: NotificationSubjectKind.looking_for,
            subjectId: post.id!,
          ),
        );
        return post;
      }

      Map<String, int> countsOf(PurgeReport report) => {
        for (final c in report.counts) c.what: c.rows,
      };

      test('when a student or staff uses any record tool then it is '
          'refused', () async {
        final service = await busyService();
        final post = await busyRequest();
        for (final who in [customer, staff]) {
          final answers = [
            (await endpoints.admin.findServices(who.calls)).outcome,
            (await endpoints.admin.setServiceListed(
              who.calls,
              service.id!,
              false,
              reason: 'Not allowed here.',
            )).outcome,
            (await endpoints.admin.previewDeleteService(
              who.calls,
              service.id!,
            )).outcome,
            (await endpoints.admin.deleteService(
              who.calls,
              service.id!,
              service.name,
              reason: 'Not allowed here.',
            )).outcome,
            (await endpoints.admin.findRequests(who.calls)).outcome,
            (await endpoints.admin.closeRequest(
              who.calls,
              post.id!,
              reason: 'Not allowed here.',
            )).outcome,
            (await endpoints.admin.previewDeleteRequest(
              who.calls,
              post.id!,
            )).outcome,
            (await endpoints.admin.deleteRequest(
              who.calls,
              post.id!,
              post.title,
              reason: 'Not allowed here.',
            )).outcome,
          ];
          expect(answers.map((o) => o.code).toSet(), {OutcomeCode.forbidden});
        }
        expect(await Service.db.findById(session, service.id!), isNotNull);
        expect(
          (await LookingForPost.db.findById(session, post.id!))!.status,
          LookingForStatus.open,
        );
      });

      test('when a developer searches services then the row shows owner, '
          'category and chats, newest first, with the total', () async {
        final older = await busyService();
        final newer = await busyService();
        final found = await endpoints.admin.findServices(
          developer.calls,
          query: 'laptop fixes',
        );
        expect(found.outcome.code, OutcomeCode.success);
        expect(found.services.first.id, newer.id);
        expect(found.total, found.services.length);
        final row = found.services.singleWhere((s) => s.id == older.id);
        expect(row.ownerUsername, owner.row.username);
        expect(row.categoryName, serviceCategory.name);
        expect(row.conversations, 1);
        expect(row.status, ServiceStatus.available);

        final none = await endpoints.admin.findServices(
          developer.calls,
          query: 'laptop fixes',
          status: ServiceStatus.pending_review,
        );
        expect(none.services, isEmpty);
        expect(none.total, 0);
      });

      test('when a developer takes a service down then it is unlisted with a '
          'delete date, and putting it back clears both', () async {
        final service = await busyService();
        final down = await endpoints.admin.setServiceListed(
          developer.calls,
          service.id!,
          false,
          reason: 'Not allowed here.',
        );
        expect(down.outcome.code, OutcomeCode.success);
        var row = (await Service.db.findById(session, service.id!))!;
        expect(row.status, ServiceStatus.unlisted);
        expect(
          row.deleteAfter!.difference(row.unlistedAt!),
          const Duration(days: 30),
        );

        final back = await endpoints.admin.setServiceListed(
          developer.calls,
          service.id!,
          true,
        );
        expect(back.outcome.code, OutcomeCode.success);
        row = (await Service.db.findById(session, service.id!))!;
        expect(row.status, ServiceStatus.available);
        expect(row.unlistedAt, isNull);
        expect(row.deleteAfter, isNull);

        final pending = await Service.db.insertRow(
          session,
          service.copyWith(
            id: null,
            name: 'Waiting ${tag()}',
            posterPhotoId: null,
            status: ServiceStatus.pending_review,
          ),
        );
        final refused = await endpoints.admin.setServiceListed(
          developer.calls,
          pending.id!,
          false,
          reason: 'Not allowed here.',
        );
        expect(refused.outcome.code, OutcomeCode.forbidden);
      });

      test('when a developer deletes a service then the preview and the '
          'delete agree, and chats, bookmarks, notifications and the poster '
          'go with it', () async {
        final service = await busyService();
        final preview = await endpoints.admin.previewDeleteService(
          developer.calls,
          service.id!,
        );
        expect(preview.outcome.code, OutcomeCode.success);
        expect(preview.preview, isTrue);
        expect(await Service.db.findById(session, service.id!), isNotNull);

        final wrong = await endpoints.admin.deleteService(
          developer.calls,
          service.id!,
          'not the name',
          reason: 'Not allowed here.',
        );
        expect(wrong.outcome.code, OutcomeCode.invalid_input);
        expect(wrong.outcome.field, 'confirm');

        AdminGate.signInTimeForTests = (_) =>
            now.subtract(const Duration(hours: 1));
        final stale = await endpoints.admin.deleteService(
          developer.calls,
          service.id!,
          service.name,
          reason: 'Not allowed here.',
        );
        expect(stale.outcome.field, AdminGate.freshSignInField);
        AdminGate.signInTimeForTests = (_) => now;

        final done = await endpoints.admin.deleteService(
          developer.calls,
          service.id!,
          service.name,
          reason: 'Not allowed here.',
        );
        expect(done.outcome.code, OutcomeCode.success);
        expect(done.preview, isFalse);
        final counts = countsOf(done);
        expect(counts, countsOf(preview));
        expect(counts['services'], 1);
        expect(counts['photos'], 1);
        expect(counts['bookmarks'], 1);
        expect(counts['conversations'], 1);
        expect(counts['messages'], 1);
        expect(counts['notifications'], greaterThanOrEqualTo(1));
        expect(counts['service views'], 1);
        expect(counts['ratings'], 1);
        expect(
          await Rating.db.count(
            session,
            where: (t) => t.serviceId.equals(service.id!),
          ),
          0,
        );
        expect(
          await ServiceView.db.count(
            session,
            where: (t) => t.serviceId.equals(service.id!),
          ),
          0,
        );

        expect(await Service.db.findById(session, service.id!), isNull);
        expect(
          await Photo.db.findById(session, service.posterPhotoId!),
          isNull,
        );
        expect(
          await Conversation.db.count(
            session,
            where: (t) =>
                t.contextKind.equals(ConversationContextKind.service) &
                t.contextId.equals(service.id!),
          ),
          0,
        );
        final line = (await AdminAudit.db.findFirstRow(
          session,
          where: (t) =>
              t.action.equals('service.delete') & t.targetId.equals(service.id),
        ))!;
        expect(line.actorId, developer.id);
        // The people stay.
        expect(await Student.db.findById(session, owner.id), isNotNull);
        expect(await Student.db.findById(session, customer.id), isNotNull);
      });

      test('when a developer searches and closes requests then an open post '
          'is expired now, and a closed one cannot be closed again', () async {
        final post = await busyRequest();
        final found = await endpoints.admin.findRequests(
          developer.calls,
          query: post.title,
          status: LookingForStatus.open,
        );
        final row = found.requests.single;
        expect(found.total, 1);
        expect(row.requesterUsername, owner.row.username);
        expect(row.categoryName, requestCategory.name);
        expect(row.claims, 1);
        expect(row.conversations, 1);

        final closed = await endpoints.admin.closeRequest(
          developer.calls,
          post.id!,
          reason: 'Not allowed here.',
        );
        expect(closed.outcome.code, OutcomeCode.success);
        final after = (await LookingForPost.db.findById(session, post.id!))!;
        expect(after.status, LookingForStatus.expired);
        expect(after.expiresAt.isBefore(post.expiresAt), isTrue);
        expect(
          (await AdminAudit.db.findFirstRow(
            session,
            where: (t) =>
                t.action.equals('request.close') & t.targetId.equals(post.id),
          )),
          isNotNull,
        );

        final again = await endpoints.admin.closeRequest(
          developer.calls,
          post.id!,
          reason: 'Not allowed here.',
        );
        expect(again.outcome.code, OutcomeCode.forbidden);
      });

      test('when a developer deletes a request then its claims, chats and '
          'notifications go with it', () async {
        final post = await busyRequest();
        final preview = await endpoints.admin.previewDeleteRequest(
          developer.calls,
          post.id!,
        );
        expect(preview.outcome.code, OutcomeCode.success);
        expect(await LookingForPost.db.findById(session, post.id!), isNotNull);

        final wrong = await endpoints.admin.deleteRequest(
          developer.calls,
          post.id!,
          'Ride to somewhere',
          reason: 'Not allowed here.',
        );
        expect(wrong.outcome.field, 'confirm');

        AdminGate.signInTimeForTests = (_) => null;
        final unsigned = await endpoints.admin.deleteRequest(
          developer.calls,
          post.id!,
          post.title,
          reason: 'Not allowed here.',
        );
        expect(unsigned.outcome.field, AdminGate.freshSignInField);
        AdminGate.signInTimeForTests = (_) => now;

        final done = await endpoints.admin.deleteRequest(
          developer.calls,
          post.id!,
          post.title,
          reason: 'Not allowed here.',
        );
        expect(done.outcome.code, OutcomeCode.success);
        final counts = countsOf(done);
        expect(counts, countsOf(preview));
        expect(counts['requests'], 1);
        expect(counts['bounty claims'], 1);
        expect(counts['conversations'], 1);
        expect(counts['notifications'], greaterThanOrEqualTo(1));
        expect(await LookingForPost.db.findById(session, post.id!), isNull);
        expect(
          await BountyClaim.db.count(
            session,
            where: (t) => t.postId.equals(post.id!),
          ),
          0,
        );
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
