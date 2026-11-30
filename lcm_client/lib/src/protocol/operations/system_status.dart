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

abstract class SystemStatus
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SystemStatus._({
    required this.apiOk,
    required this.databaseOk,
    required this.checkedAt,
  });

  factory SystemStatus({
    required bool apiOk,
    required bool databaseOk,
    required DateTime checkedAt,
  }) = _SystemStatusImpl;

  factory SystemStatus.fromJson(Map<String, dynamic> jsonSerialization) {
    return SystemStatus(
      apiOk: _isc.BoolJsonExtension.fromJson(jsonSerialization['apiOk']),
      databaseOk: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['databaseOk'],
      ),
      checkedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['checkedAt'],
      ),
    );
  }

  bool apiOk;

  bool databaseOk;

  DateTime checkedAt;

  /// Returns a shallow copy of this [SystemStatus]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SystemStatus copyWith({
    bool? apiOk,
    bool? databaseOk,
    DateTime? checkedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SystemStatus',
      'apiOk': apiOk,
      'databaseOk': databaseOk,
      'checkedAt': checkedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SystemStatus',
      'apiOk': apiOk,
      'databaseOk': databaseOk,
      'checkedAt': checkedAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _SystemStatusImpl extends SystemStatus {
  _SystemStatusImpl({
    required bool apiOk,
    required bool databaseOk,
    required DateTime checkedAt,
  }) : super._(
         apiOk: apiOk,
         databaseOk: databaseOk,
         checkedAt: checkedAt,
       );

  /// Returns a shallow copy of this [SystemStatus]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SystemStatus copyWith({
    bool? apiOk,
    bool? databaseOk,
    DateTime? checkedAt,
  }) {
    return SystemStatus(
      apiOk: apiOk ?? this.apiOk,
      databaseOk: databaseOk ?? this.databaseOk,
      checkedAt: checkedAt ?? this.checkedAt,
    );
  }
}
