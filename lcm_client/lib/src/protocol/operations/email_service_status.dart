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
import '../operations/email_identity_row.dart' as _ixe4q0hw;

abstract class EmailServiceStatus
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  EmailServiceStatus._({
    required this.productionAccess,
    required this.sendingEnabled,
    required this.max24HourSend,
    required this.sentLast24Hours,
    required this.maxSendRate,
    this.bounceRate,
    this.complaintRate,
    required this.identities,
  });

  factory EmailServiceStatus({
    required bool productionAccess,
    required bool sendingEnabled,
    required double max24HourSend,
    required double sentLast24Hours,
    required double maxSendRate,
    double? bounceRate,
    double? complaintRate,
    required List<_ixe4q0hw.EmailIdentityRow> identities,
  }) = _EmailServiceStatusImpl;

  factory EmailServiceStatus.fromJson(Map<String, dynamic> jsonSerialization) {
    return EmailServiceStatus(
      productionAccess: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['productionAccess'],
      ),
      sendingEnabled: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['sendingEnabled'],
      ),
      max24HourSend: (jsonSerialization['max24HourSend'] as num).toDouble(),
      sentLast24Hours: (jsonSerialization['sentLast24Hours'] as num).toDouble(),
      maxSendRate: (jsonSerialization['maxSendRate'] as num).toDouble(),
      bounceRate: (jsonSerialization['bounceRate'] as num?)?.toDouble(),
      complaintRate: (jsonSerialization['complaintRate'] as num?)?.toDouble(),
      identities: _iuvmid2z.Protocol()
          .deserialize<List<_ixe4q0hw.EmailIdentityRow>>(
            jsonSerialization['identities'],
          ),
    );
  }

  bool productionAccess;

  bool sendingEnabled;

  double max24HourSend;

  double sentLast24Hours;

  double maxSendRate;

  double? bounceRate;

  double? complaintRate;

  List<_ixe4q0hw.EmailIdentityRow> identities;

  /// Returns a shallow copy of this [EmailServiceStatus]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  EmailServiceStatus copyWith({
    bool? productionAccess,
    bool? sendingEnabled,
    double? max24HourSend,
    double? sentLast24Hours,
    double? maxSendRate,
    double? bounceRate,
    double? complaintRate,
    List<_ixe4q0hw.EmailIdentityRow>? identities,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'EmailServiceStatus',
      'productionAccess': productionAccess,
      'sendingEnabled': sendingEnabled,
      'max24HourSend': max24HourSend,
      'sentLast24Hours': sentLast24Hours,
      'maxSendRate': maxSendRate,
      if (bounceRate != null) 'bounceRate': bounceRate,
      if (complaintRate != null) 'complaintRate': complaintRate,
      'identities': identities.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'EmailServiceStatus',
      'productionAccess': productionAccess,
      'sendingEnabled': sendingEnabled,
      'max24HourSend': max24HourSend,
      'sentLast24Hours': sentLast24Hours,
      'maxSendRate': maxSendRate,
      if (bounceRate != null) 'bounceRate': bounceRate,
      if (complaintRate != null) 'complaintRate': complaintRate,
      'identities': identities.toJson(
        valueToJson: (v) => v.toJsonForProtocol(),
      ),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _EmailServiceStatusImpl extends EmailServiceStatus {
  _EmailServiceStatusImpl({
    required bool productionAccess,
    required bool sendingEnabled,
    required double max24HourSend,
    required double sentLast24Hours,
    required double maxSendRate,
    double? bounceRate,
    double? complaintRate,
    required List<_ixe4q0hw.EmailIdentityRow> identities,
  }) : super._(
         productionAccess: productionAccess,
         sendingEnabled: sendingEnabled,
         max24HourSend: max24HourSend,
         sentLast24Hours: sentLast24Hours,
         maxSendRate: maxSendRate,
         bounceRate: bounceRate,
         complaintRate: complaintRate,
         identities: identities,
       );

  /// Returns a shallow copy of this [EmailServiceStatus]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  EmailServiceStatus copyWith({
    bool? productionAccess,
    bool? sendingEnabled,
    double? max24HourSend,
    double? sentLast24Hours,
    double? maxSendRate,
    Object? bounceRate = _Undefined,
    Object? complaintRate = _Undefined,
    List<_ixe4q0hw.EmailIdentityRow>? identities,
  }) {
    return EmailServiceStatus(
      productionAccess: productionAccess ?? this.productionAccess,
      sendingEnabled: sendingEnabled ?? this.sendingEnabled,
      max24HourSend: max24HourSend ?? this.max24HourSend,
      sentLast24Hours: sentLast24Hours ?? this.sentLast24Hours,
      maxSendRate: maxSendRate ?? this.maxSendRate,
      bounceRate: bounceRate is double? ? bounceRate : this.bounceRate,
      complaintRate: complaintRate is double?
          ? complaintRate
          : this.complaintRate,
      identities:
          identities ?? this.identities.map((e0) => e0.copyWith()).toList(),
    );
  }
}
