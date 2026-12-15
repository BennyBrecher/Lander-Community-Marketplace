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
import '../ratings/rating_basis_kind.dart' as _izkelzbp;

abstract class Rating implements _is.TableRow<int?>, _is.ProtocolSerialization {
  Rating._({
    this.id,
    required this.collegeId,
    this.raterId,
    this.ratedStudentId,
    this.serviceId,
    required this.stars,
    this.body,
    required this.basedOnKind,
    required this.basedOnId,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.removedAt,
    this.removedBy,
    this.removedReason,
    this.reportedAt,
    this.reportedBy,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  factory Rating({
    int? id,
    required int collegeId,
    int? raterId,
    int? ratedStudentId,
    int? serviceId,
    required int stars,
    String? body,
    required _izkelzbp.RatingBasisKind basedOnKind,
    required int basedOnId,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? removedAt,
    int? removedBy,
    String? removedReason,
    DateTime? reportedAt,
    int? reportedBy,
  }) = _RatingImpl;

  factory Rating.fromJson(Map<String, dynamic> jsonSerialization) {
    return Rating(
      id: jsonSerialization['id'] as int?,
      collegeId: jsonSerialization['collegeId'] as int,
      raterId: jsonSerialization['raterId'] as int?,
      ratedStudentId: jsonSerialization['ratedStudentId'] as int?,
      serviceId: jsonSerialization['serviceId'] as int?,
      stars: jsonSerialization['stars'] as int,
      body: jsonSerialization['body'] as String?,
      basedOnKind: _izkelzbp.RatingBasisKind.fromJson(
        (jsonSerialization['basedOnKind'] as String),
      ),
      basedOnId: jsonSerialization['basedOnId'] as int,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
      updatedAt: jsonSerialization['updatedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['updatedAt']),
      removedAt: jsonSerialization['removedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['removedAt']),
      removedBy: jsonSerialization['removedBy'] as int?,
      removedReason: jsonSerialization['removedReason'] as String?,
      reportedAt: jsonSerialization['reportedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['reportedAt']),
      reportedBy: jsonSerialization['reportedBy'] as int?,
    );
  }

  static final t = RatingTable();

  static const db = RatingRepository._();

  @override
  int? id;

  int collegeId;

  int? raterId;

  int? ratedStudentId;

  int? serviceId;

  int stars;

  String? body;

  _izkelzbp.RatingBasisKind basedOnKind;

  int basedOnId;

  DateTime createdAt;

  DateTime updatedAt;

  DateTime? removedAt;

  int? removedBy;

  String? removedReason;

  DateTime? reportedAt;

  int? reportedBy;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [Rating]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Rating copyWith({
    int? id,
    int? collegeId,
    int? raterId,
    int? ratedStudentId,
    int? serviceId,
    int? stars,
    String? body,
    _izkelzbp.RatingBasisKind? basedOnKind,
    int? basedOnId,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? removedAt = const _is.$UndefinedDateTime(),
    int? removedBy,
    String? removedReason,
    DateTime? reportedAt = const _is.$UndefinedDateTime(),
    int? reportedBy,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Rating',
      if (id != null) 'id': id,
      'collegeId': collegeId,
      if (raterId != null) 'raterId': raterId,
      if (ratedStudentId != null) 'ratedStudentId': ratedStudentId,
      if (serviceId != null) 'serviceId': serviceId,
      'stars': stars,
      if (body != null) 'body': body,
      'basedOnKind': basedOnKind.toJson(),
      'basedOnId': basedOnId,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
      if (removedAt != null) 'removedAt': removedAt?.toJson(),
      if (removedBy != null) 'removedBy': removedBy,
      if (removedReason != null) 'removedReason': removedReason,
      if (reportedAt != null) 'reportedAt': reportedAt?.toJson(),
      if (reportedBy != null) 'reportedBy': reportedBy,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static RatingInclude include() {
    return RatingInclude._();
  }

  static RatingIncludeList includeList({
    _is.WhereExpressionBuilder<RatingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RatingTable>? orderBy,
    _is.OrderByListBuilder<RatingTable>? orderByList,
    RatingInclude? include,
  }) {
    return RatingIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Rating.t),
      orderByList: orderByList?.call(Rating.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RatingImpl extends Rating {
  _RatingImpl({
    int? id,
    required int collegeId,
    int? raterId,
    int? ratedStudentId,
    int? serviceId,
    required int stars,
    String? body,
    required _izkelzbp.RatingBasisKind basedOnKind,
    required int basedOnId,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? removedAt,
    int? removedBy,
    String? removedReason,
    DateTime? reportedAt,
    int? reportedBy,
  }) : super._(
         id: id,
         collegeId: collegeId,
         raterId: raterId,
         ratedStudentId: ratedStudentId,
         serviceId: serviceId,
         stars: stars,
         body: body,
         basedOnKind: basedOnKind,
         basedOnId: basedOnId,
         createdAt: createdAt,
         updatedAt: updatedAt,
         removedAt: removedAt,
         removedBy: removedBy,
         removedReason: removedReason,
         reportedAt: reportedAt,
         reportedBy: reportedBy,
       );

  /// Returns a shallow copy of this [Rating]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Rating copyWith({
    Object? id = _Undefined,
    int? collegeId,
    Object? raterId = _Undefined,
    Object? ratedStudentId = _Undefined,
    Object? serviceId = _Undefined,
    int? stars,
    Object? body = _Undefined,
    _izkelzbp.RatingBasisKind? basedOnKind,
    int? basedOnId,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? removedAt = const _is.$UndefinedDateTime(),
    Object? removedBy = _Undefined,
    Object? removedReason = _Undefined,
    DateTime? reportedAt = const _is.$UndefinedDateTime(),
    Object? reportedBy = _Undefined,
  }) {
    return Rating(
      id: id is int? ? id : this.id,
      collegeId: collegeId ?? this.collegeId,
      raterId: raterId is int? ? raterId : this.raterId,
      ratedStudentId: ratedStudentId is int?
          ? ratedStudentId
          : this.ratedStudentId,
      serviceId: serviceId is int? ? serviceId : this.serviceId,
      stars: stars ?? this.stars,
      body: body is String? ? body : this.body,
      basedOnKind: basedOnKind ?? this.basedOnKind,
      basedOnId: basedOnId ?? this.basedOnId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      removedAt: removedAt is _is.UndefinedSentinel
          ? this.removedAt
          : removedAt,
      removedBy: removedBy is int? ? removedBy : this.removedBy,
      removedReason: removedReason is String?
          ? removedReason
          : this.removedReason,
      reportedAt: reportedAt is _is.UndefinedSentinel
          ? this.reportedAt
          : reportedAt,
      reportedBy: reportedBy is int? ? reportedBy : this.reportedBy,
    );
  }
}

class RatingUpdateTable extends _is.UpdateTable<RatingTable> {
  RatingUpdateTable(super.table);

  _is.ColumnValue<int, int> collegeId(int value) => _is.ColumnValue(
    table.collegeId,
    value,
  );

  _is.ColumnValue<int, int> raterId(int? value) => _is.ColumnValue(
    table.raterId,
    value,
  );

  _is.ColumnValue<int, int> ratedStudentId(int? value) => _is.ColumnValue(
    table.ratedStudentId,
    value,
  );

  _is.ColumnValue<int, int> serviceId(int? value) => _is.ColumnValue(
    table.serviceId,
    value,
  );

  _is.ColumnValue<int, int> stars(int value) => _is.ColumnValue(
    table.stars,
    value,
  );

  _is.ColumnValue<String, String> body(String? value) => _is.ColumnValue(
    table.body,
    value,
  );

  _is.ColumnValue<_izkelzbp.RatingBasisKind, _izkelzbp.RatingBasisKind>
  basedOnKind(_izkelzbp.RatingBasisKind value) => _is.ColumnValue(
    table.basedOnKind,
    value,
  );

  _is.ColumnValue<int, int> basedOnId(int value) => _is.ColumnValue(
    table.basedOnId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> updatedAt(DateTime value) =>
      _is.ColumnValue(
        table.updatedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> removedAt(DateTime? value) =>
      _is.ColumnValue(
        table.removedAt,
        value,
      );

  _is.ColumnValue<int, int> removedBy(int? value) => _is.ColumnValue(
    table.removedBy,
    value,
  );

  _is.ColumnValue<String, String> removedReason(String? value) =>
      _is.ColumnValue(
        table.removedReason,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> reportedAt(DateTime? value) =>
      _is.ColumnValue(
        table.reportedAt,
        value,
      );

  _is.ColumnValue<int, int> reportedBy(int? value) => _is.ColumnValue(
    table.reportedBy,
    value,
  );
}

class RatingTable extends _is.Table<int?> {
  RatingTable({super.tableRelation}) : super(tableName: 'rating') {
    updateTable = RatingUpdateTable(this);
    collegeId = _is.ColumnInt(
      'college_id',
      this,
      fieldName: 'collegeId',
    );
    raterId = _is.ColumnInt(
      'rater_id',
      this,
      fieldName: 'raterId',
    );
    ratedStudentId = _is.ColumnInt(
      'rated_student_id',
      this,
      fieldName: 'ratedStudentId',
    );
    serviceId = _is.ColumnInt(
      'service_id',
      this,
      fieldName: 'serviceId',
    );
    stars = _is.ColumnInt(
      'stars',
      this,
    );
    body = _is.ColumnString(
      'body',
      this,
    );
    basedOnKind = _is.ColumnEnum(
      'based_on_kind',
      this,
      _is.EnumSerialization.byName,
      fieldName: 'basedOnKind',
    );
    basedOnId = _is.ColumnInt(
      'based_on_id',
      this,
      fieldName: 'basedOnId',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
    updatedAt = _is.ColumnDateTime(
      'updated_at',
      this,
      hasDefault: true,
      fieldName: 'updatedAt',
    );
    removedAt = _is.ColumnDateTime(
      'removed_at',
      this,
      fieldName: 'removedAt',
    );
    removedBy = _is.ColumnInt(
      'removed_by',
      this,
      fieldName: 'removedBy',
    );
    removedReason = _is.ColumnString(
      'removed_reason',
      this,
      fieldName: 'removedReason',
    );
    reportedAt = _is.ColumnDateTime(
      'reported_at',
      this,
      fieldName: 'reportedAt',
    );
    reportedBy = _is.ColumnInt(
      'reported_by',
      this,
      fieldName: 'reportedBy',
    );
  }

  late final RatingUpdateTable updateTable;

  late final _is.ColumnInt collegeId;

  late final _is.ColumnInt raterId;

  late final _is.ColumnInt ratedStudentId;

  late final _is.ColumnInt serviceId;

  late final _is.ColumnInt stars;

  late final _is.ColumnString body;

  late final _is.ColumnEnum<_izkelzbp.RatingBasisKind> basedOnKind;

  late final _is.ColumnInt basedOnId;

  late final _is.ColumnDateTime createdAt;

  late final _is.ColumnDateTime updatedAt;

  late final _is.ColumnDateTime removedAt;

  late final _is.ColumnInt removedBy;

  late final _is.ColumnString removedReason;

  late final _is.ColumnDateTime reportedAt;

  late final _is.ColumnInt reportedBy;

  @override
  List<_is.Column> get columns => [
    id,
    collegeId,
    raterId,
    ratedStudentId,
    serviceId,
    stars,
    body,
    basedOnKind,
    basedOnId,
    createdAt,
    updatedAt,
    removedAt,
    removedBy,
    removedReason,
    reportedAt,
    reportedBy,
  ];
}

class RatingInclude extends _is.IncludeObject {
  RatingInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => Rating.t;
}

class RatingIncludeList extends _is.IncludeList {
  RatingIncludeList._({
    _is.WhereExpressionBuilder<RatingTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Rating.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => Rating.t;
}

class RatingRepository {
  const RatingRepository._();

  /// Returns a list of [Rating]s matching the given query parameters.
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
  Future<List<Rating>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RatingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RatingTable>? orderBy,
    _is.OrderByListBuilder<RatingTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Rating>(
      where: where?.call(Rating.t),
      orderBy: orderBy?.call(Rating.t),
      orderByList: orderByList?.call(Rating.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Rating]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Rating.t`.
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
  _ida.Stream<List<Rating>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RatingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RatingTable>? orderBy,
    _is.OrderByListBuilder<RatingTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Rating>(
      where: where?.call(Rating.t),
      orderBy: orderBy?.call(Rating.t),
      orderByList: orderByList?.call(Rating.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Rating] matching the given query parameters.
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
  Future<Rating?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RatingTable>? where,
    int? offset,
    _is.OrderByBuilder<RatingTable>? orderBy,
    _is.OrderByListBuilder<RatingTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Rating>(
      where: where?.call(Rating.t),
      orderBy: orderBy?.call(Rating.t),
      orderByList: orderByList?.call(Rating.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Rating] by its [id] or null if no such row exists.
  Future<Rating?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Rating>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Rating]s in the list and returns the inserted rows.
  ///
  /// The returned [Rating]s will have their `id` fields set.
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
  Future<List<Rating>> insert(
    _is.DatabaseSession session,
    List<Rating> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Rating>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Rating] and returns the inserted row.
  ///
  /// The returned [Rating] will have its `id` field set.
  Future<Rating> insertRow(
    _is.DatabaseSession session,
    Rating row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<Rating>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Rating]s in the list and returns the resulting rows.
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
  /// The returned [Rating]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Rating>> upsert(
    _is.DatabaseSession session,
    List<Rating> rows, {
    required _is.ColumnSelections<RatingTable> conflictColumns,
    _is.ColumnSelections<RatingTable>? updateColumns,
    _is.WhereExpressionBuilder<RatingTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Rating>(
      rows,
      conflictColumns: conflictColumns(Rating.t),
      updateColumns: updateColumns?.call(Rating.t),
      updateWhere: updateWhere?.call(Rating.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Rating] and returns the resulting row.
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
  /// The returned [Rating] will have its `id` field set.
  Future<Rating?> upsertRow(
    _is.DatabaseSession session,
    Rating row, {
    required _is.ColumnSelections<RatingTable> conflictColumns,
    _is.ColumnSelections<RatingTable>? updateColumns,
    _is.WhereExpressionBuilder<RatingTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Rating>(
      row,
      conflictColumns: conflictColumns(Rating.t),
      updateColumns: updateColumns?.call(Rating.t),
      updateWhere: updateWhere?.call(Rating.t),
      transaction: transaction,
    );
  }

  /// Updates all [Rating]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Rating>> update(
    _is.DatabaseSession session,
    List<Rating> rows, {
    _is.ColumnSelections<RatingTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Rating>(
      rows,
      columns: columns?.call(Rating.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Rating]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Rating> updateRow(
    _is.DatabaseSession session,
    Rating row, {
    _is.ColumnSelections<RatingTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<Rating>(
      row,
      columns: columns?.call(Rating.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Rating] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Rating?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<RatingUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<Rating>(
      id,
      columnValues: columnValues(Rating.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Rating]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Rating>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<RatingUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<RatingTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RatingTable>? orderBy,
    _is.OrderByListBuilder<RatingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Rating>(
      columnValues: columnValues(Rating.t.updateTable),
      where: where(Rating.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Rating.t),
      orderByList: orderByList?.call(Rating.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Rating]s in the list and returns the deleted rows.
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
  Future<List<Rating>> delete(
    _is.DatabaseSession session,
    List<Rating> rows, {
    _is.OrderByBuilder<RatingTable>? orderBy,
    _is.OrderByListBuilder<RatingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Rating>(
      rows,
      orderBy: orderBy?.call(Rating.t),
      orderByList: orderByList?.call(Rating.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Rating].
  Future<Rating> deleteRow(
    _is.DatabaseSession session,
    Rating row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Rating>(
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
  Future<List<Rating>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<RatingTable> where,
    _is.OrderByBuilder<RatingTable>? orderBy,
    _is.OrderByListBuilder<RatingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Rating>(
      where: where(Rating.t),
      orderBy: orderBy?.call(Rating.t),
      orderByList: orderByList?.call(Rating.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RatingTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<Rating>(
      where: where?.call(Rating.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Rating] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<RatingTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Rating>(
      where: where(Rating.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
