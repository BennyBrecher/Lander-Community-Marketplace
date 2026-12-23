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
import '../admin/staff_invite_row.dart' as _ig43hvk2;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class StaffInvitesResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  StaffInvitesResult._({
    required this.outcome,
    required this.invites,
  });

  factory StaffInvitesResult({
    required _iwtswu9h.Outcome outcome,
    required List<_ig43hvk2.StaffInviteRow> invites,
  }) = _StaffInvitesResultImpl;

  factory StaffInvitesResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return StaffInvitesResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      invites: _iayh4srm.Protocol().deserialize<List<_ig43hvk2.StaffInviteRow>>(
        jsonSerialization['invites'],
      ),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_ig43hvk2.StaffInviteRow> invites;

  /// Returns a shallow copy of this [StaffInvitesResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  StaffInvitesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ig43hvk2.StaffInviteRow>? invites,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'StaffInvitesResult',
      'outcome': outcome.toJson(),
      'invites': invites.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'StaffInvitesResult',
      'outcome': outcome.toJsonForProtocol(),
      'invites': invites.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _StaffInvitesResultImpl extends StaffInvitesResult {
  _StaffInvitesResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_ig43hvk2.StaffInviteRow> invites,
  }) : super._(
         outcome: outcome,
         invites: invites,
       );

  /// Returns a shallow copy of this [StaffInvitesResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  StaffInvitesResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ig43hvk2.StaffInviteRow>? invites,
  }) {
    return StaffInvitesResult(
      outcome: outcome ?? this.outcome.copyWith(),
      invites: invites ?? this.invites.map((e0) => e0.copyWith()).toList(),
    );
  }
}
