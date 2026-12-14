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
import '../businesses/my_business_history.dart' as _ihemkkdn;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class MyBusinessHistoryResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MyBusinessHistoryResult._({
    required this.outcome,
    this.history,
  });

  factory MyBusinessHistoryResult({
    required _iwtswu9h.Outcome outcome,
    _ihemkkdn.MyBusinessHistory? history,
  }) = _MyBusinessHistoryResultImpl;

  factory MyBusinessHistoryResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return MyBusinessHistoryResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      history: jsonSerialization['history'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_ihemkkdn.MyBusinessHistory>(
              jsonSerialization['history'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _ihemkkdn.MyBusinessHistory? history;

  /// Returns a shallow copy of this [MyBusinessHistoryResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MyBusinessHistoryResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ihemkkdn.MyBusinessHistory? history =
        const _UndefinedMyBusinessHistoryResult$history(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MyBusinessHistoryResult',
      'outcome': outcome.toJson(),
      if (history != null) 'history': history?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MyBusinessHistoryResult',
      'outcome': outcome.toJsonForProtocol(),
      if (history != null) 'history': history?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _UndefinedMyBusinessHistoryResult$history extends _isc.UndefinedSentinel
    implements _ihemkkdn.MyBusinessHistory {
  const _UndefinedMyBusinessHistoryResult$history();
}

class _MyBusinessHistoryResultImpl extends MyBusinessHistoryResult {
  _MyBusinessHistoryResultImpl({
    required _iwtswu9h.Outcome outcome,
    _ihemkkdn.MyBusinessHistory? history,
  }) : super._(
         outcome: outcome,
         history: history,
       );

  /// Returns a shallow copy of this [MyBusinessHistoryResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MyBusinessHistoryResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ihemkkdn.MyBusinessHistory? history =
        const _UndefinedMyBusinessHistoryResult$history(),
  }) {
    return MyBusinessHistoryResult(
      outcome: outcome ?? this.outcome.copyWith(),
      history: history is _isc.UndefinedSentinel
          ? this.history?.copyWith()
          : history,
    );
  }
}
