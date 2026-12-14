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

abstract class EmailIdentityRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  EmailIdentityRow._({
    required this.name,
    required this.kind,
    required this.verified,
  });

  factory EmailIdentityRow({
    required String name,
    required String kind,
    required bool verified,
  }) = _EmailIdentityRowImpl;

  factory EmailIdentityRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return EmailIdentityRow(
      name: jsonSerialization['name'] as String,
      kind: jsonSerialization['kind'] as String,
      verified: _isc.BoolJsonExtension.fromJson(jsonSerialization['verified']),
    );
  }

  String name;

  String kind;

  bool verified;

  /// Returns a shallow copy of this [EmailIdentityRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  EmailIdentityRow copyWith({
    String? name,
    String? kind,
    bool? verified,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'EmailIdentityRow',
      'name': name,
      'kind': kind,
      'verified': verified,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'EmailIdentityRow',
      'name': name,
      'kind': kind,
      'verified': verified,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _EmailIdentityRowImpl extends EmailIdentityRow {
  _EmailIdentityRowImpl({
    required String name,
    required String kind,
    required bool verified,
  }) : super._(
         name: name,
         kind: kind,
         verified: verified,
       );

  /// Returns a shallow copy of this [EmailIdentityRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  EmailIdentityRow copyWith({
    String? name,
    String? kind,
    bool? verified,
  }) {
    return EmailIdentityRow(
      name: name ?? this.name,
      kind: kind ?? this.kind,
      verified: verified ?? this.verified,
    );
  }
}
