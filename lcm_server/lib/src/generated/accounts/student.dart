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
import '../accounts/student_role.dart' as _iwvmmj6n;

abstract class Student
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  Student._({
    this.id,
    required this.collegeId,
    required this.keycloakUserId,
    required this.email,
    required this.username,
    this.major,
    this.avatarPhotoId,
    _iwvmmj6n.StudentRole? role,
    this.viewingCollegeId,
    this.onboardingCompletedAt,
    int? ratingSum,
    int? ratingCount,
    this.deletedAt,
    DateTime? createdAt,
  }) : role = role ?? _iwvmmj6n.StudentRole.student,
       ratingSum = ratingSum ?? 0,
       ratingCount = ratingCount ?? 0,
       createdAt = createdAt ?? DateTime.now();

  factory Student({
    int? id,
    required int collegeId,
    required _is.UuidValue keycloakUserId,
    required String email,
    required String username,
    String? major,
    int? avatarPhotoId,
    _iwvmmj6n.StudentRole? role,
    int? viewingCollegeId,
    DateTime? onboardingCompletedAt,
    int? ratingSum,
    int? ratingCount,
    DateTime? deletedAt,
    DateTime? createdAt,
  }) = _StudentImpl;

  factory Student.fromJson(Map<String, dynamic> jsonSerialization) {
    return Student(
      id: jsonSerialization['id'] as int?,
      collegeId: jsonSerialization['collegeId'] as int,
      keycloakUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['keycloakUserId'],
      ),
      email: jsonSerialization['email'] as String,
      username: jsonSerialization['username'] as String,
      major: jsonSerialization['major'] as String?,
      avatarPhotoId: jsonSerialization['avatarPhotoId'] as int?,
      role: jsonSerialization['role'] == null
          ? null
          : _iwvmmj6n.StudentRole.fromJson(
              (jsonSerialization['role'] as String),
            ),
      viewingCollegeId: jsonSerialization['viewingCollegeId'] as int?,
      onboardingCompletedAt: jsonSerialization['onboardingCompletedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['onboardingCompletedAt'],
            ),
      ratingSum: jsonSerialization['ratingSum'] as int?,
      ratingCount: jsonSerialization['ratingCount'] as int?,
      deletedAt: jsonSerialization['deletedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['deletedAt']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = StudentTable();

  static const db = StudentRepository._();

  @override
  int? id;

  int collegeId;

  _is.UuidValue keycloakUserId;

  String email;

  String username;

  String? major;

  int? avatarPhotoId;

  _iwvmmj6n.StudentRole role;

  int? viewingCollegeId;

  DateTime? onboardingCompletedAt;

  int ratingSum;

  int ratingCount;

  DateTime? deletedAt;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [Student]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Student copyWith({
    int? id,
    int? collegeId,
    _is.UuidValue? keycloakUserId,
    String? email,
    String? username,
    String? major,
    int? avatarPhotoId,
    _iwvmmj6n.StudentRole? role,
    int? viewingCollegeId,
    DateTime? onboardingCompletedAt = const _is.$UndefinedDateTime(),
    int? ratingSum,
    int? ratingCount,
    DateTime? deletedAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Student',
      if (id != null) 'id': id,
      'collegeId': collegeId,
      'keycloakUserId': keycloakUserId.toJson(),
      'email': email,
      'username': username,
      if (major != null) 'major': major,
      if (avatarPhotoId != null) 'avatarPhotoId': avatarPhotoId,
      'role': role.toJson(),
      if (viewingCollegeId != null) 'viewingCollegeId': viewingCollegeId,
      if (onboardingCompletedAt != null)
        'onboardingCompletedAt': onboardingCompletedAt?.toJson(),
      'ratingSum': ratingSum,
      'ratingCount': ratingCount,
      if (deletedAt != null) 'deletedAt': deletedAt?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static StudentInclude include() {
    return StudentInclude._();
  }

  static StudentIncludeList includeList({
    _is.WhereExpressionBuilder<StudentTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StudentTable>? orderBy,
    _is.OrderByListBuilder<StudentTable>? orderByList,
    StudentInclude? include,
  }) {
    return StudentIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Student.t),
      orderByList: orderByList?.call(Student.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _StudentImpl extends Student {
  _StudentImpl({
    int? id,
    required int collegeId,
    required _is.UuidValue keycloakUserId,
    required String email,
    required String username,
    String? major,
    int? avatarPhotoId,
    _iwvmmj6n.StudentRole? role,
    int? viewingCollegeId,
    DateTime? onboardingCompletedAt,
    int? ratingSum,
    int? ratingCount,
    DateTime? deletedAt,
    DateTime? createdAt,
  }) : super._(
         id: id,
         collegeId: collegeId,
         keycloakUserId: keycloakUserId,
         email: email,
         username: username,
         major: major,
         avatarPhotoId: avatarPhotoId,
         role: role,
         viewingCollegeId: viewingCollegeId,
         onboardingCompletedAt: onboardingCompletedAt,
         ratingSum: ratingSum,
         ratingCount: ratingCount,
         deletedAt: deletedAt,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [Student]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Student copyWith({
    Object? id = _Undefined,
    int? collegeId,
    _is.UuidValue? keycloakUserId,
    String? email,
    String? username,
    Object? major = _Undefined,
    Object? avatarPhotoId = _Undefined,
    _iwvmmj6n.StudentRole? role,
    Object? viewingCollegeId = _Undefined,
    DateTime? onboardingCompletedAt = const _is.$UndefinedDateTime(),
    int? ratingSum,
    int? ratingCount,
    DateTime? deletedAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  }) {
    return Student(
      id: id is int? ? id : this.id,
      collegeId: collegeId ?? this.collegeId,
      keycloakUserId: keycloakUserId ?? this.keycloakUserId,
      email: email ?? this.email,
      username: username ?? this.username,
      major: major is String? ? major : this.major,
      avatarPhotoId: avatarPhotoId is int? ? avatarPhotoId : this.avatarPhotoId,
      role: role ?? this.role,
      viewingCollegeId: viewingCollegeId is int?
          ? viewingCollegeId
          : this.viewingCollegeId,
      onboardingCompletedAt: onboardingCompletedAt is _is.UndefinedSentinel
          ? this.onboardingCompletedAt
          : onboardingCompletedAt,
      ratingSum: ratingSum ?? this.ratingSum,
      ratingCount: ratingCount ?? this.ratingCount,
      deletedAt: deletedAt is _is.UndefinedSentinel
          ? this.deletedAt
          : deletedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class StudentUpdateTable extends _is.UpdateTable<StudentTable> {
  StudentUpdateTable(super.table);

  _is.ColumnValue<int, int> collegeId(int value) => _is.ColumnValue(
    table.collegeId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> keycloakUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.keycloakUserId,
    value,
  );

  _is.ColumnValue<String, String> email(String value) => _is.ColumnValue(
    table.email,
    value,
  );

  _is.ColumnValue<String, String> username(String value) => _is.ColumnValue(
    table.username,
    value,
  );

  _is.ColumnValue<String, String> major(String? value) => _is.ColumnValue(
    table.major,
    value,
  );

  _is.ColumnValue<int, int> avatarPhotoId(int? value) => _is.ColumnValue(
    table.avatarPhotoId,
    value,
  );

  _is.ColumnValue<_iwvmmj6n.StudentRole, _iwvmmj6n.StudentRole> role(
    _iwvmmj6n.StudentRole value,
  ) => _is.ColumnValue(
    table.role,
    value,
  );

  _is.ColumnValue<int, int> viewingCollegeId(int? value) => _is.ColumnValue(
    table.viewingCollegeId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> onboardingCompletedAt(DateTime? value) =>
      _is.ColumnValue(
        table.onboardingCompletedAt,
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

  _is.ColumnValue<DateTime, DateTime> deletedAt(DateTime? value) =>
      _is.ColumnValue(
        table.deletedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class StudentTable extends _is.Table<int?> {
  StudentTable({super.tableRelation}) : super(tableName: 'student') {
    updateTable = StudentUpdateTable(this);
    collegeId = _is.ColumnInt(
      'college_id',
      this,
      fieldName: 'collegeId',
    );
    keycloakUserId = _is.ColumnUuid(
      'keycloak_user_id',
      this,
      fieldName: 'keycloakUserId',
    );
    email = _is.ColumnString(
      'email',
      this,
    );
    username = _is.ColumnString(
      'username',
      this,
    );
    major = _is.ColumnString(
      'major',
      this,
    );
    avatarPhotoId = _is.ColumnInt(
      'avatar_photo_id',
      this,
      fieldName: 'avatarPhotoId',
    );
    role = _is.ColumnEnum(
      'role',
      this,
      _is.EnumSerialization.byName,
      hasDefault: true,
    );
    viewingCollegeId = _is.ColumnInt(
      'viewing_college_id',
      this,
      fieldName: 'viewingCollegeId',
    );
    onboardingCompletedAt = _is.ColumnDateTime(
      'onboarding_completed_at',
      this,
      fieldName: 'onboardingCompletedAt',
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
    deletedAt = _is.ColumnDateTime(
      'deleted_at',
      this,
      fieldName: 'deletedAt',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
  }

  late final StudentUpdateTable updateTable;

  late final _is.ColumnInt collegeId;

  late final _is.ColumnUuid keycloakUserId;

  late final _is.ColumnString email;

  late final _is.ColumnString username;

  late final _is.ColumnString major;

  late final _is.ColumnInt avatarPhotoId;

  late final _is.ColumnEnum<_iwvmmj6n.StudentRole> role;

  late final _is.ColumnInt viewingCollegeId;

  late final _is.ColumnDateTime onboardingCompletedAt;

  late final _is.ColumnInt ratingSum;

  late final _is.ColumnInt ratingCount;

  late final _is.ColumnDateTime deletedAt;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    collegeId,
    keycloakUserId,
    email,
    username,
    major,
    avatarPhotoId,
    role,
    viewingCollegeId,
    onboardingCompletedAt,
    ratingSum,
    ratingCount,
    deletedAt,
    createdAt,
  ];
}

class StudentInclude extends _is.IncludeObject {
  StudentInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => Student.t;
}

class StudentIncludeList extends _is.IncludeList {
  StudentIncludeList._({
    _is.WhereExpressionBuilder<StudentTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Student.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => Student.t;
}

class StudentRepository {
  const StudentRepository._();

  /// Returns a list of [Student]s matching the given query parameters.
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
  Future<List<Student>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StudentTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StudentTable>? orderBy,
    _is.OrderByListBuilder<StudentTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Student>(
      where: where?.call(Student.t),
      orderBy: orderBy?.call(Student.t),
      orderByList: orderByList?.call(Student.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Student]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Student.t`.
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
  _ida.Stream<List<Student>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StudentTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StudentTable>? orderBy,
    _is.OrderByListBuilder<StudentTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Student>(
      where: where?.call(Student.t),
      orderBy: orderBy?.call(Student.t),
      orderByList: orderByList?.call(Student.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Student] matching the given query parameters.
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
  Future<Student?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StudentTable>? where,
    int? offset,
    _is.OrderByBuilder<StudentTable>? orderBy,
    _is.OrderByListBuilder<StudentTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Student>(
      where: where?.call(Student.t),
      orderBy: orderBy?.call(Student.t),
      orderByList: orderByList?.call(Student.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Student] by its [id] or null if no such row exists.
  Future<Student?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Student>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Student]s in the list and returns the inserted rows.
  ///
  /// The returned [Student]s will have their `id` fields set.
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
  Future<List<Student>> insert(
    _is.DatabaseSession session,
    List<Student> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Student>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Student] and returns the inserted row.
  ///
  /// The returned [Student] will have its `id` field set.
  Future<Student> insertRow(
    _is.DatabaseSession session,
    Student row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<Student>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Student]s in the list and returns the resulting rows.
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
  /// The returned [Student]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Student>> upsert(
    _is.DatabaseSession session,
    List<Student> rows, {
    required _is.ColumnSelections<StudentTable> conflictColumns,
    _is.ColumnSelections<StudentTable>? updateColumns,
    _is.WhereExpressionBuilder<StudentTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Student>(
      rows,
      conflictColumns: conflictColumns(Student.t),
      updateColumns: updateColumns?.call(Student.t),
      updateWhere: updateWhere?.call(Student.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Student] and returns the resulting row.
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
  /// The returned [Student] will have its `id` field set.
  Future<Student?> upsertRow(
    _is.DatabaseSession session,
    Student row, {
    required _is.ColumnSelections<StudentTable> conflictColumns,
    _is.ColumnSelections<StudentTable>? updateColumns,
    _is.WhereExpressionBuilder<StudentTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Student>(
      row,
      conflictColumns: conflictColumns(Student.t),
      updateColumns: updateColumns?.call(Student.t),
      updateWhere: updateWhere?.call(Student.t),
      transaction: transaction,
    );
  }

  /// Updates all [Student]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Student>> update(
    _is.DatabaseSession session,
    List<Student> rows, {
    _is.ColumnSelections<StudentTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Student>(
      rows,
      columns: columns?.call(Student.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Student]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Student> updateRow(
    _is.DatabaseSession session,
    Student row, {
    _is.ColumnSelections<StudentTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<Student>(
      row,
      columns: columns?.call(Student.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Student] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Student?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<StudentUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<Student>(
      id,
      columnValues: columnValues(Student.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Student]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Student>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<StudentUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<StudentTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StudentTable>? orderBy,
    _is.OrderByListBuilder<StudentTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Student>(
      columnValues: columnValues(Student.t.updateTable),
      where: where(Student.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Student.t),
      orderByList: orderByList?.call(Student.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Student]s in the list and returns the deleted rows.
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
  Future<List<Student>> delete(
    _is.DatabaseSession session,
    List<Student> rows, {
    _is.OrderByBuilder<StudentTable>? orderBy,
    _is.OrderByListBuilder<StudentTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Student>(
      rows,
      orderBy: orderBy?.call(Student.t),
      orderByList: orderByList?.call(Student.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Student].
  Future<Student> deleteRow(
    _is.DatabaseSession session,
    Student row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Student>(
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
  Future<List<Student>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<StudentTable> where,
    _is.OrderByBuilder<StudentTable>? orderBy,
    _is.OrderByListBuilder<StudentTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Student>(
      where: where(Student.t),
      orderBy: orderBy?.call(Student.t),
      orderByList: orderByList?.call(Student.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StudentTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<Student>(
      where: where?.call(Student.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Student] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<StudentTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Student>(
      where: where(Student.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
