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
import 'package:lcm_client/src/protocol/protocol.dart' as _iuvmid2z;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../admin/login_row.dart' as _ixcxyr36;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class LoginsResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  LoginsResult._({
    required this.outcome,
    required this.configured,
    required this.logins,
    this.total,
  });

  factory LoginsResult({
    required _iwtswu9h.Outcome outcome,
    required bool configured,
    required List<_ixcxyr36.LoginRow> logins,
    int? total,
  }) = _LoginsResultImpl;

  factory LoginsResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return LoginsResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      configured: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['configured'],
      ),
      logins: _iuvmid2z.Protocol().deserialize<List<_ixcxyr36.LoginRow>>(
        jsonSerialization['logins'],
      ),
      total: jsonSerialization['total'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  bool configured;

  List<_ixcxyr36.LoginRow> logins;

  int? total;

  /// Returns a shallow copy of this [LoginsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LoginsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    bool? configured,
    List<_ixcxyr36.LoginRow>? logins,
    int? total,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LoginsResult',
      'outcome': outcome.toJson(),
      'configured': configured,
      'logins': logins.toJson(valueToJson: (v) => v.toJson()),
      if (total != null) 'total': total,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LoginsResult',
      'outcome': outcome.toJsonForProtocol(),
      'configured': configured,
      'logins': logins.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (total != null) 'total': total,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _LoginsResultImpl extends LoginsResult {
  _LoginsResultImpl({
    required _iwtswu9h.Outcome outcome,
    required bool configured,
    required List<_ixcxyr36.LoginRow> logins,
    int? total,
  }) : super._(
         outcome: outcome,
         configured: configured,
         logins: logins,
         total: total,
       );

  /// Returns a shallow copy of this [LoginsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LoginsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    bool? configured,
    List<_ixcxyr36.LoginRow>? logins,
    Object? total = _Undefined,
  }) {
    return LoginsResult(
      outcome: outcome ?? this.outcome.copyWith(),
      configured: configured ?? this.configured,
      logins: logins ?? this.logins.map((e0) => e0.copyWith()).toList(),
      total: total is int? ? total : this.total,
    );
  }
}
