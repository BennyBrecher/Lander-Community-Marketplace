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
import '../notifications/auction_follow_source.dart' as _iwnl6z8m;

abstract class AuctionFollow
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  AuctionFollow._({
    this.id,
    required this.auctionId,
    required this.studentId,
    required this.source,
    bool? notify,
    DateTime? createdAt,
  }) : notify = notify ?? true,
       createdAt = createdAt ?? DateTime.now();

  factory AuctionFollow({
    int? id,
    required int auctionId,
    required int studentId,
    required _iwnl6z8m.AuctionFollowSource source,
    bool? notify,
    DateTime? createdAt,
  }) = _AuctionFollowImpl;

  factory AuctionFollow.fromJson(Map<String, dynamic> jsonSerialization) {
    return AuctionFollow(
      id: jsonSerialization['id'] as int?,
      auctionId: jsonSerialization['auctionId'] as int,
      studentId: jsonSerialization['studentId'] as int,
      source: _iwnl6z8m.AuctionFollowSource.fromJson(
        (jsonSerialization['source'] as String),
      ),
      notify: jsonSerialization['notify'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(jsonSerialization['notify']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = AuctionFollowTable();

  static const db = AuctionFollowRepository._();

  @override
  int? id;

  int auctionId;

  int studentId;

  _iwnl6z8m.AuctionFollowSource source;

  bool notify;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [AuctionFollow]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AuctionFollow copyWith({
    int? id,
    int? auctionId,
    int? studentId,
    _iwnl6z8m.AuctionFollowSource? source,
    bool? notify,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AuctionFollow',
      if (id != null) 'id': id,
      'auctionId': auctionId,
      'studentId': studentId,
      'source': source.toJson(),
      'notify': notify,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static AuctionFollowInclude include() {
    return AuctionFollowInclude._();
  }

  static AuctionFollowIncludeList includeList({
    _is.WhereExpressionBuilder<AuctionFollowTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AuctionFollowTable>? orderBy,
    _is.OrderByListBuilder<AuctionFollowTable>? orderByList,
    AuctionFollowInclude? include,
  }) {
    return AuctionFollowIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AuctionFollow.t),
      orderByList: orderByList?.call(AuctionFollow.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AuctionFollowImpl extends AuctionFollow {
  _AuctionFollowImpl({
    int? id,
    required int auctionId,
    required int studentId,
    required _iwnl6z8m.AuctionFollowSource source,
    bool? notify,
    DateTime? createdAt,
  }) : super._(
         id: id,
         auctionId: auctionId,
         studentId: studentId,
         source: source,
         notify: notify,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [AuctionFollow]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AuctionFollow copyWith({
    Object? id = _Undefined,
    int? auctionId,
    int? studentId,
    _iwnl6z8m.AuctionFollowSource? source,
    bool? notify,
    DateTime? createdAt,
  }) {
    return AuctionFollow(
      id: id is int? ? id : this.id,
      auctionId: auctionId ?? this.auctionId,
      studentId: studentId ?? this.studentId,
      source: source ?? this.source,
      notify: notify ?? this.notify,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class AuctionFollowUpdateTable extends _is.UpdateTable<AuctionFollowTable> {
  AuctionFollowUpdateTable(super.table);

  _is.ColumnValue<int, int> auctionId(int value) => _is.ColumnValue(
    table.auctionId,
    value,
  );

  _is.ColumnValue<int, int> studentId(int value) => _is.ColumnValue(
    table.studentId,
    value,
  );

  _is.ColumnValue<_iwnl6z8m.AuctionFollowSource, _iwnl6z8m.AuctionFollowSource>
  source(_iwnl6z8m.AuctionFollowSource value) => _is.ColumnValue(
    table.source,
    value,
  );

  _is.ColumnValue<bool, bool> notify(bool value) => _is.ColumnValue(
    table.notify,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class AuctionFollowTable extends _is.Table<int?> {
  AuctionFollowTable({super.tableRelation})
    : super(tableName: 'auction_follow') {
    updateTable = AuctionFollowUpdateTable(this);
    auctionId = _is.ColumnInt(
      'auction_id',
      this,
      fieldName: 'auctionId',
    );
    studentId = _is.ColumnInt(
      'student_id',
      this,
      fieldName: 'studentId',
    );
    source = _is.ColumnEnum(
      'source',
      this,
      _is.EnumSerialization.byName,
    );
    notify = _is.ColumnBool(
      'notify',
      this,
      hasDefault: true,
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final AuctionFollowUpdateTable updateTable;

  late final _is.ColumnInt auctionId;

  late final _is.ColumnInt studentId;

  late final _is.ColumnEnum<_iwnl6z8m.AuctionFollowSource> source;

  late final _is.ColumnBool notify;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    auctionId,
    studentId,
    source,
    notify,
    createdAt,
  ];
}

class AuctionFollowInclude extends _is.IncludeObject {
  AuctionFollowInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => AuctionFollow.t;
}

class AuctionFollowIncludeList extends _is.IncludeList {
  AuctionFollowIncludeList._({
    _is.WhereExpressionBuilder<AuctionFollowTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(AuctionFollow.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => AuctionFollow.t;
}

class AuctionFollowRepository {
  const AuctionFollowRepository._();

  /// Returns a list of [AuctionFollow]s matching the given query parameters.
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
  Future<List<AuctionFollow>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AuctionFollowTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AuctionFollowTable>? orderBy,
    _is.OrderByListBuilder<AuctionFollowTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<AuctionFollow>(
      where: where?.call(AuctionFollow.t),
      orderBy: orderBy?.call(AuctionFollow.t),
      orderByList: orderByList?.call(AuctionFollow.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [AuctionFollow]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `AuctionFollow.t`.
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
  _ida.Stream<List<AuctionFollow>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AuctionFollowTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AuctionFollowTable>? orderBy,
    _is.OrderByListBuilder<AuctionFollowTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<AuctionFollow>(
      where: where?.call(AuctionFollow.t),
      orderBy: orderBy?.call(AuctionFollow.t),
      orderByList: orderByList?.call(AuctionFollow.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [AuctionFollow] matching the given query parameters.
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
  Future<AuctionFollow?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AuctionFollowTable>? where,
    int? offset,
    _is.OrderByBuilder<AuctionFollowTable>? orderBy,
    _is.OrderByListBuilder<AuctionFollowTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<AuctionFollow>(
      where: where?.call(AuctionFollow.t),
      orderBy: orderBy?.call(AuctionFollow.t),
      orderByList: orderByList?.call(AuctionFollow.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [AuctionFollow] by its [id] or null if no such row exists.
  Future<AuctionFollow?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<AuctionFollow>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [AuctionFollow]s in the list and returns the inserted rows.
  ///
  /// The returned [AuctionFollow]s will have their `id` fields set.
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
  Future<List<AuctionFollow>> insert(
    _is.DatabaseSession session,
    List<AuctionFollow> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<AuctionFollow>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [AuctionFollow] and returns the inserted row.
  ///
  /// The returned [AuctionFollow] will have its `id` field set.
  Future<AuctionFollow> insertRow(
    _is.DatabaseSession session,
    AuctionFollow row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<AuctionFollow>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [AuctionFollow]s in the list and returns the resulting rows.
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
  /// The returned [AuctionFollow]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AuctionFollow>> upsert(
    _is.DatabaseSession session,
    List<AuctionFollow> rows, {
    required _is.ColumnSelections<AuctionFollowTable> conflictColumns,
    _is.ColumnSelections<AuctionFollowTable>? updateColumns,
    _is.WhereExpressionBuilder<AuctionFollowTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<AuctionFollow>(
      rows,
      conflictColumns: conflictColumns(AuctionFollow.t),
      updateColumns: updateColumns?.call(AuctionFollow.t),
      updateWhere: updateWhere?.call(AuctionFollow.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [AuctionFollow] and returns the resulting row.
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
  /// The returned [AuctionFollow] will have its `id` field set.
  Future<AuctionFollow?> upsertRow(
    _is.DatabaseSession session,
    AuctionFollow row, {
    required _is.ColumnSelections<AuctionFollowTable> conflictColumns,
    _is.ColumnSelections<AuctionFollowTable>? updateColumns,
    _is.WhereExpressionBuilder<AuctionFollowTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<AuctionFollow>(
      row,
      conflictColumns: conflictColumns(AuctionFollow.t),
      updateColumns: updateColumns?.call(AuctionFollow.t),
      updateWhere: updateWhere?.call(AuctionFollow.t),
      transaction: transaction,
    );
  }

  /// Updates all [AuctionFollow]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AuctionFollow>> update(
    _is.DatabaseSession session,
    List<AuctionFollow> rows, {
    _is.ColumnSelections<AuctionFollowTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<AuctionFollow>(
      rows,
      columns: columns?.call(AuctionFollow.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [AuctionFollow]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<AuctionFollow> updateRow(
    _is.DatabaseSession session,
    AuctionFollow row, {
    _is.ColumnSelections<AuctionFollowTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<AuctionFollow>(
      row,
      columns: columns?.call(AuctionFollow.t),
      transaction: transaction,
    );
  }

  /// Updates a single [AuctionFollow] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<AuctionFollow?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<AuctionFollowUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<AuctionFollow>(
      id,
      columnValues: columnValues(AuctionFollow.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [AuctionFollow]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AuctionFollow>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<AuctionFollowUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<AuctionFollowTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AuctionFollowTable>? orderBy,
    _is.OrderByListBuilder<AuctionFollowTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<AuctionFollow>(
      columnValues: columnValues(AuctionFollow.t.updateTable),
      where: where(AuctionFollow.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AuctionFollow.t),
      orderByList: orderByList?.call(AuctionFollow.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [AuctionFollow]s in the list and returns the deleted rows.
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
  Future<List<AuctionFollow>> delete(
    _is.DatabaseSession session,
    List<AuctionFollow> rows, {
    _is.OrderByBuilder<AuctionFollowTable>? orderBy,
    _is.OrderByListBuilder<AuctionFollowTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<AuctionFollow>(
      rows,
      orderBy: orderBy?.call(AuctionFollow.t),
      orderByList: orderByList?.call(AuctionFollow.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [AuctionFollow].
  Future<AuctionFollow> deleteRow(
    _is.DatabaseSession session,
    AuctionFollow row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<AuctionFollow>(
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
  Future<List<AuctionFollow>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AuctionFollowTable> where,
    _is.OrderByBuilder<AuctionFollowTable>? orderBy,
    _is.OrderByListBuilder<AuctionFollowTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<AuctionFollow>(
      where: where(AuctionFollow.t),
      orderBy: orderBy?.call(AuctionFollow.t),
      orderByList: orderByList?.call(AuctionFollow.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AuctionFollowTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<AuctionFollow>(
      where: where?.call(AuctionFollow.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [AuctionFollow] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AuctionFollowTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<AuctionFollow>(
      where: where(AuctionFollow.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
