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

abstract class ListingView
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  ListingView._({
    this.id,
    required this.studentId,
    required this.listingId,
    required this.viewedOn,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory ListingView({
    int? id,
    required int studentId,
    required int listingId,
    required DateTime viewedOn,
    DateTime? createdAt,
  }) = _ListingViewImpl;

  factory ListingView.fromJson(Map<String, dynamic> jsonSerialization) {
    return ListingView(
      id: jsonSerialization['id'] as int?,
      studentId: jsonSerialization['studentId'] as int,
      listingId: jsonSerialization['listingId'] as int,
      viewedOn: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['viewedOn'],
      ),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = ListingViewTable();

  static const db = ListingViewRepository._();

  @override
  int? id;

  int studentId;

  int listingId;

  DateTime viewedOn;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ListingView]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ListingView copyWith({
    int? id,
    int? studentId,
    int? listingId,
    DateTime? viewedOn,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ListingView',
      if (id != null) 'id': id,
      'studentId': studentId,
      'listingId': listingId,
      'viewedOn': viewedOn.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ListingViewInclude include() {
    return ListingViewInclude._();
  }

  static ListingViewIncludeList includeList({
    _is.WhereExpressionBuilder<ListingViewTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ListingViewTable>? orderBy,
    _is.OrderByListBuilder<ListingViewTable>? orderByList,
    ListingViewInclude? include,
  }) {
    return ListingViewIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ListingView.t),
      orderByList: orderByList?.call(ListingView.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ListingViewImpl extends ListingView {
  _ListingViewImpl({
    int? id,
    required int studentId,
    required int listingId,
    required DateTime viewedOn,
    DateTime? createdAt,
  }) : super._(
         id: id,
         studentId: studentId,
         listingId: listingId,
         viewedOn: viewedOn,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [ListingView]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ListingView copyWith({
    Object? id = _Undefined,
    int? studentId,
    int? listingId,
    DateTime? viewedOn,
    DateTime? createdAt,
  }) {
    return ListingView(
      id: id is int? ? id : this.id,
      studentId: studentId ?? this.studentId,
      listingId: listingId ?? this.listingId,
      viewedOn: viewedOn ?? this.viewedOn,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class ListingViewUpdateTable extends _is.UpdateTable<ListingViewTable> {
  ListingViewUpdateTable(super.table);

  _is.ColumnValue<int, int> studentId(int value) => _is.ColumnValue(
    table.studentId,
    value,
  );

  _is.ColumnValue<int, int> listingId(int value) => _is.ColumnValue(
    table.listingId,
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

class ListingViewTable extends _is.Table<int?> {
  ListingViewTable({super.tableRelation}) : super(tableName: 'listing_view') {
    updateTable = ListingViewUpdateTable(this);
    studentId = _is.ColumnInt(
      'student_id',
      this,
      fieldName: 'studentId',
    );
    listingId = _is.ColumnInt(
      'listing_id',
      this,
      fieldName: 'listingId',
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

  late final ListingViewUpdateTable updateTable;

  late final _is.ColumnInt studentId;

  late final _is.ColumnInt listingId;

  late final _is.ColumnDateTime viewedOn;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    studentId,
    listingId,
    viewedOn,
    createdAt,
  ];
}

class ListingViewInclude extends _is.IncludeObject {
  ListingViewInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => ListingView.t;
}

class ListingViewIncludeList extends _is.IncludeList {
  ListingViewIncludeList._({
    _is.WhereExpressionBuilder<ListingViewTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ListingView.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ListingView.t;
}

class ListingViewRepository {
  const ListingViewRepository._();

  /// Returns a list of [ListingView]s matching the given query parameters.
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
  Future<List<ListingView>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ListingViewTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ListingViewTable>? orderBy,
    _is.OrderByListBuilder<ListingViewTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ListingView>(
      where: where?.call(ListingView.t),
      orderBy: orderBy?.call(ListingView.t),
      orderByList: orderByList?.call(ListingView.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ListingView]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ListingView.t`.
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
  _ida.Stream<List<ListingView>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ListingViewTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ListingViewTable>? orderBy,
    _is.OrderByListBuilder<ListingViewTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ListingView>(
      where: where?.call(ListingView.t),
      orderBy: orderBy?.call(ListingView.t),
      orderByList: orderByList?.call(ListingView.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ListingView] matching the given query parameters.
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
  Future<ListingView?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ListingViewTable>? where,
    int? offset,
    _is.OrderByBuilder<ListingViewTable>? orderBy,
    _is.OrderByListBuilder<ListingViewTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ListingView>(
      where: where?.call(ListingView.t),
      orderBy: orderBy?.call(ListingView.t),
      orderByList: orderByList?.call(ListingView.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ListingView] by its [id] or null if no such row exists.
  Future<ListingView?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ListingView>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ListingView]s in the list and returns the inserted rows.
  ///
  /// The returned [ListingView]s will have their `id` fields set.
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
  Future<List<ListingView>> insert(
    _is.DatabaseSession session,
    List<ListingView> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ListingView>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ListingView] and returns the inserted row.
  ///
  /// The returned [ListingView] will have its `id` field set.
  Future<ListingView> insertRow(
    _is.DatabaseSession session,
    ListingView row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ListingView>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ListingView]s in the list and returns the resulting rows.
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
  /// The returned [ListingView]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ListingView>> upsert(
    _is.DatabaseSession session,
    List<ListingView> rows, {
    required _is.ColumnSelections<ListingViewTable> conflictColumns,
    _is.ColumnSelections<ListingViewTable>? updateColumns,
    _is.WhereExpressionBuilder<ListingViewTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ListingView>(
      rows,
      conflictColumns: conflictColumns(ListingView.t),
      updateColumns: updateColumns?.call(ListingView.t),
      updateWhere: updateWhere?.call(ListingView.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ListingView] and returns the resulting row.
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
  /// The returned [ListingView] will have its `id` field set.
  Future<ListingView?> upsertRow(
    _is.DatabaseSession session,
    ListingView row, {
    required _is.ColumnSelections<ListingViewTable> conflictColumns,
    _is.ColumnSelections<ListingViewTable>? updateColumns,
    _is.WhereExpressionBuilder<ListingViewTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ListingView>(
      row,
      conflictColumns: conflictColumns(ListingView.t),
      updateColumns: updateColumns?.call(ListingView.t),
      updateWhere: updateWhere?.call(ListingView.t),
      transaction: transaction,
    );
  }

  /// Updates all [ListingView]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ListingView>> update(
    _is.DatabaseSession session,
    List<ListingView> rows, {
    _is.ColumnSelections<ListingViewTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ListingView>(
      rows,
      columns: columns?.call(ListingView.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ListingView]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ListingView> updateRow(
    _is.DatabaseSession session,
    ListingView row, {
    _is.ColumnSelections<ListingViewTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ListingView>(
      row,
      columns: columns?.call(ListingView.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ListingView] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ListingView?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ListingViewUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ListingView>(
      id,
      columnValues: columnValues(ListingView.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ListingView]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ListingView>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ListingViewUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<ListingViewTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ListingViewTable>? orderBy,
    _is.OrderByListBuilder<ListingViewTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ListingView>(
      columnValues: columnValues(ListingView.t.updateTable),
      where: where(ListingView.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ListingView.t),
      orderByList: orderByList?.call(ListingView.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ListingView]s in the list and returns the deleted rows.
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
  Future<List<ListingView>> delete(
    _is.DatabaseSession session,
    List<ListingView> rows, {
    _is.OrderByBuilder<ListingViewTable>? orderBy,
    _is.OrderByListBuilder<ListingViewTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ListingView>(
      rows,
      orderBy: orderBy?.call(ListingView.t),
      orderByList: orderByList?.call(ListingView.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ListingView].
  Future<ListingView> deleteRow(
    _is.DatabaseSession session,
    ListingView row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ListingView>(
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
  Future<List<ListingView>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ListingViewTable> where,
    _is.OrderByBuilder<ListingViewTable>? orderBy,
    _is.OrderByListBuilder<ListingViewTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ListingView>(
      where: where(ListingView.t),
      orderBy: orderBy?.call(ListingView.t),
      orderByList: orderByList?.call(ListingView.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ListingViewTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ListingView>(
      where: where?.call(ListingView.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ListingView] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ListingViewTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ListingView>(
      where: where(ListingView.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
