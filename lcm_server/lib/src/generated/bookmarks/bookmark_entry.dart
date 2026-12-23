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
import '../bookmarks/bookmark_target_kind.dart' as _i8b34aib;
import '../businesses/service_card.dart' as _ibvzqxhp;
import '../listings/listing_card.dart' as _ixp6yiou;

abstract class BookmarkEntry
    implements _is.SerializableModel, _is.ProtocolSerialization {
  BookmarkEntry._({
    required this.kind,
    required this.targetId,
    required this.bookmarkedAt,
    required this.available,
    this.deleteAfter,
    this.listing,
    this.service,
  });

  factory BookmarkEntry({
    required _i8b34aib.BookmarkTargetKind kind,
    required int targetId,
    required DateTime bookmarkedAt,
    required bool available,
    DateTime? deleteAfter,
    _ixp6yiou.ListingCard? listing,
    _ibvzqxhp.ServiceCard? service,
  }) = _BookmarkEntryImpl;

  factory BookmarkEntry.fromJson(Map<String, dynamic> jsonSerialization) {
    return BookmarkEntry(
      kind: _i8b34aib.BookmarkTargetKind.fromJson(
        (jsonSerialization['kind'] as String),
      ),
      targetId: jsonSerialization['targetId'] as int,
      bookmarkedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['bookmarkedAt'],
      ),
      available: _is.BoolJsonExtension.fromJson(jsonSerialization['available']),
      deleteAfter: jsonSerialization['deleteAfter'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['deleteAfter'],
            ),
      listing: jsonSerialization['listing'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_ixp6yiou.ListingCard>(
              jsonSerialization['listing'],
            ),
      service: jsonSerialization['service'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_ibvzqxhp.ServiceCard>(
              jsonSerialization['service'],
            ),
    );
  }

  _i8b34aib.BookmarkTargetKind kind;

  int targetId;

  DateTime bookmarkedAt;

  bool available;

  DateTime? deleteAfter;

  _ixp6yiou.ListingCard? listing;

  _ibvzqxhp.ServiceCard? service;

  /// Returns a shallow copy of this [BookmarkEntry]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  BookmarkEntry copyWith({
    _i8b34aib.BookmarkTargetKind? kind,
    int? targetId,
    DateTime? bookmarkedAt,
    bool? available,
    DateTime? deleteAfter = const _is.$UndefinedDateTime(),
    _ixp6yiou.ListingCard? listing = const _UndefinedBookmarkEntry$listing(),
    _ibvzqxhp.ServiceCard? service = const _UndefinedBookmarkEntry$service(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'BookmarkEntry',
      'kind': kind.toJson(),
      'targetId': targetId,
      'bookmarkedAt': bookmarkedAt.toJson(),
      'available': available,
      if (deleteAfter != null) 'deleteAfter': deleteAfter?.toJson(),
      if (listing != null) 'listing': listing?.toJson(),
      if (service != null) 'service': service?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'BookmarkEntry',
      'kind': kind.toJson(),
      'targetId': targetId,
      'bookmarkedAt': bookmarkedAt.toJson(),
      'available': available,
      if (deleteAfter != null) 'deleteAfter': deleteAfter?.toJson(),
      if (listing != null) 'listing': listing?.toJsonForProtocol(),
      if (service != null) 'service': service?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _UndefinedBookmarkEntry$listing extends _is.UndefinedSentinel
    implements _ixp6yiou.ListingCard {
  const _UndefinedBookmarkEntry$listing();
}

class _UndefinedBookmarkEntry$service extends _is.UndefinedSentinel
    implements _ibvzqxhp.ServiceCard {
  const _UndefinedBookmarkEntry$service();
}

class _BookmarkEntryImpl extends BookmarkEntry {
  _BookmarkEntryImpl({
    required _i8b34aib.BookmarkTargetKind kind,
    required int targetId,
    required DateTime bookmarkedAt,
    required bool available,
    DateTime? deleteAfter,
    _ixp6yiou.ListingCard? listing,
    _ibvzqxhp.ServiceCard? service,
  }) : super._(
         kind: kind,
         targetId: targetId,
         bookmarkedAt: bookmarkedAt,
         available: available,
         deleteAfter: deleteAfter,
         listing: listing,
         service: service,
       );

  /// Returns a shallow copy of this [BookmarkEntry]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  BookmarkEntry copyWith({
    _i8b34aib.BookmarkTargetKind? kind,
    int? targetId,
    DateTime? bookmarkedAt,
    bool? available,
    DateTime? deleteAfter = const _is.$UndefinedDateTime(),
    _ixp6yiou.ListingCard? listing = const _UndefinedBookmarkEntry$listing(),
    _ibvzqxhp.ServiceCard? service = const _UndefinedBookmarkEntry$service(),
  }) {
    return BookmarkEntry(
      kind: kind ?? this.kind,
      targetId: targetId ?? this.targetId,
      bookmarkedAt: bookmarkedAt ?? this.bookmarkedAt,
      available: available ?? this.available,
      deleteAfter: deleteAfter is _is.UndefinedSentinel
          ? this.deleteAfter
          : deleteAfter,
      listing: listing is _is.UndefinedSentinel
          ? this.listing?.copyWith()
          : listing,
      service: service is _is.UndefinedSentinel
          ? this.service?.copyWith()
          : service,
    );
  }
}
