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
import '../agents/bid_request_status.dart' as _ir7mu91p;

abstract class BidRequest
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  BidRequest._({
    this.id,
    required this.studentId,
    required this.agentConnectionId,
    required this.auctionId,
    required this.amountCents,
    _ir7mu91p.BidRequestStatus? status,
    required this.expiresAt,
    this.decidedAt,
    this.outcomeReason,
    this.bidId,
    DateTime? createdAt,
  }) : status = status ?? _ir7mu91p.BidRequestStatus.pending,
       createdAt = createdAt ?? DateTime.now();

  factory BidRequest({
    int? id,
    required int studentId,
    required int agentConnectionId,
    required int auctionId,
    required int amountCents,
    _ir7mu91p.BidRequestStatus? status,
    required DateTime expiresAt,
    DateTime? decidedAt,
    String? outcomeReason,
    int? bidId,
    DateTime? createdAt,
  }) = _BidRequestImpl;

  factory BidRequest.fromJson(Map<String, dynamic> jsonSerialization) {
    return BidRequest(
      id: jsonSerialization['id'] as int?,
      studentId: jsonSerialization['studentId'] as int,
      agentConnectionId: jsonSerialization['agentConnectionId'] as int,
      auctionId: jsonSerialization['auctionId'] as int,
      amountCents: jsonSerialization['amountCents'] as int,
      status: jsonSerialization['status'] == null
          ? null
          : _ir7mu91p.BidRequestStatus.fromJson(
              (jsonSerialization['status'] as String),
            ),
      expiresAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['expiresAt'],
      ),
      decidedAt: jsonSerialization['decidedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['decidedAt']),
      outcomeReason: jsonSerialization['outcomeReason'] as String?,
      bidId: jsonSerialization['bidId'] as int?,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = BidRequestTable();

  static const db = BidRequestRepository._();

  @override
  int? id;

  int studentId;

  int agentConnectionId;

  int auctionId;

  int amountCents;

  _ir7mu91p.BidRequestStatus status;

  DateTime expiresAt;

  DateTime? decidedAt;

  String? outcomeReason;

  int? bidId;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [BidRequest]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  BidRequest copyWith({
    int? id,
    int? studentId,
    int? agentConnectionId,
    int? auctionId,
    int? amountCents,
    _ir7mu91p.BidRequestStatus? status,
    DateTime? expiresAt,
    DateTime? decidedAt = const _is.$UndefinedDateTime(),
    String? outcomeReason,
    int? bidId,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'BidRequest',
      if (id != null) 'id': id,
      'studentId': studentId,
      'agentConnectionId': agentConnectionId,
      'auctionId': auctionId,
      'amountCents': amountCents,
      'status': status.toJson(),
      'expiresAt': expiresAt.toJson(),
      if (decidedAt != null) 'decidedAt': decidedAt?.toJson(),
      if (outcomeReason != null) 'outcomeReason': outcomeReason,
      if (bidId != null) 'bidId': bidId,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static BidRequestInclude include() {
    return BidRequestInclude._();
  }

  static BidRequestIncludeList includeList({
    _is.WhereExpressionBuilder<BidRequestTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<BidRequestTable>? orderBy,
    _is.OrderByListBuilder<BidRequestTable>? orderByList,
    BidRequestInclude? include,
  }) {
    return BidRequestIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(BidRequest.t),
      orderByList: orderByList?.call(BidRequest.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _BidRequestImpl extends BidRequest {
  _BidRequestImpl({
    int? id,
    required int studentId,
    required int agentConnectionId,
    required int auctionId,
    required int amountCents,
    _ir7mu91p.BidRequestStatus? status,
    required DateTime expiresAt,
    DateTime? decidedAt,
    String? outcomeReason,
    int? bidId,
    DateTime? createdAt,
  }) : super._(
         id: id,
         studentId: studentId,
         agentConnectionId: agentConnectionId,
         auctionId: auctionId,
         amountCents: amountCents,
         status: status,
         expiresAt: expiresAt,
         decidedAt: decidedAt,
         outcomeReason: outcomeReason,
         bidId: bidId,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [BidRequest]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  BidRequest copyWith({
    Object? id = _Undefined,
    int? studentId,
    int? agentConnectionId,
    int? auctionId,
    int? amountCents,
    _ir7mu91p.BidRequestStatus? status,
    DateTime? expiresAt,
    DateTime? decidedAt = const _is.$UndefinedDateTime(),
    Object? outcomeReason = _Undefined,
    Object? bidId = _Undefined,
    DateTime? createdAt,
  }) {
    return BidRequest(
      id: id is int? ? id : this.id,
      studentId: studentId ?? this.studentId,
      agentConnectionId: agentConnectionId ?? this.agentConnectionId,
      auctionId: auctionId ?? this.auctionId,
      amountCents: amountCents ?? this.amountCents,
      status: status ?? this.status,
      expiresAt: expiresAt ?? this.expiresAt,
      decidedAt: decidedAt is _is.UndefinedSentinel
          ? this.decidedAt
          : decidedAt,
      outcomeReason: outcomeReason is String?
          ? outcomeReason
          : this.outcomeReason,
      bidId: bidId is int? ? bidId : this.bidId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class BidRequestUpdateTable extends _is.UpdateTable<BidRequestTable> {
  BidRequestUpdateTable(super.table);

  _is.ColumnValue<int, int> studentId(int value) => _is.ColumnValue(
    table.studentId,
    value,
  );

  _is.ColumnValue<int, int> agentConnectionId(int value) => _is.ColumnValue(
    table.agentConnectionId,
    value,
  );

  _is.ColumnValue<int, int> auctionId(int value) => _is.ColumnValue(
    table.auctionId,
    value,
  );

  _is.ColumnValue<int, int> amountCents(int value) => _is.ColumnValue(
    table.amountCents,
    value,
  );

  _is.ColumnValue<_ir7mu91p.BidRequestStatus, _ir7mu91p.BidRequestStatus>
  status(_ir7mu91p.BidRequestStatus value) => _is.ColumnValue(
    table.status,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> expiresAt(DateTime value) =>
      _is.ColumnValue(
        table.expiresAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> decidedAt(DateTime? value) =>
      _is.ColumnValue(
        table.decidedAt,
        value,
      );

  _is.ColumnValue<String, String> outcomeReason(String? value) =>
      _is.ColumnValue(
        table.outcomeReason,
        value,
      );

  _is.ColumnValue<int, int> bidId(int? value) => _is.ColumnValue(
    table.bidId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class BidRequestTable extends _is.Table<int?> {
  BidRequestTable({super.tableRelation}) : super(tableName: 'bid_request') {
    updateTable = BidRequestUpdateTable(this);
    studentId = _is.ColumnInt(
      'student_id',
      this,
      fieldName: 'studentId',
    );
    agentConnectionId = _is.ColumnInt(
      'agent_connection_id',
      this,
      fieldName: 'agentConnectionId',
    );
    auctionId = _is.ColumnInt(
      'auction_id',
      this,
      fieldName: 'auctionId',
    );
    amountCents = _is.ColumnInt(
      'amount_cents',
      this,
      fieldName: 'amountCents',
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
    decidedAt = _is.ColumnDateTime(
      'decided_at',
      this,
      fieldName: 'decidedAt',
    );
    outcomeReason = _is.ColumnString(
      'outcome_reason',
      this,
      fieldName: 'outcomeReason',
    );
    bidId = _is.ColumnInt(
      'bid_id',
      this,
      fieldName: 'bidId',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final BidRequestUpdateTable updateTable;

  late final _is.ColumnInt studentId;

  late final _is.ColumnInt agentConnectionId;

  late final _is.ColumnInt auctionId;

  late final _is.ColumnInt amountCents;

  late final _is.ColumnEnum<_ir7mu91p.BidRequestStatus> status;

  late final _is.ColumnDateTime expiresAt;

  late final _is.ColumnDateTime decidedAt;

  late final _is.ColumnString outcomeReason;

  late final _is.ColumnInt bidId;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    studentId,
    agentConnectionId,
    auctionId,
    amountCents,
    status,
    expiresAt,
    decidedAt,
    outcomeReason,
    bidId,
    createdAt,
  ];
}

class BidRequestInclude extends _is.IncludeObject {
  BidRequestInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => BidRequest.t;
}

class BidRequestIncludeList extends _is.IncludeList {
  BidRequestIncludeList._({
    _is.WhereExpressionBuilder<BidRequestTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(BidRequest.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => BidRequest.t;
}

class BidRequestRepository {
  const BidRequestRepository._();

  /// Returns a list of [BidRequest]s matching the given query parameters.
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
  Future<List<BidRequest>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<BidRequestTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<BidRequestTable>? orderBy,
    _is.OrderByListBuilder<BidRequestTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<BidRequest>(
      where: where?.call(BidRequest.t),
      orderBy: orderBy?.call(BidRequest.t),
      orderByList: orderByList?.call(BidRequest.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [BidRequest]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `BidRequest.t`.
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
  _ida.Stream<List<BidRequest>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<BidRequestTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<BidRequestTable>? orderBy,
    _is.OrderByListBuilder<BidRequestTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<BidRequest>(
      where: where?.call(BidRequest.t),
      orderBy: orderBy?.call(BidRequest.t),
      orderByList: orderByList?.call(BidRequest.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [BidRequest] matching the given query parameters.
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
  Future<BidRequest?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<BidRequestTable>? where,
    int? offset,
    _is.OrderByBuilder<BidRequestTable>? orderBy,
    _is.OrderByListBuilder<BidRequestTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<BidRequest>(
      where: where?.call(BidRequest.t),
      orderBy: orderBy?.call(BidRequest.t),
      orderByList: orderByList?.call(BidRequest.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [BidRequest] by its [id] or null if no such row exists.
  Future<BidRequest?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<BidRequest>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [BidRequest]s in the list and returns the inserted rows.
  ///
  /// The returned [BidRequest]s will have their `id` fields set.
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
  Future<List<BidRequest>> insert(
    _is.DatabaseSession session,
    List<BidRequest> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<BidRequest>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [BidRequest] and returns the inserted row.
  ///
  /// The returned [BidRequest] will have its `id` field set.
  Future<BidRequest> insertRow(
    _is.DatabaseSession session,
    BidRequest row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<BidRequest>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [BidRequest]s in the list and returns the resulting rows.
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
  /// The returned [BidRequest]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<BidRequest>> upsert(
    _is.DatabaseSession session,
    List<BidRequest> rows, {
    required _is.ColumnSelections<BidRequestTable> conflictColumns,
    _is.ColumnSelections<BidRequestTable>? updateColumns,
    _is.WhereExpressionBuilder<BidRequestTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<BidRequest>(
      rows,
      conflictColumns: conflictColumns(BidRequest.t),
      updateColumns: updateColumns?.call(BidRequest.t),
      updateWhere: updateWhere?.call(BidRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [BidRequest] and returns the resulting row.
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
  /// The returned [BidRequest] will have its `id` field set.
  Future<BidRequest?> upsertRow(
    _is.DatabaseSession session,
    BidRequest row, {
    required _is.ColumnSelections<BidRequestTable> conflictColumns,
    _is.ColumnSelections<BidRequestTable>? updateColumns,
    _is.WhereExpressionBuilder<BidRequestTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<BidRequest>(
      row,
      conflictColumns: conflictColumns(BidRequest.t),
      updateColumns: updateColumns?.call(BidRequest.t),
      updateWhere: updateWhere?.call(BidRequest.t),
      transaction: transaction,
    );
  }

  /// Updates all [BidRequest]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<BidRequest>> update(
    _is.DatabaseSession session,
    List<BidRequest> rows, {
    _is.ColumnSelections<BidRequestTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<BidRequest>(
      rows,
      columns: columns?.call(BidRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [BidRequest]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<BidRequest> updateRow(
    _is.DatabaseSession session,
    BidRequest row, {
    _is.ColumnSelections<BidRequestTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<BidRequest>(
      row,
      columns: columns?.call(BidRequest.t),
      transaction: transaction,
    );
  }

  /// Updates a single [BidRequest] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<BidRequest?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<BidRequestUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<BidRequest>(
      id,
      columnValues: columnValues(BidRequest.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [BidRequest]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<BidRequest>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<BidRequestUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<BidRequestTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<BidRequestTable>? orderBy,
    _is.OrderByListBuilder<BidRequestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<BidRequest>(
      columnValues: columnValues(BidRequest.t.updateTable),
      where: where(BidRequest.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(BidRequest.t),
      orderByList: orderByList?.call(BidRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [BidRequest]s in the list and returns the deleted rows.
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
  Future<List<BidRequest>> delete(
    _is.DatabaseSession session,
    List<BidRequest> rows, {
    _is.OrderByBuilder<BidRequestTable>? orderBy,
    _is.OrderByListBuilder<BidRequestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<BidRequest>(
      rows,
      orderBy: orderBy?.call(BidRequest.t),
      orderByList: orderByList?.call(BidRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [BidRequest].
  Future<BidRequest> deleteRow(
    _is.DatabaseSession session,
    BidRequest row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<BidRequest>(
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
  Future<List<BidRequest>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<BidRequestTable> where,
    _is.OrderByBuilder<BidRequestTable>? orderBy,
    _is.OrderByListBuilder<BidRequestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<BidRequest>(
      where: where(BidRequest.t),
      orderBy: orderBy?.call(BidRequest.t),
      orderByList: orderByList?.call(BidRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<BidRequestTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<BidRequest>(
      where: where?.call(BidRequest.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [BidRequest] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<BidRequestTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<BidRequest>(
      where: where(BidRequest.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
