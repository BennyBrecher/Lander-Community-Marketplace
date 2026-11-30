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
import '../shared/outcome.dart' as _iwtswu9h;

abstract class ActionResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ActionResult._({required this.outcome});

  factory ActionResult({required _iwtswu9h.Outcome outcome}) =
      _ActionResultImpl;

  factory ActionResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return ActionResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
    );
  }

  _iwtswu9h.Outcome outcome;

  /// Returns a shallow copy of this [ActionResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ActionResult copyWith({_iwtswu9h.Outcome? outcome});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ActionResult',
      'outcome': outcome.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ActionResult',
      'outcome': outcome.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _ActionResultImpl extends ActionResult {
  _ActionResultImpl({required _iwtswu9h.Outcome outcome})
    : super._(outcome: outcome);

  /// Returns a shallow copy of this [ActionResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ActionResult copyWith({_iwtswu9h.Outcome? outcome}) {
    return ActionResult(outcome: outcome ?? this.outcome.copyWith());
  }
}
