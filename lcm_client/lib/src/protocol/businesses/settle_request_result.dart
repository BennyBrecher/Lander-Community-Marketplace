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
import '../businesses/request_detail.dart' as _im20ir48;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class SettleRequestResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SettleRequestResult._({
    required this.outcome,
    this.request,
    this.ratingWritten,
    this.ratingNote,
  });

  factory SettleRequestResult({
    required _iwtswu9h.Outcome outcome,
    _im20ir48.RequestDetail? request,
    bool? ratingWritten,
    String? ratingNote,
  }) = _SettleRequestResultImpl;

  factory SettleRequestResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return SettleRequestResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      request: jsonSerialization['request'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_im20ir48.RequestDetail>(
              jsonSerialization['request'],
            ),
      ratingWritten: jsonSerialization['ratingWritten'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['ratingWritten']),
      ratingNote: jsonSerialization['ratingNote'] as String?,
    );
  }

  _iwtswu9h.Outcome outcome;

  _im20ir48.RequestDetail? request;

  bool? ratingWritten;

  String? ratingNote;

  /// Returns a shallow copy of this [SettleRequestResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SettleRequestResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _im20ir48.RequestDetail? request =
        const _UndefinedSettleRequestResult$request(),
    bool? ratingWritten,
    String? ratingNote,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SettleRequestResult',
      'outcome': outcome.toJson(),
      if (request != null) 'request': request?.toJson(),
      if (ratingWritten != null) 'ratingWritten': ratingWritten,
      if (ratingNote != null) 'ratingNote': ratingNote,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SettleRequestResult',
      'outcome': outcome.toJsonForProtocol(),
      if (request != null) 'request': request?.toJsonForProtocol(),
      if (ratingWritten != null) 'ratingWritten': ratingWritten,
      if (ratingNote != null) 'ratingNote': ratingNote,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedSettleRequestResult$request extends _isc.UndefinedSentinel
    implements _im20ir48.RequestDetail {
  const _UndefinedSettleRequestResult$request();
}

class _SettleRequestResultImpl extends SettleRequestResult {
  _SettleRequestResultImpl({
    required _iwtswu9h.Outcome outcome,
    _im20ir48.RequestDetail? request,
    bool? ratingWritten,
    String? ratingNote,
  }) : super._(
         outcome: outcome,
         request: request,
         ratingWritten: ratingWritten,
         ratingNote: ratingNote,
       );

  /// Returns a shallow copy of this [SettleRequestResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SettleRequestResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _im20ir48.RequestDetail? request =
        const _UndefinedSettleRequestResult$request(),
    Object? ratingWritten = _Undefined,
    Object? ratingNote = _Undefined,
  }) {
    return SettleRequestResult(
      outcome: outcome ?? this.outcome.copyWith(),
      request: request is _isc.UndefinedSentinel
          ? this.request?.copyWith()
          : request,
      ratingWritten: ratingWritten is bool?
          ? ratingWritten
          : this.ratingWritten,
      ratingNote: ratingNote is String? ? ratingNote : this.ratingNote,
    );
  }
}
