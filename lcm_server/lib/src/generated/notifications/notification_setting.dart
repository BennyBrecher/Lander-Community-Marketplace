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
import '../notifications/notification_kind.dart' as _i3vvuwh4;

abstract class NotificationSetting
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  NotificationSetting._({
    this.id,
    required this.studentId,
    required this.kind,
    required this.pushEnabled,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory NotificationSetting({
    int? id,
    required int studentId,
    required _i3vvuwh4.NotificationKind kind,
    required bool pushEnabled,
    DateTime? createdAt,
  }) = _NotificationSettingImpl;

  factory NotificationSetting.fromJson(Map<String, dynamic> jsonSerialization) {
    return NotificationSetting(
      id: jsonSerialization['id'] as int?,
      studentId: jsonSerialization['studentId'] as int,
      kind: _i3vvuwh4.NotificationKind.fromJson(
        (jsonSerialization['kind'] as String),
      ),
      pushEnabled: _is.BoolJsonExtension.fromJson(
        jsonSerialization['pushEnabled'],
      ),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = NotificationSettingTable();

  static const db = NotificationSettingRepository._();

  @override
  int? id;

  int studentId;

  _i3vvuwh4.NotificationKind kind;

  bool pushEnabled;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [NotificationSetting]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  NotificationSetting copyWith({
    int? id,
    int? studentId,
    _i3vvuwh4.NotificationKind? kind,
    bool? pushEnabled,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NotificationSetting',
      if (id != null) 'id': id,
      'studentId': studentId,
      'kind': kind.toJson(),
      'pushEnabled': pushEnabled,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static NotificationSettingInclude include() {
    return NotificationSettingInclude._();
  }

  static NotificationSettingIncludeList includeList({
    _is.WhereExpressionBuilder<NotificationSettingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NotificationSettingTable>? orderBy,
    _is.OrderByListBuilder<NotificationSettingTable>? orderByList,
    NotificationSettingInclude? include,
  }) {
    return NotificationSettingIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NotificationSetting.t),
      orderByList: orderByList?.call(NotificationSetting.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _NotificationSettingImpl extends NotificationSetting {
  _NotificationSettingImpl({
    int? id,
    required int studentId,
    required _i3vvuwh4.NotificationKind kind,
    required bool pushEnabled,
    DateTime? createdAt,
  }) : super._(
         id: id,
         studentId: studentId,
         kind: kind,
         pushEnabled: pushEnabled,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [NotificationSetting]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  NotificationSetting copyWith({
    Object? id = _Undefined,
    int? studentId,
    _i3vvuwh4.NotificationKind? kind,
    bool? pushEnabled,
    DateTime? createdAt,
  }) {
    return NotificationSetting(
      id: id is int? ? id : this.id,
      studentId: studentId ?? this.studentId,
      kind: kind ?? this.kind,
      pushEnabled: pushEnabled ?? this.pushEnabled,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class NotificationSettingUpdateTable
    extends _is.UpdateTable<NotificationSettingTable> {
  NotificationSettingUpdateTable(super.table);

  _is.ColumnValue<int, int> studentId(int value) => _is.ColumnValue(
    table.studentId,
    value,
  );

  _is.ColumnValue<_i3vvuwh4.NotificationKind, _i3vvuwh4.NotificationKind> kind(
    _i3vvuwh4.NotificationKind value,
  ) => _is.ColumnValue(
    table.kind,
    value,
  );

  _is.ColumnValue<bool, bool> pushEnabled(bool value) => _is.ColumnValue(
    table.pushEnabled,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class NotificationSettingTable extends _is.Table<int?> {
  NotificationSettingTable({super.tableRelation})
    : super(tableName: 'notification_setting') {
    updateTable = NotificationSettingUpdateTable(this);
    studentId = _is.ColumnInt(
      'student_id',
      this,
      fieldName: 'studentId',
    );
    kind = _is.ColumnEnum(
      'kind',
      this,
      _is.EnumSerialization.byName,
    );
    pushEnabled = _is.ColumnBool(
      'push_enabled',
      this,
      fieldName: 'pushEnabled',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final NotificationSettingUpdateTable updateTable;

  late final _is.ColumnInt studentId;

  late final _is.ColumnEnum<_i3vvuwh4.NotificationKind> kind;

  late final _is.ColumnBool pushEnabled;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    studentId,
    kind,
    pushEnabled,
    createdAt,
  ];
}

class NotificationSettingInclude extends _is.IncludeObject {
  NotificationSettingInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => NotificationSetting.t;
}

class NotificationSettingIncludeList extends _is.IncludeList {
  NotificationSettingIncludeList._({
    _is.WhereExpressionBuilder<NotificationSettingTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(NotificationSetting.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => NotificationSetting.t;
}

class NotificationSettingRepository {
  const NotificationSettingRepository._();

  /// Returns a list of [NotificationSetting]s matching the given query parameters.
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
  Future<List<NotificationSetting>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NotificationSettingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NotificationSettingTable>? orderBy,
    _is.OrderByListBuilder<NotificationSettingTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<NotificationSetting>(
      where: where?.call(NotificationSetting.t),
      orderBy: orderBy?.call(NotificationSetting.t),
      orderByList: orderByList?.call(NotificationSetting.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [NotificationSetting]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `NotificationSetting.t`.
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
  _ida.Stream<List<NotificationSetting>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NotificationSettingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NotificationSettingTable>? orderBy,
    _is.OrderByListBuilder<NotificationSettingTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<NotificationSetting>(
      where: where?.call(NotificationSetting.t),
      orderBy: orderBy?.call(NotificationSetting.t),
      orderByList: orderByList?.call(NotificationSetting.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [NotificationSetting] matching the given query parameters.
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
  Future<NotificationSetting?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NotificationSettingTable>? where,
    int? offset,
    _is.OrderByBuilder<NotificationSettingTable>? orderBy,
    _is.OrderByListBuilder<NotificationSettingTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<NotificationSetting>(
      where: where?.call(NotificationSetting.t),
      orderBy: orderBy?.call(NotificationSetting.t),
      orderByList: orderByList?.call(NotificationSetting.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [NotificationSetting] by its [id] or null if no such row exists.
  Future<NotificationSetting?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<NotificationSetting>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [NotificationSetting]s in the list and returns the inserted rows.
  ///
  /// The returned [NotificationSetting]s will have their `id` fields set.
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
  Future<List<NotificationSetting>> insert(
    _is.DatabaseSession session,
    List<NotificationSetting> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<NotificationSetting>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [NotificationSetting] and returns the inserted row.
  ///
  /// The returned [NotificationSetting] will have its `id` field set.
  Future<NotificationSetting> insertRow(
    _is.DatabaseSession session,
    NotificationSetting row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<NotificationSetting>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [NotificationSetting]s in the list and returns the resulting rows.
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
  /// The returned [NotificationSetting]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NotificationSetting>> upsert(
    _is.DatabaseSession session,
    List<NotificationSetting> rows, {
    required _is.ColumnSelections<NotificationSettingTable> conflictColumns,
    _is.ColumnSelections<NotificationSettingTable>? updateColumns,
    _is.WhereExpressionBuilder<NotificationSettingTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<NotificationSetting>(
      rows,
      conflictColumns: conflictColumns(NotificationSetting.t),
      updateColumns: updateColumns?.call(NotificationSetting.t),
      updateWhere: updateWhere?.call(NotificationSetting.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [NotificationSetting] and returns the resulting row.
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
  /// The returned [NotificationSetting] will have its `id` field set.
  Future<NotificationSetting?> upsertRow(
    _is.DatabaseSession session,
    NotificationSetting row, {
    required _is.ColumnSelections<NotificationSettingTable> conflictColumns,
    _is.ColumnSelections<NotificationSettingTable>? updateColumns,
    _is.WhereExpressionBuilder<NotificationSettingTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<NotificationSetting>(
      row,
      conflictColumns: conflictColumns(NotificationSetting.t),
      updateColumns: updateColumns?.call(NotificationSetting.t),
      updateWhere: updateWhere?.call(NotificationSetting.t),
      transaction: transaction,
    );
  }

  /// Updates all [NotificationSetting]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NotificationSetting>> update(
    _is.DatabaseSession session,
    List<NotificationSetting> rows, {
    _is.ColumnSelections<NotificationSettingTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<NotificationSetting>(
      rows,
      columns: columns?.call(NotificationSetting.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [NotificationSetting]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<NotificationSetting> updateRow(
    _is.DatabaseSession session,
    NotificationSetting row, {
    _is.ColumnSelections<NotificationSettingTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<NotificationSetting>(
      row,
      columns: columns?.call(NotificationSetting.t),
      transaction: transaction,
    );
  }

  /// Updates a single [NotificationSetting] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<NotificationSetting?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<NotificationSettingUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<NotificationSetting>(
      id,
      columnValues: columnValues(NotificationSetting.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [NotificationSetting]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NotificationSetting>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<NotificationSettingUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<NotificationSettingTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NotificationSettingTable>? orderBy,
    _is.OrderByListBuilder<NotificationSettingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<NotificationSetting>(
      columnValues: columnValues(NotificationSetting.t.updateTable),
      where: where(NotificationSetting.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NotificationSetting.t),
      orderByList: orderByList?.call(NotificationSetting.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [NotificationSetting]s in the list and returns the deleted rows.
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
  Future<List<NotificationSetting>> delete(
    _is.DatabaseSession session,
    List<NotificationSetting> rows, {
    _is.OrderByBuilder<NotificationSettingTable>? orderBy,
    _is.OrderByListBuilder<NotificationSettingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<NotificationSetting>(
      rows,
      orderBy: orderBy?.call(NotificationSetting.t),
      orderByList: orderByList?.call(NotificationSetting.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [NotificationSetting].
  Future<NotificationSetting> deleteRow(
    _is.DatabaseSession session,
    NotificationSetting row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<NotificationSetting>(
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
  Future<List<NotificationSetting>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<NotificationSettingTable> where,
    _is.OrderByBuilder<NotificationSettingTable>? orderBy,
    _is.OrderByListBuilder<NotificationSettingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<NotificationSetting>(
      where: where(NotificationSetting.t),
      orderBy: orderBy?.call(NotificationSetting.t),
      orderByList: orderByList?.call(NotificationSetting.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NotificationSettingTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<NotificationSetting>(
      where: where?.call(NotificationSetting.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [NotificationSetting] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<NotificationSettingTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<NotificationSetting>(
      where: where(NotificationSetting.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
