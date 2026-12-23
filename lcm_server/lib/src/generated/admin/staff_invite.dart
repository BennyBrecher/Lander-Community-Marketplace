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

abstract class StaffInvite
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  StaffInvite._({
    this.id,
    required this.collegeId,
    required this.email,
    required this.name,
    required this.keycloakUserId,
    required this.invitedById,
    required this.invitedByName,
    DateTime? createdAt,
    required this.expiresAt,
    this.lastSentAt,
    int? sendCount,
    this.acceptedAt,
    this.revokedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       sendCount = sendCount ?? 0;

  factory StaffInvite({
    int? id,
    required int collegeId,
    required String email,
    required String name,
    required _is.UuidValue keycloakUserId,
    required int invitedById,
    required String invitedByName,
    DateTime? createdAt,
    required DateTime expiresAt,
    DateTime? lastSentAt,
    int? sendCount,
    DateTime? acceptedAt,
    DateTime? revokedAt,
  }) = _StaffInviteImpl;

  factory StaffInvite.fromJson(Map<String, dynamic> jsonSerialization) {
    return StaffInvite(
      id: jsonSerialization['id'] as int?,
      collegeId: jsonSerialization['collegeId'] as int,
      email: jsonSerialization['email'] as String,
      name: jsonSerialization['name'] as String,
      keycloakUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['keycloakUserId'],
      ),
      invitedById: jsonSerialization['invitedById'] as int,
      invitedByName: jsonSerialization['invitedByName'] as String,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
      expiresAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['expiresAt'],
      ),
      lastSentAt: jsonSerialization['lastSentAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['lastSentAt']),
      sendCount: jsonSerialization['sendCount'] as int?,
      acceptedAt: jsonSerialization['acceptedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['acceptedAt']),
      revokedAt: jsonSerialization['revokedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['revokedAt']),
    );
  }

  static final t = StaffInviteTable();

  static const db = StaffInviteRepository._();

  @override
  int? id;

  int collegeId;

  String email;

  String name;

  _is.UuidValue keycloakUserId;

  int invitedById;

  String invitedByName;

  DateTime createdAt;

  DateTime expiresAt;

  DateTime? lastSentAt;

  int sendCount;

  DateTime? acceptedAt;

  DateTime? revokedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [StaffInvite]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  StaffInvite copyWith({
    int? id,
    int? collegeId,
    String? email,
    String? name,
    _is.UuidValue? keycloakUserId,
    int? invitedById,
    String? invitedByName,
    DateTime? createdAt,
    DateTime? expiresAt,
    DateTime? lastSentAt = const _is.$UndefinedDateTime(),
    int? sendCount,
    DateTime? acceptedAt = const _is.$UndefinedDateTime(),
    DateTime? revokedAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'StaffInvite',
      if (id != null) 'id': id,
      'collegeId': collegeId,
      'email': email,
      'name': name,
      'keycloakUserId': keycloakUserId.toJson(),
      'invitedById': invitedById,
      'invitedByName': invitedByName,
      'createdAt': createdAt.toJson(),
      'expiresAt': expiresAt.toJson(),
      if (lastSentAt != null) 'lastSentAt': lastSentAt?.toJson(),
      'sendCount': sendCount,
      if (acceptedAt != null) 'acceptedAt': acceptedAt?.toJson(),
      if (revokedAt != null) 'revokedAt': revokedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static StaffInviteInclude include() {
    return StaffInviteInclude._();
  }

  static StaffInviteIncludeList includeList({
    _is.WhereExpressionBuilder<StaffInviteTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StaffInviteTable>? orderBy,
    _is.OrderByListBuilder<StaffInviteTable>? orderByList,
    StaffInviteInclude? include,
  }) {
    return StaffInviteIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(StaffInvite.t),
      orderByList: orderByList?.call(StaffInvite.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _StaffInviteImpl extends StaffInvite {
  _StaffInviteImpl({
    int? id,
    required int collegeId,
    required String email,
    required String name,
    required _is.UuidValue keycloakUserId,
    required int invitedById,
    required String invitedByName,
    DateTime? createdAt,
    required DateTime expiresAt,
    DateTime? lastSentAt,
    int? sendCount,
    DateTime? acceptedAt,
    DateTime? revokedAt,
  }) : super._(
         id: id,
         collegeId: collegeId,
         email: email,
         name: name,
         keycloakUserId: keycloakUserId,
         invitedById: invitedById,
         invitedByName: invitedByName,
         createdAt: createdAt,
         expiresAt: expiresAt,
         lastSentAt: lastSentAt,
         sendCount: sendCount,
         acceptedAt: acceptedAt,
         revokedAt: revokedAt,
       );

  /// Returns a shallow copy of this [StaffInvite]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  StaffInvite copyWith({
    Object? id = _Undefined,
    int? collegeId,
    String? email,
    String? name,
    _is.UuidValue? keycloakUserId,
    int? invitedById,
    String? invitedByName,
    DateTime? createdAt,
    DateTime? expiresAt,
    DateTime? lastSentAt = const _is.$UndefinedDateTime(),
    int? sendCount,
    DateTime? acceptedAt = const _is.$UndefinedDateTime(),
    DateTime? revokedAt = const _is.$UndefinedDateTime(),
  }) {
    return StaffInvite(
      id: id is int? ? id : this.id,
      collegeId: collegeId ?? this.collegeId,
      email: email ?? this.email,
      name: name ?? this.name,
      keycloakUserId: keycloakUserId ?? this.keycloakUserId,
      invitedById: invitedById ?? this.invitedById,
      invitedByName: invitedByName ?? this.invitedByName,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      lastSentAt: lastSentAt is _is.UndefinedSentinel
          ? this.lastSentAt
          : lastSentAt,
      sendCount: sendCount ?? this.sendCount,
      acceptedAt: acceptedAt is _is.UndefinedSentinel
          ? this.acceptedAt
          : acceptedAt,
      revokedAt: revokedAt is _is.UndefinedSentinel
          ? this.revokedAt
          : revokedAt,
    );
  }
}

class StaffInviteUpdateTable extends _is.UpdateTable<StaffInviteTable> {
  StaffInviteUpdateTable(super.table);

  _is.ColumnValue<int, int> collegeId(int value) => _is.ColumnValue(
    table.collegeId,
    value,
  );

  _is.ColumnValue<String, String> email(String value) => _is.ColumnValue(
    table.email,
    value,
  );

  _is.ColumnValue<String, String> name(String value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> keycloakUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.keycloakUserId,
    value,
  );

  _is.ColumnValue<int, int> invitedById(int value) => _is.ColumnValue(
    table.invitedById,
    value,
  );

  _is.ColumnValue<String, String> invitedByName(String value) =>
      _is.ColumnValue(
        table.invitedByName,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> expiresAt(DateTime value) =>
      _is.ColumnValue(
        table.expiresAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> lastSentAt(DateTime? value) =>
      _is.ColumnValue(
        table.lastSentAt,
        value,
      );

  _is.ColumnValue<int, int> sendCount(int value) => _is.ColumnValue(
    table.sendCount,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> acceptedAt(DateTime? value) =>
      _is.ColumnValue(
        table.acceptedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> revokedAt(DateTime? value) =>
      _is.ColumnValue(
        table.revokedAt,
        value,
      );
}

class StaffInviteTable extends _is.Table<int?> {
  StaffInviteTable({super.tableRelation}) : super(tableName: 'staff_invite') {
    updateTable = StaffInviteUpdateTable(this);
    collegeId = _is.ColumnInt(
      'college_id',
      this,
      fieldName: 'collegeId',
    );
    email = _is.ColumnString(
      'email',
      this,
    );
    name = _is.ColumnString(
      'name',
      this,
    );
    keycloakUserId = _is.ColumnUuid(
      'keycloak_user_id',
      this,
      fieldName: 'keycloakUserId',
    );
    invitedById = _is.ColumnInt(
      'invited_by_id',
      this,
      fieldName: 'invitedById',
    );
    invitedByName = _is.ColumnString(
      'invited_by_name',
      this,
      fieldName: 'invitedByName',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
    expiresAt = _is.ColumnDateTime(
      'expires_at',
      this,
      fieldName: 'expiresAt',
    );
    lastSentAt = _is.ColumnDateTime(
      'last_sent_at',
      this,
      fieldName: 'lastSentAt',
    );
    sendCount = _is.ColumnInt(
      'send_count',
      this,
      hasDefault: true,
      fieldName: 'sendCount',
    );
    acceptedAt = _is.ColumnDateTime(
      'accepted_at',
      this,
      fieldName: 'acceptedAt',
    );
    revokedAt = _is.ColumnDateTime(
      'revoked_at',
      this,
      fieldName: 'revokedAt',
    );
  }

  late final StaffInviteUpdateTable updateTable;

  late final _is.ColumnInt collegeId;

  late final _is.ColumnString email;

  late final _is.ColumnString name;

  late final _is.ColumnUuid keycloakUserId;

  late final _is.ColumnInt invitedById;

  late final _is.ColumnString invitedByName;

  late final _is.ColumnDateTime createdAt;

  late final _is.ColumnDateTime expiresAt;

  late final _is.ColumnDateTime lastSentAt;

  late final _is.ColumnInt sendCount;

  late final _is.ColumnDateTime acceptedAt;

  late final _is.ColumnDateTime revokedAt;

  @override
  List<_is.Column> get columns => [
    id,
    collegeId,
    email,
    name,
    keycloakUserId,
    invitedById,
    invitedByName,
    createdAt,
    expiresAt,
    lastSentAt,
    sendCount,
    acceptedAt,
    revokedAt,
  ];
}

class StaffInviteInclude extends _is.IncludeObject {
  StaffInviteInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => StaffInvite.t;
}

class StaffInviteIncludeList extends _is.IncludeList {
  StaffInviteIncludeList._({
    _is.WhereExpressionBuilder<StaffInviteTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(StaffInvite.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => StaffInvite.t;
}

class StaffInviteRepository {
  const StaffInviteRepository._();

  /// Returns a list of [StaffInvite]s matching the given query parameters.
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
  Future<List<StaffInvite>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StaffInviteTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StaffInviteTable>? orderBy,
    _is.OrderByListBuilder<StaffInviteTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<StaffInvite>(
      where: where?.call(StaffInvite.t),
      orderBy: orderBy?.call(StaffInvite.t),
      orderByList: orderByList?.call(StaffInvite.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [StaffInvite]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `StaffInvite.t`.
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
  _ida.Stream<List<StaffInvite>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StaffInviteTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StaffInviteTable>? orderBy,
    _is.OrderByListBuilder<StaffInviteTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<StaffInvite>(
      where: where?.call(StaffInvite.t),
      orderBy: orderBy?.call(StaffInvite.t),
      orderByList: orderByList?.call(StaffInvite.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [StaffInvite] matching the given query parameters.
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
  Future<StaffInvite?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StaffInviteTable>? where,
    int? offset,
    _is.OrderByBuilder<StaffInviteTable>? orderBy,
    _is.OrderByListBuilder<StaffInviteTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<StaffInvite>(
      where: where?.call(StaffInvite.t),
      orderBy: orderBy?.call(StaffInvite.t),
      orderByList: orderByList?.call(StaffInvite.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [StaffInvite] by its [id] or null if no such row exists.
  Future<StaffInvite?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<StaffInvite>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [StaffInvite]s in the list and returns the inserted rows.
  ///
  /// The returned [StaffInvite]s will have their `id` fields set.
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
  Future<List<StaffInvite>> insert(
    _is.DatabaseSession session,
    List<StaffInvite> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<StaffInvite>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [StaffInvite] and returns the inserted row.
  ///
  /// The returned [StaffInvite] will have its `id` field set.
  Future<StaffInvite> insertRow(
    _is.DatabaseSession session,
    StaffInvite row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<StaffInvite>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [StaffInvite]s in the list and returns the resulting rows.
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
  /// The returned [StaffInvite]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<StaffInvite>> upsert(
    _is.DatabaseSession session,
    List<StaffInvite> rows, {
    required _is.ColumnSelections<StaffInviteTable> conflictColumns,
    _is.ColumnSelections<StaffInviteTable>? updateColumns,
    _is.WhereExpressionBuilder<StaffInviteTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<StaffInvite>(
      rows,
      conflictColumns: conflictColumns(StaffInvite.t),
      updateColumns: updateColumns?.call(StaffInvite.t),
      updateWhere: updateWhere?.call(StaffInvite.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [StaffInvite] and returns the resulting row.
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
  /// The returned [StaffInvite] will have its `id` field set.
  Future<StaffInvite?> upsertRow(
    _is.DatabaseSession session,
    StaffInvite row, {
    required _is.ColumnSelections<StaffInviteTable> conflictColumns,
    _is.ColumnSelections<StaffInviteTable>? updateColumns,
    _is.WhereExpressionBuilder<StaffInviteTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<StaffInvite>(
      row,
      conflictColumns: conflictColumns(StaffInvite.t),
      updateColumns: updateColumns?.call(StaffInvite.t),
      updateWhere: updateWhere?.call(StaffInvite.t),
      transaction: transaction,
    );
  }

  /// Updates all [StaffInvite]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<StaffInvite>> update(
    _is.DatabaseSession session,
    List<StaffInvite> rows, {
    _is.ColumnSelections<StaffInviteTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<StaffInvite>(
      rows,
      columns: columns?.call(StaffInvite.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [StaffInvite]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<StaffInvite> updateRow(
    _is.DatabaseSession session,
    StaffInvite row, {
    _is.ColumnSelections<StaffInviteTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<StaffInvite>(
      row,
      columns: columns?.call(StaffInvite.t),
      transaction: transaction,
    );
  }

  /// Updates a single [StaffInvite] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<StaffInvite?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<StaffInviteUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<StaffInvite>(
      id,
      columnValues: columnValues(StaffInvite.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [StaffInvite]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<StaffInvite>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<StaffInviteUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<StaffInviteTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StaffInviteTable>? orderBy,
    _is.OrderByListBuilder<StaffInviteTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<StaffInvite>(
      columnValues: columnValues(StaffInvite.t.updateTable),
      where: where(StaffInvite.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(StaffInvite.t),
      orderByList: orderByList?.call(StaffInvite.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [StaffInvite]s in the list and returns the deleted rows.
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
  Future<List<StaffInvite>> delete(
    _is.DatabaseSession session,
    List<StaffInvite> rows, {
    _is.OrderByBuilder<StaffInviteTable>? orderBy,
    _is.OrderByListBuilder<StaffInviteTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<StaffInvite>(
      rows,
      orderBy: orderBy?.call(StaffInvite.t),
      orderByList: orderByList?.call(StaffInvite.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [StaffInvite].
  Future<StaffInvite> deleteRow(
    _is.DatabaseSession session,
    StaffInvite row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<StaffInvite>(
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
  Future<List<StaffInvite>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<StaffInviteTable> where,
    _is.OrderByBuilder<StaffInviteTable>? orderBy,
    _is.OrderByListBuilder<StaffInviteTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<StaffInvite>(
      where: where(StaffInvite.t),
      orderBy: orderBy?.call(StaffInvite.t),
      orderByList: orderByList?.call(StaffInvite.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StaffInviteTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<StaffInvite>(
      where: where?.call(StaffInvite.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [StaffInvite] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<StaffInviteTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<StaffInvite>(
      where: where(StaffInvite.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
