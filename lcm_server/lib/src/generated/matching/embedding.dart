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
import '../matching/embedding_kind.dart' as _i4tsqzk0;

abstract class Embedding
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  Embedding._({
    this.id,
    required this.collegeId,
    required this.kind,
    required this.targetId,
    required this.model,
    required this.embedding,
    required this.fingerprint,
    DateTime? embeddedAt,
    this.alertCheckedAt,
  }) : embeddedAt = embeddedAt ?? DateTime.now();

  factory Embedding({
    int? id,
    required int collegeId,
    required _i4tsqzk0.EmbeddingKind kind,
    required int targetId,
    required String model,
    required _is.Vector embedding,
    required String fingerprint,
    DateTime? embeddedAt,
    DateTime? alertCheckedAt,
  }) = _EmbeddingImpl;

  factory Embedding.fromJson(Map<String, dynamic> jsonSerialization) {
    return Embedding(
      id: jsonSerialization['id'] as int?,
      collegeId: jsonSerialization['collegeId'] as int,
      kind: _i4tsqzk0.EmbeddingKind.fromJson(
        (jsonSerialization['kind'] as String),
      ),
      targetId: jsonSerialization['targetId'] as int,
      model: jsonSerialization['model'] as String,
      embedding: _is.VectorJsonExtension.fromJson(
        jsonSerialization['embedding'],
      ),
      fingerprint: jsonSerialization['fingerprint'] as String,
      embeddedAt: jsonSerialization['embeddedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['embeddedAt']),
      alertCheckedAt: jsonSerialization['alertCheckedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['alertCheckedAt'],
            ),
    );
  }

  static final t = EmbeddingTable();

  static const db = EmbeddingRepository._();

  @override
  int? id;

  int collegeId;

  _i4tsqzk0.EmbeddingKind kind;

  int targetId;

  String model;

  _is.Vector embedding;

  String fingerprint;

  DateTime embeddedAt;

  DateTime? alertCheckedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [Embedding]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Embedding copyWith({
    int? id,
    int? collegeId,
    _i4tsqzk0.EmbeddingKind? kind,
    int? targetId,
    String? model,
    _is.Vector? embedding,
    String? fingerprint,
    DateTime? embeddedAt,
    DateTime? alertCheckedAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Embedding',
      if (id != null) 'id': id,
      'collegeId': collegeId,
      'kind': kind.toJson(),
      'targetId': targetId,
      'model': model,
      'embedding': embedding.toJson(),
      'fingerprint': fingerprint,
      'embeddedAt': embeddedAt.toJson(),
      if (alertCheckedAt != null) 'alertCheckedAt': alertCheckedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static EmbeddingInclude include() {
    return EmbeddingInclude._();
  }

  static EmbeddingIncludeList includeList({
    _is.WhereExpressionBuilder<EmbeddingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<EmbeddingTable>? orderBy,
    _is.OrderByListBuilder<EmbeddingTable>? orderByList,
    EmbeddingInclude? include,
  }) {
    return EmbeddingIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Embedding.t),
      orderByList: orderByList?.call(Embedding.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _EmbeddingImpl extends Embedding {
  _EmbeddingImpl({
    int? id,
    required int collegeId,
    required _i4tsqzk0.EmbeddingKind kind,
    required int targetId,
    required String model,
    required _is.Vector embedding,
    required String fingerprint,
    DateTime? embeddedAt,
    DateTime? alertCheckedAt,
  }) : super._(
         id: id,
         collegeId: collegeId,
         kind: kind,
         targetId: targetId,
         model: model,
         embedding: embedding,
         fingerprint: fingerprint,
         embeddedAt: embeddedAt,
         alertCheckedAt: alertCheckedAt,
       );

  /// Returns a shallow copy of this [Embedding]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Embedding copyWith({
    Object? id = _Undefined,
    int? collegeId,
    _i4tsqzk0.EmbeddingKind? kind,
    int? targetId,
    String? model,
    _is.Vector? embedding,
    String? fingerprint,
    DateTime? embeddedAt,
    DateTime? alertCheckedAt = const _is.$UndefinedDateTime(),
  }) {
    return Embedding(
      id: id is int? ? id : this.id,
      collegeId: collegeId ?? this.collegeId,
      kind: kind ?? this.kind,
      targetId: targetId ?? this.targetId,
      model: model ?? this.model,
      embedding: embedding ?? this.embedding.clone(),
      fingerprint: fingerprint ?? this.fingerprint,
      embeddedAt: embeddedAt ?? this.embeddedAt,
      alertCheckedAt: alertCheckedAt is _is.UndefinedSentinel
          ? this.alertCheckedAt
          : alertCheckedAt,
    );
  }
}

class EmbeddingUpdateTable extends _is.UpdateTable<EmbeddingTable> {
  EmbeddingUpdateTable(super.table);

  _is.ColumnValue<int, int> collegeId(int value) => _is.ColumnValue(
    table.collegeId,
    value,
  );

  _is.ColumnValue<_i4tsqzk0.EmbeddingKind, _i4tsqzk0.EmbeddingKind> kind(
    _i4tsqzk0.EmbeddingKind value,
  ) => _is.ColumnValue(
    table.kind,
    value,
  );

  _is.ColumnValue<int, int> targetId(int value) => _is.ColumnValue(
    table.targetId,
    value,
  );

  _is.ColumnValue<String, String> model(String value) => _is.ColumnValue(
    table.model,
    value,
  );

  _is.ColumnValue<_is.Vector, _is.Vector> embedding(_is.Vector value) =>
      _is.ColumnValue(
        table.embedding,
        value,
      );

  _is.ColumnValue<String, String> fingerprint(String value) => _is.ColumnValue(
    table.fingerprint,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> embeddedAt(DateTime value) =>
      _is.ColumnValue(
        table.embeddedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> alertCheckedAt(DateTime? value) =>
      _is.ColumnValue(
        table.alertCheckedAt,
        value,
      );
}

class EmbeddingTable extends _is.Table<int?> {
  EmbeddingTable({super.tableRelation}) : super(tableName: 'embedding') {
    updateTable = EmbeddingUpdateTable(this);
    collegeId = _is.ColumnInt(
      'college_id',
      this,
      fieldName: 'collegeId',
    );
    kind = _is.ColumnEnum(
      'kind',
      this,
      _is.EnumSerialization.byName,
    );
    targetId = _is.ColumnInt(
      'target_id',
      this,
      fieldName: 'targetId',
    );
    model = _is.ColumnString(
      'model',
      this,
    );
    embedding = _is.ColumnVector(
      'embedding',
      this,
      dimension: 768,
    );
    fingerprint = _is.ColumnString(
      'fingerprint',
      this,
    );
    embeddedAt = _is.ColumnDateTime(
      'embedded_at',
      this,
      hasDefault: true,
      fieldName: 'embeddedAt',
    );
    alertCheckedAt = _is.ColumnDateTime(
      'alert_checked_at',
      this,
      fieldName: 'alertCheckedAt',
    );
  }

  late final EmbeddingUpdateTable updateTable;

  late final _is.ColumnInt collegeId;

  late final _is.ColumnEnum<_i4tsqzk0.EmbeddingKind> kind;

  late final _is.ColumnInt targetId;

  late final _is.ColumnString model;

  late final _is.ColumnVector embedding;

  late final _is.ColumnString fingerprint;

  late final _is.ColumnDateTime embeddedAt;

  late final _is.ColumnDateTime alertCheckedAt;

  @override
  List<_is.Column> get columns => [
    id,
    collegeId,
    kind,
    targetId,
    model,
    embedding,
    fingerprint,
    embeddedAt,
    alertCheckedAt,
  ];
}

class EmbeddingInclude extends _is.IncludeObject {
  EmbeddingInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => Embedding.t;
}

class EmbeddingIncludeList extends _is.IncludeList {
  EmbeddingIncludeList._({
    _is.WhereExpressionBuilder<EmbeddingTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Embedding.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => Embedding.t;
}

class EmbeddingRepository {
  const EmbeddingRepository._();

  /// Returns a list of [Embedding]s matching the given query parameters.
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
  Future<List<Embedding>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<EmbeddingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<EmbeddingTable>? orderBy,
    _is.OrderByListBuilder<EmbeddingTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Embedding>(
      where: where?.call(Embedding.t),
      orderBy: orderBy?.call(Embedding.t),
      orderByList: orderByList?.call(Embedding.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Embedding]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Embedding.t`.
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
  _ida.Stream<List<Embedding>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<EmbeddingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<EmbeddingTable>? orderBy,
    _is.OrderByListBuilder<EmbeddingTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Embedding>(
      where: where?.call(Embedding.t),
      orderBy: orderBy?.call(Embedding.t),
      orderByList: orderByList?.call(Embedding.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Embedding] matching the given query parameters.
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
  Future<Embedding?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<EmbeddingTable>? where,
    int? offset,
    _is.OrderByBuilder<EmbeddingTable>? orderBy,
    _is.OrderByListBuilder<EmbeddingTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Embedding>(
      where: where?.call(Embedding.t),
      orderBy: orderBy?.call(Embedding.t),
      orderByList: orderByList?.call(Embedding.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Embedding] by its [id] or null if no such row exists.
  Future<Embedding?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Embedding>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Embedding]s in the list and returns the inserted rows.
  ///
  /// The returned [Embedding]s will have their `id` fields set.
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
  Future<List<Embedding>> insert(
    _is.DatabaseSession session,
    List<Embedding> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Embedding>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Embedding] and returns the inserted row.
  ///
  /// The returned [Embedding] will have its `id` field set.
  Future<Embedding> insertRow(
    _is.DatabaseSession session,
    Embedding row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<Embedding>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Embedding]s in the list and returns the resulting rows.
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
  /// The returned [Embedding]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Embedding>> upsert(
    _is.DatabaseSession session,
    List<Embedding> rows, {
    required _is.ColumnSelections<EmbeddingTable> conflictColumns,
    _is.ColumnSelections<EmbeddingTable>? updateColumns,
    _is.WhereExpressionBuilder<EmbeddingTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Embedding>(
      rows,
      conflictColumns: conflictColumns(Embedding.t),
      updateColumns: updateColumns?.call(Embedding.t),
      updateWhere: updateWhere?.call(Embedding.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Embedding] and returns the resulting row.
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
  /// The returned [Embedding] will have its `id` field set.
  Future<Embedding?> upsertRow(
    _is.DatabaseSession session,
    Embedding row, {
    required _is.ColumnSelections<EmbeddingTable> conflictColumns,
    _is.ColumnSelections<EmbeddingTable>? updateColumns,
    _is.WhereExpressionBuilder<EmbeddingTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Embedding>(
      row,
      conflictColumns: conflictColumns(Embedding.t),
      updateColumns: updateColumns?.call(Embedding.t),
      updateWhere: updateWhere?.call(Embedding.t),
      transaction: transaction,
    );
  }

  /// Updates all [Embedding]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Embedding>> update(
    _is.DatabaseSession session,
    List<Embedding> rows, {
    _is.ColumnSelections<EmbeddingTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Embedding>(
      rows,
      columns: columns?.call(Embedding.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Embedding]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Embedding> updateRow(
    _is.DatabaseSession session,
    Embedding row, {
    _is.ColumnSelections<EmbeddingTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<Embedding>(
      row,
      columns: columns?.call(Embedding.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Embedding] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Embedding?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<EmbeddingUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<Embedding>(
      id,
      columnValues: columnValues(Embedding.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Embedding]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Embedding>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<EmbeddingUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<EmbeddingTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<EmbeddingTable>? orderBy,
    _is.OrderByListBuilder<EmbeddingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Embedding>(
      columnValues: columnValues(Embedding.t.updateTable),
      where: where(Embedding.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Embedding.t),
      orderByList: orderByList?.call(Embedding.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Embedding]s in the list and returns the deleted rows.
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
  Future<List<Embedding>> delete(
    _is.DatabaseSession session,
    List<Embedding> rows, {
    _is.OrderByBuilder<EmbeddingTable>? orderBy,
    _is.OrderByListBuilder<EmbeddingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Embedding>(
      rows,
      orderBy: orderBy?.call(Embedding.t),
      orderByList: orderByList?.call(Embedding.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Embedding].
  Future<Embedding> deleteRow(
    _is.DatabaseSession session,
    Embedding row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Embedding>(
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
  Future<List<Embedding>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<EmbeddingTable> where,
    _is.OrderByBuilder<EmbeddingTable>? orderBy,
    _is.OrderByListBuilder<EmbeddingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Embedding>(
      where: where(Embedding.t),
      orderBy: orderBy?.call(Embedding.t),
      orderByList: orderByList?.call(Embedding.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<EmbeddingTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<Embedding>(
      where: where?.call(Embedding.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Embedding] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<EmbeddingTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Embedding>(
      where: where(Embedding.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
