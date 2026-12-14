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
import 'package:lcm_server/src/generated/protocol.dart' as _iayh4srm;
import 'package:serverpod/serverpod.dart' as _is;
import '../businesses/my_business.dart' as _ijrwdc0g;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class MyBusinessResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  MyBusinessResult._({
    required this.outcome,
    this.business,
  });

  factory MyBusinessResult({
    required _iwtswu9h.Outcome outcome,
    _ijrwdc0g.MyBusiness? business,
  }) = _MyBusinessResultImpl;

  factory MyBusinessResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return MyBusinessResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      business: jsonSerialization['business'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_ijrwdc0g.MyBusiness>(
              jsonSerialization['business'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _ijrwdc0g.MyBusiness? business;

  /// Returns a shallow copy of this [MyBusinessResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  MyBusinessResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ijrwdc0g.MyBusiness? business =
        const _UndefinedMyBusinessResult$business(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MyBusinessResult',
      'outcome': outcome.toJson(),
      if (business != null) 'business': business?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MyBusinessResult',
      'outcome': outcome.toJsonForProtocol(),
      if (business != null) 'business': business?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _UndefinedMyBusinessResult$business extends _is.UndefinedSentinel
    implements _ijrwdc0g.MyBusiness {
  const _UndefinedMyBusinessResult$business();
}

class _MyBusinessResultImpl extends MyBusinessResult {
  _MyBusinessResultImpl({
    required _iwtswu9h.Outcome outcome,
    _ijrwdc0g.MyBusiness? business,
  }) : super._(
         outcome: outcome,
         business: business,
       );

  /// Returns a shallow copy of this [MyBusinessResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  MyBusinessResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ijrwdc0g.MyBusiness? business =
        const _UndefinedMyBusinessResult$business(),
  }) {
    return MyBusinessResult(
      outcome: outcome ?? this.outcome.copyWith(),
      business: business is _is.UndefinedSentinel
          ? this.business?.copyWith()
          : business,
    );
  }
}
