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

abstract class AdminCollegeRow
    implements _is.SerializableModel, _is.ProtocolSerialization {
  AdminCollegeRow._({
    required this.id,
    required this.name,
    required this.shortName,
    required this.emailDomains,
    required this.isDemo,
    required this.students,
    required this.listings,
    required this.createdAt,
  });

  factory AdminCollegeRow({
    required int id,
    required String name,
    required String shortName,
    required List<String> emailDomains,
    required bool isDemo,
    required int students,
    required int listings,
    required DateTime createdAt,
  }) = _AdminCollegeRowImpl;

  factory AdminCollegeRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return AdminCollegeRow(
      id: jsonSerialization['id'] as int,
      name: jsonSerialization['name'] as String,
      shortName: jsonSerialization['shortName'] as String,
      emailDomains: _iayh4srm.Protocol().deserialize<List<String>>(
        jsonSerialization['emailDomains'],
      ),
      isDemo: _is.BoolJsonExtension.fromJson(jsonSerialization['isDemo']),
      students: jsonSerialization['students'] as int,
      listings: jsonSerialization['listings'] as int,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  int id;

  String name;

  String shortName;

  List<String> emailDomains;

  bool isDemo;

  int students;

  int listings;

  DateTime createdAt;

  /// Returns a shallow copy of this [AdminCollegeRow]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AdminCollegeRow copyWith({
    int? id,
    String? name,
    String? shortName,
    List<String>? emailDomains,
    bool? isDemo,
    int? students,
    int? listings,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AdminCollegeRow',
      'id': id,
      'name': name,
      'shortName': shortName,
      'emailDomains': emailDomains.toJson(),
      'isDemo': isDemo,
      'students': students,
      'listings': listings,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AdminCollegeRow',
      'id': id,
      'name': name,
      'shortName': shortName,
      'emailDomains': emailDomains.toJson(),
      'isDemo': isDemo,
      'students': students,
      'listings': listings,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _AdminCollegeRowImpl extends AdminCollegeRow {
  _AdminCollegeRowImpl({
    required int id,
    required String name,
    required String shortName,
    required List<String> emailDomains,
    required bool isDemo,
    required int students,
    required int listings,
    required DateTime createdAt,
  }) : super._(
         id: id,
         name: name,
         shortName: shortName,
         emailDomains: emailDomains,
         isDemo: isDemo,
         students: students,
         listings: listings,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [AdminCollegeRow]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AdminCollegeRow copyWith({
    int? id,
    String? name,
    String? shortName,
    List<String>? emailDomains,
    bool? isDemo,
    int? students,
    int? listings,
    DateTime? createdAt,
  }) {
    return AdminCollegeRow(
      id: id ?? this.id,
      name: name ?? this.name,
      shortName: shortName ?? this.shortName,
      emailDomains: emailDomains ?? this.emailDomains.map((e0) => e0).toList(),
      isDemo: isDemo ?? this.isDemo,
      students: students ?? this.students,
      listings: listings ?? this.listings,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
