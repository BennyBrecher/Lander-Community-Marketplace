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

abstract class AuctionBidGrant
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  AuctionBidGrant._({
    this.id,
    required this.studentId,
    required this.agentConnectionId,
    required this.auctionId,
    required this.maxAmountCents,
    required this.expiresAt,
    this.revokedAt,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory AuctionBidGrant({
    int? id,
    required int studentId,
    required int agentConnectionId,
    required int auctionId,
    required int maxAmountCents,
    required DateTime expiresAt,
    DateTime? revokedAt,
    DateTime? createdAt,
  }) = _AuctionBidGrantImpl;

  factory AuctionBidGrant.fromJson(Map<String, dynamic> jsonSerialization) {
    return AuctionBidGrant(
      id: jsonSerialization['id'] as int?,
      studentId: jsonSerialization['studentId'] as int,
      agentConnectionId: jsonSerialization['agentConnectionId'] as int,
      auctionId: jsonSerialization['auctionId'] as int,
      maxAmountCents: jsonSerialization['maxAmountCents'] as int,
      expiresAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['expiresAt'],
      ),
      revokedAt: jsonSerialization['revokedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['revokedAt']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = AuctionBidGrantTable();

  static const db = AuctionBidGrantRepository._();

  @override
  int? id;

  int studentId;

  int agentConnectionId;

  int auctionId;

  int maxAmountCents;

  DateTime expiresAt;

  DateTime? revokedAt;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [AuctionBidGrant]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AuctionBidGrant copyWith({
    int? id,
    int? studentId,
    int? agentConnectionId,
    int? auctionId,
    int? maxAmountCents,
    DateTime? expiresAt,
    DateTime? revokedAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AuctionBidGrant',
      if (id != null) 'id': id,
      'studentId': studentId,
      'agentConnectionId': agentConnectionId,
      'auctionId': auctionId,
      'maxAmountCents': maxAmountCents,
      'expiresAt': expiresAt.toJson(),
      if (revokedAt != null) 'revokedAt': revokedAt?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static AuctionBidGrantInclude include() {
    return AuctionBidGrantInclude._();
  }

  static AuctionBidGrantIncludeList includeList({
    _is.WhereExpressionBuilder<AuctionBidGrantTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AuctionBidGrantTable>? orderBy,
    _is.OrderByListBuilder<AuctionBidGrantTable>? orderByList,
    AuctionBidGrantInclude? include,
  }) {
    return AuctionBidGrantIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AuctionBidGrant.t),
      orderByList: orderByList?.call(AuctionBidGrant.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AuctionBidGrantImpl extends AuctionBidGrant {
  _AuctionBidGrantImpl({
    int? id,
    required int studentId,
    required int agentConnectionId,
    required int auctionId,
    required int maxAmountCents,
    required DateTime expiresAt,
    DateTime? revokedAt,
    DateTime? createdAt,
  }) : super._(
         id: id,
         studentId: studentId,
         agentConnectionId: agentConnectionId,
         auctionId: auctionId,
         maxAmountCents: maxAmountCents,
         expiresAt: expiresAt,
         revokedAt: revokedAt,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [AuctionBidGrant]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AuctionBidGrant copyWith({
    Object? id = _Undefined,
    int? studentId,
    int? agentConnectionId,
    int? auctionId,
    int? maxAmountCents,
    DateTime? expiresAt,
    DateTime? revokedAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  }) {
    return AuctionBidGrant(
      id: id is int? ? id : this.id,
      studentId: studentId ?? this.studentId,
      agentConnectionId: agentConnectionId ?? this.agentConnectionId,
      auctionId: auctionId ?? this.auctionId,
      maxAmountCents: maxAmountCents ?? this.maxAmountCents,
      expiresAt: expiresAt ?? this.expiresAt,
      revokedAt: revokedAt is _is.UndefinedSentinel
          ? this.revokedAt
          : revokedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class AuctionBidGrantUpdateTable extends _is.UpdateTable<AuctionBidGrantTable> {
  AuctionBidGrantUpdateTable(super.table);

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

  _is.ColumnValue<int, int> maxAmountCents(int value) => _is.ColumnValue(
    table.maxAmountCents,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> expiresAt(DateTime value) =>
      _is.ColumnValue(
        table.expiresAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> revokedAt(DateTime? value) =>
      _is.ColumnValue(
        table.revokedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class AuctionBidGrantTable extends _is.Table<int?> {
  AuctionBidGrantTable({super.tableRelation})
    : super(tableName: 'auction_bid_grant') {
    updateTable = AuctionBidGrantUpdateTable(this);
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
    maxAmountCents = _is.ColumnInt(
      'max_amount_cents',
      this,
      fieldName: 'maxAmountCents',
    );
    expiresAt = _is.ColumnDateTime(
      'expires_at',
      this,
      fieldName: 'expiresAt',
    );
    revokedAt = _is.ColumnDateTime(
      'revoked_at',
      this,
      fieldName: 'revokedAt',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final AuctionBidGrantUpdateTable updateTable;

  late final _is.ColumnInt studentId;

  late final _is.ColumnInt agentConnectionId;

  late final _is.ColumnInt auctionId;

  late final _is.ColumnInt maxAmountCents;

  late final _is.ColumnDateTime expiresAt;

  late final _is.ColumnDateTime revokedAt;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    studentId,
    agentConnectionId,
    auctionId,
    maxAmountCents,
    expiresAt,
    revokedAt,
    createdAt,
  ];
}

class AuctionBidGrantInclude extends _is.IncludeObject {
  AuctionBidGrantInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => AuctionBidGrant.t;
}

class AuctionBidGrantIncludeList extends _is.IncludeList {
  AuctionBidGrantIncludeList._({
    _is.WhereExpressionBuilder<AuctionBidGrantTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(AuctionBidGrant.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => AuctionBidGrant.t;
}

class AuctionBidGrantRepository {
  const AuctionBidGrantRepository._();

  /// Returns a list of [AuctionBidGrant]s matching the given query parameters.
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
  Future<List<AuctionBidGrant>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AuctionBidGrantTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AuctionBidGrantTable>? orderBy,
    _is.OrderByListBuilder<AuctionBidGrantTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<AuctionBidGrant>(
      where: where?.call(AuctionBidGrant.t),
      orderBy: orderBy?.call(AuctionBidGrant.t),
      orderByList: orderByList?.call(AuctionBidGrant.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [AuctionBidGrant]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `AuctionBidGrant.t`.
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
  _ida.Stream<List<AuctionBidGrant>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AuctionBidGrantTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AuctionBidGrantTable>? orderBy,
    _is.OrderByListBuilder<AuctionBidGrantTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<AuctionBidGrant>(
      where: where?.call(AuctionBidGrant.t),
      orderBy: orderBy?.call(AuctionBidGrant.t),
      orderByList: orderByList?.call(AuctionBidGrant.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [AuctionBidGrant] matching the given query parameters.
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
  Future<AuctionBidGrant?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AuctionBidGrantTable>? where,
    int? offset,
    _is.OrderByBuilder<AuctionBidGrantTable>? orderBy,
    _is.OrderByListBuilder<AuctionBidGrantTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<AuctionBidGrant>(
      where: where?.call(AuctionBidGrant.t),
      orderBy: orderBy?.call(AuctionBidGrant.t),
      orderByList: orderByList?.call(AuctionBidGrant.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [AuctionBidGrant] by its [id] or null if no such row exists.
  Future<AuctionBidGrant?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<AuctionBidGrant>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [AuctionBidGrant]s in the list and returns the inserted rows.
  ///
  /// The returned [AuctionBidGrant]s will have their `id` fields set.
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
  Future<List<AuctionBidGrant>> insert(
    _is.DatabaseSession session,
    List<AuctionBidGrant> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<AuctionBidGrant>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [AuctionBidGrant] and returns the inserted row.
  ///
  /// The returned [AuctionBidGrant] will have its `id` field set.
  Future<AuctionBidGrant> insertRow(
    _is.DatabaseSession session,
    AuctionBidGrant row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<AuctionBidGrant>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [AuctionBidGrant]s in the list and returns the resulting rows.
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
  /// The returned [AuctionBidGrant]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AuctionBidGrant>> upsert(
    _is.DatabaseSession session,
    List<AuctionBidGrant> rows, {
    required _is.ColumnSelections<AuctionBidGrantTable> conflictColumns,
    _is.ColumnSelections<AuctionBidGrantTable>? updateColumns,
    _is.WhereExpressionBuilder<AuctionBidGrantTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<AuctionBidGrant>(
      rows,
      conflictColumns: conflictColumns(AuctionBidGrant.t),
      updateColumns: updateColumns?.call(AuctionBidGrant.t),
      updateWhere: updateWhere?.call(AuctionBidGrant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [AuctionBidGrant] and returns the resulting row.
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
  /// The returned [AuctionBidGrant] will have its `id` field set.
  Future<AuctionBidGrant?> upsertRow(
    _is.DatabaseSession session,
    AuctionBidGrant row, {
    required _is.ColumnSelections<AuctionBidGrantTable> conflictColumns,
    _is.ColumnSelections<AuctionBidGrantTable>? updateColumns,
    _is.WhereExpressionBuilder<AuctionBidGrantTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<AuctionBidGrant>(
      row,
      conflictColumns: conflictColumns(AuctionBidGrant.t),
      updateColumns: updateColumns?.call(AuctionBidGrant.t),
      updateWhere: updateWhere?.call(AuctionBidGrant.t),
      transaction: transaction,
    );
  }

  /// Updates all [AuctionBidGrant]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AuctionBidGrant>> update(
    _is.DatabaseSession session,
    List<AuctionBidGrant> rows, {
    _is.ColumnSelections<AuctionBidGrantTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<AuctionBidGrant>(
      rows,
      columns: columns?.call(AuctionBidGrant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [AuctionBidGrant]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<AuctionBidGrant> updateRow(
    _is.DatabaseSession session,
    AuctionBidGrant row, {
    _is.ColumnSelections<AuctionBidGrantTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<AuctionBidGrant>(
      row,
      columns: columns?.call(AuctionBidGrant.t),
      transaction: transaction,
    );
  }

  /// Updates a single [AuctionBidGrant] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<AuctionBidGrant?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<AuctionBidGrantUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<AuctionBidGrant>(
      id,
      columnValues: columnValues(AuctionBidGrant.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [AuctionBidGrant]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AuctionBidGrant>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<AuctionBidGrantUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<AuctionBidGrantTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AuctionBidGrantTable>? orderBy,
    _is.OrderByListBuilder<AuctionBidGrantTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<AuctionBidGrant>(
      columnValues: columnValues(AuctionBidGrant.t.updateTable),
      where: where(AuctionBidGrant.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AuctionBidGrant.t),
      orderByList: orderByList?.call(AuctionBidGrant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [AuctionBidGrant]s in the list and returns the deleted rows.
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
  Future<List<AuctionBidGrant>> delete(
    _is.DatabaseSession session,
    List<AuctionBidGrant> rows, {
    _is.OrderByBuilder<AuctionBidGrantTable>? orderBy,
    _is.OrderByListBuilder<AuctionBidGrantTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<AuctionBidGrant>(
      rows,
      orderBy: orderBy?.call(AuctionBidGrant.t),
      orderByList: orderByList?.call(AuctionBidGrant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [AuctionBidGrant].
  Future<AuctionBidGrant> deleteRow(
    _is.DatabaseSession session,
    AuctionBidGrant row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<AuctionBidGrant>(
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
  Future<List<AuctionBidGrant>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AuctionBidGrantTable> where,
    _is.OrderByBuilder<AuctionBidGrantTable>? orderBy,
    _is.OrderByListBuilder<AuctionBidGrantTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<AuctionBidGrant>(
      where: where(AuctionBidGrant.t),
      orderBy: orderBy?.call(AuctionBidGrant.t),
      orderByList: orderByList?.call(AuctionBidGrant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AuctionBidGrantTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<AuctionBidGrant>(
      where: where?.call(AuctionBidGrant.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [AuctionBidGrant] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AuctionBidGrantTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<AuctionBidGrant>(
      where: where(AuctionBidGrant.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
