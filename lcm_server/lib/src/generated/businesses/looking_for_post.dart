/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;
import 'package:serverpod/serverpod.dart' as _is;
import '../businesses/looking_for_status.dart' as _ism5fxxf;

abstract class LookingForPost
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  LookingForPost._({
    this.id,
    required this.collegeId,
    required this.requesterId,
    required this.categoryId,
    required this.title,
    required this.details,
    this.budgetCents,
    _ism5fxxf.LookingForStatus? status,
    required this.expiresAt,
    this.settledClaimantId,
    this.settledRating,
    this.settledAt,
    DateTime? createdAt,
  }) : status = status ?? _ism5fxxf.LookingForStatus.open,
       createdAt = createdAt ?? DateTime.now();

  factory LookingForPost({
    int? id,
    required int collegeId,
    required int requesterId,
    required int categoryId,
    required String title,
    required String details,
    int? budgetCents,
    _ism5fxxf.LookingForStatus? status,
    required DateTime expiresAt,
    int? settledClaimantId,
    int? settledRating,
    DateTime? settledAt,
    DateTime? createdAt,
  }) = _LookingForPostImpl;

  factory LookingForPost.fromJson(Map<String, dynamic> jsonSerialization) {
    return LookingForPost(
      id: jsonSerialization['id'] as int?,
      collegeId: jsonSerialization['collegeId'] as int,
      requesterId: jsonSerialization['requesterId'] as int,
      categoryId: jsonSerialization['categoryId'] as int,
      title: jsonSerialization['title'] as String,
      details: jsonSerialization['details'] as String,
      budgetCents: jsonSerialization['budgetCents'] as int?,
      status: jsonSerialization['status'] == null
          ? null
          : _ism5fxxf.LookingForStatus.fromJson(
              (jsonSerialization['status'] as String),
            ),
      expiresAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['expiresAt'],
      ),
      settledClaimantId: jsonSerialization['settledClaimantId'] as int?,
      settledRating: jsonSerialization['settledRating'] as int?,
      settledAt: jsonSerialization['settledAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['settledAt']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = LookingForPostTable();

  static const db = LookingForPostRepository._();

  @override
  int? id;

  int collegeId;

  int requesterId;

  int categoryId;

  String title;

  String details;

  int? budgetCents;

  _ism5fxxf.LookingForStatus status;

  DateTime expiresAt;

  int? settledClaimantId;

  int? settledRating;

  DateTime? settledAt;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [LookingForPost]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  LookingForPost copyWith({
    int? id,
    int? collegeId,
    int? requesterId,
    int? categoryId,
    String? title,
    String? details,
    int? budgetCents,
    _ism5fxxf.LookingForStatus? status,
    DateTime? expiresAt,
    int? settledClaimantId,
    int? settledRating,
    DateTime? settledAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LookingForPost',
      if (id != null) 'id': id,
      'collegeId': collegeId,
      'requesterId': requesterId,
      'categoryId': categoryId,
      'title': title,
      'details': details,
      if (budgetCents != null) 'budgetCents': budgetCents,
      'status': status.toJson(),
      'expiresAt': expiresAt.toJson(),
      if (settledClaimantId != null) 'settledClaimantId': settledClaimantId,
      if (settledRating != null) 'settledRating': settledRating,
      if (settledAt != null) 'settledAt': settledAt?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static LookingForPostInclude include() {
    return LookingForPostInclude._();
  }

  static LookingForPostIncludeList includeList({
    _is.WhereExpressionBuilder<LookingForPostTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LookingForPostTable>? orderBy,
    _is.OrderByListBuilder<LookingForPostTable>? orderByList,
    LookingForPostInclude? include,
  }) {
    return LookingForPostIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LookingForPost.t),
      orderByList: orderByList?.call(LookingForPost.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _LookingForPostImpl extends LookingForPost {
  _LookingForPostImpl({
    int? id,
    required int collegeId,
    required int requesterId,
    required int categoryId,
    required String title,
    required String details,
    int? budgetCents,
    _ism5fxxf.LookingForStatus? status,
    required DateTime expiresAt,
    int? settledClaimantId,
    int? settledRating,
    DateTime? settledAt,
    DateTime? createdAt,
  }) : super._(
         id: id,
         collegeId: collegeId,
         requesterId: requesterId,
         categoryId: categoryId,
         title: title,
         details: details,
         budgetCents: budgetCents,
         status: status,
         expiresAt: expiresAt,
         settledClaimantId: settledClaimantId,
         settledRating: settledRating,
         settledAt: settledAt,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [LookingForPost]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  LookingForPost copyWith({
    Object? id = _Undefined,
    int? collegeId,
    int? requesterId,
    int? categoryId,
    String? title,
    String? details,
    Object? budgetCents = _Undefined,
    _ism5fxxf.LookingForStatus? status,
    DateTime? expiresAt,
    Object? settledClaimantId = _Undefined,
    Object? settledRating = _Undefined,
    DateTime? settledAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  }) {
    return LookingForPost(
      id: id is int? ? id : this.id,
      collegeId: collegeId ?? this.collegeId,
      requesterId: requesterId ?? this.requesterId,
      categoryId: categoryId ?? this.categoryId,
      title: title ?? this.title,
      details: details ?? this.details,
      budgetCents: budgetCents is int? ? budgetCents : this.budgetCents,
      status: status ?? this.status,
      expiresAt: expiresAt ?? this.expiresAt,
      settledClaimantId: settledClaimantId is int?
          ? settledClaimantId
          : this.settledClaimantId,
      settledRating: settledRating is int? ? settledRating : this.settledRating,
      settledAt: settledAt is _is.UndefinedSentinel
          ? this.settledAt
          : settledAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class LookingForPostUpdateTable extends _is.UpdateTable<LookingForPostTable> {
  LookingForPostUpdateTable(super.table);

  _is.ColumnValue<int, int> collegeId(int value) => _is.ColumnValue(
    table.collegeId,
    value,
  );

  _is.ColumnValue<int, int> requesterId(int value) => _is.ColumnValue(
    table.requesterId,
    value,
  );

  _is.ColumnValue<int, int> categoryId(int value) => _is.ColumnValue(
    table.categoryId,
    value,
  );

  _is.ColumnValue<String, String> title(String value) => _is.ColumnValue(
    table.title,
    value,
  );

  _is.ColumnValue<String, String> details(String value) => _is.ColumnValue(
    table.details,
    value,
  );

  _is.ColumnValue<int, int> budgetCents(int? value) => _is.ColumnValue(
    table.budgetCents,
    value,
  );

  _is.ColumnValue<_ism5fxxf.LookingForStatus, _ism5fxxf.LookingForStatus>
  status(_ism5fxxf.LookingForStatus value) => _is.ColumnValue(
    table.status,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> expiresAt(DateTime value) =>
      _is.ColumnValue(
        table.expiresAt,
        value,
      );

  _is.ColumnValue<int, int> settledClaimantId(int? value) => _is.ColumnValue(
    table.settledClaimantId,
    value,
  );

  _is.ColumnValue<int, int> settledRating(int? value) => _is.ColumnValue(
    table.settledRating,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> settledAt(DateTime? value) =>
      _is.ColumnValue(
        table.settledAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class LookingForPostTable extends _is.Table<int?> {
  LookingForPostTable({super.tableRelation})
    : super(tableName: 'looking_for_post') {
    updateTable = LookingForPostUpdateTable(this);
    collegeId = _is.ColumnInt(
      'college_id',
      this,
      fieldName: 'collegeId',
    );
    requesterId = _is.ColumnInt(
      'requester_id',
      this,
      fieldName: 'requesterId',
    );
    categoryId = _is.ColumnInt(
      'category_id',
      this,
      fieldName: 'categoryId',
    );
    title = _is.ColumnString(
      'title',
      this,
    );
    details = _is.ColumnString(
      'details',
      this,
    );
    budgetCents = _is.ColumnInt(
      'budget_cents',
      this,
      fieldName: 'budgetCents',
    );
    status = _is.ColumnEnum(
      'status',
      this,
      _is.EnumSerialization.byName,
      hasDefault: true,
    );
    expiresAt = _is.ColumnDateTime(
      'expires_at',
      this,
      fieldName: 'expiresAt',
    );
    settledClaimantId = _is.ColumnInt(
      'settled_claimant_id',
      this,
      fieldName: 'settledClaimantId',
    );
    settledRating = _is.ColumnInt(
      'settled_rating',
      this,
      fieldName: 'settledRating',
    );
    settledAt = _is.ColumnDateTime(
      'settled_at',
      this,
      fieldName: 'settledAt',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final LookingForPostUpdateTable updateTable;

  late final _is.ColumnInt collegeId;

  late final _is.ColumnInt requesterId;

  late final _is.ColumnInt categoryId;

  late final _is.ColumnString title;

  late final _is.ColumnString details;

  late final _is.ColumnInt budgetCents;

  late final _is.ColumnEnum<_ism5fxxf.LookingForStatus> status;

  late final _is.ColumnDateTime expiresAt;

  late final _is.ColumnInt settledClaimantId;

  late final _is.ColumnInt settledRating;

  late final _is.ColumnDateTime settledAt;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    collegeId,
    requesterId,
    categoryId,
    title,
    details,
    budgetCents,
    status,
    expiresAt,
    settledClaimantId,
    settledRating,
    settledAt,
    createdAt,
  ];
}

class LookingForPostInclude extends _is.IncludeObject {
  LookingForPostInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => LookingForPost.t;
}

class LookingForPostIncludeList extends _is.IncludeList {
  LookingForPostIncludeList._({
    _is.WhereExpressionBuilder<LookingForPostTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(LookingForPost.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => LookingForPost.t;
}

class LookingForPostRepository {
  const LookingForPostRepository._();

  /// Returns a list of [LookingForPost]s matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// ```dart
  /// var persons = await Persons.db.find(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// );
  /// ```
  Future<List<LookingForPost>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LookingForPostTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LookingForPostTable>? orderBy,
    _is.OrderByListBuilder<LookingForPostTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<LookingForPost>(
      where: where?.call(LookingForPost.t),
      orderBy: orderBy?.call(LookingForPost.t),
      orderByList: orderByList?.call(LookingForPost.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [LookingForPost]s matching the given query parameters every time the
  /// source tables are modified.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// Use [throttle] to specify the minimum interval between queries. It can
  /// also be set to `null`, in which case the stream will only be throttled
  /// when its subscription is paused.
  ///
  /// Source tables are collected from the queried table, [where], [orderBy],
  /// [orderByList], and the [include] graph. [alsoTriggerOnTables] is added
  /// to that set. Pass [Table] instances such as `LookingForPost.t`.
  ///
  /// Raw [Expression] SQL is not inspected. Tables referenced only in raw
  /// SQL must be passed via [alsoTriggerOnTables].
  ///
  /// The stream always reads committed state and never joins an ambient
  /// [Transaction]. Emissions for a write fire after that write commits.
  ///
  /// Currently only supported on SQLite. Calling this method on PostgreSQL
  /// throws an [UnsupportedError].
  ///
  /// ```dart
  /// var subscription = Persons.db.watch(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// ).listen((persons) {
  ///   // Handle the latest matching rows.
  /// });
  /// ```
  _ida.Stream<List<LookingForPost>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LookingForPostTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LookingForPostTable>? orderBy,
    _is.OrderByListBuilder<LookingForPostTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<LookingForPost>(
      where: where?.call(LookingForPost.t),
      orderBy: orderBy?.call(LookingForPost.t),
      orderByList: orderByList?.call(LookingForPost.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [LookingForPost] matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// [offset] defines how many items to skip, after which the next one will be picked.
  ///
  /// ```dart
  /// var youngestPerson = await Persons.db.findFirstRow(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.age,
  /// );
  /// ```
  Future<LookingForPost?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LookingForPostTable>? where,
    int? offset,
    _is.OrderByBuilder<LookingForPostTable>? orderBy,
    _is.OrderByListBuilder<LookingForPostTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<LookingForPost>(
      where: where?.call(LookingForPost.t),
      orderBy: orderBy?.call(LookingForPost.t),
      orderByList: orderByList?.call(LookingForPost.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [LookingForPost] by its [id] or null if no such row exists.
  Future<LookingForPost?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<LookingForPost>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [LookingForPost]s in the list and returns the inserted rows.
  ///
  /// The returned [LookingForPost]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  ///
  /// If [noReturn] is set to `true`, the inserted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LookingForPost>> insert(
    _is.DatabaseSession session,
    List<LookingForPost> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<LookingForPost>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [LookingForPost] and returns the inserted row.
  ///
  /// The returned [LookingForPost] will have its `id` field set.
  Future<LookingForPost> insertRow(
    _is.DatabaseSession session,
    LookingForPost row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<LookingForPost>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [LookingForPost]s in the list and returns the resulting rows.
  ///
  /// If a row conflicts on the given [conflictColumns], the existing row is
  /// updated with the new values. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies to rows matching the
  /// given expression. Conflicting rows that don't match are skipped and not
  /// returned, so the resulting list may be shorter than [rows].
  ///
  /// The returned [LookingForPost]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LookingForPost>> upsert(
    _is.DatabaseSession session,
    List<LookingForPost> rows, {
    required _is.ColumnSelections<LookingForPostTable> conflictColumns,
    _is.ColumnSelections<LookingForPostTable>? updateColumns,
    _is.WhereExpressionBuilder<LookingForPostTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<LookingForPost>(
      rows,
      conflictColumns: conflictColumns(LookingForPost.t),
      updateColumns: updateColumns?.call(LookingForPost.t),
      updateWhere: updateWhere?.call(LookingForPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [LookingForPost] and returns the resulting row.
  ///
  /// If the row conflicts on the given [conflictColumns], the existing row is
  /// updated. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies when the existing
  /// row matches the expression. Returns `null` if no row was affected — for
  /// example when [updateWhere] does not match the conflicting row.
  ///
  /// The returned [LookingForPost] will have its `id` field set.
  Future<LookingForPost?> upsertRow(
    _is.DatabaseSession session,
    LookingForPost row, {
    required _is.ColumnSelections<LookingForPostTable> conflictColumns,
    _is.ColumnSelections<LookingForPostTable>? updateColumns,
    _is.WhereExpressionBuilder<LookingForPostTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<LookingForPost>(
      row,
      conflictColumns: conflictColumns(LookingForPost.t),
      updateColumns: updateColumns?.call(LookingForPost.t),
      updateWhere: updateWhere?.call(LookingForPost.t),
      transaction: transaction,
    );
  }

  /// Updates all [LookingForPost]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LookingForPost>> update(
    _is.DatabaseSession session,
    List<LookingForPost> rows, {
    _is.ColumnSelections<LookingForPostTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<LookingForPost>(
      rows,
      columns: columns?.call(LookingForPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [LookingForPost]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<LookingForPost> updateRow(
    _is.DatabaseSession session,
    LookingForPost row, {
    _is.ColumnSelections<LookingForPostTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<LookingForPost>(
      row,
      columns: columns?.call(LookingForPost.t),
      transaction: transaction,
    );
  }

  /// Updates a single [LookingForPost] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<LookingForPost?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<LookingForPostUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<LookingForPost>(
      id,
      columnValues: columnValues(LookingForPost.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [LookingForPost]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LookingForPost>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<LookingForPostUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<LookingForPostTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LookingForPostTable>? orderBy,
    _is.OrderByListBuilder<LookingForPostTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<LookingForPost>(
      columnValues: columnValues(LookingForPost.t.updateTable),
      where: where(LookingForPost.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LookingForPost.t),
      orderByList: orderByList?.call(LookingForPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [LookingForPost]s in the list and returns the deleted rows.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LookingForPost>> delete(
    _is.DatabaseSession session,
    List<LookingForPost> rows, {
    _is.OrderByBuilder<LookingForPostTable>? orderBy,
    _is.OrderByListBuilder<LookingForPostTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<LookingForPost>(
      rows,
      orderBy: orderBy?.call(LookingForPost.t),
      orderByList: orderByList?.call(LookingForPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [LookingForPost].
  Future<LookingForPost> deleteRow(
    _is.DatabaseSession session,
    LookingForPost row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<LookingForPost>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LookingForPost>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<LookingForPostTable> where,
    _is.OrderByBuilder<LookingForPostTable>? orderBy,
    _is.OrderByListBuilder<LookingForPostTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<LookingForPost>(
      where: where(LookingForPost.t),
      orderBy: orderBy?.call(LookingForPost.t),
      orderByList: orderByList?.call(LookingForPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LookingForPostTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<LookingForPost>(
      where: where?.call(LookingForPost.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [LookingForPost] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<LookingForPostTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<LookingForPost>(
      where: where(LookingForPost.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
