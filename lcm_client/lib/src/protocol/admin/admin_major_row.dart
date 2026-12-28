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

abstract class AdminMajorRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AdminMajorRow._({
    required this.id,
    required this.name,
    required this.sortOrder,
    required this.retired,
    this.retiredAt,
    required this.formerNames,
    required this.students,
    required this.listings,
  });

  factory AdminMajorRow({
    required int id,
    required String name,
    required int sortOrder,
    required bool retired,
    DateTime? retiredAt,
    required List<String> formerNames,
    required int students,
    required int listings,
  }) = _AdminMajorRowImpl;

  factory AdminMajorRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminMajorRow(
      id: jsonSerialization['id'] as int,
      name: jsonSerialization['name'] as String,
      sortOrder: jsonSerialization['sortOrder'] as int,
      retired: _isc.BoolJsonExtension.fromJson(jsonSerialization['retired']),
      retiredAt: jsonSerialization['retiredAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['retiredAt']),
      formerNames: _iuvmid2z.Protocol().deserialize<List<String>>(
        jsonSerialization['formerNames'],
      ),
      students: jsonSerialization['students'] as int,
      listings: jsonSerialization['listings'] as int,
    );
  }

  int id;

  String name;

  int sortOrder;

  bool retired;

  DateTime? retiredAt;

  List<String> formerNames;

  int students;

  int listings;

  /// Returns a shallow copy of this [AdminMajorRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AdminMajorRow copyWith({
    int? id,
    String? name,
    int? sortOrder,
    bool? retired,
    DateTime? retiredAt = const _isc.$UndefinedDateTime(),
    List<String>? formerNames,
    int? students,
    int? listings,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminMajorRow',
      'id': id,
      'name': name,
      'sortOrder': sortOrder,
      'retired': retired,
      if (retiredAt != null) 'retiredAt': retiredAt?.toJson(),
      'formerNames': formerNames.toJson(),
      'students': students,
      'listings': listings,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminMajorRow',
      'id': id,
      'name': name,
      'sortOrder': sortOrder,
      'retired': retired,
      if (retiredAt != null) 'retiredAt': retiredAt?.toJson(),
      'formerNames': formerNames.toJson(),
      'students': students,
      'listings': listings,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AdminMajorRowImpl extends AdminMajorRow {
  _AdminMajorRowImpl({
    required int id,
    required String name,
    required int sortOrder,
    required bool retired,
    DateTime? retiredAt,
    required List<String> formerNames,
    required int students,
    required int listings,
  }) : super._(
         id: id,
         name: name,
         sortOrder: sortOrder,
         retired: retired,
         retiredAt: retiredAt,
         formerNames: formerNames,
         students: students,
         listings: listings,
       );

  /// Returns a shallow copy of this [AdminMajorRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AdminMajorRow copyWith({
    int? id,
    String? name,
    int? sortOrder,
    bool? retired,
    DateTime? retiredAt = const _isc.$UndefinedDateTime(),
    List<String>? formerNames,
    int? students,
    int? listings,
  }) {
    return AdminMajorRow(
      id: id ?? this.id,
      name: name ?? this.name,
      sortOrder: sortOrder ?? this.sortOrder,
      retired: retired ?? this.retired,
      retiredAt: retiredAt is _isc.UndefinedSentinel
          ? this.retiredAt
          : retiredAt,
      formerNames: formerNames ?? this.formerNames.map((e0) => e0).toList(),
      students: students ?? this.students,
      listings: listings ?? this.listings,
    );
  }
}
