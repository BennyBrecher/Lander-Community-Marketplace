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

abstract class ConversationParticipant
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  ConversationParticipant._({
    this.id,
    required this.conversationId,
    required this.studentId,
    this.pinnedAt,
    this.hiddenBeforeMessageId,
    this.lastReadMessageId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory ConversationParticipant({
    int? id,
    required int conversationId,
    required int studentId,
    DateTime? pinnedAt,
    int? hiddenBeforeMessageId,
    int? lastReadMessageId,
    DateTime? createdAt,
  }) = _ConversationParticipantImpl;

  factory ConversationParticipant.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return ConversationParticipant(
      id: jsonSerialization['id'] as int?,
      conversationId: jsonSerialization['conversationId'] as int,
      studentId: jsonSerialization['studentId'] as int,
      pinnedAt: jsonSerialization['pinnedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['pinnedAt']),
      hiddenBeforeMessageId: jsonSerialization['hiddenBeforeMessageId'] as int?,
      lastReadMessageId: jsonSerialization['lastReadMessageId'] as int?,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = ConversationParticipantTable();

  static const db = ConversationParticipantRepository._();

  @override
  int? id;

  int conversationId;

  int studentId;

  DateTime? pinnedAt;

  int? hiddenBeforeMessageId;

  int? lastReadMessageId;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ConversationParticipant]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ConversationParticipant copyWith({
    int? id,
    int? conversationId,
    int? studentId,
    DateTime? pinnedAt = const _is.$UndefinedDateTime(),
    int? hiddenBeforeMessageId,
    int? lastReadMessageId,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ConversationParticipant',
      if (id != null) 'id': id,
      'conversationId': conversationId,
      'studentId': studentId,
      if (pinnedAt != null) 'pinnedAt': pinnedAt?.toJson(),
      if (hiddenBeforeMessageId != null)
        'hiddenBeforeMessageId': hiddenBeforeMessageId,
      if (lastReadMessageId != null) 'lastReadMessageId': lastReadMessageId,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ConversationParticipantInclude include() {
    return ConversationParticipantInclude._();
  }

  static ConversationParticipantIncludeList includeList({
    _is.WhereExpressionBuilder<ConversationParticipantTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ConversationParticipantTable>? orderBy,
    _is.OrderByListBuilder<ConversationParticipantTable>? orderByList,
    ConversationParticipantInclude? include,
  }) {
    return ConversationParticipantIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ConversationParticipant.t),
      orderByList: orderByList?.call(ConversationParticipant.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ConversationParticipantImpl extends ConversationParticipant {
  _ConversationParticipantImpl({
    int? id,
    required int conversationId,
    required int studentId,
    DateTime? pinnedAt,
    int? hiddenBeforeMessageId,
    int? lastReadMessageId,
    DateTime? createdAt,
  }) : super._(
         id: id,
         conversationId: conversationId,
         studentId: studentId,
         pinnedAt: pinnedAt,
         hiddenBeforeMessageId: hiddenBeforeMessageId,
         lastReadMessageId: lastReadMessageId,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [ConversationParticipant]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ConversationParticipant copyWith({
    Object? id = _Undefined,
    int? conversationId,
    int? studentId,
    DateTime? pinnedAt = const _is.$UndefinedDateTime(),
    Object? hiddenBeforeMessageId = _Undefined,
    Object? lastReadMessageId = _Undefined,
    DateTime? createdAt,
  }) {
    return ConversationParticipant(
      id: id is int? ? id : this.id,
      conversationId: conversationId ?? this.conversationId,
      studentId: studentId ?? this.studentId,
      pinnedAt: pinnedAt is _is.UndefinedSentinel ? this.pinnedAt : pinnedAt,
      hiddenBeforeMessageId: hiddenBeforeMessageId is int?
          ? hiddenBeforeMessageId
          : this.hiddenBeforeMessageId,
      lastReadMessageId: lastReadMessageId is int?
          ? lastReadMessageId
          : this.lastReadMessageId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class ConversationParticipantUpdateTable
    extends _is.UpdateTable<ConversationParticipantTable> {
  ConversationParticipantUpdateTable(super.table);

  _is.ColumnValue<int, int> conversationId(int value) => _is.ColumnValue(
    table.conversationId,
    value,
  );

  _is.ColumnValue<int, int> studentId(int value) => _is.ColumnValue(
    table.studentId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> pinnedAt(DateTime? value) =>
      _is.ColumnValue(
        table.pinnedAt,
        value,
      );

  _is.ColumnValue<int, int> hiddenBeforeMessageId(int? value) =>
      _is.ColumnValue(
        table.hiddenBeforeMessageId,
        value,
      );

  _is.ColumnValue<int, int> lastReadMessageId(int? value) => _is.ColumnValue(
    table.lastReadMessageId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class ConversationParticipantTable extends _is.Table<int?> {
  ConversationParticipantTable({super.tableRelation})
    : super(tableName: 'conversation_participant') {
    updateTable = ConversationParticipantUpdateTable(this);
    conversationId = _is.ColumnInt(
      'conversation_id',
      this,
      fieldName: 'conversationId',
    );
    studentId = _is.ColumnInt(
      'student_id',
      this,
      fieldName: 'studentId',
    );
    pinnedAt = _is.ColumnDateTime(
      'pinned_at',
      this,
      fieldName: 'pinnedAt',
    );
    hiddenBeforeMessageId = _is.ColumnInt(
      'hidden_before_message_id',
      this,
      fieldName: 'hiddenBeforeMessageId',
    );
    lastReadMessageId = _is.ColumnInt(
      'last_read_message_id',
      this,
      fieldName: 'lastReadMessageId',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final ConversationParticipantUpdateTable updateTable;

  late final _is.ColumnInt conversationId;

  late final _is.ColumnInt studentId;

  late final _is.ColumnDateTime pinnedAt;

  late final _is.ColumnInt hiddenBeforeMessageId;

  late final _is.ColumnInt lastReadMessageId;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    conversationId,
    studentId,
    pinnedAt,
    hiddenBeforeMessageId,
    lastReadMessageId,
    createdAt,
  ];
}

class ConversationParticipantInclude extends _is.IncludeObject {
  ConversationParticipantInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => ConversationParticipant.t;
}

class ConversationParticipantIncludeList extends _is.IncludeList {
  ConversationParticipantIncludeList._({
    _is.WhereExpressionBuilder<ConversationParticipantTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ConversationParticipant.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ConversationParticipant.t;
}

class ConversationParticipantRepository {
  const ConversationParticipantRepository._();

  /// Returns a list of [ConversationParticipant]s matching the given query parameters.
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
  Future<List<ConversationParticipant>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ConversationParticipantTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ConversationParticipantTable>? orderBy,
    _is.OrderByListBuilder<ConversationParticipantTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ConversationParticipant>(
      where: where?.call(ConversationParticipant.t),
      orderBy: orderBy?.call(ConversationParticipant.t),
      orderByList: orderByList?.call(ConversationParticipant.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ConversationParticipant]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ConversationParticipant.t`.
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
  _ida.Stream<List<ConversationParticipant>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ConversationParticipantTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ConversationParticipantTable>? orderBy,
    _is.OrderByListBuilder<ConversationParticipantTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ConversationParticipant>(
      where: where?.call(ConversationParticipant.t),
      orderBy: orderBy?.call(ConversationParticipant.t),
      orderByList: orderByList?.call(ConversationParticipant.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ConversationParticipant] matching the given query parameters.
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
  Future<ConversationParticipant?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ConversationParticipantTable>? where,
    int? offset,
    _is.OrderByBuilder<ConversationParticipantTable>? orderBy,
    _is.OrderByListBuilder<ConversationParticipantTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ConversationParticipant>(
      where: where?.call(ConversationParticipant.t),
      orderBy: orderBy?.call(ConversationParticipant.t),
      orderByList: orderByList?.call(ConversationParticipant.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ConversationParticipant] by its [id] or null if no such row exists.
  Future<ConversationParticipant?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ConversationParticipant>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ConversationParticipant]s in the list and returns the inserted rows.
  ///
  /// The returned [ConversationParticipant]s will have their `id` fields set.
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
  Future<List<ConversationParticipant>> insert(
    _is.DatabaseSession session,
    List<ConversationParticipant> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ConversationParticipant>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ConversationParticipant] and returns the inserted row.
  ///
  /// The returned [ConversationParticipant] will have its `id` field set.
  Future<ConversationParticipant> insertRow(
    _is.DatabaseSession session,
    ConversationParticipant row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ConversationParticipant>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ConversationParticipant]s in the list and returns the resulting rows.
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
  /// The returned [ConversationParticipant]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ConversationParticipant>> upsert(
    _is.DatabaseSession session,
    List<ConversationParticipant> rows, {
    required _is.ColumnSelections<ConversationParticipantTable> conflictColumns,
    _is.ColumnSelections<ConversationParticipantTable>? updateColumns,
    _is.WhereExpressionBuilder<ConversationParticipantTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ConversationParticipant>(
      rows,
      conflictColumns: conflictColumns(ConversationParticipant.t),
      updateColumns: updateColumns?.call(ConversationParticipant.t),
      updateWhere: updateWhere?.call(ConversationParticipant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ConversationParticipant] and returns the resulting row.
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
  /// The returned [ConversationParticipant] will have its `id` field set.
  Future<ConversationParticipant?> upsertRow(
    _is.DatabaseSession session,
    ConversationParticipant row, {
    required _is.ColumnSelections<ConversationParticipantTable> conflictColumns,
    _is.ColumnSelections<ConversationParticipantTable>? updateColumns,
    _is.WhereExpressionBuilder<ConversationParticipantTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ConversationParticipant>(
      row,
      conflictColumns: conflictColumns(ConversationParticipant.t),
      updateColumns: updateColumns?.call(ConversationParticipant.t),
      updateWhere: updateWhere?.call(ConversationParticipant.t),
      transaction: transaction,
    );
  }

  /// Updates all [ConversationParticipant]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ConversationParticipant>> update(
    _is.DatabaseSession session,
    List<ConversationParticipant> rows, {
    _is.ColumnSelections<ConversationParticipantTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ConversationParticipant>(
      rows,
      columns: columns?.call(ConversationParticipant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ConversationParticipant]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ConversationParticipant> updateRow(
    _is.DatabaseSession session,
    ConversationParticipant row, {
    _is.ColumnSelections<ConversationParticipantTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ConversationParticipant>(
      row,
      columns: columns?.call(ConversationParticipant.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ConversationParticipant] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ConversationParticipant?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ConversationParticipantUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ConversationParticipant>(
      id,
      columnValues: columnValues(ConversationParticipant.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ConversationParticipant]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ConversationParticipant>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ConversationParticipantUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ConversationParticipantTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ConversationParticipantTable>? orderBy,
    _is.OrderByListBuilder<ConversationParticipantTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ConversationParticipant>(
      columnValues: columnValues(ConversationParticipant.t.updateTable),
      where: where(ConversationParticipant.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ConversationParticipant.t),
      orderByList: orderByList?.call(ConversationParticipant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ConversationParticipant]s in the list and returns the deleted rows.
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
  Future<List<ConversationParticipant>> delete(
    _is.DatabaseSession session,
    List<ConversationParticipant> rows, {
    _is.OrderByBuilder<ConversationParticipantTable>? orderBy,
    _is.OrderByListBuilder<ConversationParticipantTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ConversationParticipant>(
      rows,
      orderBy: orderBy?.call(ConversationParticipant.t),
      orderByList: orderByList?.call(ConversationParticipant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ConversationParticipant].
  Future<ConversationParticipant> deleteRow(
    _is.DatabaseSession session,
    ConversationParticipant row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ConversationParticipant>(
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
  Future<List<ConversationParticipant>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ConversationParticipantTable> where,
    _is.OrderByBuilder<ConversationParticipantTable>? orderBy,
    _is.OrderByListBuilder<ConversationParticipantTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ConversationParticipant>(
      where: where(ConversationParticipant.t),
      orderBy: orderBy?.call(ConversationParticipant.t),
      orderByList: orderByList?.call(ConversationParticipant.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ConversationParticipantTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ConversationParticipant>(
      where: where?.call(ConversationParticipant.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ConversationParticipant] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ConversationParticipantTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ConversationParticipant>(
      where: where(ConversationParticipant.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
