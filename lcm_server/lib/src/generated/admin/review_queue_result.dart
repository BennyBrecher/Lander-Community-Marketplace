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
import '../admin/review_service_row.dart' as _ipo9ged9;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class ReviewQueueResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  ReviewQueueResult._({
    required this.outcome,
    required this.services,
    int? total,
  }) : total = total ?? 0;

  factory ReviewQueueResult({
    required _iwtswu9h.Outcome outcome,
    required List<_ipo9ged9.ReviewServiceRow> services,
    int? total,
  }) = _ReviewQueueResultImpl;

  factory ReviewQueueResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return ReviewQueueResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      services: _iayh4srm.Protocol()
          .deserialize<List<_ipo9ged9.ReviewServiceRow>>(
            jsonSerialization['services'],
          ),
      total: jsonSerialization['total'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_ipo9ged9.ReviewServiceRow> services;

  int total;

  /// Returns a shallow copy of this [ReviewQueueResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ReviewQueueResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ipo9ged9.ReviewServiceRow>? services,
    int? total,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ReviewQueueResult',
      'outcome': outcome.toJson(),
      'services': services.toJson(valueToJson: (v) => v.toJson()),
      'total': total,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ReviewQueueResult',
      'outcome': outcome.toJsonForProtocol(),
      'services': services.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'total': total,
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _ReviewQueueResultImpl extends ReviewQueueResult {
  _ReviewQueueResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_ipo9ged9.ReviewServiceRow> services,
    int? total,
  }) : super._(
         outcome: outcome,
         services: services,
         total: total,
       );

  /// Returns a shallow copy of this [ReviewQueueResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ReviewQueueResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ipo9ged9.ReviewServiceRow>? services,
    int? total,
  }) {
    return ReviewQueueResult(
      outcome: outcome ?? this.outcome.copyWith(),
      services: services ?? this.services.map((e0) => e0.copyWith()).toList(),
      total: total ?? this.total,
    );
  }
}
