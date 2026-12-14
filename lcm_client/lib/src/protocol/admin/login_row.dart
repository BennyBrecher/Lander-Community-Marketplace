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

abstract class LoginRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  LoginRow._({
    required this.keycloakUserId,
    required this.username,
    this.email,
    required this.emailVerified,
    this.createdAt,
    required this.hasProfile,
  });

  factory LoginRow({
    required String keycloakUserId,
    required String username,
    String? email,
    required bool emailVerified,
    DateTime? createdAt,
    required bool hasProfile,
  }) = _LoginRowImpl;

  factory LoginRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return LoginRow(
      keycloakUserId: jsonSerialization['keycloakUserId'] as String,
      username: jsonSerialization['username'] as String,
      email: jsonSerialization['email'] as String?,
      emailVerified: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['emailVerified'],
      ),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
      hasProfile: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['hasProfile'],
      ),
    );
  }

  String keycloakUserId;

  String username;

  String? email;

  bool emailVerified;

  DateTime? createdAt;

  bool hasProfile;

  /// Returns a shallow copy of this [LoginRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LoginRow copyWith({
    String? keycloakUserId,
    String? username,
    String? email,
    bool? emailVerified,
    DateTime? createdAt = const _isc.$UndefinedDateTime(),
    bool? hasProfile,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LoginRow',
      'keycloakUserId': keycloakUserId,
      'username': username,
      if (email != null) 'email': email,
      'emailVerified': emailVerified,
      if (createdAt != null) 'createdAt': createdAt?.toJson(),
      'hasProfile': hasProfile,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LoginRow',
      'keycloakUserId': keycloakUserId,
      'username': username,
      if (email != null) 'email': email,
      'emailVerified': emailVerified,
      if (createdAt != null) 'createdAt': createdAt?.toJson(),
      'hasProfile': hasProfile,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _LoginRowImpl extends LoginRow {
  _LoginRowImpl({
    required String keycloakUserId,
    required String username,
    String? email,
    required bool emailVerified,
    DateTime? createdAt,
    required bool hasProfile,
  }) : super._(
         keycloakUserId: keycloakUserId,
         username: username,
         email: email,
         emailVerified: emailVerified,
         createdAt: createdAt,
         hasProfile: hasProfile,
       );

  /// Returns a shallow copy of this [LoginRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LoginRow copyWith({
    String? keycloakUserId,
    String? username,
    Object? email = _Undefined,
    bool? emailVerified,
    DateTime? createdAt = const _isc.$UndefinedDateTime(),
    bool? hasProfile,
  }) {
    return LoginRow(
      keycloakUserId: keycloakUserId ?? this.keycloakUserId,
      username: username ?? this.username,
      email: email is String? ? email : this.email,
      emailVerified: emailVerified ?? this.emailVerified,
      createdAt: createdAt is _isc.UndefinedSentinel
          ? this.createdAt
          : createdAt,
      hasProfile: hasProfile ?? this.hasProfile,
    );
  }
}
