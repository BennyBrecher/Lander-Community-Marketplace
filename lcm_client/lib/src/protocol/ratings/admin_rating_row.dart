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
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../ratings/rating_basis_kind.dart' as _izkelzbp;

abstract class AdminRatingRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AdminRatingRow._({
    required this.id,
    required this.collegeId,
    required this.collegeName,
    this.raterId,
    this.raterUsername,
    this.ratedStudentId,
    this.ratedUsername,
    this.serviceId,
    this.serviceName,
    required this.stars,
    this.body,
    required this.basedOnKind,
    required this.basedOnId,
    this.basedOnTitle,
    required this.createdAt,
    required this.updatedAt,
    this.reportedAt,
    this.reportedByUsername,
    this.removedAt,
    this.removedByUsername,
    this.removedReason,
  });

  factory AdminRatingRow({
    required int id,
    required int collegeId,
    required String collegeName,
    int? raterId,
    String? raterUsername,
    int? ratedStudentId,
    String? ratedUsername,
    int? serviceId,
    String? serviceName,
    required int stars,
    String? body,
    required _izkelzbp.RatingBasisKind basedOnKind,
    required int basedOnId,
    String? basedOnTitle,
    required DateTime createdAt,
    required DateTime updatedAt,
    DateTime? reportedAt,
    String? reportedByUsername,
    DateTime? removedAt,
    String? removedByUsername,
    String? removedReason,
  }) = _AdminRatingRowImpl;

  factory AdminRatingRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminRatingRow(
      id: jsonSerialization['id'] as int,
      collegeId: jsonSerialization['collegeId'] as int,
      collegeName: jsonSerialization['collegeName'] as String,
      raterId: jsonSerialization['raterId'] as int?,
      raterUsername: jsonSerialization['raterUsername'] as String?,
      ratedStudentId: jsonSerialization['ratedStudentId'] as int?,
      ratedUsername: jsonSerialization['ratedUsername'] as String?,
      serviceId: jsonSerialization['serviceId'] as int?,
      serviceName: jsonSerialization['serviceName'] as String?,
      stars: jsonSerialization['stars'] as int,
      body: jsonSerialization['body'] as String?,
      basedOnKind: _izkelzbp.RatingBasisKind.fromJson(
        (jsonSerialization['basedOnKind'] as String),
      ),
      basedOnId: jsonSerialization['basedOnId'] as int,
      basedOnTitle: jsonSerialization['basedOnTitle'] as String?,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      updatedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
      reportedAt: jsonSerialization['reportedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['reportedAt'],
            ),
      reportedByUsername: jsonSerialization['reportedByUsername'] as String?,
      removedAt: jsonSerialization['removedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['removedAt']),
      removedByUsername: jsonSerialization['removedByUsername'] as String?,
      removedReason: jsonSerialization['removedReason'] as String?,
    );
  }

  int id;

  int collegeId;

  String collegeName;

  int? raterId;

  String? raterUsername;

  int? ratedStudentId;

  String? ratedUsername;

  int? serviceId;

  String? serviceName;

  int stars;

  String? body;

  _izkelzbp.RatingBasisKind basedOnKind;

  int basedOnId;

  String? basedOnTitle;

  DateTime createdAt;

  DateTime updatedAt;

  DateTime? reportedAt;

  String? reportedByUsername;

  DateTime? removedAt;

  String? removedByUsername;

  String? removedReason;

  /// Returns a shallow copy of this [AdminRatingRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AdminRatingRow copyWith({
    int? id,
    int? collegeId,
    String? collegeName,
    int? raterId,
    String? raterUsername,
    int? ratedStudentId,
    String? ratedUsername,
    int? serviceId,
    String? serviceName,
    int? stars,
    String? body,
    _izkelzbp.RatingBasisKind? basedOnKind,
    int? basedOnId,
    String? basedOnTitle,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? reportedAt = const _isc.$UndefinedDateTime(),
    String? reportedByUsername,
    DateTime? removedAt = const _isc.$UndefinedDateTime(),
    String? removedByUsername,
    String? removedReason,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminRatingRow',
      'id': id,
      'collegeId': collegeId,
      'collegeName': collegeName,
      if (raterId != null) 'raterId': raterId,
      if (raterUsername != null) 'raterUsername': raterUsername,
      if (ratedStudentId != null) 'ratedStudentId': ratedStudentId,
      if (ratedUsername != null) 'ratedUsername': ratedUsername,
      if (serviceId != null) 'serviceId': serviceId,
      if (serviceName != null) 'serviceName': serviceName,
      'stars': stars,
      if (body != null) 'body': body,
      'basedOnKind': basedOnKind.toJson(),
      'basedOnId': basedOnId,
      if (basedOnTitle != null) 'basedOnTitle': basedOnTitle,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
      if (reportedAt != null) 'reportedAt': reportedAt?.toJson(),
      if (reportedByUsername != null) 'reportedByUsername': reportedByUsername,
      if (removedAt != null) 'removedAt': removedAt?.toJson(),
      if (removedByUsername != null) 'removedByUsername': removedByUsername,
      if (removedReason != null) 'removedReason': removedReason,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminRatingRow',
      'id': id,
      'collegeId': collegeId,
      'collegeName': collegeName,
      if (raterId != null) 'raterId': raterId,
      if (raterUsername != null) 'raterUsername': raterUsername,
      if (ratedStudentId != null) 'ratedStudentId': ratedStudentId,
      if (ratedUsername != null) 'ratedUsername': ratedUsername,
      if (serviceId != null) 'serviceId': serviceId,
      if (serviceName != null) 'serviceName': serviceName,
      'stars': stars,
      if (body != null) 'body': body,
      'basedOnKind': basedOnKind.toJson(),
      'basedOnId': basedOnId,
      if (basedOnTitle != null) 'basedOnTitle': basedOnTitle,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
      if (reportedAt != null) 'reportedAt': reportedAt?.toJson(),
      if (reportedByUsername != null) 'reportedByUsername': reportedByUsername,
      if (removedAt != null) 'removedAt': removedAt?.toJson(),
      if (removedByUsername != null) 'removedByUsername': removedByUsername,
      if (removedReason != null) 'removedReason': removedReason,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AdminRatingRowImpl extends AdminRatingRow {
  _AdminRatingRowImpl({
    required int id,
    required int collegeId,
    required String collegeName,
    int? raterId,
    String? raterUsername,
    int? ratedStudentId,
    String? ratedUsername,
    int? serviceId,
    String? serviceName,
    required int stars,
    String? body,
    required _izkelzbp.RatingBasisKind basedOnKind,
    required int basedOnId,
    String? basedOnTitle,
    required DateTime createdAt,
    required DateTime updatedAt,
    DateTime? reportedAt,
    String? reportedByUsername,
    DateTime? removedAt,
    String? removedByUsername,
    String? removedReason,
  }) : super._(
         id: id,
         collegeId: collegeId,
         collegeName: collegeName,
         raterId: raterId,
         raterUsername: raterUsername,
         ratedStudentId: ratedStudentId,
         ratedUsername: ratedUsername,
         serviceId: serviceId,
         serviceName: serviceName,
         stars: stars,
         body: body,
         basedOnKind: basedOnKind,
         basedOnId: basedOnId,
         basedOnTitle: basedOnTitle,
         createdAt: createdAt,
         updatedAt: updatedAt,
         reportedAt: reportedAt,
         reportedByUsername: reportedByUsername,
         removedAt: removedAt,
         removedByUsername: removedByUsername,
         removedReason: removedReason,
       );

  /// Returns a shallow copy of this [AdminRatingRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AdminRatingRow copyWith({
    int? id,
    int? collegeId,
    String? collegeName,
    Object? raterId = _Undefined,
    Object? raterUsername = _Undefined,
    Object? ratedStudentId = _Undefined,
    Object? ratedUsername = _Undefined,
    Object? serviceId = _Undefined,
    Object? serviceName = _Undefined,
    int? stars,
    Object? body = _Undefined,
    _izkelzbp.RatingBasisKind? basedOnKind,
    int? basedOnId,
    Object? basedOnTitle = _Undefined,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? reportedAt = const _isc.$UndefinedDateTime(),
    Object? reportedByUsername = _Undefined,
    DateTime? removedAt = const _isc.$UndefinedDateTime(),
    Object? removedByUsername = _Undefined,
    Object? removedReason = _Undefined,
  }) {
    return AdminRatingRow(
      id: id ?? this.id,
      collegeId: collegeId ?? this.collegeId,
      collegeName: collegeName ?? this.collegeName,
      raterId: raterId is int? ? raterId : this.raterId,
      raterUsername: raterUsername is String?
          ? raterUsername
          : this.raterUsername,
      ratedStudentId: ratedStudentId is int?
          ? ratedStudentId
          : this.ratedStudentId,
      ratedUsername: ratedUsername is String?
          ? ratedUsername
          : this.ratedUsername,
      serviceId: serviceId is int? ? serviceId : this.serviceId,
      serviceName: serviceName is String? ? serviceName : this.serviceName,
      stars: stars ?? this.stars,
      body: body is String? ? body : this.body,
      basedOnKind: basedOnKind ?? this.basedOnKind,
      basedOnId: basedOnId ?? this.basedOnId,
      basedOnTitle: basedOnTitle is String? ? basedOnTitle : this.basedOnTitle,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      reportedAt: reportedAt is _isc.UndefinedSentinel
          ? this.reportedAt
          : reportedAt,
      reportedByUsername: reportedByUsername is String?
          ? reportedByUsername
          : this.reportedByUsername,
      removedAt: removedAt is _isc.UndefinedSentinel
          ? this.removedAt
          : removedAt,
      removedByUsername: removedByUsername is String?
          ? removedByUsername
          : this.removedByUsername,
      removedReason: removedReason is String?
          ? removedReason
          : this.removedReason,
    );
  }
}
