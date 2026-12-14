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

abstract class PurgeCount
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PurgeCount._({
    required this.what,
    required this.rows,
  });

  factory PurgeCount({
    required String what,
    required int rows,
  }) = _PurgeCountImpl;

  factory PurgeCount.fromJson(Map<String, dynamic> jsonSerialization) {
    return PurgeCount(
      what: jsonSerialization['what'] as String,
      rows: jsonSerialization['rows'] as int,
    );
  }

  String what;

  int rows;

  /// Returns a shallow copy of this [PurgeCount]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PurgeCount copyWith({
    String? what,
    int? rows,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PurgeCount',
      'what': what,
      'rows': rows,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PurgeCount',
      'what': what,
      'rows': rows,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PurgeCountImpl extends PurgeCount {
  _PurgeCountImpl({
    required String what,
    required int rows,
  }) : super._(
         what: what,
         rows: rows,
       );

  /// Returns a shallow copy of this [PurgeCount]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PurgeCount copyWith({
    String? what,
    int? rows,
  }) {
    return PurgeCount(
      what: what ?? this.what,
      rows: rows ?? this.rows,
    );
  }
}
