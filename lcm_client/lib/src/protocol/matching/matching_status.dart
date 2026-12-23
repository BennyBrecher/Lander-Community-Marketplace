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
import '../matching/matching_kind_count.dart' as _ikrxzbx3;

abstract class MatchingStatus
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MatchingStatus._({
    required this.configured,
    required this.answering,
    required this.model,
    required this.kinds,
  });

  factory MatchingStatus({
    required bool configured,
    required bool answering,
    required String model,
    required List<_ikrxzbx3.MatchingKindCount> kinds,
  }) = _MatchingStatusImpl;

  factory MatchingStatus.fromJson(Map<String, dynamic> jsonSerialization) {
    return MatchingStatus(
      configured: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['configured'],
      ),
      answering: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['answering'],
      ),
      model: jsonSerialization['model'] as String,
      kinds: _iuvmid2z.Protocol()
          .deserialize<List<_ikrxzbx3.MatchingKindCount>>(
            jsonSerialization['kinds'],
          ),
    );
  }

  bool configured;

  bool answering;

  String model;

  List<_ikrxzbx3.MatchingKindCount> kinds;

  /// Returns a shallow copy of this [MatchingStatus]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MatchingStatus copyWith({
    bool? configured,
    bool? answering,
    String? model,
    List<_ikrxzbx3.MatchingKindCount>? kinds,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MatchingStatus',
      'configured': configured,
      'answering': answering,
      'model': model,
      'kinds': kinds.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MatchingStatus',
      'configured': configured,
      'answering': answering,
      'model': model,
      'kinds': kinds.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _MatchingStatusImpl extends MatchingStatus {
  _MatchingStatusImpl({
    required bool configured,
    required bool answering,
    required String model,
    required List<_ikrxzbx3.MatchingKindCount> kinds,
  }) : super._(
         configured: configured,
         answering: answering,
         model: model,
         kinds: kinds,
       );

  /// Returns a shallow copy of this [MatchingStatus]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MatchingStatus copyWith({
    bool? configured,
    bool? answering,
    String? model,
    List<_ikrxzbx3.MatchingKindCount>? kinds,
  }) {
    return MatchingStatus(
      configured: configured ?? this.configured,
      answering: answering ?? this.answering,
      model: model ?? this.model,
      kinds: kinds ?? this.kinds.map((e0) => e0.copyWith()).toList(),
    );
  }
}
