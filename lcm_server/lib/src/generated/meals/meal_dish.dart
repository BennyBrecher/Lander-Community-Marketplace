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
import '../meals/meal_type.dart' as _ikheoiie;

abstract class MealDish
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  MealDish._({
    this.id,
    required this.collegeId,
    required this.mealType,
    required this.name,
    required this.weekdays,
    bool? active,
    required this.sortOrder,
    DateTime? createdAt,
  }) : active = active ?? true,
       createdAt = createdAt ?? DateTime.now();

  factory MealDish({
    int? id,
    required int collegeId,
    required _ikheoiie.MealType mealType,
    required String name,
    required List<int> weekdays,
    bool? active,
    required int sortOrder,
    DateTime? createdAt,
  }) = _MealDishImpl;

  factory MealDish.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealDish(
      id: jsonSerialization['id'] as int?,
      collegeId: jsonSerialization['collegeId'] as int,
      mealType: _ikheoiie.MealType.fromJson(
        (jsonSerialization['mealType'] as String),
      ),
      name: jsonSerialization['name'] as String,
      weekdays: _iayh4srm.Protocol().deserialize<List<int>>(
        jsonSerialization['weekdays'],
      ),
      active: jsonSerialization['active'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(jsonSerialization['active']),
      sortOrder: jsonSerialization['sortOrder'] as int,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = MealDishTable();

  static const db = MealDishRepository._();

  @override
  int? id;

  int collegeId;

  _ikheoiie.MealType mealType;

  String name;

  List<int> weekdays;

  bool active;

  int sortOrder;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [MealDish]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  MealDish copyWith({
    int? id,
    int? collegeId,
    _ikheoiie.MealType? mealType,
    String? name,
    List<int>? weekdays,
    bool? active,
    int? sortOrder,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealDish',
      if (id != null) 'id': id,
      'collegeId': collegeId,
      'mealType': mealType.toJson(),
      'name': name,
      'weekdays': weekdays.toJson(),
      'active': active,
      'sortOrder': sortOrder,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static MealDishInclude include() {
    return MealDishInclude._();
  }

  static MealDishIncludeList includeList({
    _is.WhereExpressionBuilder<MealDishTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealDishTable>? orderBy,
    _is.OrderByListBuilder<MealDishTable>? orderByList,
    MealDishInclude? include,
  }) {
    return MealDishIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(MealDish.t),
      orderByList: orderByList?.call(MealDish.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MealDishImpl extends MealDish {
  _MealDishImpl({
    int? id,
    required int collegeId,
    required _ikheoiie.MealType mealType,
    required String name,
    required List<int> weekdays,
    bool? active,
    required int sortOrder,
    DateTime? createdAt,
  }) : super._(
         id: id,
         collegeId: collegeId,
         mealType: mealType,
         name: name,
         weekdays: weekdays,
         active: active,
         sortOrder: sortOrder,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [MealDish]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  MealDish copyWith({
    Object? id = _Undefined,
    int? collegeId,
    _ikheoiie.MealType? mealType,
    String? name,
    List<int>? weekdays,
    bool? active,
    int? sortOrder,
    DateTime? createdAt,
  }) {
    return MealDish(
      id: id is int? ? id : this.id,
      collegeId: collegeId ?? this.collegeId,
      mealType: mealType ?? this.mealType,
      name: name ?? this.name,
      weekdays: weekdays ?? this.weekdays.map((e0) => e0).toList(),
      active: active ?? this.active,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class MealDishUpdateTable extends _is.UpdateTable<MealDishTable> {
  MealDishUpdateTable(super.table);

  _is.ColumnValue<int, int> collegeId(int value) => _is.ColumnValue(
    table.collegeId,
    value,
  );

  _is.ColumnValue<_ikheoiie.MealType, _ikheoiie.MealType> mealType(
    _ikheoiie.MealType value,
  ) => _is.ColumnValue(
    table.mealType,
    value,
  );

  _is.ColumnValue<String, String> name(String value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<List<int>, List<int>> weekdays(List<int> value) =>
      _is.ColumnValue(
        table.weekdays,
        value,
      );

  _is.ColumnValue<bool, bool> active(bool value) => _is.ColumnValue(
    table.active,
    value,
  );

  _is.ColumnValue<int, int> sortOrder(int value) => _is.ColumnValue(
    table.sortOrder,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class MealDishTable extends _is.Table<int?> {
  MealDishTable({super.tableRelation}) : super(tableName: 'meal_dish') {
    updateTable = MealDishUpdateTable(this);
    collegeId = _is.ColumnInt(
      'college_id',
      this,
      fieldName: 'collegeId',
    );
    mealType = _is.ColumnEnum(
      'meal_type',
      this,
      _is.EnumSerialization.byName,
      fieldName: 'mealType',
    );
    name = _is.ColumnString(
      'name',
      this,
    );
    weekdays = _is.ColumnSerializable<List<int>>(
      'weekdays',
      this,
    );
    active = _is.ColumnBool(
      'active',
      this,
      hasDefault: true,
    );
    sortOrder = _is.ColumnInt(
      'sort_order',
      this,
      fieldName: 'sortOrder',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final MealDishUpdateTable updateTable;

  late final _is.ColumnInt collegeId;

  late final _is.ColumnEnum<_ikheoiie.MealType> mealType;

  late final _is.ColumnString name;

  late final _is.ColumnSerializable<List<int>> weekdays;

  late final _is.ColumnBool active;

  late final _is.ColumnInt sortOrder;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    collegeId,
    mealType,
    name,
    weekdays,
    active,
    sortOrder,
    createdAt,
  ];
}

class MealDishInclude extends _is.IncludeObject {
  MealDishInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => MealDish.t;
}

class MealDishIncludeList extends _is.IncludeList {
  MealDishIncludeList._({
    _is.WhereExpressionBuilder<MealDishTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(MealDish.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => MealDish.t;
}

class MealDishRepository {
  const MealDishRepository._();

  /// Returns a list of [MealDish]s matching the given query parameters.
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
  Future<List<MealDish>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealDishTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealDishTable>? orderBy,
    _is.OrderByListBuilder<MealDishTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<MealDish>(
      where: where?.call(MealDish.t),
      orderBy: orderBy?.call(MealDish.t),
      orderByList: orderByList?.call(MealDish.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [MealDish]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `MealDish.t`.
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
  _ida.Stream<List<MealDish>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealDishTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealDishTable>? orderBy,
    _is.OrderByListBuilder<MealDishTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<MealDish>(
      where: where?.call(MealDish.t),
      orderBy: orderBy?.call(MealDish.t),
      orderByList: orderByList?.call(MealDish.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [MealDish] matching the given query parameters.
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
  Future<MealDish?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealDishTable>? where,
    int? offset,
    _is.OrderByBuilder<MealDishTable>? orderBy,
    _is.OrderByListBuilder<MealDishTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<MealDish>(
      where: where?.call(MealDish.t),
      orderBy: orderBy?.call(MealDish.t),
      orderByList: orderByList?.call(MealDish.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [MealDish] by its [id] or null if no such row exists.
  Future<MealDish?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<MealDish>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [MealDish]s in the list and returns the inserted rows.
  ///
  /// The returned [MealDish]s will have their `id` fields set.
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
  Future<List<MealDish>> insert(
    _is.DatabaseSession session,
    List<MealDish> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<MealDish>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [MealDish] and returns the inserted row.
  ///
  /// The returned [MealDish] will have its `id` field set.
  Future<MealDish> insertRow(
    _is.DatabaseSession session,
    MealDish row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<MealDish>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [MealDish]s in the list and returns the resulting rows.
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
  /// The returned [MealDish]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MealDish>> upsert(
    _is.DatabaseSession session,
    List<MealDish> rows, {
    required _is.ColumnSelections<MealDishTable> conflictColumns,
    _is.ColumnSelections<MealDishTable>? updateColumns,
    _is.WhereExpressionBuilder<MealDishTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<MealDish>(
      rows,
      conflictColumns: conflictColumns(MealDish.t),
      updateColumns: updateColumns?.call(MealDish.t),
      updateWhere: updateWhere?.call(MealDish.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [MealDish] and returns the resulting row.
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
  /// The returned [MealDish] will have its `id` field set.
  Future<MealDish?> upsertRow(
    _is.DatabaseSession session,
    MealDish row, {
    required _is.ColumnSelections<MealDishTable> conflictColumns,
    _is.ColumnSelections<MealDishTable>? updateColumns,
    _is.WhereExpressionBuilder<MealDishTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<MealDish>(
      row,
      conflictColumns: conflictColumns(MealDish.t),
      updateColumns: updateColumns?.call(MealDish.t),
      updateWhere: updateWhere?.call(MealDish.t),
      transaction: transaction,
    );
  }

  /// Updates all [MealDish]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MealDish>> update(
    _is.DatabaseSession session,
    List<MealDish> rows, {
    _is.ColumnSelections<MealDishTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<MealDish>(
      rows,
      columns: columns?.call(MealDish.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [MealDish]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<MealDish> updateRow(
    _is.DatabaseSession session,
    MealDish row, {
    _is.ColumnSelections<MealDishTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<MealDish>(
      row,
      columns: columns?.call(MealDish.t),
      transaction: transaction,
    );
  }

  /// Updates a single [MealDish] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<MealDish?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<MealDishUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<MealDish>(
      id,
      columnValues: columnValues(MealDish.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [MealDish]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MealDish>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<MealDishUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<MealDishTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealDishTable>? orderBy,
    _is.OrderByListBuilder<MealDishTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<MealDish>(
      columnValues: columnValues(MealDish.t.updateTable),
      where: where(MealDish.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(MealDish.t),
      orderByList: orderByList?.call(MealDish.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [MealDish]s in the list and returns the deleted rows.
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
  Future<List<MealDish>> delete(
    _is.DatabaseSession session,
    List<MealDish> rows, {
    _is.OrderByBuilder<MealDishTable>? orderBy,
    _is.OrderByListBuilder<MealDishTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<MealDish>(
      rows,
      orderBy: orderBy?.call(MealDish.t),
      orderByList: orderByList?.call(MealDish.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [MealDish].
  Future<MealDish> deleteRow(
    _is.DatabaseSession session,
    MealDish row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<MealDish>(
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
  Future<List<MealDish>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<MealDishTable> where,
    _is.OrderByBuilder<MealDishTable>? orderBy,
    _is.OrderByListBuilder<MealDishTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<MealDish>(
      where: where(MealDish.t),
      orderBy: orderBy?.call(MealDish.t),
      orderByList: orderByList?.call(MealDish.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealDishTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<MealDish>(
      where: where?.call(MealDish.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [MealDish] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<MealDishTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<MealDish>(
      where: where(MealDish.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
