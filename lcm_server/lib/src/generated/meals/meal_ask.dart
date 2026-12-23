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
import '../meals/meal_ask_state.dart' as _iznsrsm7;
import '../meals/meal_type.dart' as _ikheoiie;

abstract class MealAsk
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  MealAsk._({
    this.id,
    required this.collegeId,
    required this.askerId,
    required this.mealType,
    required this.day,
    required this.releaseAt,
    this.dishId,
    this.dishName,
    this.note,
    _iznsrsm7.MealAskState? status,
    this.offerId,
    this.closedAt,
    DateTime? createdAt,
  }) : status = status ?? _iznsrsm7.MealAskState.open,
       createdAt = createdAt ?? DateTime.now();

  factory MealAsk({
    int? id,
    required int collegeId,
    required int askerId,
    required _ikheoiie.MealType mealType,
    required String day,
    required DateTime releaseAt,
    int? dishId,
    String? dishName,
    String? note,
    _iznsrsm7.MealAskState? status,
    int? offerId,
    DateTime? closedAt,
    DateTime? createdAt,
  }) = _MealAskImpl;

  factory MealAsk.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealAsk(
      id: jsonSerialization['id'] as int?,
      collegeId: jsonSerialization['collegeId'] as int,
      askerId: jsonSerialization['askerId'] as int,
      mealType: _ikheoiie.MealType.fromJson(
        (jsonSerialization['mealType'] as String),
      ),
      day: jsonSerialization['day'] as String,
      releaseAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['releaseAt'],
      ),
      dishId: jsonSerialization['dishId'] as int?,
      dishName: jsonSerialization['dishName'] as String?,
      note: jsonSerialization['note'] as String?,
      status: jsonSerialization['status'] == null
          ? null
          : _iznsrsm7.MealAskState.fromJson(
              (jsonSerialization['status'] as String),
            ),
      offerId: jsonSerialization['offerId'] as int?,
      closedAt: jsonSerialization['closedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['closedAt']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = MealAskTable();

  static const db = MealAskRepository._();

  @override
  int? id;

  int collegeId;

  int askerId;

  _ikheoiie.MealType mealType;

  String day;

  DateTime releaseAt;

  int? dishId;

  String? dishName;

  String? note;

  _iznsrsm7.MealAskState status;

  int? offerId;

  DateTime? closedAt;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [MealAsk]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  MealAsk copyWith({
    int? id,
    int? collegeId,
    int? askerId,
    _ikheoiie.MealType? mealType,
    String? day,
    DateTime? releaseAt,
    int? dishId,
    String? dishName,
    String? note,
    _iznsrsm7.MealAskState? status,
    int? offerId,
    DateTime? closedAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealAsk',
      if (id != null) 'id': id,
      'collegeId': collegeId,
      'askerId': askerId,
      'mealType': mealType.toJson(),
      'day': day,
      'releaseAt': releaseAt.toJson(),
      if (dishId != null) 'dishId': dishId,
      if (dishName != null) 'dishName': dishName,
      if (note != null) 'note': note,
      'status': status.toJson(),
      if (offerId != null) 'offerId': offerId,
      if (closedAt != null) 'closedAt': closedAt?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static MealAskInclude include() {
    return MealAskInclude._();
  }

  static MealAskIncludeList includeList({
    _is.WhereExpressionBuilder<MealAskTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealAskTable>? orderBy,
    _is.OrderByListBuilder<MealAskTable>? orderByList,
    MealAskInclude? include,
  }) {
    return MealAskIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(MealAsk.t),
      orderByList: orderByList?.call(MealAsk.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MealAskImpl extends MealAsk {
  _MealAskImpl({
    int? id,
    required int collegeId,
    required int askerId,
    required _ikheoiie.MealType mealType,
    required String day,
    required DateTime releaseAt,
    int? dishId,
    String? dishName,
    String? note,
    _iznsrsm7.MealAskState? status,
    int? offerId,
    DateTime? closedAt,
    DateTime? createdAt,
  }) : super._(
         id: id,
         collegeId: collegeId,
         askerId: askerId,
         mealType: mealType,
         day: day,
         releaseAt: releaseAt,
         dishId: dishId,
         dishName: dishName,
         note: note,
         status: status,
         offerId: offerId,
         closedAt: closedAt,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [MealAsk]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  MealAsk copyWith({
    Object? id = _Undefined,
    int? collegeId,
    int? askerId,
    _ikheoiie.MealType? mealType,
    String? day,
    DateTime? releaseAt,
    Object? dishId = _Undefined,
    Object? dishName = _Undefined,
    Object? note = _Undefined,
    _iznsrsm7.MealAskState? status,
    Object? offerId = _Undefined,
    DateTime? closedAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  }) {
    return MealAsk(
      id: id is int? ? id : this.id,
      collegeId: collegeId ?? this.collegeId,
      askerId: askerId ?? this.askerId,
      mealType: mealType ?? this.mealType,
      day: day ?? this.day,
      releaseAt: releaseAt ?? this.releaseAt,
      dishId: dishId is int? ? dishId : this.dishId,
      dishName: dishName is String? ? dishName : this.dishName,
      note: note is String? ? note : this.note,
      status: status ?? this.status,
      offerId: offerId is int? ? offerId : this.offerId,
      closedAt: closedAt is _is.UndefinedSentinel ? this.closedAt : closedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class MealAskUpdateTable extends _is.UpdateTable<MealAskTable> {
  MealAskUpdateTable(super.table);

  _is.ColumnValue<int, int> collegeId(int value) => _is.ColumnValue(
    table.collegeId,
    value,
  );

  _is.ColumnValue<int, int> askerId(int value) => _is.ColumnValue(
    table.askerId,
    value,
  );

  _is.ColumnValue<_ikheoiie.MealType, _ikheoiie.MealType> mealType(
    _ikheoiie.MealType value,
  ) => _is.ColumnValue(
    table.mealType,
    value,
  );

  _is.ColumnValue<String, String> day(String value) => _is.ColumnValue(
    table.day,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> releaseAt(DateTime value) =>
      _is.ColumnValue(
        table.releaseAt,
        value,
      );

  _is.ColumnValue<int, int> dishId(int? value) => _is.ColumnValue(
    table.dishId,
    value,
  );

  _is.ColumnValue<String, String> dishName(String? value) => _is.ColumnValue(
    table.dishName,
    value,
  );

  _is.ColumnValue<String, String> note(String? value) => _is.ColumnValue(
    table.note,
    value,
  );

  _is.ColumnValue<_iznsrsm7.MealAskState, _iznsrsm7.MealAskState> status(
    _iznsrsm7.MealAskState value,
  ) => _is.ColumnValue(
    table.status,
    value,
  );

  _is.ColumnValue<int, int> offerId(int? value) => _is.ColumnValue(
    table.offerId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> closedAt(DateTime? value) =>
      _is.ColumnValue(
        table.closedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class MealAskTable extends _is.Table<int?> {
  MealAskTable({super.tableRelation}) : super(tableName: 'meal_ask') {
    updateTable = MealAskUpdateTable(this);
    collegeId = _is.ColumnInt(
      'college_id',
      this,
      fieldName: 'collegeId',
    );
    askerId = _is.ColumnInt(
      'asker_id',
      this,
      fieldName: 'askerId',
    );
    mealType = _is.ColumnEnum(
      'meal_type',
      this,
      _is.EnumSerialization.byName,
      fieldName: 'mealType',
    );
    day = _is.ColumnString(
      'day',
      this,
    );
    releaseAt = _is.ColumnDateTime(
      'release_at',
      this,
      fieldName: 'releaseAt',
    );
    dishId = _is.ColumnInt(
      'dish_id',
      this,
      fieldName: 'dishId',
    );
    dishName = _is.ColumnString(
      'dish_name',
      this,
      fieldName: 'dishName',
    );
    note = _is.ColumnString(
      'note',
      this,
    );
    status = _is.ColumnEnum(
      'status',
      this,
      _is.EnumSerialization.byName,
      hasDefault: true,
    );
    offerId = _is.ColumnInt(
      'offer_id',
      this,
      fieldName: 'offerId',
    );
    closedAt = _is.ColumnDateTime(
      'closed_at',
      this,
      fieldName: 'closedAt',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final MealAskUpdateTable updateTable;

  late final _is.ColumnInt collegeId;

  late final _is.ColumnInt askerId;

  late final _is.ColumnEnum<_ikheoiie.MealType> mealType;

  late final _is.ColumnString day;

  late final _is.ColumnDateTime releaseAt;

  late final _is.ColumnInt dishId;

  late final _is.ColumnString dishName;

  late final _is.ColumnString note;

  late final _is.ColumnEnum<_iznsrsm7.MealAskState> status;

  late final _is.ColumnInt offerId;

  late final _is.ColumnDateTime closedAt;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    collegeId,
    askerId,
    mealType,
    day,
    releaseAt,
    dishId,
    dishName,
    note,
    status,
    offerId,
    closedAt,
    createdAt,
  ];
}

class MealAskInclude extends _is.IncludeObject {
  MealAskInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => MealAsk.t;
}

class MealAskIncludeList extends _is.IncludeList {
  MealAskIncludeList._({
    _is.WhereExpressionBuilder<MealAskTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(MealAsk.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => MealAsk.t;
}

class MealAskRepository {
  const MealAskRepository._();

  /// Returns a list of [MealAsk]s matching the given query parameters.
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
  Future<List<MealAsk>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealAskTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealAskTable>? orderBy,
    _is.OrderByListBuilder<MealAskTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<MealAsk>(
      where: where?.call(MealAsk.t),
      orderBy: orderBy?.call(MealAsk.t),
      orderByList: orderByList?.call(MealAsk.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [MealAsk]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `MealAsk.t`.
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
  _ida.Stream<List<MealAsk>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealAskTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealAskTable>? orderBy,
    _is.OrderByListBuilder<MealAskTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<MealAsk>(
      where: where?.call(MealAsk.t),
      orderBy: orderBy?.call(MealAsk.t),
      orderByList: orderByList?.call(MealAsk.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [MealAsk] matching the given query parameters.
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
  Future<MealAsk?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealAskTable>? where,
    int? offset,
    _is.OrderByBuilder<MealAskTable>? orderBy,
    _is.OrderByListBuilder<MealAskTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<MealAsk>(
      where: where?.call(MealAsk.t),
      orderBy: orderBy?.call(MealAsk.t),
      orderByList: orderByList?.call(MealAsk.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [MealAsk] by its [id] or null if no such row exists.
  Future<MealAsk?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<MealAsk>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [MealAsk]s in the list and returns the inserted rows.
  ///
  /// The returned [MealAsk]s will have their `id` fields set.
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
  Future<List<MealAsk>> insert(
    _is.DatabaseSession session,
    List<MealAsk> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<MealAsk>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [MealAsk] and returns the inserted row.
  ///
  /// The returned [MealAsk] will have its `id` field set.
  Future<MealAsk> insertRow(
    _is.DatabaseSession session,
    MealAsk row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<MealAsk>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [MealAsk]s in the list and returns the resulting rows.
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
  /// The returned [MealAsk]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MealAsk>> upsert(
    _is.DatabaseSession session,
    List<MealAsk> rows, {
    required _is.ColumnSelections<MealAskTable> conflictColumns,
    _is.ColumnSelections<MealAskTable>? updateColumns,
    _is.WhereExpressionBuilder<MealAskTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<MealAsk>(
      rows,
      conflictColumns: conflictColumns(MealAsk.t),
      updateColumns: updateColumns?.call(MealAsk.t),
      updateWhere: updateWhere?.call(MealAsk.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [MealAsk] and returns the resulting row.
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
  /// The returned [MealAsk] will have its `id` field set.
  Future<MealAsk?> upsertRow(
    _is.DatabaseSession session,
    MealAsk row, {
    required _is.ColumnSelections<MealAskTable> conflictColumns,
    _is.ColumnSelections<MealAskTable>? updateColumns,
    _is.WhereExpressionBuilder<MealAskTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<MealAsk>(
      row,
      conflictColumns: conflictColumns(MealAsk.t),
      updateColumns: updateColumns?.call(MealAsk.t),
      updateWhere: updateWhere?.call(MealAsk.t),
      transaction: transaction,
    );
  }

  /// Updates all [MealAsk]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MealAsk>> update(
    _is.DatabaseSession session,
    List<MealAsk> rows, {
    _is.ColumnSelections<MealAskTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<MealAsk>(
      rows,
      columns: columns?.call(MealAsk.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [MealAsk]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<MealAsk> updateRow(
    _is.DatabaseSession session,
    MealAsk row, {
    _is.ColumnSelections<MealAskTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<MealAsk>(
      row,
      columns: columns?.call(MealAsk.t),
      transaction: transaction,
    );
  }

  /// Updates a single [MealAsk] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<MealAsk?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<MealAskUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<MealAsk>(
      id,
      columnValues: columnValues(MealAsk.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [MealAsk]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MealAsk>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<MealAskUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<MealAskTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealAskTable>? orderBy,
    _is.OrderByListBuilder<MealAskTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<MealAsk>(
      columnValues: columnValues(MealAsk.t.updateTable),
      where: where(MealAsk.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(MealAsk.t),
      orderByList: orderByList?.call(MealAsk.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [MealAsk]s in the list and returns the deleted rows.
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
  Future<List<MealAsk>> delete(
    _is.DatabaseSession session,
    List<MealAsk> rows, {
    _is.OrderByBuilder<MealAskTable>? orderBy,
    _is.OrderByListBuilder<MealAskTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<MealAsk>(
      rows,
      orderBy: orderBy?.call(MealAsk.t),
      orderByList: orderByList?.call(MealAsk.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [MealAsk].
  Future<MealAsk> deleteRow(
    _is.DatabaseSession session,
    MealAsk row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<MealAsk>(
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
  Future<List<MealAsk>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<MealAskTable> where,
    _is.OrderByBuilder<MealAskTable>? orderBy,
    _is.OrderByListBuilder<MealAskTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<MealAsk>(
      where: where(MealAsk.t),
      orderBy: orderBy?.call(MealAsk.t),
      orderByList: orderByList?.call(MealAsk.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealAskTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<MealAsk>(
      where: where?.call(MealAsk.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [MealAsk] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<MealAskTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<MealAsk>(
      where: where(MealAsk.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
