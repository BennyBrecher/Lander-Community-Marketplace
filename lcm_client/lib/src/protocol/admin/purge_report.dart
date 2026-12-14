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
import '../admin/purge_count.dart' as _ibtexntt;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class PurgeReport
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PurgeReport._({
    required this.outcome,
    required this.counts,
    required this.preview,
    this.loginRemoved,
    this.note,
  });

  factory PurgeReport({
    required _iwtswu9h.Outcome outcome,
    required List<_ibtexntt.PurgeCount> counts,
    required bool preview,
    bool? loginRemoved,
    String? note,
  }) = _PurgeReportImpl;

  factory PurgeReport.fromJson(Map<String, dynamic> jsonSerialization) {
    return PurgeReport(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      counts: _iuvmid2z.Protocol().deserialize<List<_ibtexntt.PurgeCount>>(
        jsonSerialization['counts'],
      ),
      preview: _isc.BoolJsonExtension.fromJson(jsonSerialization['preview']),
      loginRemoved: jsonSerialization['loginRemoved'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['loginRemoved']),
      note: jsonSerialization['note'] as String?,
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_ibtexntt.PurgeCount> counts;

  bool preview;

  bool? loginRemoved;

  String? note;

  /// Returns a shallow copy of this [PurgeReport]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PurgeReport copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ibtexntt.PurgeCount>? counts,
    bool? preview,
    bool? loginRemoved,
    String? note,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PurgeReport',
      'outcome': outcome.toJson(),
      'counts': counts.toJson(valueToJson: (v) => v.toJson()),
      'preview': preview,
      if (loginRemoved != null) 'loginRemoved': loginRemoved,
      if (note != null) 'note': note,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PurgeReport',
      'outcome': outcome.toJsonForProtocol(),
      'counts': counts.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'preview': preview,
      if (loginRemoved != null) 'loginRemoved': loginRemoved,
      if (note != null) 'note': note,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PurgeReportImpl extends PurgeReport {
  _PurgeReportImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_ibtexntt.PurgeCount> counts,
    required bool preview,
    bool? loginRemoved,
    String? note,
  }) : super._(
         outcome: outcome,
         counts: counts,
         preview: preview,
         loginRemoved: loginRemoved,
         note: note,
       );

  /// Returns a shallow copy of this [PurgeReport]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PurgeReport copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ibtexntt.PurgeCount>? counts,
    bool? preview,
    Object? loginRemoved = _Undefined,
    Object? note = _Undefined,
  }) {
    return PurgeReport(
      outcome: outcome ?? this.outcome.copyWith(),
      counts: counts ?? this.counts.map((e0) => e0.copyWith()).toList(),
      preview: preview ?? this.preview,
      loginRemoved: loginRemoved is bool? ? loginRemoved : this.loginRemoved,
      note: note is String? ? note : this.note,
    );
  }
}
