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

abstract class PushSubscription
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  PushSubscription._({
    this.id,
    required this.studentId,
    required this.endpoint,
    required this.p256dhKey,
    required this.authKey,
    this.lastSuccessAt,
    int? failureCount,
    this.revokedAt,
    DateTime? createdAt,
  }) : failureCount = failureCount ?? 0,
       createdAt = createdAt ?? DateTime.now();

  factory PushSubscription({
    int? id,
    required int studentId,
    required String endpoint,
    required String p256dhKey,
    required String authKey,
    DateTime? lastSuccessAt,
    int? failureCount,
    DateTime? revokedAt,
    DateTime? createdAt,
  }) = _PushSubscriptionImpl;

  factory PushSubscription.fromJson(Map<String, dynamic> jsonSerialization) {
    return PushSubscription(
      id: jsonSerialization['id'] as int?,
      studentId: jsonSerialization['studentId'] as int,
      endpoint: jsonSerialization['endpoint'] as String,
      p256dhKey: jsonSerialization['p256dhKey'] as String,
      authKey: jsonSerialization['authKey'] as String,
      lastSuccessAt: jsonSerialization['lastSuccessAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['lastSuccessAt'],
            ),
      failureCount: jsonSerialization['failureCount'] as int?,
      revokedAt: jsonSerialization['revokedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['revokedAt']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = PushSubscriptionTable();

  static const db = PushSubscriptionRepository._();

  @override
  int? id;

  int studentId;

  String endpoint;

  String p256dhKey;

  String authKey;

  DateTime? lastSuccessAt;

  int failureCount;

  DateTime? revokedAt;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [PushSubscription]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  PushSubscription copyWith({
    int? id,
    int? studentId,
    String? endpoint,
    String? p256dhKey,
    String? authKey,
    DateTime? lastSuccessAt = const _is.$UndefinedDateTime(),
    int? failureCount,
    DateTime? revokedAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PushSubscription',
      if (id != null) 'id': id,
      'studentId': studentId,
      'endpoint': endpoint,
      'p256dhKey': p256dhKey,
      'authKey': authKey,
      if (lastSuccessAt != null) 'lastSuccessAt': lastSuccessAt?.toJson(),
      'failureCount': failureCount,
      if (revokedAt != null) 'revokedAt': revokedAt?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static PushSubscriptionInclude include() {
    return PushSubscriptionInclude._();
  }

  static PushSubscriptionIncludeList includeList({
    _is.WhereExpressionBuilder<PushSubscriptionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PushSubscriptionTable>? orderBy,
    _is.OrderByListBuilder<PushSubscriptionTable>? orderByList,
    PushSubscriptionInclude? include,
  }) {
    return PushSubscriptionIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PushSubscription.t),
      orderByList: orderByList?.call(PushSubscription.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PushSubscriptionImpl extends PushSubscription {
  _PushSubscriptionImpl({
    int? id,
    required int studentId,
    required String endpoint,
    required String p256dhKey,
    required String authKey,
    DateTime? lastSuccessAt,
    int? failureCount,
    DateTime? revokedAt,
    DateTime? createdAt,
  }) : super._(
         id: id,
         studentId: studentId,
         endpoint: endpoint,
         p256dhKey: p256dhKey,
         authKey: authKey,
         lastSuccessAt: lastSuccessAt,
         failureCount: failureCount,
         revokedAt: revokedAt,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [PushSubscription]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  PushSubscription copyWith({
    Object? id = _Undefined,
    int? studentId,
    String? endpoint,
    String? p256dhKey,
    String? authKey,
    DateTime? lastSuccessAt = const _is.$UndefinedDateTime(),
    int? failureCount,
    DateTime? revokedAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  }) {
    return PushSubscription(
      id: id is int? ? id : this.id,
      studentId: studentId ?? this.studentId,
      endpoint: endpoint ?? this.endpoint,
      p256dhKey: p256dhKey ?? this.p256dhKey,
      authKey: authKey ?? this.authKey,
      lastSuccessAt: lastSuccessAt is _is.UndefinedSentinel
          ? this.lastSuccessAt
          : lastSuccessAt,
      failureCount: failureCount ?? this.failureCount,
      revokedAt: revokedAt is _is.UndefinedSentinel
          ? this.revokedAt
          : revokedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class PushSubscriptionUpdateTable
    extends _is.UpdateTable<PushSubscriptionTable> {
  PushSubscriptionUpdateTable(super.table);

  _is.ColumnValue<int, int> studentId(int value) => _is.ColumnValue(
    table.studentId,
    value,
  );

  _is.ColumnValue<String, String> endpoint(String value) => _is.ColumnValue(
    table.endpoint,
    value,
  );

  _is.ColumnValue<String, String> p256dhKey(String value) => _is.ColumnValue(
    table.p256dhKey,
    value,
  );

  _is.ColumnValue<String, String> authKey(String value) => _is.ColumnValue(
    table.authKey,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> lastSuccessAt(DateTime? value) =>
      _is.ColumnValue(
        table.lastSuccessAt,
        value,
      );

  _is.ColumnValue<int, int> failureCount(int value) => _is.ColumnValue(
    table.failureCount,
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

class PushSubscriptionTable extends _is.Table<int?> {
  PushSubscriptionTable({super.tableRelation})
    : super(tableName: 'push_subscription') {
    updateTable = PushSubscriptionUpdateTable(this);
    studentId = _is.ColumnInt(
      'student_id',
      this,
      fieldName: 'studentId',
    );
    endpoint = _is.ColumnString(
      'endpoint',
      this,
    );
    p256dhKey = _is.ColumnString(
      'p256dh_key',
      this,
      fieldName: 'p256dhKey',
    );
    authKey = _is.ColumnString(
      'auth_key',
      this,
      fieldName: 'authKey',
    );
    lastSuccessAt = _is.ColumnDateTime(
      'last_success_at',
      this,
      fieldName: 'lastSuccessAt',
    );
    failureCount = _is.ColumnInt(
      'failure_count',
      this,
      hasDefault: true,
      fieldName: 'failureCount',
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

  late final PushSubscriptionUpdateTable updateTable;

  late final _is.ColumnInt studentId;

  late final _is.ColumnString endpoint;

  late final _is.ColumnString p256dhKey;

  late final _is.ColumnString authKey;

  late final _is.ColumnDateTime lastSuccessAt;

  late final _is.ColumnInt failureCount;

  late final _is.ColumnDateTime revokedAt;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    studentId,
    endpoint,
    p256dhKey,
    authKey,
    lastSuccessAt,
    failureCount,
    revokedAt,
    createdAt,
  ];
}

class PushSubscriptionInclude extends _is.IncludeObject {
  PushSubscriptionInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => PushSubscription.t;
}

class PushSubscriptionIncludeList extends _is.IncludeList {
  PushSubscriptionIncludeList._({
    _is.WhereExpressionBuilder<PushSubscriptionTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(PushSubscription.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => PushSubscription.t;
}

class PushSubscriptionRepository {
  const PushSubscriptionRepository._();

  /// Returns a list of [PushSubscription]s matching the given query parameters.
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
  Future<List<PushSubscription>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PushSubscriptionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PushSubscriptionTable>? orderBy,
    _is.OrderByListBuilder<PushSubscriptionTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<PushSubscription>(
      where: where?.call(PushSubscription.t),
      orderBy: orderBy?.call(PushSubscription.t),
      orderByList: orderByList?.call(PushSubscription.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [PushSubscription]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `PushSubscription.t`.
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
  _ida.Stream<List<PushSubscription>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PushSubscriptionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PushSubscriptionTable>? orderBy,
    _is.OrderByListBuilder<PushSubscriptionTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<PushSubscription>(
      where: where?.call(PushSubscription.t),
      orderBy: orderBy?.call(PushSubscription.t),
      orderByList: orderByList?.call(PushSubscription.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [PushSubscription] matching the given query parameters.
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
  Future<PushSubscription?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PushSubscriptionTable>? where,
    int? offset,
    _is.OrderByBuilder<PushSubscriptionTable>? orderBy,
    _is.OrderByListBuilder<PushSubscriptionTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<PushSubscription>(
      where: where?.call(PushSubscription.t),
      orderBy: orderBy?.call(PushSubscription.t),
      orderByList: orderByList?.call(PushSubscription.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [PushSubscription] by its [id] or null if no such row exists.
  Future<PushSubscription?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<PushSubscription>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [PushSubscription]s in the list and returns the inserted rows.
  ///
  /// The returned [PushSubscription]s will have their `id` fields set.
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
  Future<List<PushSubscription>> insert(
    _is.DatabaseSession session,
    List<PushSubscription> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<PushSubscription>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [PushSubscription] and returns the inserted row.
  ///
  /// The returned [PushSubscription] will have its `id` field set.
  Future<PushSubscription> insertRow(
    _is.DatabaseSession session,
    PushSubscription row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<PushSubscription>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [PushSubscription]s in the list and returns the resulting rows.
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
  /// The returned [PushSubscription]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PushSubscription>> upsert(
    _is.DatabaseSession session,
    List<PushSubscription> rows, {
    required _is.ColumnSelections<PushSubscriptionTable> conflictColumns,
    _is.ColumnSelections<PushSubscriptionTable>? updateColumns,
    _is.WhereExpressionBuilder<PushSubscriptionTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<PushSubscription>(
      rows,
      conflictColumns: conflictColumns(PushSubscription.t),
      updateColumns: updateColumns?.call(PushSubscription.t),
      updateWhere: updateWhere?.call(PushSubscription.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [PushSubscription] and returns the resulting row.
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
  /// The returned [PushSubscription] will have its `id` field set.
  Future<PushSubscription?> upsertRow(
    _is.DatabaseSession session,
    PushSubscription row, {
    required _is.ColumnSelections<PushSubscriptionTable> conflictColumns,
    _is.ColumnSelections<PushSubscriptionTable>? updateColumns,
    _is.WhereExpressionBuilder<PushSubscriptionTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<PushSubscription>(
      row,
      conflictColumns: conflictColumns(PushSubscription.t),
      updateColumns: updateColumns?.call(PushSubscription.t),
      updateWhere: updateWhere?.call(PushSubscription.t),
      transaction: transaction,
    );
  }

  /// Updates all [PushSubscription]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PushSubscription>> update(
    _is.DatabaseSession session,
    List<PushSubscription> rows, {
    _is.ColumnSelections<PushSubscriptionTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<PushSubscription>(
      rows,
      columns: columns?.call(PushSubscription.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [PushSubscription]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<PushSubscription> updateRow(
    _is.DatabaseSession session,
    PushSubscription row, {
    _is.ColumnSelections<PushSubscriptionTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<PushSubscription>(
      row,
      columns: columns?.call(PushSubscription.t),
      transaction: transaction,
    );
  }

  /// Updates a single [PushSubscription] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<PushSubscription?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<PushSubscriptionUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<PushSubscription>(
      id,
      columnValues: columnValues(PushSubscription.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [PushSubscription]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PushSubscription>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<PushSubscriptionUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<PushSubscriptionTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PushSubscriptionTable>? orderBy,
    _is.OrderByListBuilder<PushSubscriptionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<PushSubscription>(
      columnValues: columnValues(PushSubscription.t.updateTable),
      where: where(PushSubscription.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PushSubscription.t),
      orderByList: orderByList?.call(PushSubscription.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [PushSubscription]s in the list and returns the deleted rows.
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
  Future<List<PushSubscription>> delete(
    _is.DatabaseSession session,
    List<PushSubscription> rows, {
    _is.OrderByBuilder<PushSubscriptionTable>? orderBy,
    _is.OrderByListBuilder<PushSubscriptionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<PushSubscription>(
      rows,
      orderBy: orderBy?.call(PushSubscription.t),
      orderByList: orderByList?.call(PushSubscription.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [PushSubscription].
  Future<PushSubscription> deleteRow(
    _is.DatabaseSession session,
    PushSubscription row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<PushSubscription>(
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
  Future<List<PushSubscription>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PushSubscriptionTable> where,
    _is.OrderByBuilder<PushSubscriptionTable>? orderBy,
    _is.OrderByListBuilder<PushSubscriptionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<PushSubscription>(
      where: where(PushSubscription.t),
      orderBy: orderBy?.call(PushSubscription.t),
      orderByList: orderByList?.call(PushSubscription.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PushSubscriptionTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<PushSubscription>(
      where: where?.call(PushSubscription.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [PushSubscription] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PushSubscriptionTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<PushSubscription>(
      where: where(PushSubscription.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
