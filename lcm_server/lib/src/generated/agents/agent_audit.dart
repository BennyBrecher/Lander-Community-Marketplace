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

abstract class AgentAudit
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  AgentAudit._({
    this.id,
    required this.studentId,
    required this.agentConnectionId,
    required this.tool,
    this.targetKind,
    this.targetId,
    required this.outcome,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory AgentAudit({
    int? id,
    required int studentId,
    required int agentConnectionId,
    required String tool,
    String? targetKind,
    int? targetId,
    required String outcome,
    DateTime? createdAt,
  }) = _AgentAuditImpl;

  factory AgentAudit.fromJson(Map<String, dynamic> jsonSerialization) {
    return AgentAudit(
      id: jsonSerialization['id'] as int?,
      studentId: jsonSerialization['studentId'] as int,
      agentConnectionId: jsonSerialization['agentConnectionId'] as int,
      tool: jsonSerialization['tool'] as String,
      targetKind: jsonSerialization['targetKind'] as String?,
      targetId: jsonSerialization['targetId'] as int?,
      outcome: jsonSerialization['outcome'] as String,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = AgentAuditTable();

  static const db = AgentAuditRepository._();

  @override
  int? id;

  int studentId;

  int agentConnectionId;

  String tool;

  String? targetKind;

  int? targetId;

  String outcome;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [AgentAudit]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AgentAudit copyWith({
    int? id,
    int? studentId,
    int? agentConnectionId,
    String? tool,
    String? targetKind,
    int? targetId,
    String? outcome,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AgentAudit',
      if (id != null) 'id': id,
      'studentId': studentId,
      'agentConnectionId': agentConnectionId,
      'tool': tool,
      if (targetKind != null) 'targetKind': targetKind,
      if (targetId != null) 'targetId': targetId,
      'outcome': outcome,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static AgentAuditInclude include() {
    return AgentAuditInclude._();
  }

  static AgentAuditIncludeList includeList({
    _is.WhereExpressionBuilder<AgentAuditTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentAuditTable>? orderBy,
    _is.OrderByListBuilder<AgentAuditTable>? orderByList,
    AgentAuditInclude? include,
  }) {
    return AgentAuditIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AgentAudit.t),
      orderByList: orderByList?.call(AgentAudit.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AgentAuditImpl extends AgentAudit {
  _AgentAuditImpl({
    int? id,
    required int studentId,
    required int agentConnectionId,
    required String tool,
    String? targetKind,
    int? targetId,
    required String outcome,
    DateTime? createdAt,
  }) : super._(
         id: id,
         studentId: studentId,
         agentConnectionId: agentConnectionId,
         tool: tool,
         targetKind: targetKind,
         targetId: targetId,
         outcome: outcome,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [AgentAudit]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AgentAudit copyWith({
    Object? id = _Undefined,
    int? studentId,
    int? agentConnectionId,
    String? tool,
    Object? targetKind = _Undefined,
    Object? targetId = _Undefined,
    String? outcome,
    DateTime? createdAt,
  }) {
    return AgentAudit(
      id: id is int? ? id : this.id,
      studentId: studentId ?? this.studentId,
      agentConnectionId: agentConnectionId ?? this.agentConnectionId,
      tool: tool ?? this.tool,
      targetKind: targetKind is String? ? targetKind : this.targetKind,
      targetId: targetId is int? ? targetId : this.targetId,
      outcome: outcome ?? this.outcome,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class AgentAuditUpdateTable extends _is.UpdateTable<AgentAuditTable> {
  AgentAuditUpdateTable(super.table);

  _is.ColumnValue<int, int> studentId(int value) => _is.ColumnValue(
    table.studentId,
    value,
  );

  _is.ColumnValue<int, int> agentConnectionId(int value) => _is.ColumnValue(
    table.agentConnectionId,
    value,
  );

  _is.ColumnValue<String, String> tool(String value) => _is.ColumnValue(
    table.tool,
    value,
  );

  _is.ColumnValue<String, String> targetKind(String? value) => _is.ColumnValue(
    table.targetKind,
    value,
  );

  _is.ColumnValue<int, int> targetId(int? value) => _is.ColumnValue(
    table.targetId,
    value,
  );

  _is.ColumnValue<String, String> outcome(String value) => _is.ColumnValue(
    table.outcome,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class AgentAuditTable extends _is.Table<int?> {
  AgentAuditTable({super.tableRelation}) : super(tableName: 'agent_audit') {
    updateTable = AgentAuditUpdateTable(this);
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
    tool = _is.ColumnString(
      'tool',
      this,
    );
    targetKind = _is.ColumnString(
      'target_kind',
      this,
      fieldName: 'targetKind',
    );
    targetId = _is.ColumnInt(
      'target_id',
      this,
      fieldName: 'targetId',
    );
    outcome = _is.ColumnString(
      'outcome',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final AgentAuditUpdateTable updateTable;

  late final _is.ColumnInt studentId;

  late final _is.ColumnInt agentConnectionId;

  late final _is.ColumnString tool;

  late final _is.ColumnString targetKind;

  late final _is.ColumnInt targetId;

  late final _is.ColumnString outcome;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    studentId,
    agentConnectionId,
    tool,
    targetKind,
    targetId,
    outcome,
    createdAt,
  ];
}

class AgentAuditInclude extends _is.IncludeObject {
  AgentAuditInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => AgentAudit.t;
}

class AgentAuditIncludeList extends _is.IncludeList {
  AgentAuditIncludeList._({
    _is.WhereExpressionBuilder<AgentAuditTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(AgentAudit.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => AgentAudit.t;
}

class AgentAuditRepository {
  const AgentAuditRepository._();

  /// Returns a list of [AgentAudit]s matching the given query parameters.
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
  Future<List<AgentAudit>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentAuditTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentAuditTable>? orderBy,
    _is.OrderByListBuilder<AgentAuditTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<AgentAudit>(
      where: where?.call(AgentAudit.t),
      orderBy: orderBy?.call(AgentAudit.t),
      orderByList: orderByList?.call(AgentAudit.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [AgentAudit]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `AgentAudit.t`.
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
  _ida.Stream<List<AgentAudit>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentAuditTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentAuditTable>? orderBy,
    _is.OrderByListBuilder<AgentAuditTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<AgentAudit>(
      where: where?.call(AgentAudit.t),
      orderBy: orderBy?.call(AgentAudit.t),
      orderByList: orderByList?.call(AgentAudit.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [AgentAudit] matching the given query parameters.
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
  Future<AgentAudit?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentAuditTable>? where,
    int? offset,
    _is.OrderByBuilder<AgentAuditTable>? orderBy,
    _is.OrderByListBuilder<AgentAuditTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<AgentAudit>(
      where: where?.call(AgentAudit.t),
      orderBy: orderBy?.call(AgentAudit.t),
      orderByList: orderByList?.call(AgentAudit.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [AgentAudit] by its [id] or null if no such row exists.
  Future<AgentAudit?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<AgentAudit>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [AgentAudit]s in the list and returns the inserted rows.
  ///
  /// The returned [AgentAudit]s will have their `id` fields set.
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
  Future<List<AgentAudit>> insert(
    _is.DatabaseSession session,
    List<AgentAudit> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<AgentAudit>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [AgentAudit] and returns the inserted row.
  ///
  /// The returned [AgentAudit] will have its `id` field set.
  Future<AgentAudit> insertRow(
    _is.DatabaseSession session,
    AgentAudit row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<AgentAudit>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [AgentAudit]s in the list and returns the resulting rows.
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
  /// The returned [AgentAudit]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AgentAudit>> upsert(
    _is.DatabaseSession session,
    List<AgentAudit> rows, {
    required _is.ColumnSelections<AgentAuditTable> conflictColumns,
    _is.ColumnSelections<AgentAuditTable>? updateColumns,
    _is.WhereExpressionBuilder<AgentAuditTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<AgentAudit>(
      rows,
      conflictColumns: conflictColumns(AgentAudit.t),
      updateColumns: updateColumns?.call(AgentAudit.t),
      updateWhere: updateWhere?.call(AgentAudit.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [AgentAudit] and returns the resulting row.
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
  /// The returned [AgentAudit] will have its `id` field set.
  Future<AgentAudit?> upsertRow(
    _is.DatabaseSession session,
    AgentAudit row, {
    required _is.ColumnSelections<AgentAuditTable> conflictColumns,
    _is.ColumnSelections<AgentAuditTable>? updateColumns,
    _is.WhereExpressionBuilder<AgentAuditTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<AgentAudit>(
      row,
      conflictColumns: conflictColumns(AgentAudit.t),
      updateColumns: updateColumns?.call(AgentAudit.t),
      updateWhere: updateWhere?.call(AgentAudit.t),
      transaction: transaction,
    );
  }

  /// Updates all [AgentAudit]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AgentAudit>> update(
    _is.DatabaseSession session,
    List<AgentAudit> rows, {
    _is.ColumnSelections<AgentAuditTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<AgentAudit>(
      rows,
      columns: columns?.call(AgentAudit.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [AgentAudit]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<AgentAudit> updateRow(
    _is.DatabaseSession session,
    AgentAudit row, {
    _is.ColumnSelections<AgentAuditTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<AgentAudit>(
      row,
      columns: columns?.call(AgentAudit.t),
      transaction: transaction,
    );
  }

  /// Updates a single [AgentAudit] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<AgentAudit?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<AgentAuditUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<AgentAudit>(
      id,
      columnValues: columnValues(AgentAudit.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [AgentAudit]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AgentAudit>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<AgentAuditUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<AgentAuditTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentAuditTable>? orderBy,
    _is.OrderByListBuilder<AgentAuditTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<AgentAudit>(
      columnValues: columnValues(AgentAudit.t.updateTable),
      where: where(AgentAudit.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AgentAudit.t),
      orderByList: orderByList?.call(AgentAudit.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [AgentAudit]s in the list and returns the deleted rows.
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
  Future<List<AgentAudit>> delete(
    _is.DatabaseSession session,
    List<AgentAudit> rows, {
    _is.OrderByBuilder<AgentAuditTable>? orderBy,
    _is.OrderByListBuilder<AgentAuditTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<AgentAudit>(
      rows,
      orderBy: orderBy?.call(AgentAudit.t),
      orderByList: orderByList?.call(AgentAudit.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [AgentAudit].
  Future<AgentAudit> deleteRow(
    _is.DatabaseSession session,
    AgentAudit row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<AgentAudit>(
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
  Future<List<AgentAudit>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AgentAuditTable> where,
    _is.OrderByBuilder<AgentAuditTable>? orderBy,
    _is.OrderByListBuilder<AgentAuditTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<AgentAudit>(
      where: where(AgentAudit.t),
      orderBy: orderBy?.call(AgentAudit.t),
      orderByList: orderByList?.call(AgentAudit.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentAuditTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<AgentAudit>(
      where: where?.call(AgentAudit.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [AgentAudit] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AgentAuditTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<AgentAudit>(
      where: where(AgentAudit.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
