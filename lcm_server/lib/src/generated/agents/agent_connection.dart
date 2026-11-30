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
import 'package:lcm_server/src/generated/protocol.dart' as _iayh4srm;
import 'package:serverpod/serverpod.dart' as _is;

abstract class AgentConnection
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  AgentConnection._({
    this.id,
    required this.studentId,
    required this.agentClientId,
    required this.agentName,
    required this.scopes,
    this.lastUsedAt,
    this.revokedAt,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory AgentConnection({
    int? id,
    required int studentId,
    required String agentClientId,
    required String agentName,
    required List<String> scopes,
    DateTime? lastUsedAt,
    DateTime? revokedAt,
    DateTime? createdAt,
  }) = _AgentConnectionImpl;

  factory AgentConnection.fromJson(Map<String, dynamic> jsonSerialization) {
    return AgentConnection(
      id: jsonSerialization['id'] as int?,
      studentId: jsonSerialization['studentId'] as int,
      agentClientId: jsonSerialization['agentClientId'] as String,
      agentName: jsonSerialization['agentName'] as String,
      scopes: _iayh4srm.Protocol().deserialize<List<String>>(
        jsonSerialization['scopes'],
      ),
      lastUsedAt: jsonSerialization['lastUsedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['lastUsedAt']),
      revokedAt: jsonSerialization['revokedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['revokedAt']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = AgentConnectionTable();

  static const db = AgentConnectionRepository._();

  @override
  int? id;

  int studentId;

  String agentClientId;

  String agentName;

  List<String> scopes;

  DateTime? lastUsedAt;

  DateTime? revokedAt;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [AgentConnection]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AgentConnection copyWith({
    int? id,
    int? studentId,
    String? agentClientId,
    String? agentName,
    List<String>? scopes,
    DateTime? lastUsedAt = const _is.$UndefinedDateTime(),
    DateTime? revokedAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AgentConnection',
      if (id != null) 'id': id,
      'studentId': studentId,
      'agentClientId': agentClientId,
      'agentName': agentName,
      'scopes': scopes.toJson(),
      if (lastUsedAt != null) 'lastUsedAt': lastUsedAt?.toJson(),
      if (revokedAt != null) 'revokedAt': revokedAt?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static AgentConnectionInclude include() {
    return AgentConnectionInclude._();
  }

  static AgentConnectionIncludeList includeList({
    _is.WhereExpressionBuilder<AgentConnectionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentConnectionTable>? orderBy,
    _is.OrderByListBuilder<AgentConnectionTable>? orderByList,
    AgentConnectionInclude? include,
  }) {
    return AgentConnectionIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AgentConnection.t),
      orderByList: orderByList?.call(AgentConnection.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AgentConnectionImpl extends AgentConnection {
  _AgentConnectionImpl({
    int? id,
    required int studentId,
    required String agentClientId,
    required String agentName,
    required List<String> scopes,
    DateTime? lastUsedAt,
    DateTime? revokedAt,
    DateTime? createdAt,
  }) : super._(
         id: id,
         studentId: studentId,
         agentClientId: agentClientId,
         agentName: agentName,
         scopes: scopes,
         lastUsedAt: lastUsedAt,
         revokedAt: revokedAt,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [AgentConnection]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AgentConnection copyWith({
    Object? id = _Undefined,
    int? studentId,
    String? agentClientId,
    String? agentName,
    List<String>? scopes,
    DateTime? lastUsedAt = const _is.$UndefinedDateTime(),
    DateTime? revokedAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  }) {
    return AgentConnection(
      id: id is int? ? id : this.id,
      studentId: studentId ?? this.studentId,
      agentClientId: agentClientId ?? this.agentClientId,
      agentName: agentName ?? this.agentName,
      scopes: scopes ?? this.scopes.map((e0) => e0).toList(),
      lastUsedAt: lastUsedAt is _is.UndefinedSentinel
          ? this.lastUsedAt
          : lastUsedAt,
      revokedAt: revokedAt is _is.UndefinedSentinel
          ? this.revokedAt
          : revokedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class AgentConnectionUpdateTable extends _is.UpdateTable<AgentConnectionTable> {
  AgentConnectionUpdateTable(super.table);

  _is.ColumnValue<int, int> studentId(int value) => _is.ColumnValue(
    table.studentId,
    value,
  );

  _is.ColumnValue<String, String> agentClientId(String value) =>
      _is.ColumnValue(
        table.agentClientId,
        value,
      );

  _is.ColumnValue<String, String> agentName(String value) => _is.ColumnValue(
    table.agentName,
    value,
  );

  _is.ColumnValue<List<String>, List<String>> scopes(List<String> value) =>
      _is.ColumnValue(
        table.scopes,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> lastUsedAt(DateTime? value) =>
      _is.ColumnValue(
        table.lastUsedAt,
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

class AgentConnectionTable extends _is.Table<int?> {
  AgentConnectionTable({super.tableRelation})
    : super(tableName: 'agent_connection') {
    updateTable = AgentConnectionUpdateTable(this);
    studentId = _is.ColumnInt(
      'student_id',
      this,
      fieldName: 'studentId',
    );
    agentClientId = _is.ColumnString(
      'agent_client_id',
      this,
      fieldName: 'agentClientId',
    );
    agentName = _is.ColumnString(
      'agent_name',
      this,
      fieldName: 'agentName',
    );
    scopes = _is.ColumnSerializable<List<String>>(
      'scopes',
      this,
    );
    lastUsedAt = _is.ColumnDateTime(
      'last_used_at',
      this,
      fieldName: 'lastUsedAt',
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

  late final AgentConnectionUpdateTable updateTable;

  late final _is.ColumnInt studentId;

  late final _is.ColumnString agentClientId;

  late final _is.ColumnString agentName;

  late final _is.ColumnSerializable<List<String>> scopes;

  late final _is.ColumnDateTime lastUsedAt;

  late final _is.ColumnDateTime revokedAt;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    studentId,
    agentClientId,
    agentName,
    scopes,
    lastUsedAt,
    revokedAt,
    createdAt,
  ];
}

class AgentConnectionInclude extends _is.IncludeObject {
  AgentConnectionInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => AgentConnection.t;
}

class AgentConnectionIncludeList extends _is.IncludeList {
  AgentConnectionIncludeList._({
    _is.WhereExpressionBuilder<AgentConnectionTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(AgentConnection.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => AgentConnection.t;
}

class AgentConnectionRepository {
  const AgentConnectionRepository._();

  /// Returns a list of [AgentConnection]s matching the given query parameters.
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
  Future<List<AgentConnection>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentConnectionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentConnectionTable>? orderBy,
    _is.OrderByListBuilder<AgentConnectionTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<AgentConnection>(
      where: where?.call(AgentConnection.t),
      orderBy: orderBy?.call(AgentConnection.t),
      orderByList: orderByList?.call(AgentConnection.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [AgentConnection]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `AgentConnection.t`.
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
  _ida.Stream<List<AgentConnection>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentConnectionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentConnectionTable>? orderBy,
    _is.OrderByListBuilder<AgentConnectionTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<AgentConnection>(
      where: where?.call(AgentConnection.t),
      orderBy: orderBy?.call(AgentConnection.t),
      orderByList: orderByList?.call(AgentConnection.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [AgentConnection] matching the given query parameters.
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
  Future<AgentConnection?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentConnectionTable>? where,
    int? offset,
    _is.OrderByBuilder<AgentConnectionTable>? orderBy,
    _is.OrderByListBuilder<AgentConnectionTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<AgentConnection>(
      where: where?.call(AgentConnection.t),
      orderBy: orderBy?.call(AgentConnection.t),
      orderByList: orderByList?.call(AgentConnection.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [AgentConnection] by its [id] or null if no such row exists.
  Future<AgentConnection?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<AgentConnection>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [AgentConnection]s in the list and returns the inserted rows.
  ///
  /// The returned [AgentConnection]s will have their `id` fields set.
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
  Future<List<AgentConnection>> insert(
    _is.DatabaseSession session,
    List<AgentConnection> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<AgentConnection>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [AgentConnection] and returns the inserted row.
  ///
  /// The returned [AgentConnection] will have its `id` field set.
  Future<AgentConnection> insertRow(
    _is.DatabaseSession session,
    AgentConnection row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<AgentConnection>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [AgentConnection]s in the list and returns the resulting rows.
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
  /// The returned [AgentConnection]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AgentConnection>> upsert(
    _is.DatabaseSession session,
    List<AgentConnection> rows, {
    required _is.ColumnSelections<AgentConnectionTable> conflictColumns,
    _is.ColumnSelections<AgentConnectionTable>? updateColumns,
    _is.WhereExpressionBuilder<AgentConnectionTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<AgentConnection>(
      rows,
      conflictColumns: conflictColumns(AgentConnection.t),
      updateColumns: updateColumns?.call(AgentConnection.t),
      updateWhere: updateWhere?.call(AgentConnection.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [AgentConnection] and returns the resulting row.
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
  /// The returned [AgentConnection] will have its `id` field set.
  Future<AgentConnection?> upsertRow(
    _is.DatabaseSession session,
    AgentConnection row, {
    required _is.ColumnSelections<AgentConnectionTable> conflictColumns,
    _is.ColumnSelections<AgentConnectionTable>? updateColumns,
    _is.WhereExpressionBuilder<AgentConnectionTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<AgentConnection>(
      row,
      conflictColumns: conflictColumns(AgentConnection.t),
      updateColumns: updateColumns?.call(AgentConnection.t),
      updateWhere: updateWhere?.call(AgentConnection.t),
      transaction: transaction,
    );
  }

  /// Updates all [AgentConnection]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AgentConnection>> update(
    _is.DatabaseSession session,
    List<AgentConnection> rows, {
    _is.ColumnSelections<AgentConnectionTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<AgentConnection>(
      rows,
      columns: columns?.call(AgentConnection.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [AgentConnection]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<AgentConnection> updateRow(
    _is.DatabaseSession session,
    AgentConnection row, {
    _is.ColumnSelections<AgentConnectionTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<AgentConnection>(
      row,
      columns: columns?.call(AgentConnection.t),
      transaction: transaction,
    );
  }

  /// Updates a single [AgentConnection] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<AgentConnection?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<AgentConnectionUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<AgentConnection>(
      id,
      columnValues: columnValues(AgentConnection.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [AgentConnection]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AgentConnection>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<AgentConnectionUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<AgentConnectionTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentConnectionTable>? orderBy,
    _is.OrderByListBuilder<AgentConnectionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<AgentConnection>(
      columnValues: columnValues(AgentConnection.t.updateTable),
      where: where(AgentConnection.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AgentConnection.t),
      orderByList: orderByList?.call(AgentConnection.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [AgentConnection]s in the list and returns the deleted rows.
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
  Future<List<AgentConnection>> delete(
    _is.DatabaseSession session,
    List<AgentConnection> rows, {
    _is.OrderByBuilder<AgentConnectionTable>? orderBy,
    _is.OrderByListBuilder<AgentConnectionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<AgentConnection>(
      rows,
      orderBy: orderBy?.call(AgentConnection.t),
      orderByList: orderByList?.call(AgentConnection.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [AgentConnection].
  Future<AgentConnection> deleteRow(
    _is.DatabaseSession session,
    AgentConnection row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<AgentConnection>(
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
  Future<List<AgentConnection>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AgentConnectionTable> where,
    _is.OrderByBuilder<AgentConnectionTable>? orderBy,
    _is.OrderByListBuilder<AgentConnectionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<AgentConnection>(
      where: where(AgentConnection.t),
      orderBy: orderBy?.call(AgentConnection.t),
      orderByList: orderByList?.call(AgentConnection.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentConnectionTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<AgentConnection>(
      where: where?.call(AgentConnection.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [AgentConnection] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AgentConnectionTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<AgentConnection>(
      where: where(AgentConnection.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
