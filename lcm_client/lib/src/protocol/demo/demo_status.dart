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

abstract class DemoStatus
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DemoStatus._({
    this.collegeId,
    this.collegeName,
    required this.sellers,
    required this.listings,
    required this.seedListings,
    required this.seedVersion,
    required this.viewing,
  });

  factory DemoStatus({
    int? collegeId,
    String? collegeName,
    required int sellers,
    required int listings,
    required int seedListings,
    required String seedVersion,
    required bool viewing,
  }) = _DemoStatusImpl;

  factory DemoStatus.fromJson(Map<String, dynamic> jsonSerialization) {
    return DemoStatus(
      collegeId: jsonSerialization['collegeId'] as int?,
      collegeName: jsonSerialization['collegeName'] as String?,
      sellers: jsonSerialization['sellers'] as int,
      listings: jsonSerialization['listings'] as int,
      seedListings: jsonSerialization['seedListings'] as int,
      seedVersion: jsonSerialization['seedVersion'] as String,
      viewing: _isc.BoolJsonExtension.fromJson(jsonSerialization['viewing']),
    );
  }

  int? collegeId;

  String? collegeName;

  int sellers;

  int listings;

  int seedListings;

  String seedVersion;

  bool viewing;

  /// Returns a shallow copy of this [DemoStatus]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DemoStatus copyWith({
    int? collegeId,
    String? collegeName,
    int? sellers,
    int? listings,
    int? seedListings,
    String? seedVersion,
    bool? viewing,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DemoStatus',
      if (collegeId != null) 'collegeId': collegeId,
      if (collegeName != null) 'collegeName': collegeName,
      'sellers': sellers,
      'listings': listings,
      'seedListings': seedListings,
      'seedVersion': seedVersion,
      'viewing': viewing,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DemoStatus',
      if (collegeId != null) 'collegeId': collegeId,
      if (collegeName != null) 'collegeName': collegeName,
      'sellers': sellers,
      'listings': listings,
      'seedListings': seedListings,
      'seedVersion': seedVersion,
      'viewing': viewing,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DemoStatusImpl extends DemoStatus {
  _DemoStatusImpl({
    int? collegeId,
    String? collegeName,
    required int sellers,
    required int listings,
    required int seedListings,
    required String seedVersion,
    required bool viewing,
  }) : super._(
         collegeId: collegeId,
         collegeName: collegeName,
         sellers: sellers,
         listings: listings,
         seedListings: seedListings,
         seedVersion: seedVersion,
         viewing: viewing,
       );

  /// Returns a shallow copy of this [DemoStatus]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DemoStatus copyWith({
    Object? collegeId = _Undefined,
    Object? collegeName = _Undefined,
    int? sellers,
    int? listings,
    int? seedListings,
    String? seedVersion,
    bool? viewing,
  }) {
    return DemoStatus(
      collegeId: collegeId is int? ? collegeId : this.collegeId,
      collegeName: collegeName is String? ? collegeName : this.collegeName,
      sellers: sellers ?? this.sellers,
      listings: listings ?? this.listings,
      seedListings: seedListings ?? this.seedListings,
      seedVersion: seedVersion ?? this.seedVersion,
      viewing: viewing ?? this.viewing,
    );
  }
}
