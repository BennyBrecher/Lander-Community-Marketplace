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
import '../listings/listing_condition.dart' as _iwr4nkao;
import '../listings/listing_sale_outcome.dart' as _i364aauf;
import '../listings/listing_status.dart' as _im2ghcvf;
import '../listings/sale_format.dart' as _ii4pdk42;

abstract class Listing
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  Listing._({
    this.id,
    required this.collegeId,
    required this.sellerId,
    required this.categoryId,
    required this.title,
    required this.description,
    required this.condition,
    required this.saleFormat,
    this.priceCents,
    _im2ghcvf.ListingStatus? status,
    this.unlistedAt,
    this.deleteAfter,
    DateTime? updatedAt,
    DateTime? createdAt,
    this.soldToId,
    this.saleOutcome,
    this.saleMarkedAt,
    this.saleViaPostId,
    this.majors,
  }) : status = status ?? _im2ghcvf.ListingStatus.available,
       updatedAt = updatedAt ?? DateTime.now(),
       createdAt = createdAt ?? DateTime.now();

  factory Listing({
    int? id,
    required int collegeId,
    required int sellerId,
    required int categoryId,
    required String title,
    required String description,
    required _iwr4nkao.ListingCondition condition,
    required _ii4pdk42.SaleFormat saleFormat,
    int? priceCents,
    _im2ghcvf.ListingStatus? status,
    DateTime? unlistedAt,
    DateTime? deleteAfter,
    DateTime? updatedAt,
    DateTime? createdAt,
    int? soldToId,
    _i364aauf.ListingSaleOutcome? saleOutcome,
    DateTime? saleMarkedAt,
    int? saleViaPostId,
    List<String>? majors,
  }) = _ListingImpl;

  factory Listing.fromJson(Map<String, dynamic> jsonSerialization) {
    return Listing(
      id: jsonSerialization['id'] as int?,
      collegeId: jsonSerialization['collegeId'] as int,
      sellerId: jsonSerialization['sellerId'] as int,
      categoryId: jsonSerialization['categoryId'] as int,
      title: jsonSerialization['title'] as String,
      description: jsonSerialization['description'] as String,
      condition: _iwr4nkao.ListingCondition.fromJson(
        (jsonSerialization['condition'] as String),
      ),
      saleFormat: _ii4pdk42.SaleFormat.fromJson(
        (jsonSerialization['saleFormat'] as String),
      ),
      priceCents: jsonSerialization['priceCents'] as int?,
      status: jsonSerialization['status'] == null
          ? null
          : _im2ghcvf.ListingStatus.fromJson(
              (jsonSerialization['status'] as String),
            ),
      unlistedAt: jsonSerialization['unlistedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['unlistedAt']),
      deleteAfter: jsonSerialization['deleteAfter'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['deleteAfter'],
            ),
      updatedAt: jsonSerialization['updatedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['updatedAt']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
      soldToId: jsonSerialization['soldToId'] as int?,
      saleOutcome: jsonSerialization['saleOutcome'] == null
          ? null
          : _i364aauf.ListingSaleOutcome.fromJson(
              (jsonSerialization['saleOutcome'] as String),
            ),
      saleMarkedAt: jsonSerialization['saleMarkedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['saleMarkedAt'],
            ),
      saleViaPostId: jsonSerialization['saleViaPostId'] as int?,
      majors: jsonSerialization['majors'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<List<String>>(
              jsonSerialization['majors'],
            ),
    );
  }

  static final t = ListingTable();

  static const db = ListingRepository._();

  @override
  int? id;

  int collegeId;

  int sellerId;

  int categoryId;

  String title;

  String description;

  _iwr4nkao.ListingCondition condition;

  _ii4pdk42.SaleFormat saleFormat;

  int? priceCents;

  _im2ghcvf.ListingStatus status;

  DateTime? unlistedAt;

  DateTime? deleteAfter;

  DateTime updatedAt;

  DateTime createdAt;

  int? soldToId;

  _i364aauf.ListingSaleOutcome? saleOutcome;

  DateTime? saleMarkedAt;

  int? saleViaPostId;

  List<String>? majors;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [Listing]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Listing copyWith({
    int? id,
    int? collegeId,
    int? sellerId,
    int? categoryId,
    String? title,
    String? description,
    _iwr4nkao.ListingCondition? condition,
    _ii4pdk42.SaleFormat? saleFormat,
    int? priceCents,
    _im2ghcvf.ListingStatus? status,
    DateTime? unlistedAt = const _is.$UndefinedDateTime(),
    DateTime? deleteAfter = const _is.$UndefinedDateTime(),
    DateTime? updatedAt,
    DateTime? createdAt,
    int? soldToId,
    _i364aauf.ListingSaleOutcome? saleOutcome,
    DateTime? saleMarkedAt = const _is.$UndefinedDateTime(),
    int? saleViaPostId,
    List<String>? majors = const _is.$UndefinedList<String>(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Listing',
      if (id != null) 'id': id,
      'collegeId': collegeId,
      'sellerId': sellerId,
      'categoryId': categoryId,
      'title': title,
      'description': description,
      'condition': condition.toJson(),
      'saleFormat': saleFormat.toJson(),
      if (priceCents != null) 'priceCents': priceCents,
      'status': status.toJson(),
      if (unlistedAt != null) 'unlistedAt': unlistedAt?.toJson(),
      if (deleteAfter != null) 'deleteAfter': deleteAfter?.toJson(),
      'updatedAt': updatedAt.toJson(),
      'createdAt': createdAt.toJson(),
      if (soldToId != null) 'soldToId': soldToId,
      if (saleOutcome != null) 'saleOutcome': saleOutcome?.toJson(),
      if (saleMarkedAt != null) 'saleMarkedAt': saleMarkedAt?.toJson(),
      if (saleViaPostId != null) 'saleViaPostId': saleViaPostId,
      if (majors != null) 'majors': majors?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ListingInclude include() {
    return ListingInclude._();
  }

  static ListingIncludeList includeList({
    _is.WhereExpressionBuilder<ListingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ListingTable>? orderBy,
    _is.OrderByListBuilder<ListingTable>? orderByList,
    ListingInclude? include,
  }) {
    return ListingIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Listing.t),
      orderByList: orderByList?.call(Listing.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ListingImpl extends Listing {
  _ListingImpl({
    int? id,
    required int collegeId,
    required int sellerId,
    required int categoryId,
    required String title,
    required String description,
    required _iwr4nkao.ListingCondition condition,
    required _ii4pdk42.SaleFormat saleFormat,
    int? priceCents,
    _im2ghcvf.ListingStatus? status,
    DateTime? unlistedAt,
    DateTime? deleteAfter,
    DateTime? updatedAt,
    DateTime? createdAt,
    int? soldToId,
    _i364aauf.ListingSaleOutcome? saleOutcome,
    DateTime? saleMarkedAt,
    int? saleViaPostId,
    List<String>? majors,
  }) : super._(
         id: id,
         collegeId: collegeId,
         sellerId: sellerId,
         categoryId: categoryId,
         title: title,
         description: description,
         condition: condition,
         saleFormat: saleFormat,
         priceCents: priceCents,
         status: status,
         unlistedAt: unlistedAt,
         deleteAfter: deleteAfter,
         updatedAt: updatedAt,
         createdAt: createdAt,
         soldToId: soldToId,
         saleOutcome: saleOutcome,
         saleMarkedAt: saleMarkedAt,
         saleViaPostId: saleViaPostId,
         majors: majors,
       );

  /// Returns a shallow copy of this [Listing]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Listing copyWith({
    Object? id = _Undefined,
    int? collegeId,
    int? sellerId,
    int? categoryId,
    String? title,
    String? description,
    _iwr4nkao.ListingCondition? condition,
    _ii4pdk42.SaleFormat? saleFormat,
    Object? priceCents = _Undefined,
    _im2ghcvf.ListingStatus? status,
    DateTime? unlistedAt = const _is.$UndefinedDateTime(),
    DateTime? deleteAfter = const _is.$UndefinedDateTime(),
    DateTime? updatedAt,
    DateTime? createdAt,
    Object? soldToId = _Undefined,
    Object? saleOutcome = _Undefined,
    DateTime? saleMarkedAt = const _is.$UndefinedDateTime(),
    Object? saleViaPostId = _Undefined,
    List<String>? majors = const _is.$UndefinedList<String>(),
  }) {
    return Listing(
      id: id is int? ? id : this.id,
      collegeId: collegeId ?? this.collegeId,
      sellerId: sellerId ?? this.sellerId,
      categoryId: categoryId ?? this.categoryId,
      title: title ?? this.title,
      description: description ?? this.description,
      condition: condition ?? this.condition,
      saleFormat: saleFormat ?? this.saleFormat,
      priceCents: priceCents is int? ? priceCents : this.priceCents,
      status: status ?? this.status,
      unlistedAt: unlistedAt is _is.UndefinedSentinel
          ? this.unlistedAt
          : unlistedAt,
      deleteAfter: deleteAfter is _is.UndefinedSentinel
          ? this.deleteAfter
          : deleteAfter,
      updatedAt: updatedAt ?? this.updatedAt,
      createdAt: createdAt ?? this.createdAt,
      soldToId: soldToId is int? ? soldToId : this.soldToId,
      saleOutcome: saleOutcome is _i364aauf.ListingSaleOutcome?
          ? saleOutcome
          : this.saleOutcome,
      saleMarkedAt: saleMarkedAt is _is.UndefinedSentinel
          ? this.saleMarkedAt
          : saleMarkedAt,
      saleViaPostId: saleViaPostId is int? ? saleViaPostId : this.saleViaPostId,
      majors: majors is _is.UndefinedSentinel
          ? this.majors?.map((e0) => e0).toList()
          : majors,
    );
  }
}

class ListingUpdateTable extends _is.UpdateTable<ListingTable> {
  ListingUpdateTable(super.table);

  _is.ColumnValue<int, int> collegeId(int value) => _is.ColumnValue(
    table.collegeId,
    value,
  );

  _is.ColumnValue<int, int> sellerId(int value) => _is.ColumnValue(
    table.sellerId,
    value,
  );

  _is.ColumnValue<int, int> categoryId(int value) => _is.ColumnValue(
    table.categoryId,
    value,
  );

  _is.ColumnValue<String, String> title(String value) => _is.ColumnValue(
    table.title,
    value,
  );

  _is.ColumnValue<String, String> description(String value) => _is.ColumnValue(
    table.description,
    value,
  );

  _is.ColumnValue<_iwr4nkao.ListingCondition, _iwr4nkao.ListingCondition>
  condition(_iwr4nkao.ListingCondition value) => _is.ColumnValue(
    table.condition,
    value,
  );

  _is.ColumnValue<_ii4pdk42.SaleFormat, _ii4pdk42.SaleFormat> saleFormat(
    _ii4pdk42.SaleFormat value,
  ) => _is.ColumnValue(
    table.saleFormat,
    value,
  );

  _is.ColumnValue<int, int> priceCents(int? value) => _is.ColumnValue(
    table.priceCents,
    value,
  );

  _is.ColumnValue<_im2ghcvf.ListingStatus, _im2ghcvf.ListingStatus> status(
    _im2ghcvf.ListingStatus value,
  ) => _is.ColumnValue(
    table.status,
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

  _is.ColumnValue<int, int> soldToId(int? value) => _is.ColumnValue(
    table.soldToId,
    value,
  );

  _is.ColumnValue<_i364aauf.ListingSaleOutcome, _i364aauf.ListingSaleOutcome>
  saleOutcome(_i364aauf.ListingSaleOutcome? value) => _is.ColumnValue(
    table.saleOutcome,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> saleMarkedAt(DateTime? value) =>
      _is.ColumnValue(
        table.saleMarkedAt,
        value,
      );

  _is.ColumnValue<int, int> saleViaPostId(int? value) => _is.ColumnValue(
    table.saleViaPostId,
    value,
  );

  _is.ColumnValue<List<String>, List<String>> majors(List<String>? value) =>
      _is.ColumnValue(
        table.majors,
        value,
      );
}

class ListingTable extends _is.Table<int?> {
  ListingTable({super.tableRelation}) : super(tableName: 'listing') {
    updateTable = ListingUpdateTable(this);
    collegeId = _is.ColumnInt(
      'college_id',
      this,
      fieldName: 'collegeId',
    );
    sellerId = _is.ColumnInt(
      'seller_id',
      this,
      fieldName: 'sellerId',
    );
    categoryId = _is.ColumnInt(
      'category_id',
      this,
      fieldName: 'categoryId',
    );
    title = _is.ColumnString(
      'title',
      this,
    );
    description = _is.ColumnString(
      'description',
      this,
    );
    condition = _is.ColumnEnum(
      'condition',
      this,
      _is.EnumSerialization.byName,
    );
    saleFormat = _is.ColumnEnum(
      'sale_format',
      this,
      _is.EnumSerialization.byName,
      fieldName: 'saleFormat',
    );
    priceCents = _is.ColumnInt(
      'price_cents',
      this,
      fieldName: 'priceCents',
    );
    status = _is.ColumnEnum(
      'status',
      this,
      _is.EnumSerialization.byName,
      hasDefault: true,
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
    soldToId = _is.ColumnInt(
      'sold_to_id',
      this,
      fieldName: 'soldToId',
    );
    saleOutcome = _is.ColumnEnum(
      'sale_outcome',
      this,
      _is.EnumSerialization.byName,
      fieldName: 'saleOutcome',
    );
    saleMarkedAt = _is.ColumnDateTime(
      'sale_marked_at',
      this,
      fieldName: 'saleMarkedAt',
    );
    saleViaPostId = _is.ColumnInt(
      'sale_via_post_id',
      this,
      fieldName: 'saleViaPostId',
    );
    majors = _is.ColumnSerializable<List<String>>(
      'majors',
      this,
    );
  }

  late final ListingUpdateTable updateTable;

  late final _is.ColumnInt collegeId;

  late final _is.ColumnInt sellerId;

  late final _is.ColumnInt categoryId;

  late final _is.ColumnString title;

  late final _is.ColumnString description;

  late final _is.ColumnEnum<_iwr4nkao.ListingCondition> condition;

  late final _is.ColumnEnum<_ii4pdk42.SaleFormat> saleFormat;

  late final _is.ColumnInt priceCents;

  late final _is.ColumnEnum<_im2ghcvf.ListingStatus> status;

  late final _is.ColumnDateTime unlistedAt;

  late final _is.ColumnDateTime deleteAfter;

  late final _is.ColumnDateTime updatedAt;

  late final _is.ColumnDateTime createdAt;

  late final _is.ColumnInt soldToId;

  late final _is.ColumnEnum<_i364aauf.ListingSaleOutcome> saleOutcome;

  late final _is.ColumnDateTime saleMarkedAt;

  late final _is.ColumnInt saleViaPostId;

  late final _is.ColumnSerializable<List<String>> majors;

  @override
  List<_is.Column> get columns => [
    id,
    collegeId,
    sellerId,
    categoryId,
    title,
    description,
    condition,
    saleFormat,
    priceCents,
    status,
    unlistedAt,
    deleteAfter,
    updatedAt,
    createdAt,
    soldToId,
    saleOutcome,
    saleMarkedAt,
    saleViaPostId,
    majors,
  ];
}

class ListingInclude extends _is.IncludeObject {
  ListingInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => Listing.t;
}

class ListingIncludeList extends _is.IncludeList {
  ListingIncludeList._({
    _is.WhereExpressionBuilder<ListingTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Listing.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => Listing.t;
}

class ListingRepository {
  const ListingRepository._();

  /// Returns a list of [Listing]s matching the given query parameters.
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
  Future<List<Listing>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ListingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ListingTable>? orderBy,
    _is.OrderByListBuilder<ListingTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Listing>(
      where: where?.call(Listing.t),
      orderBy: orderBy?.call(Listing.t),
      orderByList: orderByList?.call(Listing.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Listing]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Listing.t`.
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
  _ida.Stream<List<Listing>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ListingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ListingTable>? orderBy,
    _is.OrderByListBuilder<ListingTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Listing>(
      where: where?.call(Listing.t),
      orderBy: orderBy?.call(Listing.t),
      orderByList: orderByList?.call(Listing.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Listing] matching the given query parameters.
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
  Future<Listing?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ListingTable>? where,
    int? offset,
    _is.OrderByBuilder<ListingTable>? orderBy,
    _is.OrderByListBuilder<ListingTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Listing>(
      where: where?.call(Listing.t),
      orderBy: orderBy?.call(Listing.t),
      orderByList: orderByList?.call(Listing.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Listing] by its [id] or null if no such row exists.
  Future<Listing?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Listing>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Listing]s in the list and returns the inserted rows.
  ///
  /// The returned [Listing]s will have their `id` fields set.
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
  Future<List<Listing>> insert(
    _is.DatabaseSession session,
    List<Listing> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Listing>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Listing] and returns the inserted row.
  ///
  /// The returned [Listing] will have its `id` field set.
  Future<Listing> insertRow(
    _is.DatabaseSession session,
    Listing row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<Listing>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Listing]s in the list and returns the resulting rows.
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
  /// The returned [Listing]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Listing>> upsert(
    _is.DatabaseSession session,
    List<Listing> rows, {
    required _is.ColumnSelections<ListingTable> conflictColumns,
    _is.ColumnSelections<ListingTable>? updateColumns,
    _is.WhereExpressionBuilder<ListingTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Listing>(
      rows,
      conflictColumns: conflictColumns(Listing.t),
      updateColumns: updateColumns?.call(Listing.t),
      updateWhere: updateWhere?.call(Listing.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Listing] and returns the resulting row.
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
  /// The returned [Listing] will have its `id` field set.
  Future<Listing?> upsertRow(
    _is.DatabaseSession session,
    Listing row, {
    required _is.ColumnSelections<ListingTable> conflictColumns,
    _is.ColumnSelections<ListingTable>? updateColumns,
    _is.WhereExpressionBuilder<ListingTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Listing>(
      row,
      conflictColumns: conflictColumns(Listing.t),
      updateColumns: updateColumns?.call(Listing.t),
      updateWhere: updateWhere?.call(Listing.t),
      transaction: transaction,
    );
  }

  /// Updates all [Listing]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Listing>> update(
    _is.DatabaseSession session,
    List<Listing> rows, {
    _is.ColumnSelections<ListingTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Listing>(
      rows,
      columns: columns?.call(Listing.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Listing]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Listing> updateRow(
    _is.DatabaseSession session,
    Listing row, {
    _is.ColumnSelections<ListingTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<Listing>(
      row,
      columns: columns?.call(Listing.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Listing] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Listing?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ListingUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<Listing>(
      id,
      columnValues: columnValues(Listing.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Listing]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Listing>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ListingUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<ListingTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ListingTable>? orderBy,
    _is.OrderByListBuilder<ListingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Listing>(
      columnValues: columnValues(Listing.t.updateTable),
      where: where(Listing.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Listing.t),
      orderByList: orderByList?.call(Listing.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Listing]s in the list and returns the deleted rows.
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
  Future<List<Listing>> delete(
    _is.DatabaseSession session,
    List<Listing> rows, {
    _is.OrderByBuilder<ListingTable>? orderBy,
    _is.OrderByListBuilder<ListingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Listing>(
      rows,
      orderBy: orderBy?.call(Listing.t),
      orderByList: orderByList?.call(Listing.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Listing].
  Future<Listing> deleteRow(
    _is.DatabaseSession session,
    Listing row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Listing>(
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
  Future<List<Listing>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ListingTable> where,
    _is.OrderByBuilder<ListingTable>? orderBy,
    _is.OrderByListBuilder<ListingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Listing>(
      where: where(Listing.t),
      orderBy: orderBy?.call(Listing.t),
      orderByList: orderByList?.call(Listing.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ListingTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<Listing>(
      where: where?.call(Listing.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Listing] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ListingTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Listing>(
      where: where(Listing.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
