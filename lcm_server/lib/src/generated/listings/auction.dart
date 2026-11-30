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
import '../listings/auction_status.dart' as _i99aqxbt;

abstract class Auction
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  Auction._({
    this.id,
    required this.listingId,
    required this.startingPriceCents,
    required this.minIncrementCents,
    required this.endsAt,
    _i99aqxbt.AuctionStatus? status,
    this.currentBidCents,
    this.leaderId,
    int? lastBidSeq,
    this.winnerId,
    this.closedAt,
    DateTime? createdAt,
  }) : status = status ?? _i99aqxbt.AuctionStatus.open,
       lastBidSeq = lastBidSeq ?? 0,
       createdAt = createdAt ?? DateTime.now();

  factory Auction({
    int? id,
    required int listingId,
    required int startingPriceCents,
    required int minIncrementCents,
    required DateTime endsAt,
    _i99aqxbt.AuctionStatus? status,
    int? currentBidCents,
    int? leaderId,
    int? lastBidSeq,
    int? winnerId,
    DateTime? closedAt,
    DateTime? createdAt,
  }) = _AuctionImpl;

  factory Auction.fromJson(Map<String, dynamic> jsonSerialization) {
    return Auction(
      id: jsonSerialization['id'] as int?,
      listingId: jsonSerialization['listingId'] as int,
      startingPriceCents: jsonSerialization['startingPriceCents'] as int,
      minIncrementCents: jsonSerialization['minIncrementCents'] as int,
      endsAt: _is.DateTimeJsonExtension.fromJson(jsonSerialization['endsAt']),
      status: jsonSerialization['status'] == null
          ? null
          : _i99aqxbt.AuctionStatus.fromJson(
              (jsonSerialization['status'] as String),
            ),
      currentBidCents: jsonSerialization['currentBidCents'] as int?,
      leaderId: jsonSerialization['leaderId'] as int?,
      lastBidSeq: jsonSerialization['lastBidSeq'] as int?,
      winnerId: jsonSerialization['winnerId'] as int?,
      closedAt: jsonSerialization['closedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['closedAt']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = AuctionTable();

  static const db = AuctionRepository._();

  @override
  int? id;

  int listingId;

  int startingPriceCents;

  int minIncrementCents;

  DateTime endsAt;

  _i99aqxbt.AuctionStatus status;

  int? currentBidCents;

  int? leaderId;

  int lastBidSeq;

  int? winnerId;

  DateTime? closedAt;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [Auction]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Auction copyWith({
    int? id,
    int? listingId,
    int? startingPriceCents,
    int? minIncrementCents,
    DateTime? endsAt,
    _i99aqxbt.AuctionStatus? status,
    int? currentBidCents,
    int? leaderId,
    int? lastBidSeq,
    int? winnerId,
    DateTime? closedAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Auction',
      if (id != null) 'id': id,
      'listingId': listingId,
      'startingPriceCents': startingPriceCents,
      'minIncrementCents': minIncrementCents,
      'endsAt': endsAt.toJson(),
      'status': status.toJson(),
      if (currentBidCents != null) 'currentBidCents': currentBidCents,
      if (leaderId != null) 'leaderId': leaderId,
      'lastBidSeq': lastBidSeq,
      if (winnerId != null) 'winnerId': winnerId,
      if (closedAt != null) 'closedAt': closedAt?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static AuctionInclude include() {
    return AuctionInclude._();
  }

  static AuctionIncludeList includeList({
    _is.WhereExpressionBuilder<AuctionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AuctionTable>? orderBy,
    _is.OrderByListBuilder<AuctionTable>? orderByList,
    AuctionInclude? include,
  }) {
    return AuctionIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Auction.t),
      orderByList: orderByList?.call(Auction.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AuctionImpl extends Auction {
  _AuctionImpl({
    int? id,
    required int listingId,
    required int startingPriceCents,
    required int minIncrementCents,
    required DateTime endsAt,
    _i99aqxbt.AuctionStatus? status,
    int? currentBidCents,
    int? leaderId,
    int? lastBidSeq,
    int? winnerId,
    DateTime? closedAt,
    DateTime? createdAt,
  }) : super._(
         id: id,
         listingId: listingId,
         startingPriceCents: startingPriceCents,
         minIncrementCents: minIncrementCents,
         endsAt: endsAt,
         status: status,
         currentBidCents: currentBidCents,
         leaderId: leaderId,
         lastBidSeq: lastBidSeq,
         winnerId: winnerId,
         closedAt: closedAt,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [Auction]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Auction copyWith({
    Object? id = _Undefined,
    int? listingId,
    int? startingPriceCents,
    int? minIncrementCents,
    DateTime? endsAt,
    _i99aqxbt.AuctionStatus? status,
    Object? currentBidCents = _Undefined,
    Object? leaderId = _Undefined,
    int? lastBidSeq,
    Object? winnerId = _Undefined,
    DateTime? closedAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  }) {
    return Auction(
      id: id is int? ? id : this.id,
      listingId: listingId ?? this.listingId,
      startingPriceCents: startingPriceCents ?? this.startingPriceCents,
      minIncrementCents: minIncrementCents ?? this.minIncrementCents,
      endsAt: endsAt ?? this.endsAt,
      status: status ?? this.status,
      currentBidCents: currentBidCents is int?
          ? currentBidCents
          : this.currentBidCents,
      leaderId: leaderId is int? ? leaderId : this.leaderId,
      lastBidSeq: lastBidSeq ?? this.lastBidSeq,
      winnerId: winnerId is int? ? winnerId : this.winnerId,
      closedAt: closedAt is _is.UndefinedSentinel ? this.closedAt : closedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class AuctionUpdateTable extends _is.UpdateTable<AuctionTable> {
  AuctionUpdateTable(super.table);

  _is.ColumnValue<int, int> listingId(int value) => _is.ColumnValue(
    table.listingId,
    value,
  );

  _is.ColumnValue<int, int> startingPriceCents(int value) => _is.ColumnValue(
    table.startingPriceCents,
    value,
  );

  _is.ColumnValue<int, int> minIncrementCents(int value) => _is.ColumnValue(
    table.minIncrementCents,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> endsAt(DateTime value) => _is.ColumnValue(
    table.endsAt,
    value,
  );

  _is.ColumnValue<_i99aqxbt.AuctionStatus, _i99aqxbt.AuctionStatus> status(
    _i99aqxbt.AuctionStatus value,
  ) => _is.ColumnValue(
    table.status,
    value,
  );

  _is.ColumnValue<int, int> currentBidCents(int? value) => _is.ColumnValue(
    table.currentBidCents,
    value,
  );

  _is.ColumnValue<int, int> leaderId(int? value) => _is.ColumnValue(
    table.leaderId,
    value,
  );

  _is.ColumnValue<int, int> lastBidSeq(int value) => _is.ColumnValue(
    table.lastBidSeq,
    value,
  );

  _is.ColumnValue<int, int> winnerId(int? value) => _is.ColumnValue(
    table.winnerId,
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

class AuctionTable extends _is.Table<int?> {
  AuctionTable({super.tableRelation}) : super(tableName: 'auction') {
    updateTable = AuctionUpdateTable(this);
    listingId = _is.ColumnInt(
      'listing_id',
      this,
      fieldName: 'listingId',
    );
    startingPriceCents = _is.ColumnInt(
      'starting_price_cents',
      this,
      fieldName: 'startingPriceCents',
    );
    minIncrementCents = _is.ColumnInt(
      'min_increment_cents',
      this,
      fieldName: 'minIncrementCents',
    );
    endsAt = _is.ColumnDateTime(
      'ends_at',
      this,
      fieldName: 'endsAt',
    );
    status = _is.ColumnEnum(
      'status',
      this,
      _is.EnumSerialization.byName,
      hasDefault: true,
    );
    currentBidCents = _is.ColumnInt(
      'current_bid_cents',
      this,
      fieldName: 'currentBidCents',
    );
    leaderId = _is.ColumnInt(
      'leader_id',
      this,
      fieldName: 'leaderId',
    );
    lastBidSeq = _is.ColumnInt(
      'last_bid_seq',
      this,
      hasDefault: true,
      fieldName: 'lastBidSeq',
    );
    winnerId = _is.ColumnInt(
      'winner_id',
      this,
      fieldName: 'winnerId',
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

  late final AuctionUpdateTable updateTable;

  late final _is.ColumnInt listingId;

  late final _is.ColumnInt startingPriceCents;

  late final _is.ColumnInt minIncrementCents;

  late final _is.ColumnDateTime endsAt;

  late final _is.ColumnEnum<_i99aqxbt.AuctionStatus> status;

  late final _is.ColumnInt currentBidCents;

  late final _is.ColumnInt leaderId;

  late final _is.ColumnInt lastBidSeq;

  late final _is.ColumnInt winnerId;

  late final _is.ColumnDateTime closedAt;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    listingId,
    startingPriceCents,
    minIncrementCents,
    endsAt,
    status,
    currentBidCents,
    leaderId,
    lastBidSeq,
    winnerId,
    closedAt,
    createdAt,
  ];
}

class AuctionInclude extends _is.IncludeObject {
  AuctionInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => Auction.t;
}

class AuctionIncludeList extends _is.IncludeList {
  AuctionIncludeList._({
    _is.WhereExpressionBuilder<AuctionTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Auction.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => Auction.t;
}

class AuctionRepository {
  const AuctionRepository._();

  /// Returns a list of [Auction]s matching the given query parameters.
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
  Future<List<Auction>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AuctionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AuctionTable>? orderBy,
    _is.OrderByListBuilder<AuctionTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Auction>(
      where: where?.call(Auction.t),
      orderBy: orderBy?.call(Auction.t),
      orderByList: orderByList?.call(Auction.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Auction]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Auction.t`.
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
  _ida.Stream<List<Auction>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AuctionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AuctionTable>? orderBy,
    _is.OrderByListBuilder<AuctionTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Auction>(
      where: where?.call(Auction.t),
      orderBy: orderBy?.call(Auction.t),
      orderByList: orderByList?.call(Auction.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Auction] matching the given query parameters.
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
  Future<Auction?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AuctionTable>? where,
    int? offset,
    _is.OrderByBuilder<AuctionTable>? orderBy,
    _is.OrderByListBuilder<AuctionTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Auction>(
      where: where?.call(Auction.t),
      orderBy: orderBy?.call(Auction.t),
      orderByList: orderByList?.call(Auction.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Auction] by its [id] or null if no such row exists.
  Future<Auction?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Auction>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Auction]s in the list and returns the inserted rows.
  ///
  /// The returned [Auction]s will have their `id` fields set.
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
  Future<List<Auction>> insert(
    _is.DatabaseSession session,
    List<Auction> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Auction>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Auction] and returns the inserted row.
  ///
  /// The returned [Auction] will have its `id` field set.
  Future<Auction> insertRow(
    _is.DatabaseSession session,
    Auction row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<Auction>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Auction]s in the list and returns the resulting rows.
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
  /// The returned [Auction]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Auction>> upsert(
    _is.DatabaseSession session,
    List<Auction> rows, {
    required _is.ColumnSelections<AuctionTable> conflictColumns,
    _is.ColumnSelections<AuctionTable>? updateColumns,
    _is.WhereExpressionBuilder<AuctionTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Auction>(
      rows,
      conflictColumns: conflictColumns(Auction.t),
      updateColumns: updateColumns?.call(Auction.t),
      updateWhere: updateWhere?.call(Auction.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Auction] and returns the resulting row.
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
  /// The returned [Auction] will have its `id` field set.
  Future<Auction?> upsertRow(
    _is.DatabaseSession session,
    Auction row, {
    required _is.ColumnSelections<AuctionTable> conflictColumns,
    _is.ColumnSelections<AuctionTable>? updateColumns,
    _is.WhereExpressionBuilder<AuctionTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Auction>(
      row,
      conflictColumns: conflictColumns(Auction.t),
      updateColumns: updateColumns?.call(Auction.t),
      updateWhere: updateWhere?.call(Auction.t),
      transaction: transaction,
    );
  }

  /// Updates all [Auction]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Auction>> update(
    _is.DatabaseSession session,
    List<Auction> rows, {
    _is.ColumnSelections<AuctionTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Auction>(
      rows,
      columns: columns?.call(Auction.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Auction]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Auction> updateRow(
    _is.DatabaseSession session,
    Auction row, {
    _is.ColumnSelections<AuctionTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<Auction>(
      row,
      columns: columns?.call(Auction.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Auction] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Auction?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<AuctionUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<Auction>(
      id,
      columnValues: columnValues(Auction.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Auction]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Auction>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<AuctionUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<AuctionTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AuctionTable>? orderBy,
    _is.OrderByListBuilder<AuctionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Auction>(
      columnValues: columnValues(Auction.t.updateTable),
      where: where(Auction.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Auction.t),
      orderByList: orderByList?.call(Auction.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Auction]s in the list and returns the deleted rows.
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
  Future<List<Auction>> delete(
    _is.DatabaseSession session,
    List<Auction> rows, {
    _is.OrderByBuilder<AuctionTable>? orderBy,
    _is.OrderByListBuilder<AuctionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Auction>(
      rows,
      orderBy: orderBy?.call(Auction.t),
      orderByList: orderByList?.call(Auction.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Auction].
  Future<Auction> deleteRow(
    _is.DatabaseSession session,
    Auction row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Auction>(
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
  Future<List<Auction>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AuctionTable> where,
    _is.OrderByBuilder<AuctionTable>? orderBy,
    _is.OrderByListBuilder<AuctionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Auction>(
      where: where(Auction.t),
      orderBy: orderBy?.call(Auction.t),
      orderByList: orderByList?.call(Auction.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AuctionTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<Auction>(
      where: where?.call(Auction.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Auction] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AuctionTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Auction>(
      where: where(Auction.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
