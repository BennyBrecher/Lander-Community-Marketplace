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

abstract class PhotoStorage
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PhotoStorage._({
    required this.bucket,
    required this.objects,
    required this.bytes,
    required this.truncated,
  });

  factory PhotoStorage({
    required String bucket,
    required int objects,
    required int bytes,
    required bool truncated,
  }) = _PhotoStorageImpl;

  factory PhotoStorage.fromJson(Map<String, dynamic> jsonSerialization) {
    return PhotoStorage(
      bucket: jsonSerialization['bucket'] as String,
      objects: jsonSerialization['objects'] as int,
      bytes: jsonSerialization['bytes'] as int,
      truncated: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['truncated'],
      ),
    );
  }

  String bucket;

  int objects;

  int bytes;

  bool truncated;

  /// Returns a shallow copy of this [PhotoStorage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PhotoStorage copyWith({
    String? bucket,
    int? objects,
    int? bytes,
    bool? truncated,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PhotoStorage',
      'bucket': bucket,
      'objects': objects,
      'bytes': bytes,
      'truncated': truncated,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PhotoStorage',
      'bucket': bucket,
      'objects': objects,
      'bytes': bytes,
      'truncated': truncated,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PhotoStorageImpl extends PhotoStorage {
  _PhotoStorageImpl({
    required String bucket,
    required int objects,
    required int bytes,
    required bool truncated,
  }) : super._(
         bucket: bucket,
         objects: objects,
         bytes: bytes,
         truncated: truncated,
       );

  /// Returns a shallow copy of this [PhotoStorage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PhotoStorage copyWith({
    String? bucket,
    int? objects,
    int? bytes,
    bool? truncated,
  }) {
    return PhotoStorage(
      bucket: bucket ?? this.bucket,
      objects: objects ?? this.objects,
      bytes: bytes ?? this.bytes,
      truncated: truncated ?? this.truncated,
    );
  }
}
