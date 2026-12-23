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
import '../meals/meal_trade_state.dart' as _iegzzons;
import '../meals/meal_type.dart' as _ikheoiie;

abstract class MealTrade
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  MealTrade._({
    this.id,
    required this.collegeId,
    required this.ownerId,
    required this.mealType,
    required this.day,
    required this.releaseAt,
    required this.haveDishId,
    required this.haveDishName,
    this.wantDishId,
    this.wantDishName,
    _iegzzons.MealTradeState? status,
    this.partnerId,
    this.pairedTradeId,
    this.giveOfferId,
    this.getOfferId,
    this.pairedAt,
    this.closedAt,
    DateTime? createdAt,
  }) : status = status ?? _iegzzons.MealTradeState.open,
       createdAt = createdAt ?? DateTime.now();

  factory MealTrade({
    int? id,
    required int collegeId,
    required int ownerId,
    required _ikheoiie.MealType mealType,
    required String day,
    required DateTime releaseAt,
    required int haveDishId,
    required String haveDishName,
    int? wantDishId,
    String? wantDishName,
    _iegzzons.MealTradeState? status,
    int? partnerId,
    int? pairedTradeId,
    int? giveOfferId,
    int? getOfferId,
    DateTime? pairedAt,
    DateTime? closedAt,
    DateTime? createdAt,
  }) = _MealTradeImpl;

  factory MealTrade.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealTrade(
      id: jsonSerialization['id'] as int?,
      collegeId: jsonSerialization['collegeId'] as int,
      ownerId: jsonSerialization['ownerId'] as int,
      mealType: _ikheoiie.MealType.fromJson(
        (jsonSerialization['mealType'] as String),
      ),
      day: jsonSerialization['day'] as String,
      releaseAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['releaseAt'],
      ),
      haveDishId: jsonSerialization['haveDishId'] as int,
      haveDishName: jsonSerialization['haveDishName'] as String,
      wantDishId: jsonSerialization['wantDishId'] as int?,
      wantDishName: jsonSerialization['wantDishName'] as String?,
      status: jsonSerialization['status'] == null
          ? null
          : _iegzzons.MealTradeState.fromJson(
              (jsonSerialization['status'] as String),
            ),
      partnerId: jsonSerialization['partnerId'] as int?,
      pairedTradeId: jsonSerialization['pairedTradeId'] as int?,
      giveOfferId: jsonSerialization['giveOfferId'] as int?,
      getOfferId: jsonSerialization['getOfferId'] as int?,
      pairedAt: jsonSerialization['pairedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['pairedAt']),
      closedAt: jsonSerialization['closedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['closedAt']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = MealTradeTable();

  static const db = MealTradeRepository._();

  @override
  int? id;

  int collegeId;

  int ownerId;

  _ikheoiie.MealType mealType;

  String day;

  DateTime releaseAt;

  int haveDishId;

  String haveDishName;

  int? wantDishId;

  String? wantDishName;

  _iegzzons.MealTradeState status;

  int? partnerId;

  int? pairedTradeId;

  int? giveOfferId;

  int? getOfferId;

  DateTime? pairedAt;

  DateTime? closedAt;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [MealTrade]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  MealTrade copyWith({
    int? id,
    int? collegeId,
    int? ownerId,
    _ikheoiie.MealType? mealType,
    String? day,
    DateTime? releaseAt,
    int? haveDishId,
    String? haveDishName,
    int? wantDishId,
    String? wantDishName,
    _iegzzons.MealTradeState? status,
    int? partnerId,
    int? pairedTradeId,
    int? giveOfferId,
    int? getOfferId,
    DateTime? pairedAt = const _is.$UndefinedDateTime(),
    DateTime? closedAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealTrade',
      if (id != null) 'id': id,
      'collegeId': collegeId,
      'ownerId': ownerId,
      'mealType': mealType.toJson(),
      'day': day,
      'releaseAt': releaseAt.toJson(),
      'haveDishId': haveDishId,
      'haveDishName': haveDishName,
      if (wantDishId != null) 'wantDishId': wantDishId,
      if (wantDishName != null) 'wantDishName': wantDishName,
      'status': status.toJson(),
      if (partnerId != null) 'partnerId': partnerId,
      if (pairedTradeId != null) 'pairedTradeId': pairedTradeId,
      if (giveOfferId != null) 'giveOfferId': giveOfferId,
      if (getOfferId != null) 'getOfferId': getOfferId,
      if (pairedAt != null) 'pairedAt': pairedAt?.toJson(),
      if (closedAt != null) 'closedAt': closedAt?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static MealTradeInclude include() {
    return MealTradeInclude._();
  }

  static MealTradeIncludeList includeList({
    _is.WhereExpressionBuilder<MealTradeTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealTradeTable>? orderBy,
    _is.OrderByListBuilder<MealTradeTable>? orderByList,
    MealTradeInclude? include,
  }) {
    return MealTradeIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(MealTrade.t),
      orderByList: orderByList?.call(MealTrade.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MealTradeImpl extends MealTrade {
  _MealTradeImpl({
    int? id,
    required int collegeId,
    required int ownerId,
    required _ikheoiie.MealType mealType,
    required String day,
    required DateTime releaseAt,
    required int haveDishId,
    required String haveDishName,
    int? wantDishId,
    String? wantDishName,
    _iegzzons.MealTradeState? status,
    int? partnerId,
    int? pairedTradeId,
    int? giveOfferId,
    int? getOfferId,
    DateTime? pairedAt,
    DateTime? closedAt,
    DateTime? createdAt,
  }) : super._(
         id: id,
         collegeId: collegeId,
         ownerId: ownerId,
         mealType: mealType,
         day: day,
         releaseAt: releaseAt,
         haveDishId: haveDishId,
         haveDishName: haveDishName,
         wantDishId: wantDishId,
         wantDishName: wantDishName,
         status: status,
         partnerId: partnerId,
         pairedTradeId: pairedTradeId,
         giveOfferId: giveOfferId,
         getOfferId: getOfferId,
         pairedAt: pairedAt,
         closedAt: closedAt,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [MealTrade]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  MealTrade copyWith({
    Object? id = _Undefined,
    int? collegeId,
    int? ownerId,
    _ikheoiie.MealType? mealType,
    String? day,
    DateTime? releaseAt,
    int? haveDishId,
    String? haveDishName,
    Object? wantDishId = _Undefined,
    Object? wantDishName = _Undefined,
    _iegzzons.MealTradeState? status,
    Object? partnerId = _Undefined,
    Object? pairedTradeId = _Undefined,
    Object? giveOfferId = _Undefined,
    Object? getOfferId = _Undefined,
    DateTime? pairedAt = const _is.$UndefinedDateTime(),
    DateTime? closedAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  }) {
    return MealTrade(
      id: id is int? ? id : this.id,
      collegeId: collegeId ?? this.collegeId,
      ownerId: ownerId ?? this.ownerId,
      mealType: mealType ?? this.mealType,
      day: day ?? this.day,
      releaseAt: releaseAt ?? this.releaseAt,
      haveDishId: haveDishId ?? this.haveDishId,
      haveDishName: haveDishName ?? this.haveDishName,
      wantDishId: wantDishId is int? ? wantDishId : this.wantDishId,
      wantDishName: wantDishName is String? ? wantDishName : this.wantDishName,
      status: status ?? this.status,
      partnerId: partnerId is int? ? partnerId : this.partnerId,
      pairedTradeId: pairedTradeId is int? ? pairedTradeId : this.pairedTradeId,
      giveOfferId: giveOfferId is int? ? giveOfferId : this.giveOfferId,
      getOfferId: getOfferId is int? ? getOfferId : this.getOfferId,
      pairedAt: pairedAt is _is.UndefinedSentinel ? this.pairedAt : pairedAt,
      closedAt: closedAt is _is.UndefinedSentinel ? this.closedAt : closedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class MealTradeUpdateTable extends _is.UpdateTable<MealTradeTable> {
  MealTradeUpdateTable(super.table);

  _is.ColumnValue<int, int> collegeId(int value) => _is.ColumnValue(
    table.collegeId,
    value,
  );

  _is.ColumnValue<int, int> ownerId(int value) => _is.ColumnValue(
    table.ownerId,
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

  _is.ColumnValue<int, int> haveDishId(int value) => _is.ColumnValue(
    table.haveDishId,
    value,
  );

  _is.ColumnValue<String, String> haveDishName(String value) => _is.ColumnValue(
    table.haveDishName,
    value,
  );

  _is.ColumnValue<int, int> wantDishId(int? value) => _is.ColumnValue(
    table.wantDishId,
    value,
  );

  _is.ColumnValue<String, String> wantDishName(String? value) =>
      _is.ColumnValue(
        table.wantDishName,
        value,
      );

  _is.ColumnValue<_iegzzons.MealTradeState, _iegzzons.MealTradeState> status(
    _iegzzons.MealTradeState value,
  ) => _is.ColumnValue(
    table.status,
    value,
  );

  _is.ColumnValue<int, int> partnerId(int? value) => _is.ColumnValue(
    table.partnerId,
    value,
  );

  _is.ColumnValue<int, int> pairedTradeId(int? value) => _is.ColumnValue(
    table.pairedTradeId,
    value,
  );

  _is.ColumnValue<int, int> giveOfferId(int? value) => _is.ColumnValue(
    table.giveOfferId,
    value,
  );

  _is.ColumnValue<int, int> getOfferId(int? value) => _is.ColumnValue(
    table.getOfferId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> pairedAt(DateTime? value) =>
      _is.ColumnValue(
        table.pairedAt,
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

class MealTradeTable extends _is.Table<int?> {
  MealTradeTable({super.tableRelation}) : super(tableName: 'meal_trade') {
    updateTable = MealTradeUpdateTable(this);
    collegeId = _is.ColumnInt(
      'college_id',
      this,
      fieldName: 'collegeId',
    );
    ownerId = _is.ColumnInt(
      'owner_id',
      this,
      fieldName: 'ownerId',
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
    haveDishId = _is.ColumnInt(
      'have_dish_id',
      this,
      fieldName: 'haveDishId',
    );
    haveDishName = _is.ColumnString(
      'have_dish_name',
      this,
      fieldName: 'haveDishName',
    );
    wantDishId = _is.ColumnInt(
      'want_dish_id',
      this,
      fieldName: 'wantDishId',
    );
    wantDishName = _is.ColumnString(
      'want_dish_name',
      this,
      fieldName: 'wantDishName',
    );
    status = _is.ColumnEnum(
      'status',
      this,
      _is.EnumSerialization.byName,
      hasDefault: true,
    );
    partnerId = _is.ColumnInt(
      'partner_id',
      this,
      fieldName: 'partnerId',
    );
    pairedTradeId = _is.ColumnInt(
      'paired_trade_id',
      this,
      fieldName: 'pairedTradeId',
    );
    giveOfferId = _is.ColumnInt(
      'give_offer_id',
      this,
      fieldName: 'giveOfferId',
    );
    getOfferId = _is.ColumnInt(
      'get_offer_id',
      this,
      fieldName: 'getOfferId',
    );
    pairedAt = _is.ColumnDateTime(
      'paired_at',
      this,
      fieldName: 'pairedAt',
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

  late final MealTradeUpdateTable updateTable;

  late final _is.ColumnInt collegeId;

  late final _is.ColumnInt ownerId;

  late final _is.ColumnEnum<_ikheoiie.MealType> mealType;

  late final _is.ColumnString day;

  late final _is.ColumnDateTime releaseAt;

  late final _is.ColumnInt haveDishId;

  late final _is.ColumnString haveDishName;

  late final _is.ColumnInt wantDishId;

  late final _is.ColumnString wantDishName;

  late final _is.ColumnEnum<_iegzzons.MealTradeState> status;

  late final _is.ColumnInt partnerId;

  late final _is.ColumnInt pairedTradeId;

  late final _is.ColumnInt giveOfferId;

  late final _is.ColumnInt getOfferId;

  late final _is.ColumnDateTime pairedAt;

  late final _is.ColumnDateTime closedAt;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    collegeId,
    ownerId,
    mealType,
    day,
    releaseAt,
    haveDishId,
    haveDishName,
    wantDishId,
    wantDishName,
    status,
    partnerId,
    pairedTradeId,
    giveOfferId,
    getOfferId,
    pairedAt,
    closedAt,
    createdAt,
  ];
}

class MealTradeInclude extends _is.IncludeObject {
  MealTradeInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => MealTrade.t;
}

class MealTradeIncludeList extends _is.IncludeList {
  MealTradeIncludeList._({
    _is.WhereExpressionBuilder<MealTradeTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(MealTrade.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => MealTrade.t;
}

class MealTradeRepository {
  const MealTradeRepository._();

  /// Returns a list of [MealTrade]s matching the given query parameters.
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
  Future<List<MealTrade>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealTradeTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealTradeTable>? orderBy,
    _is.OrderByListBuilder<MealTradeTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<MealTrade>(
      where: where?.call(MealTrade.t),
      orderBy: orderBy?.call(MealTrade.t),
      orderByList: orderByList?.call(MealTrade.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [MealTrade]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `MealTrade.t`.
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
  _ida.Stream<List<MealTrade>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealTradeTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealTradeTable>? orderBy,
    _is.OrderByListBuilder<MealTradeTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<MealTrade>(
      where: where?.call(MealTrade.t),
      orderBy: orderBy?.call(MealTrade.t),
      orderByList: orderByList?.call(MealTrade.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [MealTrade] matching the given query parameters.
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
  Future<MealTrade?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealTradeTable>? where,
    int? offset,
    _is.OrderByBuilder<MealTradeTable>? orderBy,
    _is.OrderByListBuilder<MealTradeTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<MealTrade>(
      where: where?.call(MealTrade.t),
      orderBy: orderBy?.call(MealTrade.t),
      orderByList: orderByList?.call(MealTrade.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [MealTrade] by its [id] or null if no such row exists.
  Future<MealTrade?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<MealTrade>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [MealTrade]s in the list and returns the inserted rows.
  ///
  /// The returned [MealTrade]s will have their `id` fields set.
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
  Future<List<MealTrade>> insert(
    _is.DatabaseSession session,
    List<MealTrade> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<MealTrade>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [MealTrade] and returns the inserted row.
  ///
  /// The returned [MealTrade] will have its `id` field set.
  Future<MealTrade> insertRow(
    _is.DatabaseSession session,
    MealTrade row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<MealTrade>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [MealTrade]s in the list and returns the resulting rows.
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
  /// The returned [MealTrade]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MealTrade>> upsert(
    _is.DatabaseSession session,
    List<MealTrade> rows, {
    required _is.ColumnSelections<MealTradeTable> conflictColumns,
    _is.ColumnSelections<MealTradeTable>? updateColumns,
    _is.WhereExpressionBuilder<MealTradeTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<MealTrade>(
      rows,
      conflictColumns: conflictColumns(MealTrade.t),
      updateColumns: updateColumns?.call(MealTrade.t),
      updateWhere: updateWhere?.call(MealTrade.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [MealTrade] and returns the resulting row.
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
  /// The returned [MealTrade] will have its `id` field set.
  Future<MealTrade?> upsertRow(
    _is.DatabaseSession session,
    MealTrade row, {
    required _is.ColumnSelections<MealTradeTable> conflictColumns,
    _is.ColumnSelections<MealTradeTable>? updateColumns,
    _is.WhereExpressionBuilder<MealTradeTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<MealTrade>(
      row,
      conflictColumns: conflictColumns(MealTrade.t),
      updateColumns: updateColumns?.call(MealTrade.t),
      updateWhere: updateWhere?.call(MealTrade.t),
      transaction: transaction,
    );
  }

  /// Updates all [MealTrade]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MealTrade>> update(
    _is.DatabaseSession session,
    List<MealTrade> rows, {
    _is.ColumnSelections<MealTradeTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<MealTrade>(
      rows,
      columns: columns?.call(MealTrade.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [MealTrade]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<MealTrade> updateRow(
    _is.DatabaseSession session,
    MealTrade row, {
    _is.ColumnSelections<MealTradeTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<MealTrade>(
      row,
      columns: columns?.call(MealTrade.t),
      transaction: transaction,
    );
  }

  /// Updates a single [MealTrade] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<MealTrade?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<MealTradeUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<MealTrade>(
      id,
      columnValues: columnValues(MealTrade.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [MealTrade]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MealTrade>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<MealTradeUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<MealTradeTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealTradeTable>? orderBy,
    _is.OrderByListBuilder<MealTradeTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<MealTrade>(
      columnValues: columnValues(MealTrade.t.updateTable),
      where: where(MealTrade.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(MealTrade.t),
      orderByList: orderByList?.call(MealTrade.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [MealTrade]s in the list and returns the deleted rows.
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
  Future<List<MealTrade>> delete(
    _is.DatabaseSession session,
    List<MealTrade> rows, {
    _is.OrderByBuilder<MealTradeTable>? orderBy,
    _is.OrderByListBuilder<MealTradeTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<MealTrade>(
      rows,
      orderBy: orderBy?.call(MealTrade.t),
      orderByList: orderByList?.call(MealTrade.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [MealTrade].
  Future<MealTrade> deleteRow(
    _is.DatabaseSession session,
    MealTrade row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<MealTrade>(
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
  Future<List<MealTrade>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<MealTradeTable> where,
    _is.OrderByBuilder<MealTradeTable>? orderBy,
    _is.OrderByListBuilder<MealTradeTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<MealTrade>(
      where: where(MealTrade.t),
      orderBy: orderBy?.call(MealTrade.t),
      orderByList: orderByList?.call(MealTrade.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealTradeTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<MealTrade>(
      where: where?.call(MealTrade.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [MealTrade] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<MealTradeTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<MealTrade>(
      where: where(MealTrade.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
