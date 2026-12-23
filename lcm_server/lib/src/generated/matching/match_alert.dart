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
import '../businesses/answer_target_kind.dart' as _iu8fvgcj;

abstract class MatchAlert
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  MatchAlert._({
    this.id,
    required this.postId,
    required this.recipientId,
    required this.targetKind,
    required this.targetId,
    this.notificationId,
    required this.score,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory MatchAlert({
    int? id,
    required int postId,
    required int recipientId,
    required _iu8fvgcj.AnswerTargetKind targetKind,
    required int targetId,
    int? notificationId,
    required double score,
    DateTime? createdAt,
  }) = _MatchAlertImpl;

  factory MatchAlert.fromJson(Map<String, dynamic> jsonSerialization) {
    return MatchAlert(
      id: jsonSerialization['id'] as int?,
      postId: jsonSerialization['postId'] as int,
      recipientId: jsonSerialization['recipientId'] as int,
      targetKind: _iu8fvgcj.AnswerTargetKind.fromJson(
        (jsonSerialization['targetKind'] as String),
      ),
      targetId: jsonSerialization['targetId'] as int,
      notificationId: jsonSerialization['notificationId'] as int?,
      score: (jsonSerialization['score'] as num).toDouble(),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = MatchAlertTable();

  static const db = MatchAlertRepository._();

  @override
  int? id;

  int postId;

  int recipientId;

  _iu8fvgcj.AnswerTargetKind targetKind;

  int targetId;

  int? notificationId;

  double score;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [MatchAlert]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  MatchAlert copyWith({
    int? id,
    int? postId,
    int? recipientId,
    _iu8fvgcj.AnswerTargetKind? targetKind,
    int? targetId,
    int? notificationId,
    double? score,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MatchAlert',
      if (id != null) 'id': id,
      'postId': postId,
      'recipientId': recipientId,
      'targetKind': targetKind.toJson(),
      'targetId': targetId,
      if (notificationId != null) 'notificationId': notificationId,
      'score': score,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static MatchAlertInclude include() {
    return MatchAlertInclude._();
  }

  static MatchAlertIncludeList includeList({
    _is.WhereExpressionBuilder<MatchAlertTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MatchAlertTable>? orderBy,
    _is.OrderByListBuilder<MatchAlertTable>? orderByList,
    MatchAlertInclude? include,
  }) {
    return MatchAlertIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(MatchAlert.t),
      orderByList: orderByList?.call(MatchAlert.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MatchAlertImpl extends MatchAlert {
  _MatchAlertImpl({
    int? id,
    required int postId,
    required int recipientId,
    required _iu8fvgcj.AnswerTargetKind targetKind,
    required int targetId,
    int? notificationId,
    required double score,
    DateTime? createdAt,
  }) : super._(
         id: id,
         postId: postId,
         recipientId: recipientId,
         targetKind: targetKind,
         targetId: targetId,
         notificationId: notificationId,
         score: score,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [MatchAlert]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  MatchAlert copyWith({
    Object? id = _Undefined,
    int? postId,
    int? recipientId,
    _iu8fvgcj.AnswerTargetKind? targetKind,
    int? targetId,
    Object? notificationId = _Undefined,
    double? score,
    DateTime? createdAt,
  }) {
    return MatchAlert(
      id: id is int? ? id : this.id,
      postId: postId ?? this.postId,
      recipientId: recipientId ?? this.recipientId,
      targetKind: targetKind ?? this.targetKind,
      targetId: targetId ?? this.targetId,
      notificationId: notificationId is int?
          ? notificationId
          : this.notificationId,
      score: score ?? this.score,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class MatchAlertUpdateTable extends _is.UpdateTable<MatchAlertTable> {
  MatchAlertUpdateTable(super.table);

  _is.ColumnValue<int, int> postId(int value) => _is.ColumnValue(
    table.postId,
    value,
  );

  _is.ColumnValue<int, int> recipientId(int value) => _is.ColumnValue(
    table.recipientId,
    value,
  );

  _is.ColumnValue<_iu8fvgcj.AnswerTargetKind, _iu8fvgcj.AnswerTargetKind>
  targetKind(_iu8fvgcj.AnswerTargetKind value) => _is.ColumnValue(
    table.targetKind,
    value,
  );

  _is.ColumnValue<int, int> targetId(int value) => _is.ColumnValue(
    table.targetId,
    value,
  );

  _is.ColumnValue<int, int> notificationId(int? value) => _is.ColumnValue(
    table.notificationId,
    value,
  );

  _is.ColumnValue<double, double> score(double value) => _is.ColumnValue(
    table.score,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class MatchAlertTable extends _is.Table<int?> {
  MatchAlertTable({super.tableRelation}) : super(tableName: 'match_alert') {
    updateTable = MatchAlertUpdateTable(this);
    postId = _is.ColumnInt(
      'post_id',
      this,
      fieldName: 'postId',
    );
    recipientId = _is.ColumnInt(
      'recipient_id',
      this,
      fieldName: 'recipientId',
    );
    targetKind = _is.ColumnEnum(
      'target_kind',
      this,
      _is.EnumSerialization.byName,
      fieldName: 'targetKind',
    );
    targetId = _is.ColumnInt(
      'target_id',
      this,
      fieldName: 'targetId',
    );
    notificationId = _is.ColumnInt(
      'notification_id',
      this,
      fieldName: 'notificationId',
    );
    score = _is.ColumnDouble(
      'score',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final MatchAlertUpdateTable updateTable;

  late final _is.ColumnInt postId;

  late final _is.ColumnInt recipientId;

  late final _is.ColumnEnum<_iu8fvgcj.AnswerTargetKind> targetKind;

  late final _is.ColumnInt targetId;

  late final _is.ColumnInt notificationId;

  late final _is.ColumnDouble score;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    postId,
    recipientId,
    targetKind,
    targetId,
    notificationId,
    score,
    createdAt,
  ];
}

class MatchAlertInclude extends _is.IncludeObject {
  MatchAlertInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => MatchAlert.t;
}

class MatchAlertIncludeList extends _is.IncludeList {
  MatchAlertIncludeList._({
    _is.WhereExpressionBuilder<MatchAlertTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(MatchAlert.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => MatchAlert.t;
}

class MatchAlertRepository {
  const MatchAlertRepository._();

  /// Returns a list of [MatchAlert]s matching the given query parameters.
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
  Future<List<MatchAlert>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MatchAlertTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MatchAlertTable>? orderBy,
    _is.OrderByListBuilder<MatchAlertTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<MatchAlert>(
      where: where?.call(MatchAlert.t),
      orderBy: orderBy?.call(MatchAlert.t),
      orderByList: orderByList?.call(MatchAlert.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [MatchAlert]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `MatchAlert.t`.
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
  _ida.Stream<List<MatchAlert>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MatchAlertTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MatchAlertTable>? orderBy,
    _is.OrderByListBuilder<MatchAlertTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<MatchAlert>(
      where: where?.call(MatchAlert.t),
      orderBy: orderBy?.call(MatchAlert.t),
      orderByList: orderByList?.call(MatchAlert.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [MatchAlert] matching the given query parameters.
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
  Future<MatchAlert?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MatchAlertTable>? where,
    int? offset,
    _is.OrderByBuilder<MatchAlertTable>? orderBy,
    _is.OrderByListBuilder<MatchAlertTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<MatchAlert>(
      where: where?.call(MatchAlert.t),
      orderBy: orderBy?.call(MatchAlert.t),
      orderByList: orderByList?.call(MatchAlert.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [MatchAlert] by its [id] or null if no such row exists.
  Future<MatchAlert?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<MatchAlert>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [MatchAlert]s in the list and returns the inserted rows.
  ///
  /// The returned [MatchAlert]s will have their `id` fields set.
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
  Future<List<MatchAlert>> insert(
    _is.DatabaseSession session,
    List<MatchAlert> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<MatchAlert>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [MatchAlert] and returns the inserted row.
  ///
  /// The returned [MatchAlert] will have its `id` field set.
  Future<MatchAlert> insertRow(
    _is.DatabaseSession session,
    MatchAlert row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<MatchAlert>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [MatchAlert]s in the list and returns the resulting rows.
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
  /// The returned [MatchAlert]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MatchAlert>> upsert(
    _is.DatabaseSession session,
    List<MatchAlert> rows, {
    required _is.ColumnSelections<MatchAlertTable> conflictColumns,
    _is.ColumnSelections<MatchAlertTable>? updateColumns,
    _is.WhereExpressionBuilder<MatchAlertTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<MatchAlert>(
      rows,
      conflictColumns: conflictColumns(MatchAlert.t),
      updateColumns: updateColumns?.call(MatchAlert.t),
      updateWhere: updateWhere?.call(MatchAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [MatchAlert] and returns the resulting row.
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
  /// The returned [MatchAlert] will have its `id` field set.
  Future<MatchAlert?> upsertRow(
    _is.DatabaseSession session,
    MatchAlert row, {
    required _is.ColumnSelections<MatchAlertTable> conflictColumns,
    _is.ColumnSelections<MatchAlertTable>? updateColumns,
    _is.WhereExpressionBuilder<MatchAlertTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<MatchAlert>(
      row,
      conflictColumns: conflictColumns(MatchAlert.t),
      updateColumns: updateColumns?.call(MatchAlert.t),
      updateWhere: updateWhere?.call(MatchAlert.t),
      transaction: transaction,
    );
  }

  /// Updates all [MatchAlert]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MatchAlert>> update(
    _is.DatabaseSession session,
    List<MatchAlert> rows, {
    _is.ColumnSelections<MatchAlertTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<MatchAlert>(
      rows,
      columns: columns?.call(MatchAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [MatchAlert]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<MatchAlert> updateRow(
    _is.DatabaseSession session,
    MatchAlert row, {
    _is.ColumnSelections<MatchAlertTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<MatchAlert>(
      row,
      columns: columns?.call(MatchAlert.t),
      transaction: transaction,
    );
  }

  /// Updates a single [MatchAlert] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<MatchAlert?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<MatchAlertUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<MatchAlert>(
      id,
      columnValues: columnValues(MatchAlert.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [MatchAlert]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MatchAlert>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<MatchAlertUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<MatchAlertTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MatchAlertTable>? orderBy,
    _is.OrderByListBuilder<MatchAlertTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<MatchAlert>(
      columnValues: columnValues(MatchAlert.t.updateTable),
      where: where(MatchAlert.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(MatchAlert.t),
      orderByList: orderByList?.call(MatchAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [MatchAlert]s in the list and returns the deleted rows.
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
  Future<List<MatchAlert>> delete(
    _is.DatabaseSession session,
    List<MatchAlert> rows, {
    _is.OrderByBuilder<MatchAlertTable>? orderBy,
    _is.OrderByListBuilder<MatchAlertTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<MatchAlert>(
      rows,
      orderBy: orderBy?.call(MatchAlert.t),
      orderByList: orderByList?.call(MatchAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [MatchAlert].
  Future<MatchAlert> deleteRow(
    _is.DatabaseSession session,
    MatchAlert row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<MatchAlert>(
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
  Future<List<MatchAlert>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<MatchAlertTable> where,
    _is.OrderByBuilder<MatchAlertTable>? orderBy,
    _is.OrderByListBuilder<MatchAlertTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<MatchAlert>(
      where: where(MatchAlert.t),
      orderBy: orderBy?.call(MatchAlert.t),
      orderByList: orderByList?.call(MatchAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MatchAlertTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<MatchAlert>(
      where: where?.call(MatchAlert.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [MatchAlert] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<MatchAlertTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<MatchAlert>(
      where: where(MatchAlert.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
