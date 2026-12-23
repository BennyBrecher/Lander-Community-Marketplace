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

abstract class StaffInviteResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  StaffInviteResult._({
    required this.outcome,
    this.invite,
    this.note,
  });

  factory StaffInviteResult({
    required _iwtswu9h.Outcome outcome,
    _ig43hvk2.StaffInviteRow? invite,
    String? note,
  }) = _StaffInviteResultImpl;

  factory StaffInviteResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return StaffInviteResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      invite: jsonSerialization['invite'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_ig43hvk2.StaffInviteRow>(
              jsonSerialization['invite'],
            ),
      note: jsonSerialization['note'] as String?,
    );
  }

  _iwtswu9h.Outcome outcome;

  _ig43hvk2.StaffInviteRow? invite;

  String? note;

  /// Returns a shallow copy of this [StaffInviteResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  StaffInviteResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ig43hvk2.StaffInviteRow? invite =
        const _UndefinedStaffInviteResult$invite(),
    String? note,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'StaffInviteResult',
      'outcome': outcome.toJson(),
      if (invite != null) 'invite': invite?.toJson(),
      if (note != null) 'note': note,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'StaffInviteResult',
      'outcome': outcome.toJsonForProtocol(),
      if (invite != null) 'invite': invite?.toJsonForProtocol(),
      if (note != null) 'note': note,
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedStaffInviteResult$invite extends _is.UndefinedSentinel
    implements _ig43hvk2.StaffInviteRow {
  const _UndefinedStaffInviteResult$invite();
}

class _StaffInviteResultImpl extends StaffInviteResult {
  _StaffInviteResultImpl({
    required _iwtswu9h.Outcome outcome,
    _ig43hvk2.StaffInviteRow? invite,
    String? note,
  }) : super._(
         outcome: outcome,
         invite: invite,
         note: note,
       );

  /// Returns a shallow copy of this [StaffInviteResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  StaffInviteResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ig43hvk2.StaffInviteRow? invite =
        const _UndefinedStaffInviteResult$invite(),
    Object? note = _Undefined,
  }) {
    return StaffInviteResult(
      outcome: outcome ?? this.outcome.copyWith(),
      invite: invite is _is.UndefinedSentinel
          ? this.invite?.copyWith()
          : invite,
      note: note is String? ? note : this.note,
    );
  }
}
