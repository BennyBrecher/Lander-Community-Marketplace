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
import '../meals/meal_offer_state.dart' as _iet6zjtf;
import '../meals/meal_type.dart' as _ikheoiie;

abstract class MealOffer
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  MealOffer._({
    this.id,
    required this.collegeId,
    required this.giverId,
    required this.mealType,
    required this.day,
    required this.releaseAt,
    _iet6zjtf.MealOfferState? status,
    this.claimerId,
    this.claimedAt,
    this.conversationId,
    DateTime? createdAt,
    this.dishId,
    this.dishName,
    this.pairedOfferId,
    this.askId,
    this.tradeId,
  }) : status = status ?? _iet6zjtf.MealOfferState.open,
       createdAt = createdAt ?? DateTime.now();

  factory MealOffer({
    int? id,
    required int collegeId,
    required int giverId,
    required _ikheoiie.MealType mealType,
    required String day,
    required DateTime releaseAt,
    _iet6zjtf.MealOfferState? status,
    int? claimerId,
    DateTime? claimedAt,
    int? conversationId,
    DateTime? createdAt,
    int? dishId,
    String? dishName,
    int? pairedOfferId,
    int? askId,
    int? tradeId,
  }) = _MealOfferImpl;

  factory MealOffer.fromJson(Map<String, dynamic> jsonSerialization) {
    return MealOffer(
      id: jsonSerialization['id'] as int?,
      collegeId: jsonSerialization['collegeId'] as int,
      giverId: jsonSerialization['giverId'] as int,
      mealType: _ikheoiie.MealType.fromJson(
        (jsonSerialization['mealType'] as String),
      ),
      day: jsonSerialization['day'] as String,
      releaseAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['releaseAt'],
      ),
      status: jsonSerialization['status'] == null
          ? null
          : _iet6zjtf.MealOfferState.fromJson(
              (jsonSerialization['status'] as String),
            ),
      claimerId: jsonSerialization['claimerId'] as int?,
      claimedAt: jsonSerialization['claimedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['claimedAt']),
      conversationId: jsonSerialization['conversationId'] as int?,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
      dishId: jsonSerialization['dishId'] as int?,
      dishName: jsonSerialization['dishName'] as String?,
      pairedOfferId: jsonSerialization['pairedOfferId'] as int?,
      askId: jsonSerialization['askId'] as int?,
      tradeId: jsonSerialization['tradeId'] as int?,
    );
  }

  static final t = MealOfferTable();

  static const db = MealOfferRepository._();

  @override
  int? id;

  int collegeId;

  int giverId;

  _ikheoiie.MealType mealType;

  String day;

  DateTime releaseAt;

  _iet6zjtf.MealOfferState status;

  int? claimerId;

  DateTime? claimedAt;

  int? conversationId;

  DateTime createdAt;

  int? dishId;

  String? dishName;

  int? pairedOfferId;

  int? askId;

  int? tradeId;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [MealOffer]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  MealOffer copyWith({
    int? id,
    int? collegeId,
    int? giverId,
    _ikheoiie.MealType? mealType,
    String? day,
    DateTime? releaseAt,
    _iet6zjtf.MealOfferState? status,
    int? claimerId,
    DateTime? claimedAt = const _is.$UndefinedDateTime(),
    int? conversationId,
    DateTime? createdAt,
    int? dishId,
    String? dishName,
    int? pairedOfferId,
    int? askId,
    int? tradeId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MealOffer',
      if (id != null) 'id': id,
      'collegeId': collegeId,
      'giverId': giverId,
      'mealType': mealType.toJson(),
      'day': day,
      'releaseAt': releaseAt.toJson(),
      'status': status.toJson(),
      if (claimerId != null) 'claimerId': claimerId,
      if (claimedAt != null) 'claimedAt': claimedAt?.toJson(),
      if (conversationId != null) 'conversationId': conversationId,
      'createdAt': createdAt.toJson(),
      if (dishId != null) 'dishId': dishId,
      if (dishName != null) 'dishName': dishName,
      if (pairedOfferId != null) 'pairedOfferId': pairedOfferId,
      if (askId != null) 'askId': askId,
      if (tradeId != null) 'tradeId': tradeId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static MealOfferInclude include() {
    return MealOfferInclude._();
  }

  static MealOfferIncludeList includeList({
    _is.WhereExpressionBuilder<MealOfferTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealOfferTable>? orderBy,
    _is.OrderByListBuilder<MealOfferTable>? orderByList,
    MealOfferInclude? include,
  }) {
    return MealOfferIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(MealOffer.t),
      orderByList: orderByList?.call(MealOffer.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MealOfferImpl extends MealOffer {
  _MealOfferImpl({
    int? id,
    required int collegeId,
    required int giverId,
    required _ikheoiie.MealType mealType,
    required String day,
    required DateTime releaseAt,
    _iet6zjtf.MealOfferState? status,
    int? claimerId,
    DateTime? claimedAt,
    int? conversationId,
    DateTime? createdAt,
    int? dishId,
    String? dishName,
    int? pairedOfferId,
    int? askId,
    int? tradeId,
  }) : super._(
         id: id,
         collegeId: collegeId,
         giverId: giverId,
         mealType: mealType,
         day: day,
         releaseAt: releaseAt,
         status: status,
         claimerId: claimerId,
         claimedAt: claimedAt,
         conversationId: conversationId,
         createdAt: createdAt,
         dishId: dishId,
         dishName: dishName,
         pairedOfferId: pairedOfferId,
         askId: askId,
         tradeId: tradeId,
       );

  /// Returns a shallow copy of this [MealOffer]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  MealOffer copyWith({
    Object? id = _Undefined,
    int? collegeId,
    int? giverId,
    _ikheoiie.MealType? mealType,
    String? day,
    DateTime? releaseAt,
    _iet6zjtf.MealOfferState? status,
    Object? claimerId = _Undefined,
    DateTime? claimedAt = const _is.$UndefinedDateTime(),
    Object? conversationId = _Undefined,
    DateTime? createdAt,
    Object? dishId = _Undefined,
    Object? dishName = _Undefined,
    Object? pairedOfferId = _Undefined,
    Object? askId = _Undefined,
    Object? tradeId = _Undefined,
  }) {
    return MealOffer(
      id: id is int? ? id : this.id,
      collegeId: collegeId ?? this.collegeId,
      giverId: giverId ?? this.giverId,
      mealType: mealType ?? this.mealType,
      day: day ?? this.day,
      releaseAt: releaseAt ?? this.releaseAt,
      status: status ?? this.status,
      claimerId: claimerId is int? ? claimerId : this.claimerId,
      claimedAt: claimedAt is _is.UndefinedSentinel
          ? this.claimedAt
          : claimedAt,
      conversationId: conversationId is int?
          ? conversationId
          : this.conversationId,
      createdAt: createdAt ?? this.createdAt,
      dishId: dishId is int? ? dishId : this.dishId,
      dishName: dishName is String? ? dishName : this.dishName,
      pairedOfferId: pairedOfferId is int? ? pairedOfferId : this.pairedOfferId,
      askId: askId is int? ? askId : this.askId,
      tradeId: tradeId is int? ? tradeId : this.tradeId,
    );
  }
}

class MealOfferUpdateTable extends _is.UpdateTable<MealOfferTable> {
  MealOfferUpdateTable(super.table);

  _is.ColumnValue<int, int> collegeId(int value) => _is.ColumnValue(
    table.collegeId,
    value,
  );

  _is.ColumnValue<int, int> giverId(int value) => _is.ColumnValue(
    table.giverId,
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

  _is.ColumnValue<_iet6zjtf.MealOfferState, _iet6zjtf.MealOfferState> status(
    _iet6zjtf.MealOfferState value,
  ) => _is.ColumnValue(
    table.status,
    value,
  );

  _is.ColumnValue<int, int> claimerId(int? value) => _is.ColumnValue(
    table.claimerId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> claimedAt(DateTime? value) =>
      _is.ColumnValue(
        table.claimedAt,
        value,
      );

  _is.ColumnValue<int, int> conversationId(int? value) => _is.ColumnValue(
    table.conversationId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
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

  _is.ColumnValue<int, int> pairedOfferId(int? value) => _is.ColumnValue(
    table.pairedOfferId,
    value,
  );

  _is.ColumnValue<int, int> askId(int? value) => _is.ColumnValue(
    table.askId,
    value,
  );

  _is.ColumnValue<int, int> tradeId(int? value) => _is.ColumnValue(
    table.tradeId,
    value,
  );
}

class MealOfferTable extends _is.Table<int?> {
  MealOfferTable({super.tableRelation}) : super(tableName: 'meal_offer') {
    updateTable = MealOfferUpdateTable(this);
    collegeId = _is.ColumnInt(
      'college_id',
      this,
      fieldName: 'collegeId',
    );
    giverId = _is.ColumnInt(
      'giver_id',
      this,
      fieldName: 'giverId',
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
    status = _is.ColumnEnum(
      'status',
      this,
      _is.EnumSerialization.byName,
      hasDefault: true,
    );
    claimerId = _is.ColumnInt(
      'claimer_id',
      this,
      fieldName: 'claimerId',
    );
    claimedAt = _is.ColumnDateTime(
      'claimed_at',
      this,
      fieldName: 'claimedAt',
    );
    conversationId = _is.ColumnInt(
      'conversation_id',
      this,
      fieldName: 'conversationId',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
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
    pairedOfferId = _is.ColumnInt(
      'paired_offer_id',
      this,
      fieldName: 'pairedOfferId',
    );
    askId = _is.ColumnInt(
      'ask_id',
      this,
      fieldName: 'askId',
    );
    tradeId = _is.ColumnInt(
      'trade_id',
      this,
      fieldName: 'tradeId',
    );
  }

  late final MealOfferUpdateTable updateTable;

  late final _is.ColumnInt collegeId;

  late final _is.ColumnInt giverId;

  late final _is.ColumnEnum<_ikheoiie.MealType> mealType;

  late final _is.ColumnString day;

  late final _is.ColumnDateTime releaseAt;

  late final _is.ColumnEnum<_iet6zjtf.MealOfferState> status;

  late final _is.ColumnInt claimerId;

  late final _is.ColumnDateTime claimedAt;

  late final _is.ColumnInt conversationId;

  late final _is.ColumnDateTime createdAt;

  late final _is.ColumnInt dishId;

  late final _is.ColumnString dishName;

  late final _is.ColumnInt pairedOfferId;

  late final _is.ColumnInt askId;

  late final _is.ColumnInt tradeId;

  @override
  List<_is.Column> get columns => [
    id,
    collegeId,
    giverId,
    mealType,
    day,
    releaseAt,
    status,
    claimerId,
    claimedAt,
    conversationId,
    createdAt,
    dishId,
    dishName,
    pairedOfferId,
    askId,
    tradeId,
  ];
}

class MealOfferInclude extends _is.IncludeObject {
  MealOfferInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => MealOffer.t;
}

class MealOfferIncludeList extends _is.IncludeList {
  MealOfferIncludeList._({
    _is.WhereExpressionBuilder<MealOfferTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(MealOffer.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => MealOffer.t;
}

class MealOfferRepository {
  const MealOfferRepository._();

  /// Returns a list of [MealOffer]s matching the given query parameters.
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
  Future<List<MealOffer>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealOfferTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealOfferTable>? orderBy,
    _is.OrderByListBuilder<MealOfferTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<MealOffer>(
      where: where?.call(MealOffer.t),
      orderBy: orderBy?.call(MealOffer.t),
      orderByList: orderByList?.call(MealOffer.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [MealOffer]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `MealOffer.t`.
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
  _ida.Stream<List<MealOffer>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealOfferTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealOfferTable>? orderBy,
    _is.OrderByListBuilder<MealOfferTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<MealOffer>(
      where: where?.call(MealOffer.t),
      orderBy: orderBy?.call(MealOffer.t),
      orderByList: orderByList?.call(MealOffer.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [MealOffer] matching the given query parameters.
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
  Future<MealOffer?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealOfferTable>? where,
    int? offset,
    _is.OrderByBuilder<MealOfferTable>? orderBy,
    _is.OrderByListBuilder<MealOfferTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<MealOffer>(
      where: where?.call(MealOffer.t),
      orderBy: orderBy?.call(MealOffer.t),
      orderByList: orderByList?.call(MealOffer.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [MealOffer] by its [id] or null if no such row exists.
  Future<MealOffer?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<MealOffer>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [MealOffer]s in the list and returns the inserted rows.
  ///
  /// The returned [MealOffer]s will have their `id` fields set.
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
  Future<List<MealOffer>> insert(
    _is.DatabaseSession session,
    List<MealOffer> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<MealOffer>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [MealOffer] and returns the inserted row.
  ///
  /// The returned [MealOffer] will have its `id` field set.
  Future<MealOffer> insertRow(
    _is.DatabaseSession session,
    MealOffer row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<MealOffer>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [MealOffer]s in the list and returns the resulting rows.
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
  /// The returned [MealOffer]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MealOffer>> upsert(
    _is.DatabaseSession session,
    List<MealOffer> rows, {
    required _is.ColumnSelections<MealOfferTable> conflictColumns,
    _is.ColumnSelections<MealOfferTable>? updateColumns,
    _is.WhereExpressionBuilder<MealOfferTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<MealOffer>(
      rows,
      conflictColumns: conflictColumns(MealOffer.t),
      updateColumns: updateColumns?.call(MealOffer.t),
      updateWhere: updateWhere?.call(MealOffer.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [MealOffer] and returns the resulting row.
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
  /// The returned [MealOffer] will have its `id` field set.
  Future<MealOffer?> upsertRow(
    _is.DatabaseSession session,
    MealOffer row, {
    required _is.ColumnSelections<MealOfferTable> conflictColumns,
    _is.ColumnSelections<MealOfferTable>? updateColumns,
    _is.WhereExpressionBuilder<MealOfferTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<MealOffer>(
      row,
      conflictColumns: conflictColumns(MealOffer.t),
      updateColumns: updateColumns?.call(MealOffer.t),
      updateWhere: updateWhere?.call(MealOffer.t),
      transaction: transaction,
    );
  }

  /// Updates all [MealOffer]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MealOffer>> update(
    _is.DatabaseSession session,
    List<MealOffer> rows, {
    _is.ColumnSelections<MealOfferTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<MealOffer>(
      rows,
      columns: columns?.call(MealOffer.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [MealOffer]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<MealOffer> updateRow(
    _is.DatabaseSession session,
    MealOffer row, {
    _is.ColumnSelections<MealOfferTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<MealOffer>(
      row,
      columns: columns?.call(MealOffer.t),
      transaction: transaction,
    );
  }

  /// Updates a single [MealOffer] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<MealOffer?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<MealOfferUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<MealOffer>(
      id,
      columnValues: columnValues(MealOffer.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [MealOffer]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MealOffer>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<MealOfferUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<MealOfferTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MealOfferTable>? orderBy,
    _is.OrderByListBuilder<MealOfferTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<MealOffer>(
      columnValues: columnValues(MealOffer.t.updateTable),
      where: where(MealOffer.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(MealOffer.t),
      orderByList: orderByList?.call(MealOffer.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [MealOffer]s in the list and returns the deleted rows.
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
  Future<List<MealOffer>> delete(
    _is.DatabaseSession session,
    List<MealOffer> rows, {
    _is.OrderByBuilder<MealOfferTable>? orderBy,
    _is.OrderByListBuilder<MealOfferTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<MealOffer>(
      rows,
      orderBy: orderBy?.call(MealOffer.t),
      orderByList: orderByList?.call(MealOffer.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [MealOffer].
  Future<MealOffer> deleteRow(
    _is.DatabaseSession session,
    MealOffer row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<MealOffer>(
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
  Future<List<MealOffer>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<MealOfferTable> where,
    _is.OrderByBuilder<MealOfferTable>? orderBy,
    _is.OrderByListBuilder<MealOfferTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<MealOffer>(
      where: where(MealOffer.t),
      orderBy: orderBy?.call(MealOffer.t),
      orderByList: orderByList?.call(MealOffer.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MealOfferTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<MealOffer>(
      where: where?.call(MealOffer.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [MealOffer] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<MealOfferTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<MealOffer>(
      where: where(MealOffer.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
