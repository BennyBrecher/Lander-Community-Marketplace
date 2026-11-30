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
import '../accounts/account_view.dart' as _icvkjalo;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class AccountResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AccountResult._({
    required this.outcome,
    this.account,
  });

  factory AccountResult({
    required _iwtswu9h.Outcome outcome,
    _icvkjalo.AccountView? account,
  }) = _AccountResultImpl;

  factory AccountResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return AccountResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      account: jsonSerialization['account'] == null
          ? null
          : _iuvmid2z.Protocol().deserialize<_icvkjalo.AccountView>(
              jsonSerialization['account'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _icvkjalo.AccountView? account;

  /// Returns a shallow copy of this [AccountResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AccountResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _icvkjalo.AccountView? account = const _UndefinedAccountResult$account(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AccountResult',
      'outcome': outcome.toJson(),
      if (account != null) 'account': account?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AccountResult',
      'outcome': outcome.toJsonForProtocol(),
      if (account != null) 'account': account?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _UndefinedAccountResult$account extends _isc.UndefinedSentinel
    implements _icvkjalo.AccountView {
  const _UndefinedAccountResult$account();
}

class _AccountResultImpl extends AccountResult {
  _AccountResultImpl({
    required _iwtswu9h.Outcome outcome,
    _icvkjalo.AccountView? account,
  }) : super._(
         outcome: outcome,
         account: account,
       );

  /// Returns a shallow copy of this [AccountResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AccountResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _icvkjalo.AccountView? account = const _UndefinedAccountResult$account(),
  }) {
    return AccountResult(
      outcome: outcome ?? this.outcome.copyWith(),
      account: account is _isc.UndefinedSentinel
          ? this.account?.copyWith()
          : account,
    );
  }
}
