// The Looking For posts themselves (SDD table T-server, Student businesses and Looking For): the Bounty Board's
// browse and search, one post's page, posting a request, the requester's edit, take-down and renewal, the warning
// before a post runs out, and the Account page's list. Claiming and settling live in looking_for_claims.dart; the
// "Already on LCM?" check in looking_for_answers.dart.
//
// The form rules, the "who may" rules and their sentences are the practice copy's (app/lib/features/bounties/data/
// bounty_draft.dart, bounty_writes.dart and bounties_providers.dart), so both builds answer the same. Where the
// practice copy has no rule (it has no categories), the rule is the design's. A post is open for 30 days from posting
// or its last renewal (SDD 5.5), here and in the practice copy.
import 'package:serverpod/serverpod.dart';

import '../admin/admin_gate.dart';
import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../matching/embedding_store.dart';
import '../listings/categories_service.dart';
import '../notifications/notifications_service.dart';
import '../recommendations/recommendations_service.dart';
import '../requests/requests_service.dart';
import '../shared/cursor.dart';
import '../shared/housekeeping.dart';
import '../shared/rule_failure.dart';
import '../shared/schema_extras.dart';
import 'looking_for_rows.dart';

/// The most characters each box of the form takes, and the highest budget, in cents (bounty_draft.dart: $9999).
const requestTitleMaxLength = 60;
const requestDetailsMaxLength = 240;
const requestBudgetMaxCents = 9999 * 100;

/// The longest board search accepted, as for listings and services.
const maxRequestQueryLength = 100;

/// Seven or more digits in a row, allowing spaces, dots, dashes or brackets between them: a phone number. A post
/// carries none; students answer through LCM messages.
final RegExp _phoneNumber = RegExp(r'(\d[\s.\-()]*){7,}');

class LookingForService {
  const LookingForService();

  static const _requests = RequestsService();
  static const _recommendations = RecommendationsService();
  static const _categories = CategoriesService();
  static const _notifications = NotificationsService();
  static const _gate = AdminGate();
  static const _createOperation = 'createRequest';

  // The practice copy's sentences (bounty_writes.dart).
  static const studentsOnly =
      'Looking For posts are for students. Sign in with a student account.';
  static const noLongerOnLcm = 'This request is no longer on LCM.';
  static const onlyOwnerChanges =
      'Only the student who posted this request can change it.';
  static const closedCannotChange =
      'This request is closed, so it cannot be changed.';
  static const onlyOwnerTakesDown =
      'Only the student who posted this request can take it down.';
  static const alreadyClosed = 'This request is already closed.';
  // Renewing: the practice copy renews too, in the same words.
  static const onlyOwnerRenews =
      'Only the student who posted this request can renew it.';
  static const settledCannotRenew =
      'This request was settled, so it cannot be renewed.';
  static const noSuchCheck = 'No such check of yours.';

  // ---------------------------------------------------------------------------------------------------------
  // The Bounty Board
  // ---------------------------------------------------------------------------------------------------------

  /// One page of the open, unexpired posts of the caller's college (a developer's browsed college included),
  /// newest first, at most 50. [query]: every word must be found, as a piece of text with capitals ignored, in
  /// the title or the details. [categoryId]: that category only. [kind]: the board of the post's category: item
  /// for items; service for services AND the request-only categories (Gigs & jobs, Rides), which are things a
  /// student does for you; request for the request-only categories alone. Expired posts are first marked so.
  Future<RequestSearchResult> search(
    Session session, {
    required Student caller,
    String? query,
    int? categoryId,
    CategoryKind? kind,
    String? cursor,
    required int pageSize,
  }) async {
    final typed = (query ?? '').trim();
    if (typed.length > maxRequestQueryLength) {
      throw RuleFailure.invalid(
        'query',
        'A search is at most $maxRequestQueryLength characters.',
      );
    }
    final size = clampPageSize(pageSize);
    DateTime? afterAt;
    int? afterId;
    if (cursor != null) {
      final parts = decodeCursor(cursor, parts: 2);
      afterAt = DateTime.fromMicrosecondsSinceEpoch(
        cursorInt(parts[0]),
        isUtc: true,
      );
      afterId = cursorInt(parts[1]);
    }
    final words = typed
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    await sweepExpired(session);
    final now = DateTime.now().toUtc();
    // Tenant scoping: the college comes from the caller's own profile, never from the request (SDD 5.4).
    final parameters = <String, Object?>{
      'college': caller.marketCollegeId,
      'now': sqlTime(now),
    };
    final filters = [
      'p.college_id = @college',
      "p.status = 'open'",
      'p.expires_at > @now::timestamp',
    ];
    if (categoryId != null) {
      filters.add('p.category_id = @category');
      parameters['category'] = categoryId;
    }
    switch (kind) {
      case null:
        break;
      case CategoryKind.item:
        filters.add("c.kind = 'item'");
      case CategoryKind.service:
        filters.add("c.kind IN ('service', 'request')");
      case CategoryKind.request:
        filters.add("c.kind = 'request'");
    }
    if (words.isNotEmpty) {
      // strpos finds a piece of text with no pattern characters, so a "%" or "_" a student typed is only itself.
      filters.add(
        'NOT EXISTS (SELECT 1 FROM unnest(@words::text[]) AS w '
        'WHERE strpos(lower(p.title), w) = 0 '
        'AND strpos(lower(p.details), w) = 0)',
      );
      parameters['words'] = words;
    }
    if (afterAt != null) {
      filters.add('(p.created_at, p.id) < (@afterAt::timestamp, @afterId)');
      parameters['afterAt'] = sqlTime(afterAt);
      parameters['afterId'] = afterId;
    }
    final rows = await session.db.unsafeQuery(
      '$requestCardSelect WHERE ${filters.join(' AND ')} '
      'ORDER BY p.created_at DESC, p.id DESC LIMIT ${size + 1}',
      parameters: QueryParameters.named(parameters),
    );
    final hasMore = rows.length > size;
    final shown = [
      for (final row in hasMore ? rows.sublist(0, size) : rows)
        requestCardFromRow(row, now),
    ];
    return RequestSearchResult(
      outcome: successOutcome(),
      items: shown,
      nextCursor: hasMore
          ? encodeCursor([
              shown.last.createdAt.microsecondsSinceEpoch,
              shown.last.id,
            ])
          : null,
    );
  }

  /// Every post of [owner]'s, in every state, newest first, with its claim count (the Account page). Expired
  /// posts are first marked so.
  Future<List<RequestCard>> mine(Session session, Student owner) async {
    await sweepExpired(session);
    final now = DateTime.now().toUtc();
    final rows = await session.db.unsafeQuery(
      '$requestCardSelect WHERE p.requester_id = @owner '
      'ORDER BY p.created_at DESC, p.id DESC',
      parameters: QueryParameters.named({'owner': owner.id}),
    );
    return [for (final row in rows) requestCardFromRow(row, now)];
  }

  // ---------------------------------------------------------------------------------------------------------
  // One post's page
  // ---------------------------------------------------------------------------------------------------------

  /// One post for its own page. Who may open it (bounties_providers.dart, bountyByIdProvider, plus staff):
  ///   - an open post: any onboarded student of its college (a developer's browsed college included);
  ///   - a closed one (settled, taken down, or past its expiry): its requester, the students who claimed it,
  ///     the student it was settled with, and staff of its college or a developer.
  /// Everyone else gets the same refusal as for a post that does not exist. Someone who is not the requester
  /// opening an open post is a view (once a day, recordRequestView).
  ///
  /// The student a post was settled with is named apart from the claimants, because their claim does not last:
  /// the hourly clean-up deletes a chat both students deleted once its post is settled, and the claim goes with
  /// the chat. The post still names them, and their "settled with you" notice still opens this page.
  Future<RequestDetail> detail(
    Session session,
    Student viewer,
    int postId,
  ) async {
    final post = await LookingForPost.db.findById(session, postId);
    if (post == null) throw RuleFailure.forbidden(noLongerOnLcm);
    final open = isOpenNow(post, DateTime.now().toUtc());
    final isMine = post.requesterId == viewer.id;
    final claimed = await _hasClaimed(session, post.id!, viewer.id!);
    final settledWithMe = post.settledClaimantId == viewer.id!;
    final student =
        viewer.onboardingCompletedAt != null &&
        post.collegeId == viewer.marketCollegeId;
    final allowed =
        isMine ||
        isStaffOf(session, viewer, post) ||
        (student && (open || claimed || settledWithMe));
    if (!allowed) throw RuleFailure.forbidden(noLongerOnLcm);

    // A developer browsing another college leaves no trace in it, as on a listing's page.
    if (!isMine && open && !viewer.isViewingAnotherCollege) {
      await _recommendations.recordRequestView(
        session,
        studentId: viewer.id!,
        postId: post.id!,
        categoryId: post.categoryId,
      );
    }
    return detailOf(session, post, viewer: viewer, claimedByMe: claimed);
  }

  /// College staff of the post's college, or a developer holding both keys (admin_gate.dart).
  bool isStaffOf(Session session, Student viewer, LookingForPost post) =>
      switch (viewer.role) {
        StudentRole.college_staff => viewer.collegeId == post.collegeId,
        StudentRole.developer => _gate.hasDeveloperToken(session),
        StudentRole.student => false,
      };

  Future<bool> _hasClaimed(
    Session session,
    int postId,
    int studentId, {
    Transaction? tx,
  }) async =>
      await BountyClaim.db.findFirstRow(
        session,
        where: (t) => t.postId.equals(postId) & t.claimantId.equals(studentId),
        transaction: tx,
      ) !=
      null;

  /// The page of [post] as [viewer] sees it: the claims for the requester only; who it was settled with for the
  /// requester and that student only.
  Future<RequestDetail> detailOf(
    Session session,
    LookingForPost post, {
    required Student viewer,
    bool? claimedByMe,
    Transaction? tx,
  }) async {
    final isMine = post.requesterId == viewer.id;
    final card = (await requestCardById(session, post.id!, tx: tx))!;
    List<RequestClaimView>? claims;
    if (isMine) {
      final rows = await session.db.unsafeQuery(
        'SELECT b.claimant_id, s.username, m.conversation_id, b.created_at '
        'FROM bounty_claim b '
        'JOIN student s ON s.id = b.claimant_id '
        'JOIN message m ON m.id = b.message_id '
        'WHERE b.post_id = @post ORDER BY b.created_at, b.id',
        parameters: QueryParameters.named({'post': post.id}),
        transaction: tx,
      );
      claims = [
        for (final row in rows)
          RequestClaimView(
            claimantId: row[0] as int,
            claimantUsername: row[1] as String,
            conversationId: row[2] as int,
            createdAt: (row[3] as DateTime).toUtc(),
          ),
      ];
    }
    final settledWith = post.settledClaimantId;
    final seesSettled =
        settledWith != null &&
        post.status == LookingForStatus.settled &&
        (isMine || settledWith == viewer.id);
    final helper = seesSettled
        ? await Student.db.findById(session, settledWith, transaction: tx)
        : null;
    return RequestDetail(
      request: card,
      isMine: isMine,
      claimedByMe:
          claimedByMe ??
          await _hasClaimed(session, post.id!, viewer.id!, tx: tx),
      claims: claims,
      settledWithId: seesSettled ? settledWith : null,
      settledWithUsername: helper?.username,
      settledAt: seesSettled ? post.settledAt : null,
    );
  }

  // ---------------------------------------------------------------------------------------------------------
  // Posting a request
  // ---------------------------------------------------------------------------------------------------------

  /// Saves a new post by [owner] in their college, on the Bounty Board at once, open for 30 days. Only a student
  /// (a developer included; never college staff) may post. The requester earns interest points in its category
  /// in the same transaction (recordRequestPost). [answerCheckId], when the "Already on LCM?" sheet was shown
  /// first, links that record to the new post. A retry with the same request ID returns the first answer and
  /// saves nothing twice.
  Future<CreateRequestResult> create(
    Session session,
    Student owner,
    RequestDraft draft,
    String requestId, {
    int? answerCheckId,
  }) async {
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
    if (answerCheckId != null) {
      final check = await AnswerCheck.db.findById(session, answerCheckId);
      if (check == null || check.studentId != owner.id) {
        throw RuleFailure.invalid('answerCheckId', noSuchCheck);
      }
    }

    // Read before the transaction: no setting is read while one is open.
    final rules = await _recommendations.requestPostRulesNow(session);
    try {
      final created = await session.db.transaction((tx) async {
        final stored = await _requests.find(
          session,
          tx,
          studentId: owner.id!,
          operation: _createOperation,
          requestId: requestId,
        );
        if (stored != null) return CreateRequestResult.fromJson(stored);

        final now = DateTime.now().toUtc();
        final post = await LookingForPost.db.insertRow(
          session,
          LookingForPost(
            collegeId: owner.collegeId,
            requesterId: owner.id!,
            categoryId: checked.category.id!,
            title: checked.title,
            details: checked.details,
            budgetCents: checked.budgetCents == 0 ? null : checked.budgetCents,
            status: LookingForStatus.open,
            expiresAt: now.add(requestLifetime),
            createdAt: now,
          ),
          transaction: tx,
        );
        await _recommendations.recordRequestPost(
          session,
          tx,
          studentId: owner.id!,
          categoryId: post.categoryId,
          rules: rules,
        );
        if (answerCheckId != null) {
          await _linkCheck(session, tx, answerCheckId, post.id!, now);
        }
        final result = CreateRequestResult(
          outcome: successOutcome(),
          postId: post.id,
        );
        await _requests.store(
          session,
          tx,
          studentId: owner.id!,
          operation: _createOperation,
          requestId: requestId,
          result: result.toJson(),
        );
        return result;
      });
      // Committed: the request's meaning vector is made in the background, for the future match alert. A
      // failure there never reaches the requester.
      final id = created.postId;
      if (id != null) {
        EmbeddingKeeper.afterWrite(session, EmbeddingKind.looking_for, id);
      }
      return created;
    } on DatabaseException {
      // Two copies of the same request ran at once and the other one committed; answer with what it saved.
      final stored = await _requests.findCommitted(
        session,
        studentId: owner.id!,
        operation: _createOperation,
        requestId: requestId,
      );
      if (stored != null) return CreateRequestResult.fromJson(stored);
      rethrow;
    }
  }

  /// Points the check at the post made after it, unless it already points at one, and records "posted anyway"
  /// when the student had not said what they did.
  Future<void> _linkCheck(
    Session session,
    Transaction tx,
    int checkId,
    int postId,
    DateTime now,
  ) async {
    final check = await AnswerCheck.db.findById(
      session,
      checkId,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    if (check == null || check.postId != null) return;
    final unsaid = check.choice == null;
    await AnswerCheck.db.updateRow(
      session,
      check.copyWith(
        postId: postId,
        choice: unsaid ? AnswerChoice.posted_anyway : check.choice,
        choiceAt: unsaid ? now : check.choiceAt,
      ),
      columns: (t) => [t.postId, t.choice, t.choiceAt],
      transaction: tx,
    );
  }

  // ---------------------------------------------------------------------------------------------------------
  // The requester's edit, take-down and renewal
  // ---------------------------------------------------------------------------------------------------------

  /// Saves [draft] over the requester's own OPEN post (BountyWrites.saveEdit). A post may stay in a category
  /// that was retired after it was posted; it may not move into one. Its expiry does not change.
  Future<RequestDetail> update(
    Session session,
    Student owner,
    int postId,
    RequestDraft draft,
  ) async {
    final detail = await _update(session, owner, postId, draft);
    // Committed: the new text's vector is made in the background.
    EmbeddingKeeper.afterWrite(session, EmbeddingKind.looking_for, postId);
    return detail;
  }

  Future<RequestDetail> _update(
    Session session,
    Student owner,
    int postId,
    RequestDraft draft,
  ) => session.db.transaction((tx) async {
    final post = await _lockOwn(
      session,
      tx,
      owner,
      postId,
      notOwner: onlyOwnerChanges,
    );
    if (!isOpenNow(post, DateTime.now().toUtc())) {
      throw RuleFailure.forbidden(closedCannotChange);
    }
    final checked = await _check(session, draft);
    if (checked.category.id != post.categoryId) {
      await _categories.checkOffered(
        session,
        checked.category,
        field: 'categoryId',
      );
    }
    final saved = await LookingForPost.db.updateRow(
      session,
      post.copyWith(
        categoryId: checked.category.id!,
        title: checked.title,
        details: checked.details,
        budgetCents: checked.budgetCents == 0 ? null : checked.budgetCents,
      ),
      columns: (t) => [t.categoryId, t.title, t.details, t.budgetCents],
      transaction: tx,
    );
    return detailOf(session, saved, viewer: owner, tx: tx);
  });

  /// The requester takes their own OPEN post down (BountyWrites.takeDown). It gets the state the dashboard's
  /// closeRequest writes, so the server has one meaning of "closed": status expired, expires_at now.
  Future<RequestDetail> close(
    Session session,
    Student owner,
    int postId,
  ) => session.db.transaction((tx) async {
    final post = await _lockOwn(
      session,
      tx,
      owner,
      postId,
      notOwner: onlyOwnerTakesDown,
    );
    if (!isOpenNow(post, DateTime.now().toUtc())) {
      throw RuleFailure.forbidden(alreadyClosed);
    }
    final saved = await LookingForPost.db.updateRow(
      session,
      post.copyWith(
        status: LookingForStatus.expired,
        expiresAt: DateTime.now().toUtc(),
      ),
      columns: (t) => [t.status, t.expiresAt],
      transaction: tx,
    );
    await withdrawExpiryWarning(session, tx, post.id!);
    return detailOf(session, saved, viewer: owner, tx: tx);
  });

  /// The requester puts their own post that is open or expired (taken down, or run out) back on the board for
  /// another 30 days from now (SDD 5.5: "The owner renews it from Account"). A settled post cannot be renewed; one
  /// LCM staff closed can. What the bell said about its end, or about staff closing it, is no longer true and goes.
  Future<RequestDetail> renew(
    Session session,
    Student owner,
    int postId,
  ) => session.db.transaction((tx) async {
    final post = await _lockOwn(
      session,
      tx,
      owner,
      postId,
      notOwner: onlyOwnerRenews,
    );
    if (post.status == LookingForStatus.settled) {
      throw RuleFailure.forbidden(settledCannotRenew);
    }
    final saved = await LookingForPost.db.updateRow(
      session,
      post.copyWith(
        status: LookingForStatus.open,
        expiresAt: DateTime.now().toUtc().add(requestLifetime),
      ),
      columns: (t) => [t.status, t.expiresAt],
      transaction: tx,
    );
    await _notifications.withdraw(
      session,
      tx,
      kinds: const {
        NotificationKind.request_expiring,
        NotificationKind.staff_took_down,
      },
      subjectKind: NotificationSubjectKind.looking_for,
      subjectId: post.id!,
    );
    return detailOf(session, saved, viewer: owner, tx: tx);
  });

  // ---------------------------------------------------------------------------------------------------------
  // The warning before a post runs out
  // ---------------------------------------------------------------------------------------------------------

  /// Tells the requester of each open post that ends within [days] days, once per life of the post, oldest end first,
  /// at most [limit] posts a call. The hourly clean-up calls it, not the reading of the bell: a push has to be able
  /// to reach a student who has LCM closed. Each post is warned in a transaction of its own, so one that fails never
  /// stops the next. Returns how many posts it warned. With [countOnly] it makes the same checks under the same locks,
  /// changes nothing and returns how many it would have warned.
  ///
  /// [days] is the Rules page's number (SettingKeys.expiryWarningDays); the caller reads it.
  Future<int> warnExpiring(
    Session session, {
    required int days,
    int limit = 100,
    bool countOnly = false,
  }) async {
    // request_expiring is a new word: the database's list of words is brought up to date before it is saved.
    await SchemaExtras.ensure(session);
    final due = await session.db.unsafeQuery(
      '$_endsSoonSql ORDER BY p.expires_at, p.id LIMIT $limit',
      parameters: QueryParameters.named(_endsSoonParameters(days)),
    );
    var warned = 0;
    for (final row in due) {
      final postId = row[0] as int;
      try {
        final (ends, notice) = await session.db.transaction((tx) async {
          final post = await LookingForPost.db.findById(
            session,
            postId,
            transaction: tx,
            lockMode: LockMode.forUpdate,
          );
          // Asked again now that nobody else can touch the post: its owner may have renewed, settled or closed it
          // since the list was read. The lock comes first, in a statement of its own, so this one sees what they did.
          final still = await session.db.unsafeQuery(
            '$_endsSoonSql AND p.id = @post',
            parameters: QueryParameters.named({
              ..._endsSoonParameters(days),
              'post': postId,
            }),
            transaction: tx,
          );
          if (post == null || still.isEmpty) return (false, null);
          if (countOnly) return (true, null);
          final notice = await _notifications.addInTransaction(
            session,
            tx,
            recipientId: post.requesterId,
            actorId: null,
            kind: NotificationKind.request_expiring,
            subjectKind: NotificationSubjectKind.looking_for,
            subjectId: postId,
          );
          return (true, notice);
        });
        if (ends) warned++;
        if (notice != null) {
          await _notifications.queuePushIfWanted(session, notice);
        }
      } catch (error, stackTrace) {
        session.log(
          'Warning the owner of Looking For post $postId failed: '
          '${error.runtimeType}',
          level: LogLevel.error,
          stackTrace: stackTrace,
        );
        // The clean-up's own session has its logging off, so the line above goes nowhere there. This one is
        // printed: the post's id and the error's type.
        Housekeeping.complain(
          'LCM housekeeper: the owner of Looking For post $postId was not '
          'warned: ${error.runtimeType}.',
        );
      }
    }
    return warned;
  }

  /// The open posts that end between @now and @until, whose requester's account is open, and that were not warned
  /// about in this life of theirs: since the end minus the 30 days a post lives, which is when it was posted or last
  /// renewed. Measured from there and not from the length of the warning, so a changed rule never warns twice.
  static final _endsSoonSql =
      'SELECT p.id FROM looking_for_post p '
      'JOIN student s ON s.id = p.requester_id '
      "WHERE p.status = 'open' AND p.expires_at > @now::timestamp "
      'AND p.expires_at <= @until::timestamp AND s.deleted_at IS NULL '
      'AND NOT EXISTS (SELECT 1 FROM notification n '
      "  WHERE n.recipient_id = p.requester_id AND n.kind = 'request_expiring' "
      "  AND n.subject_kind = 'looking_for' AND n.subject_id = p.id "
      '  AND n.created_at >= '
      "  p.expires_at - interval '${requestLifetime.inDays} days')";

  static Map<String, Object?> _endsSoonParameters(int days) {
    final now = DateTime.now().toUtc();
    return {
      'now': sqlTime(now),
      'until': sqlTime(now.add(Duration(days: days))),
    };
  }

  /// Takes back the "about to end" notice of the post [postId], inside the transaction that settled it or took it
  /// down: it no longer ends by itself.
  Future<void> withdrawExpiryWarning(
    Session session,
    Transaction tx,
    int postId,
  ) => _notifications.withdraw(
    session,
    tx,
    kinds: const {NotificationKind.request_expiring},
    subjectKind: NotificationSubjectKind.looking_for,
    subjectId: postId,
  );

  /// Locks the post [postId] for the rest of [tx]. A post that does not exist or is in another college reads
  /// "no longer on LCM"; another student's post is refused with [notOwner].
  Future<LookingForPost> _lockOwn(
    Session session,
    Transaction tx,
    Student owner,
    int postId, {
    required String notOwner,
  }) async {
    final post = await LookingForPost.db.findById(
      session,
      postId,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    if (post == null || post.collegeId != owner.collegeId) {
      throw RuleFailure.forbidden(noLongerOnLcm);
    }
    if (post.requesterId != owner.id) throw RuleFailure.forbidden(notOwner);
    return post;
  }

  // ---------------------------------------------------------------------------------------------------------
  // The form rules
  // ---------------------------------------------------------------------------------------------------------

  /// The draft after the form rules passed, checked in the form's order (BountyDraft.problems): the first wrong
  /// box is refused with invalid_input naming it, in the practice copy's words. The category must exist; whether
  /// it is still open is the caller's check (an edit may keep a retired one).
  Future<_CheckedDraft> _check(Session session, RequestDraft draft) async {
    final title = checkRequestText(
      'title',
      draft.title,
      missing: 'Say what you are looking for.',
      max: requestTitleMaxLength,
    );
    const pickCategory = 'Choose what kind of thing you are looking for.';
    final categoryId = draft.categoryId;
    if (categoryId == null) {
      throw RuleFailure.invalid('categoryId', pickCategory);
    }
    await SchemaExtras.ensure(session);
    final category = await Category.db.findById(session, categoryId);
    if (category == null) {
      throw RuleFailure.invalid('categoryId', pickCategory);
    }
    final details = checkRequestText(
      'details',
      draft.details,
      missing: 'Add the details: size, edition, when you need it.',
      max: requestDetailsMaxLength,
    );
    final budget = draft.budgetCents;
    if (budget == null) {
      throw RuleFailure.invalid(
        'budgetCents',
        r"Say the most you'd pay. $0 is fine if you hope for free.",
      );
    }
    if (budget < 0 || budget % 100 != 0) {
      throw RuleFailure.invalid(
        'budgetCents',
        'Write a whole number of dollars, like 40.',
      );
    }
    if (budget > requestBudgetMaxCents) {
      throw RuleFailure.invalid(
        'budgetCents',
        'Keep it under \$${requestBudgetMaxCents ~/ 100 + 1}.',
      );
    }
    return _CheckedDraft(
      title: title,
      category: category,
      details: details,
      budgetCents: budget,
    );
  }
}

/// One text box of the Looking For form, trimmed: it must say something, be at most [max] characters and hold no
/// phone number (BountyDraft.problems).
String checkRequestText(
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
      'Leave phone numbers out: students answer you through LCM messages.',
    );
  }
  return typed;
}

class _CheckedDraft {
  const _CheckedDraft({
    required this.title,
    required this.category,
    required this.details,
    required this.budgetCents,
  });

  final String title;
  final Category category;
  final String details;
  final int budgetCents;
}
