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

abstract class MajorView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MajorView._({
    required this.id,
    required this.name,
    required this.retired,
    required this.formerNames,
  });

  factory MajorView({
    required int id,
    required String name,
    required bool retired,
    required List<String> formerNames,
  }) = _MajorViewImpl;

  factory MajorView.fromJson(Map<String, dynamic> jsonSerialization) {
    return MajorView(
      id: jsonSerialization['id'] as int,
      name: jsonSerialization['name'] as String,
      retired: _isc.BoolJsonExtension.fromJson(jsonSerialization['retired']),
      formerNames: _iuvmid2z.Protocol().deserialize<List<String>>(
        jsonSerialization['formerNames'],
      ),
    );
  }

  int id;

  String name;

  bool retired;

  List<String> formerNames;

  /// Returns a shallow copy of this [MajorView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MajorView copyWith({
    int? id,
    String? name,
    bool? retired,
    List<String>? formerNames,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MajorView',
      'id': id,
      'name': name,
      'retired': retired,
      'formerNames': formerNames.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MajorView',
      'id': id,
      'name': name,
      'retired': retired,
      'formerNames': formerNames.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _MajorViewImpl extends MajorView {
  _MajorViewImpl({
    required int id,
    required String name,
    required bool retired,
    required List<String> formerNames,
  }) : super._(
         id: id,
         name: name,
         retired: retired,
         formerNames: formerNames,
       );

  /// Returns a shallow copy of this [MajorView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MajorView copyWith({
    int? id,
    String? name,
    bool? retired,
    List<String>? formerNames,
  }) {
    return MajorView(
      id: id ?? this.id,
      name: name ?? this.name,
      retired: retired ?? this.retired,
      formerNames: formerNames ?? this.formerNames.map((e0) => e0).toList(),
    );
  }
}
