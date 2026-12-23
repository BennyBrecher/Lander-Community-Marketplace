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
import '../matching/matching_kind_fill.dart' as _izbaf42h;

abstract class MatchingFillReport
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MatchingFillReport._({
    required this.ran,
    required this.kinds,
    required this.milliseconds,
  });

  factory MatchingFillReport({
    required bool ran,
    required List<_izbaf42h.MatchingKindFill> kinds,
    required int milliseconds,
  }) = _MatchingFillReportImpl;

  factory MatchingFillReport.fromJson(Map<String, dynamic> jsonSerialization) {
    return MatchingFillReport(
      ran: _isc.BoolJsonExtension.fromJson(jsonSerialization['ran']),
      kinds: _iuvmid2z.Protocol().deserialize<List<_izbaf42h.MatchingKindFill>>(
        jsonSerialization['kinds'],
      ),
      milliseconds: jsonSerialization['milliseconds'] as int,
    );
  }

  bool ran;

  List<_izbaf42h.MatchingKindFill> kinds;

  int milliseconds;

  /// Returns a shallow copy of this [MatchingFillReport]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MatchingFillReport copyWith({
    bool? ran,
    List<_izbaf42h.MatchingKindFill>? kinds,
    int? milliseconds,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MatchingFillReport',
      'ran': ran,
      'kinds': kinds.toJson(valueToJson: (v) => v.toJson()),
      'milliseconds': milliseconds,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MatchingFillReport',
      'ran': ran,
      'kinds': kinds.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'milliseconds': milliseconds,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _MatchingFillReportImpl extends MatchingFillReport {
  _MatchingFillReportImpl({
    required bool ran,
    required List<_izbaf42h.MatchingKindFill> kinds,
    required int milliseconds,
  }) : super._(
         ran: ran,
         kinds: kinds,
         milliseconds: milliseconds,
       );

  /// Returns a shallow copy of this [MatchingFillReport]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MatchingFillReport copyWith({
    bool? ran,
    List<_izbaf42h.MatchingKindFill>? kinds,
    int? milliseconds,
  }) {
    return MatchingFillReport(
      ran: ran ?? this.ran,
      kinds: kinds ?? this.kinds.map((e0) => e0.copyWith()).toList(),
      milliseconds: milliseconds ?? this.milliseconds,
    );
  }
}
