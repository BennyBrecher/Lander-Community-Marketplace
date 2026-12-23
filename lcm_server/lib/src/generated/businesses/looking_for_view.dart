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

abstract class LookingForView
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  LookingForView._({
    this.id,
    required this.studentId,
    required this.postId,
    required this.viewedOn,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory LookingForView({
    int? id,
    required int studentId,
    required int postId,
    required DateTime viewedOn,
    DateTime? createdAt,
  }) = _LookingForViewImpl;

  factory LookingForView.fromJson(Map<String, dynamic> jsonSerialization) {
    return LookingForView(
      id: jsonSerialization['id'] as int?,
      studentId: jsonSerialization['studentId'] as int,
      postId: jsonSerialization['postId'] as int,
      viewedOn: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['viewedOn'],
      ),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = LookingForViewTable();

  static const db = LookingForViewRepository._();

  @override
  int? id;

  int studentId;

  int postId;

  DateTime viewedOn;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [LookingForView]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  LookingForView copyWith({
    int? id,
    int? studentId,
    int? postId,
    DateTime? viewedOn,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LookingForView',
      if (id != null) 'id': id,
      'studentId': studentId,
      'postId': postId,
      'viewedOn': viewedOn.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static LookingForViewInclude include() {
    return LookingForViewInclude._();
  }

  static LookingForViewIncludeList includeList({
    _is.WhereExpressionBuilder<LookingForViewTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LookingForViewTable>? orderBy,
    _is.OrderByListBuilder<LookingForViewTable>? orderByList,
    LookingForViewInclude? include,
  }) {
    return LookingForViewIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LookingForView.t),
      orderByList: orderByList?.call(LookingForView.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _LookingForViewImpl extends LookingForView {
  _LookingForViewImpl({
    int? id,
    required int studentId,
    required int postId,
    required DateTime viewedOn,
    DateTime? createdAt,
  }) : super._(
         id: id,
         studentId: studentId,
         postId: postId,
         viewedOn: viewedOn,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [LookingForView]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  LookingForView copyWith({
    Object? id = _Undefined,
    int? studentId,
    int? postId,
    DateTime? viewedOn,
    DateTime? createdAt,
  }) {
    return LookingForView(
      id: id is int? ? id : this.id,
      studentId: studentId ?? this.studentId,
      postId: postId ?? this.postId,
      viewedOn: viewedOn ?? this.viewedOn,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class LookingForViewUpdateTable extends _is.UpdateTable<LookingForViewTable> {
  LookingForViewUpdateTable(super.table);

  _is.ColumnValue<int, int> studentId(int value) => _is.ColumnValue(
    table.studentId,
    value,
  );

  _is.ColumnValue<int, int> postId(int value) => _is.ColumnValue(
    table.postId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> viewedOn(DateTime value) =>
      _is.ColumnValue(
        table.viewedOn,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class LookingForViewTable extends _is.Table<int?> {
  LookingForViewTable({super.tableRelation})
    : super(tableName: 'looking_for_view') {
    updateTable = LookingForViewUpdateTable(this);
    studentId = _is.ColumnInt(
      'student_id',
      this,
      fieldName: 'studentId',
    );
    postId = _is.ColumnInt(
      'post_id',
      this,
      fieldName: 'postId',
    );
    viewedOn = _is.ColumnDateTime(
      'viewed_on',
      this,
      fieldName: 'viewedOn',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final LookingForViewUpdateTable updateTable;

  late final _is.ColumnInt studentId;

  late final _is.ColumnInt postId;

  late final _is.ColumnDateTime viewedOn;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    studentId,
    postId,
    viewedOn,
    createdAt,
  ];
}

class LookingForViewInclude extends _is.IncludeObject {
  LookingForViewInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => LookingForView.t;
}

class LookingForViewIncludeList extends _is.IncludeList {
  LookingForViewIncludeList._({
    _is.WhereExpressionBuilder<LookingForViewTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(LookingForView.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => LookingForView.t;
}

class LookingForViewRepository {
  const LookingForViewRepository._();

  /// Returns a list of [LookingForView]s matching the given query parameters.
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
  Future<List<LookingForView>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LookingForViewTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LookingForViewTable>? orderBy,
    _is.OrderByListBuilder<LookingForViewTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<LookingForView>(
      where: where?.call(LookingForView.t),
      orderBy: orderBy?.call(LookingForView.t),
      orderByList: orderByList?.call(LookingForView.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [LookingForView]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `LookingForView.t`.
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
  _ida.Stream<List<LookingForView>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LookingForViewTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LookingForViewTable>? orderBy,
    _is.OrderByListBuilder<LookingForViewTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<LookingForView>(
      where: where?.call(LookingForView.t),
      orderBy: orderBy?.call(LookingForView.t),
      orderByList: orderByList?.call(LookingForView.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [LookingForView] matching the given query parameters.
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
  Future<LookingForView?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LookingForViewTable>? where,
    int? offset,
    _is.OrderByBuilder<LookingForViewTable>? orderBy,
    _is.OrderByListBuilder<LookingForViewTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<LookingForView>(
      where: where?.call(LookingForView.t),
      orderBy: orderBy?.call(LookingForView.t),
      orderByList: orderByList?.call(LookingForView.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [LookingForView] by its [id] or null if no such row exists.
  Future<LookingForView?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<LookingForView>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [LookingForView]s in the list and returns the inserted rows.
  ///
  /// The returned [LookingForView]s will have their `id` fields set.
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
  Future<List<LookingForView>> insert(
    _is.DatabaseSession session,
    List<LookingForView> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<LookingForView>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [LookingForView] and returns the inserted row.
  ///
  /// The returned [LookingForView] will have its `id` field set.
  Future<LookingForView> insertRow(
    _is.DatabaseSession session,
    LookingForView row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<LookingForView>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [LookingForView]s in the list and returns the resulting rows.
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
  /// The returned [LookingForView]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LookingForView>> upsert(
    _is.DatabaseSession session,
    List<LookingForView> rows, {
    required _is.ColumnSelections<LookingForViewTable> conflictColumns,
    _is.ColumnSelections<LookingForViewTable>? updateColumns,
    _is.WhereExpressionBuilder<LookingForViewTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<LookingForView>(
      rows,
      conflictColumns: conflictColumns(LookingForView.t),
      updateColumns: updateColumns?.call(LookingForView.t),
      updateWhere: updateWhere?.call(LookingForView.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [LookingForView] and returns the resulting row.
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
  /// The returned [LookingForView] will have its `id` field set.
  Future<LookingForView?> upsertRow(
    _is.DatabaseSession session,
    LookingForView row, {
    required _is.ColumnSelections<LookingForViewTable> conflictColumns,
    _is.ColumnSelections<LookingForViewTable>? updateColumns,
    _is.WhereExpressionBuilder<LookingForViewTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<LookingForView>(
      row,
      conflictColumns: conflictColumns(LookingForView.t),
      updateColumns: updateColumns?.call(LookingForView.t),
      updateWhere: updateWhere?.call(LookingForView.t),
      transaction: transaction,
    );
  }

  /// Updates all [LookingForView]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LookingForView>> update(
    _is.DatabaseSession session,
    List<LookingForView> rows, {
    _is.ColumnSelections<LookingForViewTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<LookingForView>(
      rows,
      columns: columns?.call(LookingForView.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [LookingForView]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<LookingForView> updateRow(
    _is.DatabaseSession session,
    LookingForView row, {
    _is.ColumnSelections<LookingForViewTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<LookingForView>(
      row,
      columns: columns?.call(LookingForView.t),
      transaction: transaction,
    );
  }

  /// Updates a single [LookingForView] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<LookingForView?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<LookingForViewUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<LookingForView>(
      id,
      columnValues: columnValues(LookingForView.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [LookingForView]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LookingForView>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<LookingForViewUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<LookingForViewTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LookingForViewTable>? orderBy,
    _is.OrderByListBuilder<LookingForViewTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<LookingForView>(
      columnValues: columnValues(LookingForView.t.updateTable),
      where: where(LookingForView.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LookingForView.t),
      orderByList: orderByList?.call(LookingForView.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [LookingForView]s in the list and returns the deleted rows.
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
  Future<List<LookingForView>> delete(
    _is.DatabaseSession session,
    List<LookingForView> rows, {
    _is.OrderByBuilder<LookingForViewTable>? orderBy,
    _is.OrderByListBuilder<LookingForViewTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<LookingForView>(
      rows,
      orderBy: orderBy?.call(LookingForView.t),
      orderByList: orderByList?.call(LookingForView.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [LookingForView].
  Future<LookingForView> deleteRow(
    _is.DatabaseSession session,
    LookingForView row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<LookingForView>(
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
  Future<List<LookingForView>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<LookingForViewTable> where,
    _is.OrderByBuilder<LookingForViewTable>? orderBy,
    _is.OrderByListBuilder<LookingForViewTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<LookingForView>(
      where: where(LookingForView.t),
      orderBy: orderBy?.call(LookingForView.t),
      orderByList: orderByList?.call(LookingForView.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LookingForViewTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<LookingForView>(
      where: where?.call(LookingForView.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [LookingForView] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<LookingForViewTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<LookingForView>(
      where: where(LookingForView.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
