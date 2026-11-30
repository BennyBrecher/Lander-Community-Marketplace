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
import '../notifications/notification_view.dart' as _ifhr6pde;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class NotificationListResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  NotificationListResult._({
    required this.outcome,
    required this.items,
    this.nextCursor,
    required this.unreadCount,
  });

  factory NotificationListResult({
    required _iwtswu9h.Outcome outcome,
    required List<_ifhr6pde.NotificationView> items,
    String? nextCursor,
    required int unreadCount,
  }) = _NotificationListResultImpl;

  factory NotificationListResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return NotificationListResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      items: _iuvmid2z.Protocol().deserialize<List<_ifhr6pde.NotificationView>>(
        jsonSerialization['items'],
      ),
      nextCursor: jsonSerialization['nextCursor'] as String?,
      unreadCount: jsonSerialization['unreadCount'] as int,
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_ifhr6pde.NotificationView> items;

  String? nextCursor;

  int unreadCount;

  /// Returns a shallow copy of this [NotificationListResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  NotificationListResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ifhr6pde.NotificationView>? items,
    String? nextCursor,
    int? unreadCount,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NotificationListResult',
      'outcome': outcome.toJson(),
      'items': items.toJson(valueToJson: (v) => v.toJson()),
      if (nextCursor != null) 'nextCursor': nextCursor,
      'unreadCount': unreadCount,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'NotificationListResult',
      'outcome': outcome.toJsonForProtocol(),
      'items': items.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (nextCursor != null) 'nextCursor': nextCursor,
      'unreadCount': unreadCount,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _NotificationListResultImpl extends NotificationListResult {
  _NotificationListResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_ifhr6pde.NotificationView> items,
    String? nextCursor,
    required int unreadCount,
  }) : super._(
         outcome: outcome,
         items: items,
         nextCursor: nextCursor,
         unreadCount: unreadCount,
       );

  /// Returns a shallow copy of this [NotificationListResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  NotificationListResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ifhr6pde.NotificationView>? items,
    Object? nextCursor = _Undefined,
    int? unreadCount,
  }) {
    return NotificationListResult(
      outcome: outcome ?? this.outcome.copyWith(),
      items: items ?? this.items.map((e0) => e0.copyWith()).toList(),
      nextCursor: nextCursor is String? ? nextCursor : this.nextCursor,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}
