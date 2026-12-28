// The student-facing rules of a service (SDD table T-server, Student businesses): opening one service's page,
// creating a service and its owner's edits. The owner's dashboard and take-down live in business_service.dart; the
// Service Hub's browse and search in service_search.dart.
//
// The form rules and the "who may" rules are the practice copy's (app/lib/features/businesses/data/
// service_draft.dart and service_writes.dart), so both builds answer the same.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../admin/admin_gate.dart';
import '../generated/protocol.dart';
import '../matching/embedding_store.dart';
import '../listings/categories_service.dart';
import '../notifications/notifications_service.dart';
import '../recommendations/recommendations_service.dart';
import '../requests/requests_service.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';
import 'business_service.dart';

/// The most characters each box of the service form takes (the app's service_draft.dart).
const serviceNameMaxLength = 40;
const serviceDescriptionMaxLength = 240;
const serviceShortFieldMaxLength = 60;

/// Seven or more digits in a row, allowing spaces, dots, dashes or brackets between them: what a phone number
/// looks like. Services carry no phone numbers; students reach the owner through LCM's messages.
final RegExp _phoneNumber = RegExp(r'(\d[\s.\-()]*){7,}');

class ServicesService {
  const ServicesService();

  static const _requests = RequestsService();
  static const _recommendations = RecommendationsService();
  static const _categories = CategoriesService();
  static const _notifications = NotificationsService();
  static const _gate = AdminGate();
  static const _submitOperation = 'submitService';

  /// The refusal for college staff creating a service, in the practice copy's words. A developer counts as a
  /// student here (StudentMarket.usesMarketAsStudent).
  static const studentsOnly =
      'Services are created by students. Sign in with a student account to '
      'make one.';

  /// The refusal for changing a service its owner took off the hub, in the practice copy's words.
  static const delistedCannotChange =
      'This service was delisted, so it cannot be changed.';

  // ---------------------------------------------------------------------------------------------------------
  // One service's page
  // ---------------------------------------------------------------------------------------------------------

  /// One service for its own page. Who may open it:
  ///   - an available service: any onboarded student of its college (a developer's browsed college included);
  ///   - a service in any other state: its owner, and staff of its college or a developer;
  ///   - an unlisted service also: any onboarded student of its college who bookmarked it, until its delete_after
  ///     passes (SRS 3.4: it "stays openable from bookmarks for 30 days").
  /// An unlisted service past its delete_after is gone for everyone, as in the practice copy. Everyone else gets
  /// the same refusal as for a service that does not exist. A student who is not the owner opening an available
  /// service is a view (once a day, recordServiceView).
  Future<ServiceDetail> detail(
    Session session,
    Student viewer,
    int serviceId,
  ) async {
    final service = await Service.db.findById(session, serviceId);
    if (service == null || _isGone(service)) throw RuleFailure.forbidden();
    final isMine = service.ownerId == viewer.id;
    final staff = _isStaffOf(session, viewer, service);
    final bookmarked = await _isBookmarked(session, viewer, service.id!);
    final student =
        viewer.onboardingCompletedAt != null &&
        service.collegeId == viewer.marketCollegeId;
    final allowed =
        isMine ||
        staff ||
        (student &&
            (service.status == ServiceStatus.available ||
                (service.status == ServiceStatus.unlisted && bookmarked)));
    if (!allowed) throw RuleFailure.forbidden();

    // A developer browsing another college leaves no trace in it, as on a listing's page.
    if (!isMine &&
        service.status == ServiceStatus.available &&
        !viewer.isViewingAnotherCollege) {
      await _recommendations.recordServiceView(
        session,
        studentId: viewer.id!,
        serviceId: service.id!,
        categoryId: service.categoryId,
      );
    }
    return _detailOf(
      session,
      service,
      isMine: isMine,
      bookmarked: bookmarked,
      seesReview: isMine || staff,
    );
  }

  /// True once an unlisted service's delete_after has passed: the sweep deletes it, and until then nobody opens it.
  static bool _isGone(Service service) {
    final deleteAfter = service.deleteAfter;
    return service.status == ServiceStatus.unlisted &&
        deleteAfter != null &&
        !deleteAfter.isAfter(DateTime.now().toUtc());
  }

  /// College staff of the service's college, or a developer holding both keys (admin_gate.dart).
  bool _isStaffOf(Session session, Student viewer, Service service) =>
      switch (viewer.role) {
        StudentRole.college_staff => viewer.collegeId == service.collegeId,
        StudentRole.developer => _gate.hasDeveloperToken(session),
        StudentRole.student => false,
      };

  Future<bool> _isBookmarked(
    Session session,
    Student viewer,
    int serviceId, {
    Transaction? tx,
  }) async =>
      await Bookmark.db.findFirstRow(
        session,
        where: (t) =>
            t.studentId.equals(viewer.id!) &
            t.targetKind.equals(BookmarkTargetKind.service) &
            t.targetId.equals(serviceId),
        transaction: tx,
      ) !=
      null;

  Future<ServiceDetail> _detailOf(
    Session session,
    Service service, {
    required bool isMine,
    required bool bookmarked,
    required bool seesReview,
    Transaction? tx,
  }) async {
    final owner = await Student.db.findById(
      session,
      service.ownerId,
      transaction: tx,
    );
    // Only its owner is told who took it down.
    final byStaff = isMine
        ? service.status == ServiceStatus.unlisted &&
              (await _notifications.takenDownByStaff(
                session,
                ownerId: service.ownerId,
                subjectKind: NotificationSubjectKind.service,
                subjectIds: {service.id!},
                tx: tx,
              )).isNotEmpty
        : null;
    return ServiceDetail(
      id: service.id!,
      name: service.name,
      categoryId: service.categoryId,
      description: service.description,
      priceNote: service.priceNote,
      hours: service.hours,
      area: service.area,
      contactNote: service.contactNote,
      ownerId: service.ownerId,
      ownerUsername: owner?.username ?? '',
      ratingAverage: service.ratingCount == 0
          ? null
          : service.ratingSum / service.ratingCount,
      ratingCount: service.ratingCount,
      status: service.status,
      isMine: isMine,
      bookmarked: bookmarked,
      reviewNote: seesReview ? service.reviewNote : null,
      unlistedAt: service.unlistedAt,
      deleteAfter: service.deleteAfter,
      takenDownByStaff: byStaff,
      createdAt: service.createdAt,
    );
  }

  // ---------------------------------------------------------------------------------------------------------
  // Creating a service
  // ---------------------------------------------------------------------------------------------------------

  /// Saves a new service by [owner] in their college. It waits for staff review (pending_review) and does not
  /// show on the hub until approved. Only a student may create one; a developer counts as one, college staff do
  /// not. A retry with the same request ID returns the first answer and saves nothing twice.
  Future<SubmitServiceResult> submit(
    Session session,
    Student owner,
    ServiceDraft draft,
    String requestId,
  ) async {
    _requests.checkRequestId(requestId);
    if (!owner.usesMarketAsStudent) {
      throw RuleFailure.forbidden(studentsOnly);
    }
    final checked = await _check(session, draft);
    await _categories.checkOffered(
      session,
      checked.category,
      field: 'categoryId',
    );

    try {
      final submitted = await session.db.transaction((tx) async {
        final stored = await _requests.find(
          session,
          tx,
          studentId: owner.id!,
          operation: _submitOperation,
          requestId: requestId,
        );
        if (stored != null) return SubmitServiceResult.fromJson(stored);

        final service = await Service.db.insertRow(
          session,
          Service(
            collegeId: owner.collegeId,
            ownerId: owner.id!,
            categoryId: checked.category.id!,
            name: checked.name,
            description: checked.description,
            priceNote: checked.priceNote,
            hours: checked.hours,
            area: checked.area,
            status: ServiceStatus.pending_review,
          ),
          transaction: tx,
        );
        final result = SubmitServiceResult(
          outcome: successOutcome(),
          serviceId: service.id,
        );
        await _requests.store(
          session,
          tx,
          studentId: owner.id!,
          operation: _submitOperation,
          requestId: requestId,
          result: result.toJson(),
        );
        return result;
      });
      // Committed: its meaning vector is made in the background while it waits for review, so it is ready when
      // it is approved. A failure there never reaches the owner.
      final id = submitted.serviceId;
      if (id != null) {
        EmbeddingKeeper.afterWrite(session, EmbeddingKind.service, id);
      }
      return submitted;
    } on DatabaseException {
      // Two copies of the same request ran at once and the other one committed; answer with what it saved.
      final stored = await _requests.findCommitted(
        session,
        studentId: owner.id!,
        operation: _submitOperation,
        requestId: requestId,
      );
      if (stored != null) return SubmitServiceResult.fromJson(stored);
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------------------------------------
  // The owner's edit
  // ---------------------------------------------------------------------------------------------------------

  /// Saves [draft] over the owner's own service, as the practice copy's ServiceWrites.saveEdit does: an unlisted
  /// service cannot be changed; a turned-down one goes back to the review queue (pending_review) with its review
  /// note, reviewer and review time cleared; an available or waiting one keeps its status. A service may stay in
  /// a category that was retired after it was created; it may not move into one. Another student's service and
  /// one that does not exist are refused in the same words.
  Future<ServiceDetail> update(
    Session session,
    Student owner,
    int serviceId,
    ServiceDraft draft,
  ) async {
    final detail = await _update(session, owner, serviceId, draft);
    // Committed: the new text's vector is made in the background.
    EmbeddingKeeper.afterWrite(session, EmbeddingKind.service, serviceId);
    return detail;
  }

  Future<ServiceDetail> _update(
    Session session,
    Student owner,
    int serviceId,
    ServiceDraft draft,
  ) => session.db.transaction((tx) async {
    final service = await Service.db.findById(
      session,
      serviceId,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    if (service == null || service.ownerId != owner.id) {
      throw RuleFailure.forbidden(BusinessService.notYours);
    }
    if (service.status == ServiceStatus.unlisted) {
      throw RuleFailure.forbidden(delistedCannotChange);
    }
    final checked = await _check(session, draft);
    if (checked.category.id != service.categoryId) {
      await _categories.checkOffered(
        session,
        checked.category,
        field: 'categoryId',
      );
    }
    final resubmitted = service.status == ServiceStatus.rejected;
    final saved = await Service.db.updateRow(
      session,
      service.copyWith(
        categoryId: checked.category.id!,
        name: checked.name,
        description: checked.description,
        priceNote: checked.priceNote,
        hours: checked.hours,
        area: checked.area,
        status: resubmitted ? ServiceStatus.pending_review : service.status,
        reviewNote: resubmitted ? null : service.reviewNote,
        reviewedAt: resubmitted ? null : service.reviewedAt,
        reviewedBy: resubmitted ? null : service.reviewedBy,
      ),
      columns: (t) => [
        t.categoryId,
        t.name,
        t.description,
        t.priceNote,
        t.hours,
        t.area,
        t.status,
        t.reviewNote,
        t.reviewedAt,
        t.reviewedBy,
      ],
      transaction: tx,
    );
    return _detailOf(
      session,
      saved,
      isMine: true,
      bookmarked: await _isBookmarked(session, owner, serviceId, tx: tx),
      seesReview: true,
      tx: tx,
    );
  });

  // ---------------------------------------------------------------------------------------------------------
  // The form rules
  // ---------------------------------------------------------------------------------------------------------

  /// The draft after the form rules passed, checked in the form's order: the first wrong box is refused with
  /// invalid_input naming it, in the practice copy's words. The category must exist and be a service category;
  /// whether it is still open is the caller's check (an edit may keep a retired one).
  Future<_CheckedDraft> _check(Session session, ServiceDraft draft) async {
    final name = _text(
      'name',
      draft.name,
      missing: 'Give the service a name.',
      max: serviceNameMaxLength,
    );
    const pickCategory = 'Choose what kind of service it is.';
    final categoryId = draft.categoryId;
    if (categoryId == null) {
      throw RuleFailure.invalid('categoryId', pickCategory);
    }
    await SchemaExtras.ensure(session);
    final category = await Category.db.findById(session, categoryId);
    if (category == null || category.kind != CategoryKind.service) {
      throw RuleFailure.invalid('categoryId', pickCategory);
    }
    final description = _text(
      'description',
      draft.description,
      missing: 'Say in a sentence or two what you do.',
      max: serviceDescriptionMaxLength,
    );
    final priceNote = _text(
      'priceNote',
      draft.priceNote,
      missing: 'Say what it costs, even "Free" or "Ask me".',
      max: serviceShortFieldMaxLength,
    );
    final hours = _text(
      'hours',
      draft.hours,
      missing: 'Say when you work, like "Sun–Thu 8–11 pm".',
      max: serviceShortFieldMaxLength,
    );
    final area = _text(
      'area',
      draft.area,
      missing: 'Say roughly where: a campus spot, never a home address.',
      max: serviceShortFieldMaxLength,
    );
    return _CheckedDraft(
      name: name,
      category: category,
      description: description,
      priceNote: priceNote,
      hours: hours,
      area: area,
    );
  }

  /// One text box, trimmed: it must say something, be at most [max] characters and hold no phone number.
  static String _text(
    String field,
    String value, {
    required String missing,
    required int max,
  }) {
    final typed = value.trim();
    if (typed.isEmpty) throw RuleFailure.invalid(field, missing);
    if (typed.length > max) {
      throw RuleFailure.invalid(field, 'Keep it to $max characters.');
    }
    if (_phoneNumber.hasMatch(typed)) {
      throw RuleFailure.invalid(
        field,
        'Leave phone numbers out: students reach you through LCM messages.',
      );
    }
    return typed;
  }
}

class _CheckedDraft {
  const _CheckedDraft({
    required this.name,
    required this.category,
    required this.description,
    required this.priceNote,
    required this.hours,
    required this.area,
  });

  final String name;
  final Category category;
  final String description;
  final String priceNote;
  final String hours;
  final String area;
}
