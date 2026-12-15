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
import '../businesses/service_status.dart' as _ivw3jc13;

abstract class Service
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  Service._({
    this.id,
    required this.collegeId,
    required this.ownerId,
    required this.categoryId,
    required this.name,
    required this.description,
    this.contactNote,
    this.priceNote,
    this.hours,
    this.area,
    this.posterPhotoId,
    _ivw3jc13.ServiceStatus? status,
    this.reviewedBy,
    this.reviewedAt,
    this.reviewNote,
    this.unlistedAt,
    this.deleteAfter,
    int? ratingSum,
    int? ratingCount,
    DateTime? createdAt,
  }) : status = status ?? _ivw3jc13.ServiceStatus.pending_review,
       ratingSum = ratingSum ?? 0,
       ratingCount = ratingCount ?? 0,
       createdAt = createdAt ?? DateTime.now();

  factory Service({
    int? id,
    required int collegeId,
    required int ownerId,
    required int categoryId,
    required String name,
    required String description,
    String? contactNote,
    String? priceNote,
    String? hours,
    String? area,
    int? posterPhotoId,
    _ivw3jc13.ServiceStatus? status,
    int? reviewedBy,
    DateTime? reviewedAt,
    String? reviewNote,
    DateTime? unlistedAt,
    DateTime? deleteAfter,
    int? ratingSum,
    int? ratingCount,
    DateTime? createdAt,
  }) = _ServiceImpl;

  factory Service.fromJson(Map<String, dynamic> jsonSerialization) {
    return Service(
      id: jsonSerialization['id'] as int?,
      collegeId: jsonSerialization['collegeId'] as int,
      ownerId: jsonSerialization['ownerId'] as int,
      categoryId: jsonSerialization['categoryId'] as int,
      name: jsonSerialization['name'] as String,
      description: jsonSerialization['description'] as String,
      contactNote: jsonSerialization['contactNote'] as String?,
      priceNote: jsonSerialization['priceNote'] as String?,
      hours: jsonSerialization['hours'] as String?,
      area: jsonSerialization['area'] as String?,
      posterPhotoId: jsonSerialization['posterPhotoId'] as int?,
      status: jsonSerialization['status'] == null
          ? null
          : _ivw3jc13.ServiceStatus.fromJson(
              (jsonSerialization['status'] as String),
            ),
      reviewedBy: jsonSerialization['reviewedBy'] as int?,
      reviewedAt: jsonSerialization['reviewedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['reviewedAt']),
      reviewNote: jsonSerialization['reviewNote'] as String?,
      unlistedAt: jsonSerialization['unlistedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['unlistedAt']),
      deleteAfter: jsonSerialization['deleteAfter'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['deleteAfter'],
            ),
      ratingSum: jsonSerialization['ratingSum'] as int?,
      ratingCount: jsonSerialization['ratingCount'] as int?,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = ServiceTable();

  static const db = ServiceRepository._();

  @override
  int? id;

  int collegeId;

  int ownerId;

  int categoryId;

  String name;

  String description;

  String? contactNote;

  String? priceNote;

  String? hours;

  String? area;

  int? posterPhotoId;

  _ivw3jc13.ServiceStatus status;

  int? reviewedBy;

  DateTime? reviewedAt;

  String? reviewNote;

  DateTime? unlistedAt;

  DateTime? deleteAfter;

  int ratingSum;

  int ratingCount;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [Service]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Service copyWith({
    int? id,
    int? collegeId,
    int? ownerId,
    int? categoryId,
    String? name,
    String? description,
    String? contactNote,
    String? priceNote,
    String? hours,
    String? area,
    int? posterPhotoId,
    _ivw3jc13.ServiceStatus? status,
    int? reviewedBy,
    DateTime? reviewedAt = const _is.$UndefinedDateTime(),
    String? reviewNote,
    DateTime? unlistedAt = const _is.$UndefinedDateTime(),
    DateTime? deleteAfter = const _is.$UndefinedDateTime(),
    int? ratingSum,
    int? ratingCount,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Service',
      if (id != null) 'id': id,
      'collegeId': collegeId,
      'ownerId': ownerId,
      'categoryId': categoryId,
      'name': name,
      'description': description,
      if (contactNote != null) 'contactNote': contactNote,
      if (priceNote != null) 'priceNote': priceNote,
      if (hours != null) 'hours': hours,
      if (area != null) 'area': area,
      if (posterPhotoId != null) 'posterPhotoId': posterPhotoId,
      'status': status.toJson(),
      if (reviewedBy != null) 'reviewedBy': reviewedBy,
      if (reviewedAt != null) 'reviewedAt': reviewedAt?.toJson(),
      if (reviewNote != null) 'reviewNote': reviewNote,
      if (unlistedAt != null) 'unlistedAt': unlistedAt?.toJson(),
      if (deleteAfter != null) 'deleteAfter': deleteAfter?.toJson(),
      'ratingSum': ratingSum,
      'ratingCount': ratingCount,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ServiceInclude include() {
    return ServiceInclude._();
  }

  static ServiceIncludeList includeList({
    _is.WhereExpressionBuilder<ServiceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ServiceTable>? orderBy,
    _is.OrderByListBuilder<ServiceTable>? orderByList,
    ServiceInclude? include,
  }) {
    return ServiceIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Service.t),
      orderByList: orderByList?.call(Service.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ServiceImpl extends Service {
  _ServiceImpl({
    int? id,
    required int collegeId,
    required int ownerId,
    required int categoryId,
    required String name,
    required String description,
    String? contactNote,
    String? priceNote,
    String? hours,
    String? area,
    int? posterPhotoId,
    _ivw3jc13.ServiceStatus? status,
    int? reviewedBy,
    DateTime? reviewedAt,
    String? reviewNote,
    DateTime? unlistedAt,
    DateTime? deleteAfter,
    int? ratingSum,
    int? ratingCount,
    DateTime? createdAt,
  }) : super._(
         id: id,
         collegeId: collegeId,
         ownerId: ownerId,
         categoryId: categoryId,
         name: name,
         description: description,
         contactNote: contactNote,
         priceNote: priceNote,
         hours: hours,
         area: area,
         posterPhotoId: posterPhotoId,
         status: status,
         reviewedBy: reviewedBy,
         reviewedAt: reviewedAt,
         reviewNote: reviewNote,
         unlistedAt: unlistedAt,
         deleteAfter: deleteAfter,
         ratingSum: ratingSum,
         ratingCount: ratingCount,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [Service]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Service copyWith({
    Object? id = _Undefined,
    int? collegeId,
    int? ownerId,
    int? categoryId,
    String? name,
    String? description,
    Object? contactNote = _Undefined,
    Object? priceNote = _Undefined,
    Object? hours = _Undefined,
    Object? area = _Undefined,
    Object? posterPhotoId = _Undefined,
    _ivw3jc13.ServiceStatus? status,
    Object? reviewedBy = _Undefined,
    DateTime? reviewedAt = const _is.$UndefinedDateTime(),
    Object? reviewNote = _Undefined,
    DateTime? unlistedAt = const _is.$UndefinedDateTime(),
    DateTime? deleteAfter = const _is.$UndefinedDateTime(),
    int? ratingSum,
    int? ratingCount,
    DateTime? createdAt,
  }) {
    return Service(
      id: id is int? ? id : this.id,
      collegeId: collegeId ?? this.collegeId,
      ownerId: ownerId ?? this.ownerId,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      description: description ?? this.description,
      contactNote: contactNote is String? ? contactNote : this.contactNote,
      priceNote: priceNote is String? ? priceNote : this.priceNote,
      hours: hours is String? ? hours : this.hours,
      area: area is String? ? area : this.area,
      posterPhotoId: posterPhotoId is int? ? posterPhotoId : this.posterPhotoId,
      status: status ?? this.status,
      reviewedBy: reviewedBy is int? ? reviewedBy : this.reviewedBy,
      reviewedAt: reviewedAt is _is.UndefinedSentinel
          ? this.reviewedAt
          : reviewedAt,
      reviewNote: reviewNote is String? ? reviewNote : this.reviewNote,
      unlistedAt: unlistedAt is _is.UndefinedSentinel
          ? this.unlistedAt
          : unlistedAt,
      deleteAfter: deleteAfter is _is.UndefinedSentinel
          ? this.deleteAfter
          : deleteAfter,
      ratingSum: ratingSum ?? this.ratingSum,
      ratingCount: ratingCount ?? this.ratingCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class ServiceUpdateTable extends _is.UpdateTable<ServiceTable> {
  ServiceUpdateTable(super.table);

  _is.ColumnValue<int, int> collegeId(int value) => _is.ColumnValue(
    table.collegeId,
    value,
  );

  _is.ColumnValue<int, int> ownerId(int value) => _is.ColumnValue(
    table.ownerId,
    value,
  );

  _is.ColumnValue<int, int> categoryId(int value) => _is.ColumnValue(
    table.categoryId,
    value,
  );

  _is.ColumnValue<String, String> name(String value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<String, String> description(String value) => _is.ColumnValue(
    table.description,
    value,
  );

  _is.ColumnValue<String, String> contactNote(String? value) => _is.ColumnValue(
    table.contactNote,
    value,
  );

  _is.ColumnValue<String, String> priceNote(String? value) => _is.ColumnValue(
    table.priceNote,
    value,
  );

  _is.ColumnValue<String, String> hours(String? value) => _is.ColumnValue(
    table.hours,
    value,
  );

  _is.ColumnValue<String, String> area(String? value) => _is.ColumnValue(
    table.area,
    value,
  );

  _is.ColumnValue<int, int> posterPhotoId(int? value) => _is.ColumnValue(
    table.posterPhotoId,
    value,
  );

  _is.ColumnValue<_ivw3jc13.ServiceStatus, _ivw3jc13.ServiceStatus> status(
    _ivw3jc13.ServiceStatus value,
  ) => _is.ColumnValue(
    table.status,
    value,
  );

  _is.ColumnValue<int, int> reviewedBy(int? value) => _is.ColumnValue(
    table.reviewedBy,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> reviewedAt(DateTime? value) =>
      _is.ColumnValue(
        table.reviewedAt,
        value,
      );

  _is.ColumnValue<String, String> reviewNote(String? value) => _is.ColumnValue(
    table.reviewNote,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> unlistedAt(DateTime? value) =>
      _is.ColumnValue(
        table.unlistedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> deleteAfter(DateTime? value) =>
      _is.ColumnValue(
        table.deleteAfter,
        value,
      );

  _is.ColumnValue<int, int> ratingSum(int value) => _is.ColumnValue(
    table.ratingSum,
    value,
  );

  _is.ColumnValue<int, int> ratingCount(int value) => _is.ColumnValue(
    table.ratingCount,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class ServiceTable extends _is.Table<int?> {
  ServiceTable({super.tableRelation}) : super(tableName: 'service') {
    updateTable = ServiceUpdateTable(this);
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
    categoryId = _is.ColumnInt(
      'category_id',
      this,
      fieldName: 'categoryId',
    );
    name = _is.ColumnString(
      'name',
      this,
    );
    description = _is.ColumnString(
      'description',
      this,
    );
    contactNote = _is.ColumnString(
      'contact_note',
      this,
      fieldName: 'contactNote',
    );
    priceNote = _is.ColumnString(
      'price_note',
      this,
      fieldName: 'priceNote',
    );
    hours = _is.ColumnString(
      'hours',
      this,
    );
    area = _is.ColumnString(
      'area',
      this,
    );
    posterPhotoId = _is.ColumnInt(
      'poster_photo_id',
      this,
      fieldName: 'posterPhotoId',
    );
    status = _is.ColumnEnum(
      'status',
      this,
      _is.EnumSerialization.byName,
      hasDefault: true,
    );
    reviewedBy = _is.ColumnInt(
      'reviewed_by',
      this,
      fieldName: 'reviewedBy',
    );
    reviewedAt = _is.ColumnDateTime(
      'reviewed_at',
      this,
      fieldName: 'reviewedAt',
    );
    reviewNote = _is.ColumnString(
      'review_note',
      this,
      fieldName: 'reviewNote',
    );
    unlistedAt = _is.ColumnDateTime(
      'unlisted_at',
      this,
      fieldName: 'unlistedAt',
    );
    deleteAfter = _is.ColumnDateTime(
      'delete_after',
      this,
      fieldName: 'deleteAfter',
    );
    ratingSum = _is.ColumnInt(
      'rating_sum',
      this,
      hasDefault: true,
      fieldName: 'ratingSum',
    );
    ratingCount = _is.ColumnInt(
      'rating_count',
      this,
      hasDefault: true,
      fieldName: 'ratingCount',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final ServiceUpdateTable updateTable;

  late final _is.ColumnInt collegeId;

  late final _is.ColumnInt ownerId;

  late final _is.ColumnInt categoryId;

  late final _is.ColumnString name;

  late final _is.ColumnString description;

  late final _is.ColumnString contactNote;

  late final _is.ColumnString priceNote;

  late final _is.ColumnString hours;

  late final _is.ColumnString area;

  late final _is.ColumnInt posterPhotoId;

  late final _is.ColumnEnum<_ivw3jc13.ServiceStatus> status;

  late final _is.ColumnInt reviewedBy;

  late final _is.ColumnDateTime reviewedAt;

  late final _is.ColumnString reviewNote;

  late final _is.ColumnDateTime unlistedAt;

  late final _is.ColumnDateTime deleteAfter;

  late final _is.ColumnInt ratingSum;

  late final _is.ColumnInt ratingCount;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    collegeId,
    ownerId,
    categoryId,
    name,
    description,
    contactNote,
    priceNote,
    hours,
    area,
    posterPhotoId,
    status,
    reviewedBy,
    reviewedAt,
    reviewNote,
    unlistedAt,
    deleteAfter,
    ratingSum,
    ratingCount,
    createdAt,
  ];
}

class ServiceInclude extends _is.IncludeObject {
  ServiceInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => Service.t;
}

class ServiceIncludeList extends _is.IncludeList {
  ServiceIncludeList._({
    _is.WhereExpressionBuilder<ServiceTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Service.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => Service.t;
}

class ServiceRepository {
  const ServiceRepository._();

  /// Returns a list of [Service]s matching the given query parameters.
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
  Future<List<Service>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ServiceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ServiceTable>? orderBy,
    _is.OrderByListBuilder<ServiceTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Service>(
      where: where?.call(Service.t),
      orderBy: orderBy?.call(Service.t),
      orderByList: orderByList?.call(Service.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Service]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Service.t`.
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
  _ida.Stream<List<Service>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ServiceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ServiceTable>? orderBy,
    _is.OrderByListBuilder<ServiceTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Service>(
      where: where?.call(Service.t),
      orderBy: orderBy?.call(Service.t),
      orderByList: orderByList?.call(Service.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Service] matching the given query parameters.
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
  Future<Service?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ServiceTable>? where,
    int? offset,
    _is.OrderByBuilder<ServiceTable>? orderBy,
    _is.OrderByListBuilder<ServiceTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Service>(
      where: where?.call(Service.t),
      orderBy: orderBy?.call(Service.t),
      orderByList: orderByList?.call(Service.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Service] by its [id] or null if no such row exists.
  Future<Service?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Service>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Service]s in the list and returns the inserted rows.
  ///
  /// The returned [Service]s will have their `id` fields set.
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
  Future<List<Service>> insert(
    _is.DatabaseSession session,
    List<Service> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Service>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Service] and returns the inserted row.
  ///
  /// The returned [Service] will have its `id` field set.
  Future<Service> insertRow(
    _is.DatabaseSession session,
    Service row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<Service>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Service]s in the list and returns the resulting rows.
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
  /// The returned [Service]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Service>> upsert(
    _is.DatabaseSession session,
    List<Service> rows, {
    required _is.ColumnSelections<ServiceTable> conflictColumns,
    _is.ColumnSelections<ServiceTable>? updateColumns,
    _is.WhereExpressionBuilder<ServiceTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Service>(
      rows,
      conflictColumns: conflictColumns(Service.t),
      updateColumns: updateColumns?.call(Service.t),
      updateWhere: updateWhere?.call(Service.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Service] and returns the resulting row.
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
  /// The returned [Service] will have its `id` field set.
  Future<Service?> upsertRow(
    _is.DatabaseSession session,
    Service row, {
    required _is.ColumnSelections<ServiceTable> conflictColumns,
    _is.ColumnSelections<ServiceTable>? updateColumns,
    _is.WhereExpressionBuilder<ServiceTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Service>(
      row,
      conflictColumns: conflictColumns(Service.t),
      updateColumns: updateColumns?.call(Service.t),
      updateWhere: updateWhere?.call(Service.t),
      transaction: transaction,
    );
  }

  /// Updates all [Service]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Service>> update(
    _is.DatabaseSession session,
    List<Service> rows, {
    _is.ColumnSelections<ServiceTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Service>(
      rows,
      columns: columns?.call(Service.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Service]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Service> updateRow(
    _is.DatabaseSession session,
    Service row, {
    _is.ColumnSelections<ServiceTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<Service>(
      row,
      columns: columns?.call(Service.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Service] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Service?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ServiceUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<Service>(
      id,
      columnValues: columnValues(Service.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Service]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Service>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ServiceUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<ServiceTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ServiceTable>? orderBy,
    _is.OrderByListBuilder<ServiceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Service>(
      columnValues: columnValues(Service.t.updateTable),
      where: where(Service.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Service.t),
      orderByList: orderByList?.call(Service.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Service]s in the list and returns the deleted rows.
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
  Future<List<Service>> delete(
    _is.DatabaseSession session,
    List<Service> rows, {
    _is.OrderByBuilder<ServiceTable>? orderBy,
    _is.OrderByListBuilder<ServiceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Service>(
      rows,
      orderBy: orderBy?.call(Service.t),
      orderByList: orderByList?.call(Service.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Service].
  Future<Service> deleteRow(
    _is.DatabaseSession session,
    Service row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Service>(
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
  Future<List<Service>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ServiceTable> where,
    _is.OrderByBuilder<ServiceTable>? orderBy,
    _is.OrderByListBuilder<ServiceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Service>(
      where: where(Service.t),
      orderBy: orderBy?.call(Service.t),
      orderByList: orderByList?.call(Service.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ServiceTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<Service>(
      where: where?.call(Service.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Service] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ServiceTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Service>(
      where: where(Service.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
