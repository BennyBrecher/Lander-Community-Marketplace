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
import '../photos/photo_purpose.dart' as _ikqyszrb;
import '../photos/photo_status.dart' as _i21dra22;

abstract class Photo implements _is.TableRow<int?>, _is.ProtocolSerialization {
  Photo._({
    this.id,
    required this.ownerId,
    this.listingId,
    required this.purpose,
    this.position,
    required this.objectKey,
    this.thumbKey,
    required this.contentType,
    required this.bytes,
    this.width,
    this.height,
    _i21dra22.PhotoStatus? status,
    DateTime? createdAt,
  }) : status = status ?? _i21dra22.PhotoStatus.uploading,
       createdAt = createdAt ?? DateTime.now();

  factory Photo({
    int? id,
    required int ownerId,
    int? listingId,
    required _ikqyszrb.PhotoPurpose purpose,
    int? position,
    required String objectKey,
    String? thumbKey,
    required String contentType,
    required int bytes,
    int? width,
    int? height,
    _i21dra22.PhotoStatus? status,
    DateTime? createdAt,
  }) = _PhotoImpl;

  factory Photo.fromJson(Map<String, dynamic> jsonSerialization) {
    return Photo(
      id: jsonSerialization['id'] as int?,
      ownerId: jsonSerialization['ownerId'] as int,
      listingId: jsonSerialization['listingId'] as int?,
      purpose: _ikqyszrb.PhotoPurpose.fromJson(
        (jsonSerialization['purpose'] as String),
      ),
      position: jsonSerialization['position'] as int?,
      objectKey: jsonSerialization['objectKey'] as String,
      thumbKey: jsonSerialization['thumbKey'] as String?,
      contentType: jsonSerialization['contentType'] as String,
      bytes: jsonSerialization['bytes'] as int,
      width: jsonSerialization['width'] as int?,
      height: jsonSerialization['height'] as int?,
      status: jsonSerialization['status'] == null
          ? null
          : _i21dra22.PhotoStatus.fromJson(
              (jsonSerialization['status'] as String),
            ),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = PhotoTable();

  static const db = PhotoRepository._();

  @override
  int? id;

  int ownerId;

  int? listingId;

  _ikqyszrb.PhotoPurpose purpose;

  int? position;

  String objectKey;

  String? thumbKey;

  String contentType;

  int bytes;

  int? width;

  int? height;

  _i21dra22.PhotoStatus status;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [Photo]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Photo copyWith({
    int? id,
    int? ownerId,
    int? listingId,
    _ikqyszrb.PhotoPurpose? purpose,
    int? position,
    String? objectKey,
    String? thumbKey,
    String? contentType,
    int? bytes,
    int? width,
    int? height,
    _i21dra22.PhotoStatus? status,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Photo',
      if (id != null) 'id': id,
      'ownerId': ownerId,
      if (listingId != null) 'listingId': listingId,
      'purpose': purpose.toJson(),
      if (position != null) 'position': position,
      'objectKey': objectKey,
      if (thumbKey != null) 'thumbKey': thumbKey,
      'contentType': contentType,
      'bytes': bytes,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      'status': status.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static PhotoInclude include() {
    return PhotoInclude._();
  }

  static PhotoIncludeList includeList({
    _is.WhereExpressionBuilder<PhotoTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PhotoTable>? orderBy,
    _is.OrderByListBuilder<PhotoTable>? orderByList,
    PhotoInclude? include,
  }) {
    return PhotoIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Photo.t),
      orderByList: orderByList?.call(Photo.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PhotoImpl extends Photo {
  _PhotoImpl({
    int? id,
    required int ownerId,
    int? listingId,
    required _ikqyszrb.PhotoPurpose purpose,
    int? position,
    required String objectKey,
    String? thumbKey,
    required String contentType,
    required int bytes,
    int? width,
    int? height,
    _i21dra22.PhotoStatus? status,
    DateTime? createdAt,
  }) : super._(
         id: id,
         ownerId: ownerId,
         listingId: listingId,
         purpose: purpose,
         position: position,
         objectKey: objectKey,
         thumbKey: thumbKey,
         contentType: contentType,
         bytes: bytes,
         width: width,
         height: height,
         status: status,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [Photo]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Photo copyWith({
    Object? id = _Undefined,
    int? ownerId,
    Object? listingId = _Undefined,
    _ikqyszrb.PhotoPurpose? purpose,
    Object? position = _Undefined,
    String? objectKey,
    Object? thumbKey = _Undefined,
    String? contentType,
    int? bytes,
    Object? width = _Undefined,
    Object? height = _Undefined,
    _i21dra22.PhotoStatus? status,
    DateTime? createdAt,
  }) {
    return Photo(
      id: id is int? ? id : this.id,
      ownerId: ownerId ?? this.ownerId,
      listingId: listingId is int? ? listingId : this.listingId,
      purpose: purpose ?? this.purpose,
      position: position is int? ? position : this.position,
      objectKey: objectKey ?? this.objectKey,
      thumbKey: thumbKey is String? ? thumbKey : this.thumbKey,
      contentType: contentType ?? this.contentType,
      bytes: bytes ?? this.bytes,
      width: width is int? ? width : this.width,
      height: height is int? ? height : this.height,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class PhotoUpdateTable extends _is.UpdateTable<PhotoTable> {
  PhotoUpdateTable(super.table);

  _is.ColumnValue<int, int> ownerId(int value) => _is.ColumnValue(
    table.ownerId,
    value,
  );

  _is.ColumnValue<int, int> listingId(int? value) => _is.ColumnValue(
    table.listingId,
    value,
  );

  _is.ColumnValue<_ikqyszrb.PhotoPurpose, _ikqyszrb.PhotoPurpose> purpose(
    _ikqyszrb.PhotoPurpose value,
  ) => _is.ColumnValue(
    table.purpose,
    value,
  );

  _is.ColumnValue<int, int> position(int? value) => _is.ColumnValue(
    table.position,
    value,
  );

  _is.ColumnValue<String, String> objectKey(String value) => _is.ColumnValue(
    table.objectKey,
    value,
  );

  _is.ColumnValue<String, String> thumbKey(String? value) => _is.ColumnValue(
    table.thumbKey,
    value,
  );

  _is.ColumnValue<String, String> contentType(String value) => _is.ColumnValue(
    table.contentType,
    value,
  );

  _is.ColumnValue<int, int> bytes(int value) => _is.ColumnValue(
    table.bytes,
    value,
  );

  _is.ColumnValue<int, int> width(int? value) => _is.ColumnValue(
    table.width,
    value,
  );

  _is.ColumnValue<int, int> height(int? value) => _is.ColumnValue(
    table.height,
    value,
  );

  _is.ColumnValue<_i21dra22.PhotoStatus, _i21dra22.PhotoStatus> status(
    _i21dra22.PhotoStatus value,
  ) => _is.ColumnValue(
    table.status,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class PhotoTable extends _is.Table<int?> {
  PhotoTable({super.tableRelation}) : super(tableName: 'photo') {
    updateTable = PhotoUpdateTable(this);
    ownerId = _is.ColumnInt(
      'owner_id',
      this,
      fieldName: 'ownerId',
    );
    listingId = _is.ColumnInt(
      'listing_id',
      this,
      fieldName: 'listingId',
    );
    purpose = _is.ColumnEnum(
      'purpose',
      this,
      _is.EnumSerialization.byName,
    );
    position = _is.ColumnInt(
      'position',
      this,
    );
    objectKey = _is.ColumnString(
      'object_key',
      this,
      fieldName: 'objectKey',
    );
    thumbKey = _is.ColumnString(
      'thumb_key',
      this,
      fieldName: 'thumbKey',
    );
    contentType = _is.ColumnString(
      'content_type',
      this,
      fieldName: 'contentType',
    );
    bytes = _is.ColumnInt(
      'bytes',
      this,
    );
    width = _is.ColumnInt(
      'width',
      this,
    );
    height = _is.ColumnInt(
      'height',
      this,
    );
    status = _is.ColumnEnum(
      'status',
      this,
      _is.EnumSerialization.byName,
      hasDefault: true,
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final PhotoUpdateTable updateTable;

  late final _is.ColumnInt ownerId;

  late final _is.ColumnInt listingId;

  late final _is.ColumnEnum<_ikqyszrb.PhotoPurpose> purpose;

  late final _is.ColumnInt position;

  late final _is.ColumnString objectKey;

  late final _is.ColumnString thumbKey;

  late final _is.ColumnString contentType;

  late final _is.ColumnInt bytes;

  late final _is.ColumnInt width;

  late final _is.ColumnInt height;

  late final _is.ColumnEnum<_i21dra22.PhotoStatus> status;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    ownerId,
    listingId,
    purpose,
    position,
    objectKey,
    thumbKey,
    contentType,
    bytes,
    width,
    height,
    status,
    createdAt,
  ];
}

class PhotoInclude extends _is.IncludeObject {
  PhotoInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => Photo.t;
}

class PhotoIncludeList extends _is.IncludeList {
  PhotoIncludeList._({
    _is.WhereExpressionBuilder<PhotoTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Photo.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => Photo.t;
}

class PhotoRepository {
  const PhotoRepository._();

  /// Returns a list of [Photo]s matching the given query parameters.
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
  Future<List<Photo>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PhotoTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PhotoTable>? orderBy,
    _is.OrderByListBuilder<PhotoTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Photo>(
      where: where?.call(Photo.t),
      orderBy: orderBy?.call(Photo.t),
      orderByList: orderByList?.call(Photo.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Photo]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Photo.t`.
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
  _ida.Stream<List<Photo>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PhotoTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PhotoTable>? orderBy,
    _is.OrderByListBuilder<PhotoTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Photo>(
      where: where?.call(Photo.t),
      orderBy: orderBy?.call(Photo.t),
      orderByList: orderByList?.call(Photo.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Photo] matching the given query parameters.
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
  Future<Photo?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PhotoTable>? where,
    int? offset,
    _is.OrderByBuilder<PhotoTable>? orderBy,
    _is.OrderByListBuilder<PhotoTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Photo>(
      where: where?.call(Photo.t),
      orderBy: orderBy?.call(Photo.t),
      orderByList: orderByList?.call(Photo.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Photo] by its [id] or null if no such row exists.
  Future<Photo?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Photo>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Photo]s in the list and returns the inserted rows.
  ///
  /// The returned [Photo]s will have their `id` fields set.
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
  Future<List<Photo>> insert(
    _is.DatabaseSession session,
    List<Photo> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Photo>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Photo] and returns the inserted row.
  ///
  /// The returned [Photo] will have its `id` field set.
  Future<Photo> insertRow(
    _is.DatabaseSession session,
    Photo row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<Photo>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Photo]s in the list and returns the resulting rows.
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
  /// The returned [Photo]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Photo>> upsert(
    _is.DatabaseSession session,
    List<Photo> rows, {
    required _is.ColumnSelections<PhotoTable> conflictColumns,
    _is.ColumnSelections<PhotoTable>? updateColumns,
    _is.WhereExpressionBuilder<PhotoTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Photo>(
      rows,
      conflictColumns: conflictColumns(Photo.t),
      updateColumns: updateColumns?.call(Photo.t),
      updateWhere: updateWhere?.call(Photo.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Photo] and returns the resulting row.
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
  /// The returned [Photo] will have its `id` field set.
  Future<Photo?> upsertRow(
    _is.DatabaseSession session,
    Photo row, {
    required _is.ColumnSelections<PhotoTable> conflictColumns,
    _is.ColumnSelections<PhotoTable>? updateColumns,
    _is.WhereExpressionBuilder<PhotoTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Photo>(
      row,
      conflictColumns: conflictColumns(Photo.t),
      updateColumns: updateColumns?.call(Photo.t),
      updateWhere: updateWhere?.call(Photo.t),
      transaction: transaction,
    );
  }

  /// Updates all [Photo]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Photo>> update(
    _is.DatabaseSession session,
    List<Photo> rows, {
    _is.ColumnSelections<PhotoTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Photo>(
      rows,
      columns: columns?.call(Photo.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Photo]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Photo> updateRow(
    _is.DatabaseSession session,
    Photo row, {
    _is.ColumnSelections<PhotoTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<Photo>(
      row,
      columns: columns?.call(Photo.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Photo] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Photo?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<PhotoUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<Photo>(
      id,
      columnValues: columnValues(Photo.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Photo]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Photo>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<PhotoUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<PhotoTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PhotoTable>? orderBy,
    _is.OrderByListBuilder<PhotoTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Photo>(
      columnValues: columnValues(Photo.t.updateTable),
      where: where(Photo.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Photo.t),
      orderByList: orderByList?.call(Photo.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Photo]s in the list and returns the deleted rows.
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
  Future<List<Photo>> delete(
    _is.DatabaseSession session,
    List<Photo> rows, {
    _is.OrderByBuilder<PhotoTable>? orderBy,
    _is.OrderByListBuilder<PhotoTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Photo>(
      rows,
      orderBy: orderBy?.call(Photo.t),
      orderByList: orderByList?.call(Photo.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Photo].
  Future<Photo> deleteRow(
    _is.DatabaseSession session,
    Photo row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Photo>(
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
  Future<List<Photo>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PhotoTable> where,
    _is.OrderByBuilder<PhotoTable>? orderBy,
    _is.OrderByListBuilder<PhotoTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Photo>(
      where: where(Photo.t),
      orderBy: orderBy?.call(Photo.t),
      orderByList: orderByList?.call(Photo.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PhotoTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<Photo>(
      where: where?.call(Photo.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Photo] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PhotoTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Photo>(
      where: where(Photo.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
