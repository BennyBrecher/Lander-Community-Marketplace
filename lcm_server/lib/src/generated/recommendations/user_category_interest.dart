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

abstract class UserCategoryInterest
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  UserCategoryInterest._({
    this.id,
    required this.studentId,
    required this.categoryId,
    double? score,
    DateTime? updatedAt,
    DateTime? createdAt,
  }) : score = score ?? 0.0,
       updatedAt = updatedAt ?? DateTime.now(),
       createdAt = createdAt ?? DateTime.now();

  factory UserCategoryInterest({
    int? id,
    required int studentId,
    required int categoryId,
    double? score,
    DateTime? updatedAt,
    DateTime? createdAt,
  }) = _UserCategoryInterestImpl;

  factory UserCategoryInterest.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return UserCategoryInterest(
      id: jsonSerialization['id'] as int?,
      studentId: jsonSerialization['studentId'] as int,
      categoryId: jsonSerialization['categoryId'] as int,
      score: (jsonSerialization['score'] as num?)?.toDouble(),
      updatedAt: jsonSerialization['updatedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['updatedAt']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = UserCategoryInterestTable();

  static const db = UserCategoryInterestRepository._();

  @override
  int? id;

  int studentId;

  int categoryId;

  double score;

  DateTime updatedAt;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [UserCategoryInterest]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  UserCategoryInterest copyWith({
    int? id,
    int? studentId,
    int? categoryId,
    double? score,
    DateTime? updatedAt,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'UserCategoryInterest',
      if (id != null) 'id': id,
      'studentId': studentId,
      'categoryId': categoryId,
      'score': score,
      'updatedAt': updatedAt.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static UserCategoryInterestInclude include() {
    return UserCategoryInterestInclude._();
  }

  static UserCategoryInterestIncludeList includeList({
    _is.WhereExpressionBuilder<UserCategoryInterestTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<UserCategoryInterestTable>? orderBy,
    _is.OrderByListBuilder<UserCategoryInterestTable>? orderByList,
    UserCategoryInterestInclude? include,
  }) {
    return UserCategoryInterestIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(UserCategoryInterest.t),
      orderByList: orderByList?.call(UserCategoryInterest.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UserCategoryInterestImpl extends UserCategoryInterest {
  _UserCategoryInterestImpl({
    int? id,
    required int studentId,
    required int categoryId,
    double? score,
    DateTime? updatedAt,
    DateTime? createdAt,
  }) : super._(
         id: id,
         studentId: studentId,
         categoryId: categoryId,
         score: score,
         updatedAt: updatedAt,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [UserCategoryInterest]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  UserCategoryInterest copyWith({
    Object? id = _Undefined,
    int? studentId,
    int? categoryId,
    double? score,
    DateTime? updatedAt,
    DateTime? createdAt,
  }) {
    return UserCategoryInterest(
      id: id is int? ? id : this.id,
      studentId: studentId ?? this.studentId,
      categoryId: categoryId ?? this.categoryId,
      score: score ?? this.score,
      updatedAt: updatedAt ?? this.updatedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class UserCategoryInterestUpdateTable
    extends _is.UpdateTable<UserCategoryInterestTable> {
  UserCategoryInterestUpdateTable(super.table);

  _is.ColumnValue<int, int> studentId(int value) => _is.ColumnValue(
    table.studentId,
    value,
  );

  _is.ColumnValue<int, int> categoryId(int value) => _is.ColumnValue(
    table.categoryId,
    value,
  );

  _is.ColumnValue<double, double> score(double value) => _is.ColumnValue(
    table.score,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> updatedAt(DateTime value) =>
      _is.ColumnValue(
        table.updatedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class UserCategoryInterestTable extends _is.Table<int?> {
  UserCategoryInterestTable({super.tableRelation})
    : super(tableName: 'user_category_interest') {
    updateTable = UserCategoryInterestUpdateTable(this);
    studentId = _is.ColumnInt(
      'student_id',
      this,
      fieldName: 'studentId',
    );
    categoryId = _is.ColumnInt(
      'category_id',
      this,
      fieldName: 'categoryId',
    );
    score = _is.ColumnDouble(
      'score',
      this,
      hasDefault: true,
    );
    updatedAt = _is.ColumnDateTime(
      'updated_at',
      this,
      hasDefault: true,
      fieldName: 'updatedAt',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final UserCategoryInterestUpdateTable updateTable;

  late final _is.ColumnInt studentId;

  late final _is.ColumnInt categoryId;

  late final _is.ColumnDouble score;

  late final _is.ColumnDateTime updatedAt;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    studentId,
    categoryId,
    score,
    updatedAt,
    createdAt,
  ];
}

class UserCategoryInterestInclude extends _is.IncludeObject {
  UserCategoryInterestInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => UserCategoryInterest.t;
}

class UserCategoryInterestIncludeList extends _is.IncludeList {
  UserCategoryInterestIncludeList._({
    _is.WhereExpressionBuilder<UserCategoryInterestTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(UserCategoryInterest.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => UserCategoryInterest.t;
}

class UserCategoryInterestRepository {
  const UserCategoryInterestRepository._();

  /// Returns a list of [UserCategoryInterest]s matching the given query parameters.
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
  Future<List<UserCategoryInterest>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<UserCategoryInterestTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<UserCategoryInterestTable>? orderBy,
    _is.OrderByListBuilder<UserCategoryInterestTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<UserCategoryInterest>(
      where: where?.call(UserCategoryInterest.t),
      orderBy: orderBy?.call(UserCategoryInterest.t),
      orderByList: orderByList?.call(UserCategoryInterest.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [UserCategoryInterest]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `UserCategoryInterest.t`.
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
  _ida.Stream<List<UserCategoryInterest>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<UserCategoryInterestTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<UserCategoryInterestTable>? orderBy,
    _is.OrderByListBuilder<UserCategoryInterestTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<UserCategoryInterest>(
      where: where?.call(UserCategoryInterest.t),
      orderBy: orderBy?.call(UserCategoryInterest.t),
      orderByList: orderByList?.call(UserCategoryInterest.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [UserCategoryInterest] matching the given query parameters.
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
  Future<UserCategoryInterest?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<UserCategoryInterestTable>? where,
    int? offset,
    _is.OrderByBuilder<UserCategoryInterestTable>? orderBy,
    _is.OrderByListBuilder<UserCategoryInterestTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<UserCategoryInterest>(
      where: where?.call(UserCategoryInterest.t),
      orderBy: orderBy?.call(UserCategoryInterest.t),
      orderByList: orderByList?.call(UserCategoryInterest.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [UserCategoryInterest] by its [id] or null if no such row exists.
  Future<UserCategoryInterest?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<UserCategoryInterest>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [UserCategoryInterest]s in the list and returns the inserted rows.
  ///
  /// The returned [UserCategoryInterest]s will have their `id` fields set.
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
  Future<List<UserCategoryInterest>> insert(
    _is.DatabaseSession session,
    List<UserCategoryInterest> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<UserCategoryInterest>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [UserCategoryInterest] and returns the inserted row.
  ///
  /// The returned [UserCategoryInterest] will have its `id` field set.
  Future<UserCategoryInterest> insertRow(
    _is.DatabaseSession session,
    UserCategoryInterest row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<UserCategoryInterest>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [UserCategoryInterest]s in the list and returns the resulting rows.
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
  /// The returned [UserCategoryInterest]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<UserCategoryInterest>> upsert(
    _is.DatabaseSession session,
    List<UserCategoryInterest> rows, {
    required _is.ColumnSelections<UserCategoryInterestTable> conflictColumns,
    _is.ColumnSelections<UserCategoryInterestTable>? updateColumns,
    _is.WhereExpressionBuilder<UserCategoryInterestTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<UserCategoryInterest>(
      rows,
      conflictColumns: conflictColumns(UserCategoryInterest.t),
      updateColumns: updateColumns?.call(UserCategoryInterest.t),
      updateWhere: updateWhere?.call(UserCategoryInterest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [UserCategoryInterest] and returns the resulting row.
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
  /// The returned [UserCategoryInterest] will have its `id` field set.
  Future<UserCategoryInterest?> upsertRow(
    _is.DatabaseSession session,
    UserCategoryInterest row, {
    required _is.ColumnSelections<UserCategoryInterestTable> conflictColumns,
    _is.ColumnSelections<UserCategoryInterestTable>? updateColumns,
    _is.WhereExpressionBuilder<UserCategoryInterestTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<UserCategoryInterest>(
      row,
      conflictColumns: conflictColumns(UserCategoryInterest.t),
      updateColumns: updateColumns?.call(UserCategoryInterest.t),
      updateWhere: updateWhere?.call(UserCategoryInterest.t),
      transaction: transaction,
    );
  }

  /// Updates all [UserCategoryInterest]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<UserCategoryInterest>> update(
    _is.DatabaseSession session,
    List<UserCategoryInterest> rows, {
    _is.ColumnSelections<UserCategoryInterestTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<UserCategoryInterest>(
      rows,
      columns: columns?.call(UserCategoryInterest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [UserCategoryInterest]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<UserCategoryInterest> updateRow(
    _is.DatabaseSession session,
    UserCategoryInterest row, {
    _is.ColumnSelections<UserCategoryInterestTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<UserCategoryInterest>(
      row,
      columns: columns?.call(UserCategoryInterest.t),
      transaction: transaction,
    );
  }

  /// Updates a single [UserCategoryInterest] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<UserCategoryInterest?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<UserCategoryInterestUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<UserCategoryInterest>(
      id,
      columnValues: columnValues(UserCategoryInterest.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [UserCategoryInterest]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<UserCategoryInterest>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<UserCategoryInterestUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<UserCategoryInterestTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<UserCategoryInterestTable>? orderBy,
    _is.OrderByListBuilder<UserCategoryInterestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<UserCategoryInterest>(
      columnValues: columnValues(UserCategoryInterest.t.updateTable),
      where: where(UserCategoryInterest.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(UserCategoryInterest.t),
      orderByList: orderByList?.call(UserCategoryInterest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [UserCategoryInterest]s in the list and returns the deleted rows.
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
  Future<List<UserCategoryInterest>> delete(
    _is.DatabaseSession session,
    List<UserCategoryInterest> rows, {
    _is.OrderByBuilder<UserCategoryInterestTable>? orderBy,
    _is.OrderByListBuilder<UserCategoryInterestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<UserCategoryInterest>(
      rows,
      orderBy: orderBy?.call(UserCategoryInterest.t),
      orderByList: orderByList?.call(UserCategoryInterest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [UserCategoryInterest].
  Future<UserCategoryInterest> deleteRow(
    _is.DatabaseSession session,
    UserCategoryInterest row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<UserCategoryInterest>(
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
  Future<List<UserCategoryInterest>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<UserCategoryInterestTable> where,
    _is.OrderByBuilder<UserCategoryInterestTable>? orderBy,
    _is.OrderByListBuilder<UserCategoryInterestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<UserCategoryInterest>(
      where: where(UserCategoryInterest.t),
      orderBy: orderBy?.call(UserCategoryInterest.t),
      orderByList: orderByList?.call(UserCategoryInterest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<UserCategoryInterestTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<UserCategoryInterest>(
      where: where?.call(UserCategoryInterest.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [UserCategoryInterest] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<UserCategoryInterestTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<UserCategoryInterest>(
      where: where(UserCategoryInterest.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
