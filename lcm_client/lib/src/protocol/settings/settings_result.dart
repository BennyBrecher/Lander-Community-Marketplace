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
import '../settings/setting_row.dart' as _ir5nnfig;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class SettingsResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SettingsResult._({
    required this.outcome,
    required this.settings,
  });

  factory SettingsResult({
    required _iwtswu9h.Outcome outcome,
    required List<_ir5nnfig.SettingRow> settings,
  }) = _SettingsResultImpl;

  factory SettingsResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return SettingsResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      settings: _iuvmid2z.Protocol().deserialize<List<_ir5nnfig.SettingRow>>(
        jsonSerialization['settings'],
      ),
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_ir5nnfig.SettingRow> settings;

  /// Returns a shallow copy of this [SettingsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SettingsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ir5nnfig.SettingRow>? settings,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SettingsResult',
      'outcome': outcome.toJson(),
      'settings': settings.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SettingsResult',
      'outcome': outcome.toJsonForProtocol(),
      'settings': settings.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _SettingsResultImpl extends SettingsResult {
  _SettingsResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_ir5nnfig.SettingRow> settings,
  }) : super._(
         outcome: outcome,
         settings: settings,
       );

  /// Returns a shallow copy of this [SettingsResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SettingsResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ir5nnfig.SettingRow>? settings,
  }) {
    return SettingsResult(
      outcome: outcome ?? this.outcome.copyWith(),
      settings: settings ?? this.settings.map((e0) => e0.copyWith()).toList(),
    );
  }
}
