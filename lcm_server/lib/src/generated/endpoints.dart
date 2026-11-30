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
import 'package:lcm_server/src/generated/listings/listing_draft.dart'
    as _i950qowi;
import 'package:lcm_server/src/generated/listings/listing_sort.dart'
    as _ilml4fg6;
import 'package:lcm_server/src/generated/listings/sale_format.dart'
    as _ifgrvtfo;
import 'package:lcm_server/src/generated/messaging/conversation_context_kind.dart'
    as _itgp06ic;
import 'package:lcm_server/src/generated/notifications/notification_kind.dart'
    as _iayfgna3;
import 'package:serverpod/serverpod.dart' as _is;
import '../accounts/account_endpoint.dart' as _izzfgwyn;
import '../listings/listings_endpoint.dart' as _irrnqcdl;
import '../messaging/chat_endpoint.dart' as _i3s1ogsq;
import '../notifications/notifications_endpoint.dart' as _iv7z3d3n;
import '../operations/operations_endpoint.dart' as _i76b48cj;

class Endpoints extends _is.EndpointDispatch {
  @override
  void initializeEndpoints(_is.Server server) {
    initializeOwnEndpoints(server);
  }

  @override
  void initializeOwnEndpoints(_is.Server server) {
    var endpoints = <String, _is.Endpoint>{
      'account': _izzfgwyn.AccountEndpoint()
        ..initialize(
          server,
          'account',
          null,
        ),
      'listings': _irrnqcdl.ListingsEndpoint()
        ..initialize(
          server,
          'listings',
          null,
        ),
      'chat': _i3s1ogsq.ChatEndpoint()
        ..initialize(
          server,
          'chat',
          null,
        ),
      'notifications': _iv7z3d3n.NotificationsEndpoint()
        ..initialize(
          server,
          'notifications',
          null,
        ),
      'operations': _i76b48cj.OperationsEndpoint()
        ..initialize(
          server,
          'operations',
          null,
        ),
    };
    connectors['account'] = _is.EndpointConnector(
      name: 'account',
      endpoint: endpoints['account']!,
      methodConnectors: {
        'getMe': _is.MethodConnector(
          name: 'getMe',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['account'] as _izzfgwyn.AccountEndpoint)
                  .getMe(session),
        ),
        'completeOnboarding': _is.MethodConnector(
          name: 'completeOnboarding',
          params: {
            'major': _is.ParameterDescription(
              name: 'major',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'avatarPhotoId': _is.ParameterDescription(
              name: 'avatarPhotoId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['account'] as _izzfgwyn.AccountEndpoint)
                  .completeOnboarding(
                    session,
                    params['major'],
                    avatarPhotoId: params['avatarPhotoId'],
                  ),
        ),
        'updateMyProfile': _is.MethodConnector(
          name: 'updateMyProfile',
          params: {
            'major': _is.ParameterDescription(
              name: 'major',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'avatarPhotoId': _is.ParameterDescription(
              name: 'avatarPhotoId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'removeAvatar': _is.ParameterDescription(
              name: 'removeAvatar',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['account'] as _izzfgwyn.AccountEndpoint)
                  .updateMyProfile(
                    session,
                    major: params['major'],
                    avatarPhotoId: params['avatarPhotoId'],
                    removeAvatar: params['removeAvatar'],
                  ),
        ),
        'listMyPosts': _is.MethodConnector(
          name: 'listMyPosts',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['account'] as _izzfgwyn.AccountEndpoint)
                  .listMyPosts(session),
        ),
      },
    );
    connectors['listings'] = _is.EndpointConnector(
      name: 'listings',
      endpoint: endpoints['listings']!,
      methodConnectors: {
        'listCategories': _is.MethodConnector(
          name: 'listCategories',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['listings'] as _irrnqcdl.ListingsEndpoint)
                  .listCategories(session),
        ),
        'searchListings': _is.MethodConnector(
          name: 'searchListings',
          params: {
            'query': _is.ParameterDescription(
              name: 'query',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'categorySlugs': _is.ParameterDescription(
              name: 'categorySlugs',
              type: _is.getType<List<String>?>(),
              nullable: true,
            ),
            'minPriceCents': _is.ParameterDescription(
              name: 'minPriceCents',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'maxPriceCents': _is.ParameterDescription(
              name: 'maxPriceCents',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'saleFormat': _is.ParameterDescription(
              name: 'saleFormat',
              type: _is.getType<_ifgrvtfo.SaleFormat?>(),
              nullable: true,
            ),
            'sort': _is.ParameterDescription(
              name: 'sort',
              type: _is.getType<_ilml4fg6.ListingSort>(),
              nullable: false,
            ),
            'cursor': _is.ParameterDescription(
              name: 'cursor',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'pageSize': _is.ParameterDescription(
              name: 'pageSize',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['listings'] as _irrnqcdl.ListingsEndpoint)
                  .searchListings(
                    session,
                    query: params['query'],
                    categorySlugs: params['categorySlugs'],
                    minPriceCents: params['minPriceCents'],
                    maxPriceCents: params['maxPriceCents'],
                    saleFormat: params['saleFormat'],
                    sort: params['sort'],
                    cursor: params['cursor'],
                    pageSize: params['pageSize'],
                  ),
        ),
        'getListing': _is.MethodConnector(
          name: 'getListing',
          params: {
            'listingId': _is.ParameterDescription(
              name: 'listingId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['listings'] as _irrnqcdl.ListingsEndpoint)
                  .getListing(
                    session,
                    params['listingId'],
                  ),
        ),
        'createListing': _is.MethodConnector(
          name: 'createListing',
          params: {
            'draft': _is.ParameterDescription(
              name: 'draft',
              type: _is.getType<_i950qowi.ListingDraft>(),
              nullable: false,
            ),
            'requestId': _is.ParameterDescription(
              name: 'requestId',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['listings'] as _irrnqcdl.ListingsEndpoint)
                  .createListing(
                    session,
                    params['draft'],
                    params['requestId'],
                  ),
        ),
        'updateMyListing': _is.MethodConnector(
          name: 'updateMyListing',
          params: {
            'listingId': _is.ParameterDescription(
              name: 'listingId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'draft': _is.ParameterDescription(
              name: 'draft',
              type: _is.getType<_i950qowi.ListingDraft>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['listings'] as _irrnqcdl.ListingsEndpoint)
                  .updateMyListing(
                    session,
                    params['listingId'],
                    params['draft'],
                  ),
        ),
        'delistMyListing': _is.MethodConnector(
          name: 'delistMyListing',
          params: {
            'listingId': _is.ParameterDescription(
              name: 'listingId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['listings'] as _irrnqcdl.ListingsEndpoint)
                  .delistMyListing(
                    session,
                    params['listingId'],
                  ),
        ),
      },
    );
    connectors['chat'] = _is.EndpointConnector(
      name: 'chat',
      endpoint: endpoints['chat']!,
      methodConnectors: {
        'listMyConversations': _is.MethodConnector(
          name: 'listMyConversations',
          params: {
            'cursor': _is.ParameterDescription(
              name: 'cursor',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'pageSize': _is.ParameterDescription(
              name: 'pageSize',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['chat'] as _i3s1ogsq.ChatEndpoint)
                  .listMyConversations(
                    session,
                    cursor: params['cursor'],
                    pageSize: params['pageSize'],
                  ),
        ),
        'startConversation': _is.MethodConnector(
          name: 'startConversation',
          params: {
            'contextKind': _is.ParameterDescription(
              name: 'contextKind',
              type: _is.getType<_itgp06ic.ConversationContextKind>(),
              nullable: false,
            ),
            'contextId': _is.ParameterDescription(
              name: 'contextId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'text': _is.ParameterDescription(
              name: 'text',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'requestId': _is.ParameterDescription(
              name: 'requestId',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['chat'] as _i3s1ogsq.ChatEndpoint)
                  .startConversation(
                    session,
                    params['contextKind'],
                    params['contextId'],
                    params['text'],
                    params['requestId'],
                  ),
        ),
        'getMessages': _is.MethodConnector(
          name: 'getMessages',
          params: {
            'conversationId': _is.ParameterDescription(
              name: 'conversationId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'cursor': _is.ParameterDescription(
              name: 'cursor',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'afterMessageId': _is.ParameterDescription(
              name: 'afterMessageId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'pageSize': _is.ParameterDescription(
              name: 'pageSize',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['chat'] as _i3s1ogsq.ChatEndpoint).getMessages(
                    session,
                    params['conversationId'],
                    cursor: params['cursor'],
                    afterMessageId: params['afterMessageId'],
                    pageSize: params['pageSize'],
                  ),
        ),
        'sendMessage': _is.MethodConnector(
          name: 'sendMessage',
          params: {
            'conversationId': _is.ParameterDescription(
              name: 'conversationId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'text': _is.ParameterDescription(
              name: 'text',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'requestId': _is.ParameterDescription(
              name: 'requestId',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['chat'] as _i3s1ogsq.ChatEndpoint).sendMessage(
                    session,
                    params['conversationId'],
                    params['text'],
                    params['requestId'],
                  ),
        ),
        'markConversationRead': _is.MethodConnector(
          name: 'markConversationRead',
          params: {
            'conversationId': _is.ParameterDescription(
              name: 'conversationId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'lastReadMessageId': _is.ParameterDescription(
              name: 'lastReadMessageId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['chat'] as _i3s1ogsq.ChatEndpoint)
                  .markConversationRead(
                    session,
                    params['conversationId'],
                    params['lastReadMessageId'],
                  ),
        ),
        'pinConversation': _is.MethodConnector(
          name: 'pinConversation',
          params: {
            'conversationId': _is.ParameterDescription(
              name: 'conversationId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'pinned': _is.ParameterDescription(
              name: 'pinned',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['chat'] as _i3s1ogsq.ChatEndpoint).pinConversation(
                    session,
                    params['conversationId'],
                    params['pinned'],
                  ),
        ),
        'deleteMyConversation': _is.MethodConnector(
          name: 'deleteMyConversation',
          params: {
            'conversationId': _is.ParameterDescription(
              name: 'conversationId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['chat'] as _i3s1ogsq.ChatEndpoint)
                  .deleteMyConversation(
                    session,
                    params['conversationId'],
                  ),
        ),
        'watchConversation': _is.MethodStreamConnector(
          name: 'watchConversation',
          params: {
            'conversationId': _is.ParameterDescription(
              name: 'conversationId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          streamParams: {},
          returnType: _is.MethodStreamReturnType.streamType,
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
                Map<String, Stream> streamParams,
              ) => (endpoints['chat'] as _i3s1ogsq.ChatEndpoint)
                  .watchConversation(
                    session,
                    params['conversationId'],
                  ),
        ),
        'watchMyConversations': _is.MethodStreamConnector(
          name: 'watchMyConversations',
          params: {},
          streamParams: {},
          returnType: _is.MethodStreamReturnType.streamType,
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
                Map<String, Stream> streamParams,
              ) => (endpoints['chat'] as _i3s1ogsq.ChatEndpoint)
                  .watchMyConversations(session),
        ),
      },
    );
    connectors['notifications'] = _is.EndpointConnector(
      name: 'notifications',
      endpoint: endpoints['notifications']!,
      methodConnectors: {
        'listMyNotifications': _is.MethodConnector(
          name: 'listMyNotifications',
          params: {
            'cursor': _is.ParameterDescription(
              name: 'cursor',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'pageSize': _is.ParameterDescription(
              name: 'pageSize',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['notifications']
                          as _iv7z3d3n.NotificationsEndpoint)
                      .listMyNotifications(
                        session,
                        cursor: params['cursor'],
                        pageSize: params['pageSize'],
                      ),
        ),
        'markNotificationRead': _is.MethodConnector(
          name: 'markNotificationRead',
          params: {
            'notificationId': _is.ParameterDescription(
              name: 'notificationId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['notifications']
                          as _iv7z3d3n.NotificationsEndpoint)
                      .markNotificationRead(
                        session,
                        params['notificationId'],
                      ),
        ),
        'registerPushSubscription': _is.MethodConnector(
          name: 'registerPushSubscription',
          params: {
            'endpoint': _is.ParameterDescription(
              name: 'endpoint',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'p256dhKey': _is.ParameterDescription(
              name: 'p256dhKey',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'authKey': _is.ParameterDescription(
              name: 'authKey',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['notifications']
                          as _iv7z3d3n.NotificationsEndpoint)
                      .registerPushSubscription(
                        session,
                        params['endpoint'],
                        params['p256dhKey'],
                        params['authKey'],
                      ),
        ),
        'setNotificationSetting': _is.MethodConnector(
          name: 'setNotificationSetting',
          params: {
            'kind': _is.ParameterDescription(
              name: 'kind',
              type: _is.getType<_iayfgna3.NotificationKind>(),
              nullable: false,
            ),
            'pushEnabled': _is.ParameterDescription(
              name: 'pushEnabled',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['notifications']
                          as _iv7z3d3n.NotificationsEndpoint)
                      .setNotificationSetting(
                        session,
                        params['kind'],
                        params['pushEnabled'],
                      ),
        ),
      },
    );
    connectors['operations'] = _is.EndpointConnector(
      name: 'operations',
      endpoint: endpoints['operations']!,
      methodConnectors: {
        'getSystemStatus': _is.MethodConnector(
          name: 'getSystemStatus',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['operations'] as _i76b48cj.OperationsEndpoint)
                      .getSystemStatus(session),
        ),
      },
    );
  }
}
