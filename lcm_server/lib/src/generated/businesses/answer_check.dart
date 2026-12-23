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
import '../businesses/answer_choice.dart' as _icq3lox5;
import '../businesses/answer_engine.dart' as _icmgbv0d;
import '../businesses/answer_target_kind.dart' as _iu8fvgcj;
import '../listings/category_kind.dart' as _i8fxw2h0;

abstract class AnswerCheck
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  AnswerCheck._({
    this.id,
    required this.studentId,
    required this.collegeId,
    this.wantsKind,
    required this.words,
    required this.listingIds,
    required this.serviceIds,
    this.choice,
    this.choiceTargetKind,
    this.choiceTargetId,
    this.choiceAt,
    this.postId,
    DateTime? createdAt,
    this.engine,
    this.bar,
    this.listingScores,
    this.serviceScores,
    this.categoryId,
  }) : createdAt = createdAt ?? DateTime.now();

  factory AnswerCheck({
    int? id,
    required int studentId,
    required int collegeId,
    _i8fxw2h0.CategoryKind? wantsKind,
    required List<String> words,
    required List<int> listingIds,
    required List<int> serviceIds,
    _icq3lox5.AnswerChoice? choice,
    _iu8fvgcj.AnswerTargetKind? choiceTargetKind,
    int? choiceTargetId,
    DateTime? choiceAt,
    int? postId,
    DateTime? createdAt,
    _icmgbv0d.AnswerEngine? engine,
    double? bar,
    List<double>? listingScores,
    List<double>? serviceScores,
    int? categoryId,
  }) = _AnswerCheckImpl;

  factory AnswerCheck.fromJson(Map<String, dynamic> jsonSerialization) {
    return AnswerCheck(
      id: jsonSerialization['id'] as int?,
      studentId: jsonSerialization['studentId'] as int,
      collegeId: jsonSerialization['collegeId'] as int,
      wantsKind: jsonSerialization['wantsKind'] == null
          ? null
          : _i8fxw2h0.CategoryKind.fromJson(
              (jsonSerialization['wantsKind'] as String),
            ),
      words: _iayh4srm.Protocol().deserialize<List<String>>(
        jsonSerialization['words'],
      ),
      listingIds: _iayh4srm.Protocol().deserialize<List<int>>(
        jsonSerialization['listingIds'],
      ),
      serviceIds: _iayh4srm.Protocol().deserialize<List<int>>(
        jsonSerialization['serviceIds'],
      ),
      choice: jsonSerialization['choice'] == null
          ? null
          : _icq3lox5.AnswerChoice.fromJson(
              (jsonSerialization['choice'] as String),
            ),
      choiceTargetKind: jsonSerialization['choiceTargetKind'] == null
          ? null
          : _iu8fvgcj.AnswerTargetKind.fromJson(
              (jsonSerialization['choiceTargetKind'] as String),
            ),
      choiceTargetId: jsonSerialization['choiceTargetId'] as int?,
      choiceAt: jsonSerialization['choiceAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['choiceAt']),
      postId: jsonSerialization['postId'] as int?,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
      engine: jsonSerialization['engine'] == null
          ? null
          : _icmgbv0d.AnswerEngine.fromJson(
              (jsonSerialization['engine'] as String),
            ),
      bar: (jsonSerialization['bar'] as num?)?.toDouble(),
      listingScores: jsonSerialization['listingScores'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<List<double>>(
              jsonSerialization['listingScores'],
            ),
      serviceScores: jsonSerialization['serviceScores'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<List<double>>(
              jsonSerialization['serviceScores'],
            ),
      categoryId: jsonSerialization['categoryId'] as int?,
    );
  }

  static final t = AnswerCheckTable();

  static const db = AnswerCheckRepository._();

  @override
  int? id;

  int studentId;

  int collegeId;

  _i8fxw2h0.CategoryKind? wantsKind;

  List<String> words;

  List<int> listingIds;

  List<int> serviceIds;

  _icq3lox5.AnswerChoice? choice;

  _iu8fvgcj.AnswerTargetKind? choiceTargetKind;

  int? choiceTargetId;

  DateTime? choiceAt;

  int? postId;

  DateTime createdAt;

  _icmgbv0d.AnswerEngine? engine;

  double? bar;

  List<double>? listingScores;

  List<double>? serviceScores;

  int? categoryId;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [AnswerCheck]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AnswerCheck copyWith({
    int? id,
    int? studentId,
    int? collegeId,
    _i8fxw2h0.CategoryKind? wantsKind,
    List<String>? words,
    List<int>? listingIds,
    List<int>? serviceIds,
    _icq3lox5.AnswerChoice? choice,
    _iu8fvgcj.AnswerTargetKind? choiceTargetKind,
    int? choiceTargetId,
    DateTime? choiceAt = const _is.$UndefinedDateTime(),
    int? postId,
    DateTime? createdAt,
    _icmgbv0d.AnswerEngine? engine,
    double? bar,
    List<double>? listingScores = const _is.$UndefinedList<double>(),
    List<double>? serviceScores = const _is.$UndefinedList<double>(),
    int? categoryId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AnswerCheck',
      if (id != null) 'id': id,
      'studentId': studentId,
      'collegeId': collegeId,
      if (wantsKind != null) 'wantsKind': wantsKind?.toJson(),
      'words': words.toJson(),
      'listingIds': listingIds.toJson(),
      'serviceIds': serviceIds.toJson(),
      if (choice != null) 'choice': choice?.toJson(),
      if (choiceTargetKind != null)
        'choiceTargetKind': choiceTargetKind?.toJson(),
      if (choiceTargetId != null) 'choiceTargetId': choiceTargetId,
      if (choiceAt != null) 'choiceAt': choiceAt?.toJson(),
      if (postId != null) 'postId': postId,
      'createdAt': createdAt.toJson(),
      if (engine != null) 'engine': engine?.toJson(),
      if (bar != null) 'bar': bar,
      if (listingScores != null) 'listingScores': listingScores?.toJson(),
      if (serviceScores != null) 'serviceScores': serviceScores?.toJson(),
      if (categoryId != null) 'categoryId': categoryId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static AnswerCheckInclude include() {
    return AnswerCheckInclude._();
  }

  static AnswerCheckIncludeList includeList({
    _is.WhereExpressionBuilder<AnswerCheckTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AnswerCheckTable>? orderBy,
    _is.OrderByListBuilder<AnswerCheckTable>? orderByList,
    AnswerCheckInclude? include,
  }) {
    return AnswerCheckIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AnswerCheck.t),
      orderByList: orderByList?.call(AnswerCheck.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AnswerCheckImpl extends AnswerCheck {
  _AnswerCheckImpl({
    int? id,
    required int studentId,
    required int collegeId,
    _i8fxw2h0.CategoryKind? wantsKind,
    required List<String> words,
    required List<int> listingIds,
    required List<int> serviceIds,
    _icq3lox5.AnswerChoice? choice,
    _iu8fvgcj.AnswerTargetKind? choiceTargetKind,
    int? choiceTargetId,
    DateTime? choiceAt,
    int? postId,
    DateTime? createdAt,
    _icmgbv0d.AnswerEngine? engine,
    double? bar,
    List<double>? listingScores,
    List<double>? serviceScores,
    int? categoryId,
  }) : super._(
         id: id,
         studentId: studentId,
         collegeId: collegeId,
         wantsKind: wantsKind,
         words: words,
         listingIds: listingIds,
         serviceIds: serviceIds,
         choice: choice,
         choiceTargetKind: choiceTargetKind,
         choiceTargetId: choiceTargetId,
         choiceAt: choiceAt,
         postId: postId,
         createdAt: createdAt,
         engine: engine,
         bar: bar,
         listingScores: listingScores,
         serviceScores: serviceScores,
         categoryId: categoryId,
       );

  /// Returns a shallow copy of this [AnswerCheck]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AnswerCheck copyWith({
    Object? id = _Undefined,
    int? studentId,
    int? collegeId,
    Object? wantsKind = _Undefined,
    List<String>? words,
    List<int>? listingIds,
    List<int>? serviceIds,
    Object? choice = _Undefined,
    Object? choiceTargetKind = _Undefined,
    Object? choiceTargetId = _Undefined,
    DateTime? choiceAt = const _is.$UndefinedDateTime(),
    Object? postId = _Undefined,
    DateTime? createdAt,
    Object? engine = _Undefined,
    Object? bar = _Undefined,
    List<double>? listingScores = const _is.$UndefinedList<double>(),
    List<double>? serviceScores = const _is.$UndefinedList<double>(),
    Object? categoryId = _Undefined,
  }) {
    return AnswerCheck(
      id: id is int? ? id : this.id,
      studentId: studentId ?? this.studentId,
      collegeId: collegeId ?? this.collegeId,
      wantsKind: wantsKind is _i8fxw2h0.CategoryKind?
          ? wantsKind
          : this.wantsKind,
      words: words ?? this.words.map((e0) => e0).toList(),
      listingIds: listingIds ?? this.listingIds.map((e0) => e0).toList(),
      serviceIds: serviceIds ?? this.serviceIds.map((e0) => e0).toList(),
      choice: choice is _icq3lox5.AnswerChoice? ? choice : this.choice,
      choiceTargetKind: choiceTargetKind is _iu8fvgcj.AnswerTargetKind?
          ? choiceTargetKind
          : this.choiceTargetKind,
      choiceTargetId: choiceTargetId is int?
          ? choiceTargetId
          : this.choiceTargetId,
      choiceAt: choiceAt is _is.UndefinedSentinel ? this.choiceAt : choiceAt,
      postId: postId is int? ? postId : this.postId,
      createdAt: createdAt ?? this.createdAt,
      engine: engine is _icmgbv0d.AnswerEngine? ? engine : this.engine,
      bar: bar is double? ? bar : this.bar,
      listingScores: listingScores is _is.UndefinedSentinel
          ? this.listingScores?.map((e0) => e0).toList()
          : listingScores,
      serviceScores: serviceScores is _is.UndefinedSentinel
          ? this.serviceScores?.map((e0) => e0).toList()
          : serviceScores,
      categoryId: categoryId is int? ? categoryId : this.categoryId,
    );
  }
}

class AnswerCheckUpdateTable extends _is.UpdateTable<AnswerCheckTable> {
  AnswerCheckUpdateTable(super.table);

  _is.ColumnValue<int, int> studentId(int value) => _is.ColumnValue(
    table.studentId,
    value,
  );

  _is.ColumnValue<int, int> collegeId(int value) => _is.ColumnValue(
    table.collegeId,
    value,
  );

  _is.ColumnValue<_i8fxw2h0.CategoryKind, _i8fxw2h0.CategoryKind> wantsKind(
    _i8fxw2h0.CategoryKind? value,
  ) => _is.ColumnValue(
    table.wantsKind,
    value,
  );

  _is.ColumnValue<List<String>, List<String>> words(List<String> value) =>
      _is.ColumnValue(
        table.words,
        value,
      );

  _is.ColumnValue<List<int>, List<int>> listingIds(List<int> value) =>
      _is.ColumnValue(
        table.listingIds,
        value,
      );

  _is.ColumnValue<List<int>, List<int>> serviceIds(List<int> value) =>
      _is.ColumnValue(
        table.serviceIds,
        value,
      );

  _is.ColumnValue<_icq3lox5.AnswerChoice, _icq3lox5.AnswerChoice> choice(
    _icq3lox5.AnswerChoice? value,
  ) => _is.ColumnValue(
    table.choice,
    value,
  );

  _is.ColumnValue<_iu8fvgcj.AnswerTargetKind, _iu8fvgcj.AnswerTargetKind>
  choiceTargetKind(_iu8fvgcj.AnswerTargetKind? value) => _is.ColumnValue(
    table.choiceTargetKind,
    value,
  );

  _is.ColumnValue<int, int> choiceTargetId(int? value) => _is.ColumnValue(
    table.choiceTargetId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> choiceAt(DateTime? value) =>
      _is.ColumnValue(
        table.choiceAt,
        value,
      );

  _is.ColumnValue<int, int> postId(int? value) => _is.ColumnValue(
    table.postId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<_icmgbv0d.AnswerEngine, _icmgbv0d.AnswerEngine> engine(
    _icmgbv0d.AnswerEngine? value,
  ) => _is.ColumnValue(
    table.engine,
    value,
  );

  _is.ColumnValue<double, double> bar(double? value) => _is.ColumnValue(
    table.bar,
    value,
  );

  _is.ColumnValue<List<double>, List<double>> listingScores(
    List<double>? value,
  ) => _is.ColumnValue(
    table.listingScores,
    value,
  );

  _is.ColumnValue<List<double>, List<double>> serviceScores(
    List<double>? value,
  ) => _is.ColumnValue(
    table.serviceScores,
    value,
  );

  _is.ColumnValue<int, int> categoryId(int? value) => _is.ColumnValue(
    table.categoryId,
    value,
  );
}

class AnswerCheckTable extends _is.Table<int?> {
  AnswerCheckTable({super.tableRelation}) : super(tableName: 'answer_check') {
    updateTable = AnswerCheckUpdateTable(this);
    studentId = _is.ColumnInt(
      'student_id',
      this,
      fieldName: 'studentId',
    );
    collegeId = _is.ColumnInt(
      'college_id',
      this,
      fieldName: 'collegeId',
    );
    wantsKind = _is.ColumnEnum(
      'wants_kind',
      this,
      _is.EnumSerialization.byName,
      fieldName: 'wantsKind',
    );
    words = _is.ColumnSerializable<List<String>>(
      'words',
      this,
    );
    listingIds = _is.ColumnSerializable<List<int>>(
      'listing_ids',
      this,
      fieldName: 'listingIds',
    );
    serviceIds = _is.ColumnSerializable<List<int>>(
      'service_ids',
      this,
      fieldName: 'serviceIds',
    );
    choice = _is.ColumnEnum(
      'choice',
      this,
      _is.EnumSerialization.byName,
    );
    choiceTargetKind = _is.ColumnEnum(
      'choice_target_kind',
      this,
      _is.EnumSerialization.byName,
      fieldName: 'choiceTargetKind',
    );
    choiceTargetId = _is.ColumnInt(
      'choice_target_id',
      this,
      fieldName: 'choiceTargetId',
    );
    choiceAt = _is.ColumnDateTime(
      'choice_at',
      this,
      fieldName: 'choiceAt',
    );
    postId = _is.ColumnInt(
      'post_id',
      this,
      fieldName: 'postId',
    );
    createdAt = _is.ColumnDateTime(
      'created_at',
      this,
      hasDefault: true,
      fieldName: 'createdAt',
    );
    engine = _is.ColumnEnum(
      'engine',
      this,
      _is.EnumSerialization.byName,
    );
    bar = _is.ColumnDouble(
      'bar',
      this,
    );
    listingScores = _is.ColumnSerializable<List<double>>(
      'listing_scores',
      this,
      fieldName: 'listingScores',
    );
    serviceScores = _is.ColumnSerializable<List<double>>(
      'service_scores',
      this,
      fieldName: 'serviceScores',
    );
    categoryId = _is.ColumnInt(
      'category_id',
      this,
      fieldName: 'categoryId',
    );
  }

  late final AnswerCheckUpdateTable updateTable;

  late final _is.ColumnInt studentId;

  late final _is.ColumnInt collegeId;

  late final _is.ColumnEnum<_i8fxw2h0.CategoryKind> wantsKind;

  late final _is.ColumnSerializable<List<String>> words;

  late final _is.ColumnSerializable<List<int>> listingIds;

  late final _is.ColumnSerializable<List<int>> serviceIds;

  late final _is.ColumnEnum<_icq3lox5.AnswerChoice> choice;

  late final _is.ColumnEnum<_iu8fvgcj.AnswerTargetKind> choiceTargetKind;

  late final _is.ColumnInt choiceTargetId;

  late final _is.ColumnDateTime choiceAt;

  late final _is.ColumnInt postId;

  late final _is.ColumnDateTime createdAt;

  late final _is.ColumnEnum<_icmgbv0d.AnswerEngine> engine;

  late final _is.ColumnDouble bar;

  late final _is.ColumnSerializable<List<double>> listingScores;

  late final _is.ColumnSerializable<List<double>> serviceScores;

  late final _is.ColumnInt categoryId;

  @override
  List<_is.Column> get columns => [
    id,
    studentId,
    collegeId,
    wantsKind,
    words,
    listingIds,
    serviceIds,
    choice,
    choiceTargetKind,
    choiceTargetId,
    choiceAt,
    postId,
    createdAt,
    engine,
    bar,
    listingScores,
    serviceScores,
    categoryId,
  ];
}

class AnswerCheckInclude extends _is.IncludeObject {
  AnswerCheckInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => AnswerCheck.t;
}

class AnswerCheckIncludeList extends _is.IncludeList {
  AnswerCheckIncludeList._({
    _is.WhereExpressionBuilder<AnswerCheckTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(AnswerCheck.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => AnswerCheck.t;
}

class AnswerCheckRepository {
  const AnswerCheckRepository._();

  /// Returns a list of [AnswerCheck]s matching the given query parameters.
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
  Future<List<AnswerCheck>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AnswerCheckTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AnswerCheckTable>? orderBy,
    _is.OrderByListBuilder<AnswerCheckTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<AnswerCheck>(
      where: where?.call(AnswerCheck.t),
      orderBy: orderBy?.call(AnswerCheck.t),
      orderByList: orderByList?.call(AnswerCheck.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [AnswerCheck]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `AnswerCheck.t`.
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
  _ida.Stream<List<AnswerCheck>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AnswerCheckTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AnswerCheckTable>? orderBy,
    _is.OrderByListBuilder<AnswerCheckTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<AnswerCheck>(
      where: where?.call(AnswerCheck.t),
      orderBy: orderBy?.call(AnswerCheck.t),
      orderByList: orderByList?.call(AnswerCheck.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [AnswerCheck] matching the given query parameters.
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
  Future<AnswerCheck?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AnswerCheckTable>? where,
    int? offset,
    _is.OrderByBuilder<AnswerCheckTable>? orderBy,
    _is.OrderByListBuilder<AnswerCheckTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<AnswerCheck>(
      where: where?.call(AnswerCheck.t),
      orderBy: orderBy?.call(AnswerCheck.t),
      orderByList: orderByList?.call(AnswerCheck.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [AnswerCheck] by its [id] or null if no such row exists.
  Future<AnswerCheck?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<AnswerCheck>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [AnswerCheck]s in the list and returns the inserted rows.
  ///
  /// The returned [AnswerCheck]s will have their `id` fields set.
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
  Future<List<AnswerCheck>> insert(
    _is.DatabaseSession session,
    List<AnswerCheck> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<AnswerCheck>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [AnswerCheck] and returns the inserted row.
  ///
  /// The returned [AnswerCheck] will have its `id` field set.
  Future<AnswerCheck> insertRow(
    _is.DatabaseSession session,
    AnswerCheck row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<AnswerCheck>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [AnswerCheck]s in the list and returns the resulting rows.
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
  /// The returned [AnswerCheck]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AnswerCheck>> upsert(
    _is.DatabaseSession session,
    List<AnswerCheck> rows, {
    required _is.ColumnSelections<AnswerCheckTable> conflictColumns,
    _is.ColumnSelections<AnswerCheckTable>? updateColumns,
    _is.WhereExpressionBuilder<AnswerCheckTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<AnswerCheck>(
      rows,
      conflictColumns: conflictColumns(AnswerCheck.t),
      updateColumns: updateColumns?.call(AnswerCheck.t),
      updateWhere: updateWhere?.call(AnswerCheck.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [AnswerCheck] and returns the resulting row.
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
  /// The returned [AnswerCheck] will have its `id` field set.
  Future<AnswerCheck?> upsertRow(
    _is.DatabaseSession session,
    AnswerCheck row, {
    required _is.ColumnSelections<AnswerCheckTable> conflictColumns,
    _is.ColumnSelections<AnswerCheckTable>? updateColumns,
    _is.WhereExpressionBuilder<AnswerCheckTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<AnswerCheck>(
      row,
      conflictColumns: conflictColumns(AnswerCheck.t),
      updateColumns: updateColumns?.call(AnswerCheck.t),
      updateWhere: updateWhere?.call(AnswerCheck.t),
      transaction: transaction,
    );
  }

  /// Updates all [AnswerCheck]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AnswerCheck>> update(
    _is.DatabaseSession session,
    List<AnswerCheck> rows, {
    _is.ColumnSelections<AnswerCheckTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<AnswerCheck>(
      rows,
      columns: columns?.call(AnswerCheck.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [AnswerCheck]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<AnswerCheck> updateRow(
    _is.DatabaseSession session,
    AnswerCheck row, {
    _is.ColumnSelections<AnswerCheckTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<AnswerCheck>(
      row,
      columns: columns?.call(AnswerCheck.t),
      transaction: transaction,
    );
  }

  /// Updates a single [AnswerCheck] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<AnswerCheck?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<AnswerCheckUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<AnswerCheck>(
      id,
      columnValues: columnValues(AnswerCheck.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [AnswerCheck]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AnswerCheck>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<AnswerCheckUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<AnswerCheckTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AnswerCheckTable>? orderBy,
    _is.OrderByListBuilder<AnswerCheckTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<AnswerCheck>(
      columnValues: columnValues(AnswerCheck.t.updateTable),
      where: where(AnswerCheck.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AnswerCheck.t),
      orderByList: orderByList?.call(AnswerCheck.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [AnswerCheck]s in the list and returns the deleted rows.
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
  Future<List<AnswerCheck>> delete(
    _is.DatabaseSession session,
    List<AnswerCheck> rows, {
    _is.OrderByBuilder<AnswerCheckTable>? orderBy,
    _is.OrderByListBuilder<AnswerCheckTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<AnswerCheck>(
      rows,
      orderBy: orderBy?.call(AnswerCheck.t),
      orderByList: orderByList?.call(AnswerCheck.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [AnswerCheck].
  Future<AnswerCheck> deleteRow(
    _is.DatabaseSession session,
    AnswerCheck row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<AnswerCheck>(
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
  Future<List<AnswerCheck>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AnswerCheckTable> where,
    _is.OrderByBuilder<AnswerCheckTable>? orderBy,
    _is.OrderByListBuilder<AnswerCheckTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<AnswerCheck>(
      where: where(AnswerCheck.t),
      orderBy: orderBy?.call(AnswerCheck.t),
      orderByList: orderByList?.call(AnswerCheck.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AnswerCheckTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<AnswerCheck>(
      where: where?.call(AnswerCheck.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [AnswerCheck] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AnswerCheckTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<AnswerCheck>(
      where: where(AnswerCheck.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
