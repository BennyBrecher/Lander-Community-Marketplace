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

abstract class SaleCandidate
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SaleCandidate._({
    required this.studentId,
    required this.username,
  });

  factory SaleCandidate({
    required int studentId,
    required String username,
  }) = _SaleCandidateImpl;

  factory SaleCandidate.fromJson(Map<String, dynamic> jsonSerialization) {
    return SaleCandidate(
      studentId: jsonSerialization['studentId'] as int,
      username: jsonSerialization['username'] as String,
    );
  }

  int studentId;

  String username;

  /// Returns a shallow copy of this [SaleCandidate]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SaleCandidate copyWith({
    int? studentId,
    String? username,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SaleCandidate',
      'studentId': studentId,
      'username': username,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SaleCandidate',
      'studentId': studentId,
      'username': username,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _SaleCandidateImpl extends SaleCandidate {
  _SaleCandidateImpl({
    required int studentId,
    required String username,
  }) : super._(
         studentId: studentId,
         username: username,
       );

  /// Returns a shallow copy of this [SaleCandidate]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SaleCandidate copyWith({
    int? studentId,
    String? username,
  }) {
    return SaleCandidate(
      studentId: studentId ?? this.studentId,
      username: username ?? this.username,
    );
  }
}
