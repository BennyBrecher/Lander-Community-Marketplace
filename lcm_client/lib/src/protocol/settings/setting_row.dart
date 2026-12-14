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
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../settings/setting_kind.dart' as _ijxzl78v;

abstract class SettingRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SettingRow._({
    required this.key,
    required this.group,
    required this.label,
    required this.help,
    required this.kind,
    required this.unit,
    required this.value,
    required this.defaultValue,
    required this.min,
    required this.max,
    required this.changed,
    this.updatedByUsername,
    this.updatedAt,
  });

  factory SettingRow({
    required String key,
    required String group,
    required String label,
    required String help,
    required _ijxzl78v.SettingKind kind,
    required String unit,
    required String value,
    required String defaultValue,
    required double min,
    required double max,
    required bool changed,
    String? updatedByUsername,
    DateTime? updatedAt,
  }) = _SettingRowImpl;

  factory SettingRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return SettingRow(
      key: jsonSerialization['key'] as String,
      group: jsonSerialization['group'] as String,
      label: jsonSerialization['label'] as String,
      help: jsonSerialization['help'] as String,
      kind: _ijxzl78v.SettingKind.fromJson(
        (jsonSerialization['kind'] as String),
      ),
      unit: jsonSerialization['unit'] as String,
      value: jsonSerialization['value'] as String,
      defaultValue: jsonSerialization['defaultValue'] as String,
      min: (jsonSerialization['min'] as num).toDouble(),
      max: (jsonSerialization['max'] as num).toDouble(),
      changed: _isc.BoolJsonExtension.fromJson(jsonSerialization['changed']),
      updatedByUsername: jsonSerialization['updatedByUsername'] as String?,
      updatedAt: jsonSerialization['updatedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['updatedAt']),
    );
  }

  String key;

  String group;

  String label;

  String help;

  _ijxzl78v.SettingKind kind;

  String unit;

  String value;

  String defaultValue;

  double min;

  double max;

  bool changed;

  String? updatedByUsername;

  DateTime? updatedAt;

  /// Returns a shallow copy of this [SettingRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SettingRow copyWith({
    String? key,
    String? group,
    String? label,
    String? help,
    _ijxzl78v.SettingKind? kind,
    String? unit,
    String? value,
    String? defaultValue,
    double? min,
    double? max,
    bool? changed,
    String? updatedByUsername,
    DateTime? updatedAt = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SettingRow',
      'key': key,
      'group': group,
      'label': label,
      'help': help,
      'kind': kind.toJson(),
      'unit': unit,
      'value': value,
      'defaultValue': defaultValue,
      'min': min,
      'max': max,
      'changed': changed,
      if (updatedByUsername != null) 'updatedByUsername': updatedByUsername,
      if (updatedAt != null) 'updatedAt': updatedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SettingRow',
      'key': key,
      'group': group,
      'label': label,
      'help': help,
      'kind': kind.toJson(),
      'unit': unit,
      'value': value,
      'defaultValue': defaultValue,
      'min': min,
      'max': max,
      'changed': changed,
      if (updatedByUsername != null) 'updatedByUsername': updatedByUsername,
      if (updatedAt != null) 'updatedAt': updatedAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SettingRowImpl extends SettingRow {
  _SettingRowImpl({
    required String key,
    required String group,
    required String label,
    required String help,
    required _ijxzl78v.SettingKind kind,
    required String unit,
    required String value,
    required String defaultValue,
    required double min,
    required double max,
    required bool changed,
    String? updatedByUsername,
    DateTime? updatedAt,
  }) : super._(
         key: key,
         group: group,
         label: label,
         help: help,
         kind: kind,
         unit: unit,
         value: value,
         defaultValue: defaultValue,
         min: min,
         max: max,
         changed: changed,
         updatedByUsername: updatedByUsername,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [SettingRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SettingRow copyWith({
    String? key,
    String? group,
    String? label,
    String? help,
    _ijxzl78v.SettingKind? kind,
    String? unit,
    String? value,
    String? defaultValue,
    double? min,
    double? max,
    bool? changed,
    Object? updatedByUsername = _Undefined,
    DateTime? updatedAt = const _isc.$UndefinedDateTime(),
  }) {
    return SettingRow(
      key: key ?? this.key,
      group: group ?? this.group,
      label: label ?? this.label,
      help: help ?? this.help,
      kind: kind ?? this.kind,
      unit: unit ?? this.unit,
      value: value ?? this.value,
      defaultValue: defaultValue ?? this.defaultValue,
      min: min ?? this.min,
      max: max ?? this.max,
      changed: changed ?? this.changed,
      updatedByUsername: updatedByUsername is String?
          ? updatedByUsername
          : this.updatedByUsername,
      updatedAt: updatedAt is _isc.UndefinedSentinel
          ? this.updatedAt
          : updatedAt,
    );
  }
}
