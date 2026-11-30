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
import 'dart:async' as _ida;
import 'package:http/http.dart' as _i85jenna;
import 'package:lcm_client/src/protocol/accounts/account_result.dart'
    as _il17o14y;
import 'package:lcm_client/src/protocol/accounts/my_posts_result.dart'
    as _i3vqvzdu;
import 'package:lcm_client/src/protocol/listings/categories_result.dart'
    as _i26jkbnp;
import 'package:lcm_client/src/protocol/listings/create_listing_result.dart'
    as _ivixpn7j;
import 'package:lcm_client/src/protocol/listings/listing_draft.dart'
    as _i8vfbggz;
import 'package:lcm_client/src/protocol/listings/listing_result.dart'
    as _ig7wp2i5;
import 'package:lcm_client/src/protocol/listings/listing_search_result.dart'
    as _i30ix2kr;
import 'package:lcm_client/src/protocol/listings/listing_sort.dart'
    as _ira5y41c;
import 'package:lcm_client/src/protocol/listings/sale_format.dart' as _iwc1y6gy;
import 'package:lcm_client/src/protocol/messaging/conversation_context_kind.dart'
    as _i61uw1ng;
import 'package:lcm_client/src/protocol/messaging/conversation_event.dart'
    as _ipbqxh8z;
import 'package:lcm_client/src/protocol/messaging/conversation_list_result.dart'
    as _i8vbk988;
import 'package:lcm_client/src/protocol/messaging/message_view.dart'
    as _ie5mva2p;
import 'package:lcm_client/src/protocol/messaging/messages_result.dart'
    as _i1kayecd;
import 'package:lcm_client/src/protocol/messaging/send_message_result.dart'
    as _ilzmj8n5;
import 'package:lcm_client/src/protocol/messaging/start_conversation_result.dart'
    as _imicettj;
import 'package:lcm_client/src/protocol/notifications/notification_kind.dart'
    as _ibcqkenl;
import 'package:lcm_client/src/protocol/notifications/notification_list_result.dart'
    as _itkgz3gi;
import 'package:lcm_client/src/protocol/operations/system_status.dart'
    as _ibns4jf2;
import 'package:lcm_client/src/protocol/shared/action_result.dart' as _ifehwmhh;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'protocol.dart' as _il2as5qe;

/// {@category Endpoint}
class EndpointAccount extends _isc.EndpointRef {
  EndpointAccount(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'account';

  /// The caller's own profile. A new student's first call creates it (verified school email only).
  _ida.Future<_il17o14y.AccountResult> getMe() =>
      caller.callServerEndpoint<_il17o14y.AccountResult>(
        'account',
        'getMe',
        {},
      );

  /// The wizard's Done: saves the major and unlocks listing, bidding, claiming and chat (SDD 7.4).
  _ida.Future<_il17o14y.AccountResult> completeOnboarding(
    String major, {
    int? avatarPhotoId,
  }) => caller.callServerEndpoint<_il17o14y.AccountResult>(
    'account',
    'completeOnboarding',
    {
      'major': major,
      'avatarPhotoId': avatarPhotoId,
    },
  );

  /// Changes the major or the profile picture. Leaving a value out keeps it; removeAvatar returns to initials.
  _ida.Future<_il17o14y.AccountResult> updateMyProfile({
    String? major,
    int? avatarPhotoId,
    required bool removeAvatar,
  }) => caller.callServerEndpoint<_il17o14y.AccountResult>(
    'account',
    'updateMyProfile',
    {
      'major': major,
      'avatarPhotoId': avatarPhotoId,
      'removeAvatar': removeAvatar,
    },
  );

  /// The caller's own listings with their status, newest first (SDD 7.3, Owner management). Own services and
  /// Looking For posts join this answer when those modules are built.
  _ida.Future<_i3vqvzdu.MyPostsResult> listMyPosts() =>
      caller.callServerEndpoint<_i3vqvzdu.MyPostsResult>(
        'account',
        'listMyPosts',
        {},
      );
}

/// {@category Endpoint}
class EndpointListings extends _isc.EndpointRef {
  EndpointListings(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'listings';

  /// The shared taxonomy: every category with its slug, name, parent and order. The app names a category by
  /// its slug everywhere, so a rename never breaks a link.
  _ida.Future<_i26jkbnp.CategoriesResult> listCategories() =>
      caller.callServerEndpoint<_i26jkbnp.CategoriesResult>(
        'listings',
        'listCategories',
        {},
      );

  /// A page of available listings in the caller's college. With a query: ranked matches, titles above
  /// descriptions, and near-misses when fewer than five match. Without one: browsing, newest first.
  /// At most 60 searches a minute per student.
  _ida.Future<_i30ix2kr.ListingSearchResult> searchListings({
    String? query,
    List<String>? categorySlugs,
    int? minPriceCents,
    int? maxPriceCents,
    _iwc1y6gy.SaleFormat? saleFormat,
    required _ira5y41c.ListingSort sort,
    String? cursor,
    required int pageSize,
  }) => caller.callServerEndpoint<_i30ix2kr.ListingSearchResult>(
    'listings',
    'searchListings',
    {
      'query': query,
      'categorySlugs': categorySlugs,
      'minPriceCents': minPriceCents,
      'maxPriceCents': maxPriceCents,
      'saleFormat': saleFormat,
      'sort': sort,
      'cursor': cursor,
      'pageSize': pageSize,
    },
  );

  /// One listing in full. An unlisted listing answers unavailable = true, with no details unless the caller
  /// is its seller.
  _ida.Future<_ig7wp2i5.ListingResult> getListing(int listingId) =>
      caller.callServerEndpoint<_ig7wp2i5.ListingResult>(
        'listings',
        'getListing',
        {'listingId': listingId},
      );

  /// Posts a listing. Needs onboarding. A retry with the same request ID returns the first answer and saves
  /// nothing twice.
  _ida.Future<_ivixpn7j.CreateListingResult> createListing(
    _i8vfbggz.ListingDraft draft,
    String requestId,
  ) => caller.callServerEndpoint<_ivixpn7j.CreateListingResult>(
    'listings',
    'createListing',
    {
      'draft': draft,
      'requestId': requestId,
    },
  );

  /// Changes the caller's own listing. After an auction's first bid, its price rules and deadline are fixed.
  _ida.Future<_ig7wp2i5.ListingResult> updateMyListing(
    int listingId,
    _i8vfbggz.ListingDraft draft,
  ) => caller.callServerEndpoint<_ig7wp2i5.ListingResult>(
    'listings',
    'updateMyListing',
    {
      'listingId': listingId,
      'draft': draft,
    },
  );

  /// The Delete control: the listing turns unbrowsable now and is deleted 30 days later. Forbidden once an
  /// auction has an accepted bid.
  _ida.Future<_ifehwmhh.ActionResult> delistMyListing(int listingId) =>
      caller.callServerEndpoint<_ifehwmhh.ActionResult>(
        'listings',
        'delistMyListing',
        {'listingId': listingId},
      );
}

/// {@category Endpoint}
class EndpointChat extends _isc.EndpointRef {
  EndpointChat(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'chat';

  /// A page of the caller's Chats list, pinned first, with unread counts.
  _ida.Future<_i8vbk988.ConversationListResult> listMyConversations({
    String? cursor,
    required int pageSize,
  }) => caller.callServerEndpoint<_i8vbk988.ConversationListResult>(
    'chat',
    'listMyConversations',
    {
      'cursor': cursor,
      'pageSize': pageSize,
    },
  );

  /// Message Seller: starts, or reuses, the caller's conversation about a listing, service or post and saves
  /// the first message. Needs onboarding. At most 30 messages a minute. A retry with the same request ID
  /// returns the first answer.
  _ida.Future<_imicettj.StartConversationResult> startConversation(
    _i61uw1ng.ConversationContextKind contextKind,
    int contextId,
    String text,
    String requestId,
  ) => caller.callServerEndpoint<_imicettj.StartConversationResult>(
    'chat',
    'startConversation',
    {
      'contextKind': contextKind,
      'contextId': contextId,
      'text': text,
      'requestId': requestId,
    },
  );

  /// A page of one conversation's messages, oldest first. No cursor: the newest page. afterMessageId: the
  /// messages newer than that one, for catching up after a dropped connection.
  _ida.Future<_i1kayecd.MessagesResult> getMessages(
    int conversationId, {
    String? cursor,
    int? afterMessageId,
    required int pageSize,
  }) => caller.callServerEndpoint<_i1kayecd.MessagesResult>(
    'chat',
    'getMessages',
    {
      'conversationId': conversationId,
      'cursor': cursor,
      'afterMessageId': afterMessageId,
      'pageSize': pageSize,
    },
  );

  /// Sends a message in a conversation the caller takes part in. Needs onboarding. At most 30 messages a
  /// minute. A retry with the same request ID returns the first answer.
  _ida.Future<_ilzmj8n5.SendMessageResult> sendMessage(
    int conversationId,
    String text,
    String requestId,
  ) => caller.callServerEndpoint<_ilzmj8n5.SendMessageResult>(
    'chat',
    'sendMessage',
    {
      'conversationId': conversationId,
      'text': text,
      'requestId': requestId,
    },
  );

  /// Tells LCM how far the caller has read, which lowers the unread count and clears the matching alerts.
  _ida.Future<_ifehwmhh.ActionResult> markConversationRead(
    int conversationId,
    int lastReadMessageId,
  ) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'chat',
    'markConversationRead',
    {
      'conversationId': conversationId,
      'lastReadMessageId': lastReadMessageId,
    },
  );

  /// The live stream of one conversation: an event for each message once it is saved, for both participants.
  /// A stream is for speed, not storage: after a dropped connection the app calls getMessages with the last
  /// message ID it holds, and ignores a message ID it already shows.
  _ida.Stream<_ie5mva2p.MessageView> watchConversation(int conversationId) =>
      caller.callStreamingServerEndpoint<
        _ida.Stream<_ie5mva2p.MessageView>,
        _ie5mva2p.MessageView
      >(
        'chat',
        'watchConversation',
        {'conversationId': conversationId},
        {},
      );

  /// The live stream behind the Chats list: an event for each saved message in any of the caller's
  /// conversations, including a brand-new conversation someone else just started with them.
  _ida.Stream<_ipbqxh8z.ConversationEvent> watchMyConversations() =>
      caller.callStreamingServerEndpoint<
        _ida.Stream<_ipbqxh8z.ConversationEvent>,
        _ipbqxh8z.ConversationEvent
      >(
        'chat',
        'watchMyConversations',
        {},
        {},
      );

  /// Pins a conversation to the top of the caller's Chats list, or unpins it.
  _ida.Future<_ifehwmhh.ActionResult> pinConversation(
    int conversationId,
    bool pinned,
  ) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'chat',
    'pinConversation',
    {
      'conversationId': conversationId,
      'pinned': pinned,
    },
  );

  /// Delete-for-me: hides the conversation's messages so far from the caller only.
  _ida.Future<_ifehwmhh.ActionResult> deleteMyConversation(
    int conversationId,
  ) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'chat',
    'deleteMyConversation',
    {'conversationId': conversationId},
  );
}

/// {@category Endpoint}
class EndpointNotifications extends _isc.EndpointRef {
  EndpointNotifications(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'notifications';

  /// A page of the caller's notifications, newest first, with the unread count for the bell.
  _ida.Future<_itkgz3gi.NotificationListResult> listMyNotifications({
    String? cursor,
    required int pageSize,
  }) => caller.callServerEndpoint<_itkgz3gi.NotificationListResult>(
    'notifications',
    'listMyNotifications',
    {
      'cursor': cursor,
      'pageSize': pageSize,
    },
  );

  /// Marks one of the caller's notifications as read.
  _ida.Future<_ifehwmhh.ActionResult> markNotificationRead(
    int notificationId,
  ) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'notifications',
    'markNotificationRead',
    {'notificationId': notificationId},
  );

  /// Stores the Web Push subscription the browser handed the app when the student allowed alerts: the push
  /// service's address for this one browser and its two encryption keys (SDD 6.5, Web Push).
  _ida.Future<_ifehwmhh.ActionResult> registerPushSubscription(
    String endpoint,
    String p256dhKey,
    String authKey,
  ) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'notifications',
    'registerPushSubscription',
    {
      'endpoint': endpoint,
      'p256dhKey': p256dhKey,
      'authKey': authKey,
    },
  );

  /// Turns push on or off for one kind of notification. The in-app notification is saved either way.
  _ida.Future<_ifehwmhh.ActionResult> setNotificationSetting(
    _ibcqkenl.NotificationKind kind,
    bool pushEnabled,
  ) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'notifications',
    'setNotificationSetting',
    {
      'kind': kind,
      'pushEnabled': pushEnabled,
    },
  );
}

/// {@category Endpoint}
class EndpointOperations extends _isc.EndpointRef {
  EndpointOperations(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'operations';

  /// Whether the API answered (it did, or this reply would not exist) and whether it can reach its database.
  /// The database check is one trivial query with a three-second limit.
  _ida.Future<_ibns4jf2.SystemStatus> getSystemStatus() =>
      caller.callServerEndpoint<_ibns4jf2.SystemStatus>(
        'operations',
        'getSystemStatus',
        {},
      );
}

class Client extends _isc.ServerpodClientShared {
  Client(
    String host, {
    dynamic securityContext,
    Duration? streamingConnectionTimeout,
    Duration? connectionTimeout,
    Function(
      _isc.MethodCallContext,
      Object,
      StackTrace,
    )?
    onFailedCall,
    Function(_isc.MethodCallContext)? onSucceededCall,
    bool? disconnectStreamsOnLostInternetConnection,
    _i85jenna.Client? httpClientOverride,
  }) : super(
         host,
         _il2as5qe.Protocol(),
         securityContext: securityContext,
         streamingConnectionTimeout: streamingConnectionTimeout,
         connectionTimeout: connectionTimeout,
         onFailedCall: onFailedCall,
         onSucceededCall: onSucceededCall,
         disconnectStreamsOnLostInternetConnection:
             disconnectStreamsOnLostInternetConnection,
         httpClientOverride: httpClientOverride,
       ) {
    account = EndpointAccount(this);
    listings = EndpointListings(this);
    chat = EndpointChat(this);
    notifications = EndpointNotifications(this);
    operations = EndpointOperations(this);
  }

  late final EndpointAccount account;

  late final EndpointListings listings;

  late final EndpointChat chat;

  late final EndpointNotifications notifications;

  late final EndpointOperations operations;

  @override
  Map<String, _isc.EndpointRef> get endpointRefLookup => {
    'account': account,
    'listings': listings,
    'chat': chat,
    'notifications': notifications,
    'operations': operations,
  };

  @override
  Map<String, _isc.ModuleEndpointCaller> get moduleLookup => {};
}
