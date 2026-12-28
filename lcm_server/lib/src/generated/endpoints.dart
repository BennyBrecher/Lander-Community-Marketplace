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
import 'package:lcm_server/src/generated/accounts/student_role.dart'
    as _irhgcg8e;
import 'package:lcm_server/src/generated/bookmarks/bookmark_target_kind.dart'
    as _ism17ql2;
import 'package:lcm_server/src/generated/businesses/answer_choice.dart'
    as _i9tfirfw;
import 'package:lcm_server/src/generated/businesses/answer_target_kind.dart'
    as _ifsxox4v;
import 'package:lcm_server/src/generated/businesses/looking_for_status.dart'
    as _ijvceb73;
import 'package:lcm_server/src/generated/businesses/request_draft.dart'
    as _ibsujr6f;
import 'package:lcm_server/src/generated/businesses/service_draft.dart'
    as _im2ttwur;
import 'package:lcm_server/src/generated/businesses/service_status.dart'
    as _icbohq8i;
import 'package:lcm_server/src/generated/listings/category_kind.dart'
    as _izly8xon;
import 'package:lcm_server/src/generated/listings/listing_draft.dart'
    as _i950qowi;
import 'package:lcm_server/src/generated/listings/listing_sale_outcome.dart'
    as _ig8cjt8p;
import 'package:lcm_server/src/generated/listings/listing_sort.dart'
    as _ilml4fg6;
import 'package:lcm_server/src/generated/listings/listing_status.dart'
    as _ifv106y1;
import 'package:lcm_server/src/generated/listings/sale_format.dart'
    as _ifgrvtfo;
import 'package:lcm_server/src/generated/meals/meal_type.dart' as _idit98o6;
import 'package:lcm_server/src/generated/messaging/conversation_context_kind.dart'
    as _itgp06ic;
import 'package:lcm_server/src/generated/notifications/notification_kind.dart'
    as _iayfgna3;
import 'package:lcm_server/src/generated/ratings/rating_filter.dart'
    as _i5icaimb;
import 'package:serverpod/serverpod.dart' as _is;
import '../accounts/account_endpoint.dart' as _izzfgwyn;
import '../admin/admin_endpoint.dart' as _ido5l6pj;
import '../bookmarks/bookmarks_endpoint.dart' as _ip7k7pi1;
import '../businesses/business_endpoint.dart' as _i3pxfdhi;
import '../businesses/looking_for_endpoint.dart' as _i29a9cjc;
import '../listings/auction_endpoint.dart' as _idrv6jur;
import '../listings/listings_endpoint.dart' as _irrnqcdl;
import '../meals/meals_endpoint.dart' as _in1xbgu4;
import '../messaging/chat_endpoint.dart' as _i3s1ogsq;
import '../notifications/notifications_endpoint.dart' as _iv7z3d3n;
import '../operations/operations_endpoint.dart' as _i76b48cj;
import '../ratings/ratings_endpoint.dart' as _iqlvx3y7;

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
      'admin': _ido5l6pj.AdminEndpoint()
        ..initialize(
          server,
          'admin',
          null,
        ),
      'bookmarks': _ip7k7pi1.BookmarksEndpoint()
        ..initialize(
          server,
          'bookmarks',
          null,
        ),
      'business': _i3pxfdhi.BusinessEndpoint()
        ..initialize(
          server,
          'business',
          null,
        ),
      'lookingFor': _i29a9cjc.LookingForEndpoint()
        ..initialize(
          server,
          'lookingFor',
          null,
        ),
      'auction': _idrv6jur.AuctionEndpoint()
        ..initialize(
          server,
          'auction',
          null,
        ),
      'listings': _irrnqcdl.ListingsEndpoint()
        ..initialize(
          server,
          'listings',
          null,
        ),
      'meals': _in1xbgu4.MealsEndpoint()
        ..initialize(
          server,
          'meals',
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
      'ratings': _iqlvx3y7.RatingsEndpoint()
        ..initialize(
          server,
          'ratings',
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
        'listMajors': _is.MethodConnector(
          name: 'listMajors',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['account'] as _izzfgwyn.AccountEndpoint)
                  .listMajors(session),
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
    connectors['admin'] = _is.EndpointConnector(
      name: 'admin',
      endpoint: endpoints['admin']!,
      methodConnectors: {
        'getAccess': _is.MethodConnector(
          name: 'getAccess',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .getAccess(session),
        ),
        'getCloudOverview': _is.MethodConnector(
          name: 'getCloudOverview',
          params: {
            'refresh': _is.ParameterDescription(
              name: 'refresh',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .getCloudOverview(
                    session,
                    refresh: params['refresh'],
                  ),
        ),
        'stopDatabase': _is.MethodConnector(
          name: 'stopDatabase',
          params: {
            'confirm': _is.ParameterDescription(
              name: 'confirm',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).stopDatabase(
                    session,
                    params['confirm'],
                  ),
        ),
        'snapshotDatabase': _is.MethodConnector(
          name: 'snapshotDatabase',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .snapshotDatabase(session),
        ),
        'addTesterEmail': _is.MethodConnector(
          name: 'addTesterEmail',
          params: {
            'address': _is.ParameterDescription(
              name: 'address',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .addTesterEmail(
                    session,
                    params['address'],
                  ),
        ),
        'getMonthCost': _is.MethodConnector(
          name: 'getMonthCost',
          params: {
            'refresh': _is.ParameterDescription(
              name: 'refresh',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).getMonthCost(
                    session,
                    refresh: params['refresh'],
                  ),
        ),
        'getHealth': _is.MethodConnector(
          name: 'getHealth',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .getHealth(session),
        ),
        'listColleges': _is.MethodConnector(
          name: 'listColleges',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .listColleges(session),
        ),
        'addCollege': _is.MethodConnector(
          name: 'addCollege',
          params: {
            'name': _is.ParameterDescription(
              name: 'name',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'shortName': _is.ParameterDescription(
              name: 'shortName',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'emailDomains': _is.ParameterDescription(
              name: 'emailDomains',
              type: _is.getType<List<String>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).addCollege(
                    session,
                    params['name'],
                    params['shortName'],
                    params['emailDomains'],
                  ),
        ),
        'getCollegeSummary': _is.MethodConnector(
          name: 'getCollegeSummary',
          params: {
            'collegeId': _is.ParameterDescription(
              name: 'collegeId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .getCollegeSummary(
                    session,
                    collegeId: params['collegeId'],
                  ),
        ),
        'getLifetimeActivity': _is.MethodConnector(
          name: 'getLifetimeActivity',
          params: {
            'collegeId': _is.ParameterDescription(
              name: 'collegeId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .getLifetimeActivity(
                    session,
                    collegeId: params['collegeId'],
                  ),
        ),
        'resetLifetimeActivity': _is.MethodConnector(
          name: 'resetLifetimeActivity',
          params: {
            'confirm': _is.ParameterDescription(
              name: 'confirm',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .resetLifetimeActivity(
                    session,
                    params['confirm'],
                  ),
        ),
        'findStudents': _is.MethodConnector(
          name: 'findStudents',
          params: {
            'query': _is.ParameterDescription(
              name: 'query',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'collegeId': _is.ParameterDescription(
              name: 'collegeId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).findStudents(
                    session,
                    query: params['query'],
                    collegeId: params['collegeId'],
                  ),
        ),
        'setStudentRole': _is.MethodConnector(
          name: 'setStudentRole',
          params: {
            'studentId': _is.ParameterDescription(
              name: 'studentId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'role': _is.ParameterDescription(
              name: 'role',
              type: _is.getType<_irhgcg8e.StudentRole>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .setStudentRole(
                    session,
                    params['studentId'],
                    params['role'],
                  ),
        ),
        'setStudentClosed': _is.MethodConnector(
          name: 'setStudentClosed',
          params: {
            'studentId': _is.ParameterDescription(
              name: 'studentId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'closed': _is.ParameterDescription(
              name: 'closed',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .setStudentClosed(
                    session,
                    params['studentId'],
                    params['closed'],
                  ),
        ),
        'previewDeleteStudent': _is.MethodConnector(
          name: 'previewDeleteStudent',
          params: {
            'studentId': _is.ParameterDescription(
              name: 'studentId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .previewDeleteStudent(
                    session,
                    params['studentId'],
                  ),
        ),
        'deleteStudent': _is.MethodConnector(
          name: 'deleteStudent',
          params: {
            'studentId': _is.ParameterDescription(
              name: 'studentId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'confirm': _is.ParameterDescription(
              name: 'confirm',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).deleteStudent(
                    session,
                    params['studentId'],
                    params['confirm'],
                  ),
        ),
        'findListings': _is.MethodConnector(
          name: 'findListings',
          params: {
            'query': _is.ParameterDescription(
              name: 'query',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'collegeId': _is.ParameterDescription(
              name: 'collegeId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'status': _is.ParameterDescription(
              name: 'status',
              type: _is.getType<_ifv106y1.ListingStatus?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).findListings(
                    session,
                    query: params['query'],
                    collegeId: params['collegeId'],
                    status: params['status'],
                  ),
        ),
        'setListingListed': _is.MethodConnector(
          name: 'setListingListed',
          params: {
            'listingId': _is.ParameterDescription(
              name: 'listingId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'listed': _is.ParameterDescription(
              name: 'listed',
              type: _is.getType<bool>(),
              nullable: false,
            ),
            'reason': _is.ParameterDescription(
              name: 'reason',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .setListingListed(
                    session,
                    params['listingId'],
                    params['listed'],
                    reason: params['reason'],
                  ),
        ),
        'cancelAuction': _is.MethodConnector(
          name: 'cancelAuction',
          params: {
            'listingId': _is.ParameterDescription(
              name: 'listingId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'reason': _is.ParameterDescription(
              name: 'reason',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'sellerReadsReason': _is.ParameterDescription(
              name: 'sellerReadsReason',
              type: _is.getType<bool?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).cancelAuction(
                    session,
                    params['listingId'],
                    params['reason'],
                    sellerReadsReason: params['sellerReadsReason'],
                  ),
        ),
        'previewDeleteListing': _is.MethodConnector(
          name: 'previewDeleteListing',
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
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .previewDeleteListing(
                    session,
                    params['listingId'],
                  ),
        ),
        'deleteListing': _is.MethodConnector(
          name: 'deleteListing',
          params: {
            'listingId': _is.ParameterDescription(
              name: 'listingId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'confirm': _is.ParameterDescription(
              name: 'confirm',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'reason': _is.ParameterDescription(
              name: 'reason',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).deleteListing(
                    session,
                    params['listingId'],
                    params['confirm'],
                    reason: params['reason'],
                  ),
        ),
        'findServices': _is.MethodConnector(
          name: 'findServices',
          params: {
            'query': _is.ParameterDescription(
              name: 'query',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'collegeId': _is.ParameterDescription(
              name: 'collegeId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'status': _is.ParameterDescription(
              name: 'status',
              type: _is.getType<_icbohq8i.ServiceStatus?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).findServices(
                    session,
                    query: params['query'],
                    collegeId: params['collegeId'],
                    status: params['status'],
                  ),
        ),
        'setServiceListed': _is.MethodConnector(
          name: 'setServiceListed',
          params: {
            'serviceId': _is.ParameterDescription(
              name: 'serviceId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'listed': _is.ParameterDescription(
              name: 'listed',
              type: _is.getType<bool>(),
              nullable: false,
            ),
            'reason': _is.ParameterDescription(
              name: 'reason',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .setServiceListed(
                    session,
                    params['serviceId'],
                    params['listed'],
                    reason: params['reason'],
                  ),
        ),
        'previewDeleteService': _is.MethodConnector(
          name: 'previewDeleteService',
          params: {
            'serviceId': _is.ParameterDescription(
              name: 'serviceId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .previewDeleteService(
                    session,
                    params['serviceId'],
                  ),
        ),
        'deleteService': _is.MethodConnector(
          name: 'deleteService',
          params: {
            'serviceId': _is.ParameterDescription(
              name: 'serviceId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'confirm': _is.ParameterDescription(
              name: 'confirm',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'reason': _is.ParameterDescription(
              name: 'reason',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).deleteService(
                    session,
                    params['serviceId'],
                    params['confirm'],
                    reason: params['reason'],
                  ),
        ),
        'findRequests': _is.MethodConnector(
          name: 'findRequests',
          params: {
            'query': _is.ParameterDescription(
              name: 'query',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'collegeId': _is.ParameterDescription(
              name: 'collegeId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'status': _is.ParameterDescription(
              name: 'status',
              type: _is.getType<_ijvceb73.LookingForStatus?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).findRequests(
                    session,
                    query: params['query'],
                    collegeId: params['collegeId'],
                    status: params['status'],
                  ),
        ),
        'closeRequest': _is.MethodConnector(
          name: 'closeRequest',
          params: {
            'requestId': _is.ParameterDescription(
              name: 'requestId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'reason': _is.ParameterDescription(
              name: 'reason',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).closeRequest(
                    session,
                    params['requestId'],
                    reason: params['reason'],
                  ),
        ),
        'previewDeleteRequest': _is.MethodConnector(
          name: 'previewDeleteRequest',
          params: {
            'requestId': _is.ParameterDescription(
              name: 'requestId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .previewDeleteRequest(
                    session,
                    params['requestId'],
                  ),
        ),
        'deleteRequest': _is.MethodConnector(
          name: 'deleteRequest',
          params: {
            'requestId': _is.ParameterDescription(
              name: 'requestId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'confirm': _is.ParameterDescription(
              name: 'confirm',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'reason': _is.ParameterDescription(
              name: 'reason',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).deleteRequest(
                    session,
                    params['requestId'],
                    params['confirm'],
                    reason: params['reason'],
                  ),
        ),
        'listReviewQueue': _is.MethodConnector(
          name: 'listReviewQueue',
          params: {
            'collegeId': _is.ParameterDescription(
              name: 'collegeId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .listReviewQueue(
                    session,
                    collegeId: params['collegeId'],
                  ),
        ),
        'decideService': _is.MethodConnector(
          name: 'decideService',
          params: {
            'serviceId': _is.ParameterDescription(
              name: 'serviceId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'approve': _is.ParameterDescription(
              name: 'approve',
              type: _is.getType<bool>(),
              nullable: false,
            ),
            'reason': _is.ParameterDescription(
              name: 'reason',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).decideService(
                    session,
                    params['serviceId'],
                    params['approve'],
                    reason: params['reason'],
                  ),
        ),
        'findRatings': _is.MethodConnector(
          name: 'findRatings',
          params: {
            'collegeId': _is.ParameterDescription(
              name: 'collegeId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'filter': _is.ParameterDescription(
              name: 'filter',
              type: _is.getType<_i5icaimb.RatingFilter?>(),
              nullable: true,
            ),
            'offset': _is.ParameterDescription(
              name: 'offset',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).findRatings(
                    session,
                    collegeId: params['collegeId'],
                    filter: params['filter'],
                    offset: params['offset'],
                  ),
        ),
        'removeRating': _is.MethodConnector(
          name: 'removeRating',
          params: {
            'ratingId': _is.ParameterDescription(
              name: 'ratingId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'reason': _is.ParameterDescription(
              name: 'reason',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).removeRating(
                    session,
                    params['ratingId'],
                    params['reason'],
                  ),
        ),
        'restoreRating': _is.MethodConnector(
          name: 'restoreRating',
          params: {
            'ratingId': _is.ParameterDescription(
              name: 'ratingId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).restoreRating(
                    session,
                    params['ratingId'],
                  ),
        ),
        'keepRating': _is.MethodConnector(
          name: 'keepRating',
          params: {
            'ratingId': _is.ParameterDescription(
              name: 'ratingId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).keepRating(
                    session,
                    params['ratingId'],
                  ),
        ),
        'listLogins': _is.MethodConnector(
          name: 'listLogins',
          params: {
            'query': _is.ParameterDescription(
              name: 'query',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).listLogins(
                    session,
                    query: params['query'],
                  ),
        ),
        'deleteLogin': _is.MethodConnector(
          name: 'deleteLogin',
          params: {
            'keycloakUserId': _is.ParameterDescription(
              name: 'keycloakUserId',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).deleteLogin(
                    session,
                    params['keycloakUserId'],
                  ),
        ),
        'resendVerification': _is.MethodConnector(
          name: 'resendVerification',
          params: {
            'keycloakUserId': _is.ParameterDescription(
              name: 'keycloakUserId',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .resendVerification(
                    session,
                    params['keycloakUserId'],
                  ),
        ),
        'inviteStaff': _is.MethodConnector(
          name: 'inviteStaff',
          params: {
            'collegeId': _is.ParameterDescription(
              name: 'collegeId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'name': _is.ParameterDescription(
              name: 'name',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'email': _is.ParameterDescription(
              name: 'email',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).inviteStaff(
                    session,
                    params['collegeId'],
                    params['name'],
                    params['email'],
                  ),
        ),
        'listStaffInvites': _is.MethodConnector(
          name: 'listStaffInvites',
          params: {
            'collegeId': _is.ParameterDescription(
              name: 'collegeId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .listStaffInvites(
                    session,
                    collegeId: params['collegeId'],
                  ),
        ),
        'resendStaffInvite': _is.MethodConnector(
          name: 'resendStaffInvite',
          params: {
            'inviteId': _is.ParameterDescription(
              name: 'inviteId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .resendStaffInvite(
                    session,
                    params['inviteId'],
                  ),
        ),
        'withdrawStaffInvite': _is.MethodConnector(
          name: 'withdrawStaffInvite',
          params: {
            'inviteId': _is.ParameterDescription(
              name: 'inviteId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .withdrawStaffInvite(
                    session,
                    params['inviteId'],
                  ),
        ),
        'getDemoStatus': _is.MethodConnector(
          name: 'getDemoStatus',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .getDemoStatus(session),
        ),
        'populateDemo': _is.MethodConnector(
          name: 'populateDemo',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .populateDemo(session),
        ),
        'clearDemo': _is.MethodConnector(
          name: 'clearDemo',
          params: {
            'confirm': _is.ParameterDescription(
              name: 'confirm',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).clearDemo(
                    session,
                    params['confirm'],
                  ),
        ),
        'setViewingCollege': _is.MethodConnector(
          name: 'setViewingCollege',
          params: {
            'collegeId': _is.ParameterDescription(
              name: 'collegeId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .setViewingCollege(
                    session,
                    params['collegeId'],
                  ),
        ),
        'listCategoriesAdmin': _is.MethodConnector(
          name: 'listCategoriesAdmin',
          params: {
            'kind': _is.ParameterDescription(
              name: 'kind',
              type: _is.getType<_izly8xon.CategoryKind?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .listCategoriesAdmin(
                    session,
                    kind: params['kind'],
                  ),
        ),
        'addCategory': _is.MethodConnector(
          name: 'addCategory',
          params: {
            'kind': _is.ParameterDescription(
              name: 'kind',
              type: _is.getType<_izly8xon.CategoryKind>(),
              nullable: false,
            ),
            'parentId': _is.ParameterDescription(
              name: 'parentId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'name': _is.ParameterDescription(
              name: 'name',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'freeOnly': _is.ParameterDescription(
              name: 'freeOnly',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).addCategory(
                    session,
                    params['kind'],
                    params['parentId'],
                    params['name'],
                    params['freeOnly'],
                  ),
        ),
        'updateCategory': _is.MethodConnector(
          name: 'updateCategory',
          params: {
            'id': _is.ParameterDescription(
              name: 'id',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'name': _is.ParameterDescription(
              name: 'name',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'freeOnly': _is.ParameterDescription(
              name: 'freeOnly',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .updateCategory(
                    session,
                    params['id'],
                    params['name'],
                    params['freeOnly'],
                  ),
        ),
        'reorderCategories': _is.MethodConnector(
          name: 'reorderCategories',
          params: {
            'kind': _is.ParameterDescription(
              name: 'kind',
              type: _is.getType<_izly8xon.CategoryKind>(),
              nullable: false,
            ),
            'parentId': _is.ParameterDescription(
              name: 'parentId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'orderedIds': _is.ParameterDescription(
              name: 'orderedIds',
              type: _is.getType<List<int>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .reorderCategories(
                    session,
                    params['kind'],
                    params['parentId'],
                    params['orderedIds'],
                  ),
        ),
        'setCategoryRetired': _is.MethodConnector(
          name: 'setCategoryRetired',
          params: {
            'id': _is.ParameterDescription(
              name: 'id',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'retired': _is.ParameterDescription(
              name: 'retired',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .setCategoryRetired(
                    session,
                    params['id'],
                    params['retired'],
                  ),
        ),
        'listMajorsAdmin': _is.MethodConnector(
          name: 'listMajorsAdmin',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .listMajorsAdmin(session),
        ),
        'addMajor': _is.MethodConnector(
          name: 'addMajor',
          params: {
            'name': _is.ParameterDescription(
              name: 'name',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).addMajor(
                    session,
                    params['name'],
                  ),
        ),
        'updateMajor': _is.MethodConnector(
          name: 'updateMajor',
          params: {
            'id': _is.ParameterDescription(
              name: 'id',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'name': _is.ParameterDescription(
              name: 'name',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).updateMajor(
                    session,
                    params['id'],
                    params['name'],
                  ),
        ),
        'reorderMajors': _is.MethodConnector(
          name: 'reorderMajors',
          params: {
            'ids': _is.ParameterDescription(
              name: 'ids',
              type: _is.getType<List<int>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).reorderMajors(
                    session,
                    params['ids'],
                  ),
        ),
        'setMajorRetired': _is.MethodConnector(
          name: 'setMajorRetired',
          params: {
            'id': _is.ParameterDescription(
              name: 'id',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'retired': _is.ParameterDescription(
              name: 'retired',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .setMajorRetired(
                    session,
                    params['id'],
                    params['retired'],
                  ),
        ),
        'mergeMajor': _is.MethodConnector(
          name: 'mergeMajor',
          params: {
            'fromId': _is.ParameterDescription(
              name: 'fromId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'intoId': _is.ParameterDescription(
              name: 'intoId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).mergeMajor(
                    session,
                    params['fromId'],
                    params['intoId'],
                  ),
        ),
        'listMealDishes': _is.MethodConnector(
          name: 'listMealDishes',
          params: {
            'collegeId': _is.ParameterDescription(
              name: 'collegeId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .listMealDishes(
                    session,
                    params['collegeId'],
                  ),
        ),
        'addMealDish': _is.MethodConnector(
          name: 'addMealDish',
          params: {
            'collegeId': _is.ParameterDescription(
              name: 'collegeId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'type': _is.ParameterDescription(
              name: 'type',
              type: _is.getType<_idit98o6.MealType>(),
              nullable: false,
            ),
            'name': _is.ParameterDescription(
              name: 'name',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'weekdays': _is.ParameterDescription(
              name: 'weekdays',
              type: _is.getType<List<int>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).addMealDish(
                    session,
                    params['collegeId'],
                    params['type'],
                    params['name'],
                    params['weekdays'],
                  ),
        ),
        'updateMealDish': _is.MethodConnector(
          name: 'updateMealDish',
          params: {
            'dishId': _is.ParameterDescription(
              name: 'dishId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'name': _is.ParameterDescription(
              name: 'name',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'weekdays': _is.ParameterDescription(
              name: 'weekdays',
              type: _is.getType<List<int>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .updateMealDish(
                    session,
                    params['dishId'],
                    params['name'],
                    params['weekdays'],
                  ),
        ),
        'setMealDishActive': _is.MethodConnector(
          name: 'setMealDishActive',
          params: {
            'dishId': _is.ParameterDescription(
              name: 'dishId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'active': _is.ParameterDescription(
              name: 'active',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .setMealDishActive(
                    session,
                    params['dishId'],
                    params['active'],
                  ),
        ),
        'reorderMealDishes': _is.MethodConnector(
          name: 'reorderMealDishes',
          params: {
            'collegeId': _is.ParameterDescription(
              name: 'collegeId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'type': _is.ParameterDescription(
              name: 'type',
              type: _is.getType<_idit98o6.MealType>(),
              nullable: false,
            ),
            'orderedIds': _is.ParameterDescription(
              name: 'orderedIds',
              type: _is.getType<List<int>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .reorderMealDishes(
                    session,
                    params['collegeId'],
                    params['type'],
                    params['orderedIds'],
                  ),
        ),
        'getMatchingStatus': _is.MethodConnector(
          name: 'getMatchingStatus',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .getMatchingStatus(session),
        ),
        'runMatchingFill': _is.MethodConnector(
          name: 'runMatchingFill',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .runMatchingFill(session),
        ),
        'listSettings': _is.MethodConnector(
          name: 'listSettings',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['admin'] as _ido5l6pj.AdminEndpoint)
                  .listSettings(session),
        ),
        'setSetting': _is.MethodConnector(
          name: 'setSetting',
          params: {
            'key': _is.ParameterDescription(
              name: 'key',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'value': _is.ParameterDescription(
              name: 'value',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).setSetting(
                    session,
                    params['key'],
                    params['value'],
                  ),
        ),
        'resetSetting': _is.MethodConnector(
          name: 'resetSetting',
          params: {
            'key': _is.ParameterDescription(
              name: 'key',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).resetSetting(
                    session,
                    params['key'],
                  ),
        ),
        'listAuditLog': _is.MethodConnector(
          name: 'listAuditLog',
          params: {
            'beforeId': _is.ParameterDescription(
              name: 'beforeId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['admin'] as _ido5l6pj.AdminEndpoint).listAuditLog(
                    session,
                    beforeId: params['beforeId'],
                  ),
        ),
      },
    );
    connectors['bookmarks'] = _is.EndpointConnector(
      name: 'bookmarks',
      endpoint: endpoints['bookmarks']!,
      methodConnectors: {
        'setBookmark': _is.MethodConnector(
          name: 'setBookmark',
          params: {
            'kind': _is.ParameterDescription(
              name: 'kind',
              type: _is.getType<_ism17ql2.BookmarkTargetKind>(),
              nullable: false,
            ),
            'targetId': _is.ParameterDescription(
              name: 'targetId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'on': _is.ParameterDescription(
              name: 'on',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['bookmarks'] as _ip7k7pi1.BookmarksEndpoint)
                  .setBookmark(
                    session,
                    params['kind'],
                    params['targetId'],
                    params['on'],
                  ),
        ),
        'getMyBookmarkIds': _is.MethodConnector(
          name: 'getMyBookmarkIds',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['bookmarks'] as _ip7k7pi1.BookmarksEndpoint)
                  .getMyBookmarkIds(session),
        ),
        'listMyBookmarks': _is.MethodConnector(
          name: 'listMyBookmarks',
          params: {
            'kind': _is.ParameterDescription(
              name: 'kind',
              type: _is.getType<_ism17ql2.BookmarkTargetKind>(),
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
              ) async => (endpoints['bookmarks'] as _ip7k7pi1.BookmarksEndpoint)
                  .listMyBookmarks(
                    session,
                    params['kind'],
                    cursor: params['cursor'],
                    pageSize: params['pageSize'],
                  ),
        ),
      },
    );
    connectors['business'] = _is.EndpointConnector(
      name: 'business',
      endpoint: endpoints['business']!,
      methodConnectors: {
        'searchServices': _is.MethodConnector(
          name: 'searchServices',
          params: {
            'query': _is.ParameterDescription(
              name: 'query',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'categoryId': _is.ParameterDescription(
              name: 'categoryId',
              type: _is.getType<int?>(),
              nullable: true,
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
              ) async => (endpoints['business'] as _i3pxfdhi.BusinessEndpoint)
                  .searchServices(
                    session,
                    query: params['query'],
                    categoryId: params['categoryId'],
                    cursor: params['cursor'],
                    pageSize: params['pageSize'],
                  ),
        ),
        'getService': _is.MethodConnector(
          name: 'getService',
          params: {
            'serviceId': _is.ParameterDescription(
              name: 'serviceId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['business'] as _i3pxfdhi.BusinessEndpoint)
                  .getService(
                    session,
                    params['serviceId'],
                  ),
        ),
        'submitService': _is.MethodConnector(
          name: 'submitService',
          params: {
            'draft': _is.ParameterDescription(
              name: 'draft',
              type: _is.getType<_im2ttwur.ServiceDraft>(),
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
              ) async => (endpoints['business'] as _i3pxfdhi.BusinessEndpoint)
                  .submitService(
                    session,
                    params['draft'],
                    params['requestId'],
                  ),
        ),
        'updateMyService': _is.MethodConnector(
          name: 'updateMyService',
          params: {
            'serviceId': _is.ParameterDescription(
              name: 'serviceId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'draft': _is.ParameterDescription(
              name: 'draft',
              type: _is.getType<_im2ttwur.ServiceDraft>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['business'] as _i3pxfdhi.BusinessEndpoint)
                  .updateMyService(
                    session,
                    params['serviceId'],
                    params['draft'],
                  ),
        ),
        'getMyBusiness': _is.MethodConnector(
          name: 'getMyBusiness',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['business'] as _i3pxfdhi.BusinessEndpoint)
                  .getMyBusiness(session),
        ),
        'getMyBusinessHistory': _is.MethodConnector(
          name: 'getMyBusinessHistory',
          params: {
            'serviceId': _is.ParameterDescription(
              name: 'serviceId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['business'] as _i3pxfdhi.BusinessEndpoint)
                  .getMyBusinessHistory(
                    session,
                    serviceId: params['serviceId'],
                  ),
        ),
        'delistMyService': _is.MethodConnector(
          name: 'delistMyService',
          params: {
            'serviceId': _is.ParameterDescription(
              name: 'serviceId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['business'] as _i3pxfdhi.BusinessEndpoint)
                  .delistMyService(
                    session,
                    params['serviceId'],
                  ),
        ),
      },
    );
    connectors['lookingFor'] = _is.EndpointConnector(
      name: 'lookingFor',
      endpoint: endpoints['lookingFor']!,
      methodConnectors: {
        'searchRequests': _is.MethodConnector(
          name: 'searchRequests',
          params: {
            'query': _is.ParameterDescription(
              name: 'query',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'categoryId': _is.ParameterDescription(
              name: 'categoryId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'kind': _is.ParameterDescription(
              name: 'kind',
              type: _is.getType<_izly8xon.CategoryKind?>(),
              nullable: true,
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
              ) async =>
                  (endpoints['lookingFor'] as _i29a9cjc.LookingForEndpoint)
                      .searchRequests(
                        session,
                        query: params['query'],
                        categoryId: params['categoryId'],
                        kind: params['kind'],
                        cursor: params['cursor'],
                        pageSize: params['pageSize'],
                      ),
        ),
        'getRequest': _is.MethodConnector(
          name: 'getRequest',
          params: {
            'postId': _is.ParameterDescription(
              name: 'postId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['lookingFor'] as _i29a9cjc.LookingForEndpoint)
                      .getRequest(
                        session,
                        params['postId'],
                      ),
        ),
        'listMyRequests': _is.MethodConnector(
          name: 'listMyRequests',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['lookingFor'] as _i29a9cjc.LookingForEndpoint)
                      .listMyRequests(session),
        ),
        'findAnswers': _is.MethodConnector(
          name: 'findAnswers',
          params: {
            'title': _is.ParameterDescription(
              name: 'title',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'details': _is.ParameterDescription(
              name: 'details',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'wantsKind': _is.ParameterDescription(
              name: 'wantsKind',
              type: _is.getType<_izly8xon.CategoryKind?>(),
              nullable: true,
            ),
            'categoryId': _is.ParameterDescription(
              name: 'categoryId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['lookingFor'] as _i29a9cjc.LookingForEndpoint)
                      .findAnswers(
                        session,
                        params['title'],
                        params['details'],
                        params['wantsKind'],
                        categoryId: params['categoryId'],
                      ),
        ),
        'findRequestsFor': _is.MethodConnector(
          name: 'findRequestsFor',
          params: {
            'kind': _is.ParameterDescription(
              name: 'kind',
              type: _is.getType<_ifsxox4v.AnswerTargetKind>(),
              nullable: false,
            ),
            'id': _is.ParameterDescription(
              name: 'id',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['lookingFor'] as _i29a9cjc.LookingForEndpoint)
                      .findRequestsFor(
                        session,
                        params['kind'],
                        params['id'],
                      ),
        ),
        'recordAnswerChoice': _is.MethodConnector(
          name: 'recordAnswerChoice',
          params: {
            'checkId': _is.ParameterDescription(
              name: 'checkId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'choice': _is.ParameterDescription(
              name: 'choice',
              type: _is.getType<_i9tfirfw.AnswerChoice>(),
              nullable: false,
            ),
            'targetKind': _is.ParameterDescription(
              name: 'targetKind',
              type: _is.getType<_ifsxox4v.AnswerTargetKind?>(),
              nullable: true,
            ),
            'targetId': _is.ParameterDescription(
              name: 'targetId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['lookingFor'] as _i29a9cjc.LookingForEndpoint)
                      .recordAnswerChoice(
                        session,
                        params['checkId'],
                        params['choice'],
                        targetKind: params['targetKind'],
                        targetId: params['targetId'],
                      ),
        ),
        'createRequest': _is.MethodConnector(
          name: 'createRequest',
          params: {
            'draft': _is.ParameterDescription(
              name: 'draft',
              type: _is.getType<_ibsujr6f.RequestDraft>(),
              nullable: false,
            ),
            'requestId': _is.ParameterDescription(
              name: 'requestId',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'answerCheckId': _is.ParameterDescription(
              name: 'answerCheckId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['lookingFor'] as _i29a9cjc.LookingForEndpoint)
                      .createRequest(
                        session,
                        params['draft'],
                        params['requestId'],
                        answerCheckId: params['answerCheckId'],
                      ),
        ),
        'updateMyRequest': _is.MethodConnector(
          name: 'updateMyRequest',
          params: {
            'postId': _is.ParameterDescription(
              name: 'postId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'draft': _is.ParameterDescription(
              name: 'draft',
              type: _is.getType<_ibsujr6f.RequestDraft>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['lookingFor'] as _i29a9cjc.LookingForEndpoint)
                      .updateMyRequest(
                        session,
                        params['postId'],
                        params['draft'],
                      ),
        ),
        'claimRequest': _is.MethodConnector(
          name: 'claimRequest',
          params: {
            'postId': _is.ParameterDescription(
              name: 'postId',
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
                  (endpoints['lookingFor'] as _i29a9cjc.LookingForEndpoint)
                      .claimRequest(
                        session,
                        params['postId'],
                        params['text'],
                        params['requestId'],
                      ),
        ),
        'settleMyRequest': _is.MethodConnector(
          name: 'settleMyRequest',
          params: {
            'postId': _is.ParameterDescription(
              name: 'postId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'claimantId': _is.ParameterDescription(
              name: 'claimantId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'stars': _is.ParameterDescription(
              name: 'stars',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'body': _is.ParameterDescription(
              name: 'body',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['lookingFor'] as _i29a9cjc.LookingForEndpoint)
                      .settleMyRequest(
                        session,
                        params['postId'],
                        params['claimantId'],
                        params['stars'],
                        body: params['body'],
                      ),
        ),
        'closeMyRequest': _is.MethodConnector(
          name: 'closeMyRequest',
          params: {
            'postId': _is.ParameterDescription(
              name: 'postId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['lookingFor'] as _i29a9cjc.LookingForEndpoint)
                      .closeMyRequest(
                        session,
                        params['postId'],
                      ),
        ),
        'renewMyRequest': _is.MethodConnector(
          name: 'renewMyRequest',
          params: {
            'postId': _is.ParameterDescription(
              name: 'postId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['lookingFor'] as _i29a9cjc.LookingForEndpoint)
                      .renewMyRequest(
                        session,
                        params['postId'],
                      ),
        ),
      },
    );
    connectors['auction'] = _is.EndpointConnector(
      name: 'auction',
      endpoint: endpoints['auction']!,
      methodConnectors: {
        'placeBid': _is.MethodConnector(
          name: 'placeBid',
          params: {
            'auctionId': _is.ParameterDescription(
              name: 'auctionId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'amountCents': _is.ParameterDescription(
              name: 'amountCents',
              type: _is.getType<int>(),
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
                  (endpoints['auction'] as _idrv6jur.AuctionEndpoint).placeBid(
                    session,
                    params['auctionId'],
                    params['amountCents'],
                    params['requestId'],
                  ),
        ),
        'getAuction': _is.MethodConnector(
          name: 'getAuction',
          params: {
            'auctionId': _is.ParameterDescription(
              name: 'auctionId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['auction'] as _idrv6jur.AuctionEndpoint)
                  .getAuction(
                    session,
                    params['auctionId'],
                  ),
        ),
        'watchAuction': _is.MethodStreamConnector(
          name: 'watchAuction',
          params: {
            'auctionId': _is.ParameterDescription(
              name: 'auctionId',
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
              ) => (endpoints['auction'] as _idrv6jur.AuctionEndpoint)
                  .watchAuction(
                    session,
                    params['auctionId'],
                  ),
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
        'recommendedListings': _is.MethodConnector(
          name: 'recommendedListings',
          params: {
            'limit': _is.ParameterDescription(
              name: 'limit',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['listings'] as _irrnqcdl.ListingsEndpoint)
                  .recommendedListings(
                    session,
                    limit: params['limit'],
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
            'saleOutcome': _is.ParameterDescription(
              name: 'saleOutcome',
              type: _is.getType<_ig8cjt8p.ListingSaleOutcome?>(),
              nullable: true,
            ),
            'buyerId': _is.ParameterDescription(
              name: 'buyerId',
              type: _is.getType<int?>(),
              nullable: true,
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
                    saleOutcome: params['saleOutcome'],
                    buyerId: params['buyerId'],
                  ),
        ),
        'getMySaleCandidates': _is.MethodConnector(
          name: 'getMySaleCandidates',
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
                  .getMySaleCandidates(
                    session,
                    params['listingId'],
                  ),
        ),
        'getMyListingSale': _is.MethodConnector(
          name: 'getMyListingSale',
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
                  .getMyListingSale(
                    session,
                    params['listingId'],
                  ),
        ),
        'listMyTakenDownListings': _is.MethodConnector(
          name: 'listMyTakenDownListings',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['listings'] as _irrnqcdl.ListingsEndpoint)
                  .listMyTakenDownListings(session),
        ),
        'setMyListingSale': _is.MethodConnector(
          name: 'setMyListingSale',
          params: {
            'listingId': _is.ParameterDescription(
              name: 'listingId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'outcome': _is.ParameterDescription(
              name: 'outcome',
              type: _is.getType<_ig8cjt8p.ListingSaleOutcome>(),
              nullable: false,
            ),
            'buyerId': _is.ParameterDescription(
              name: 'buyerId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['listings'] as _irrnqcdl.ListingsEndpoint)
                  .setMyListingSale(
                    session,
                    params['listingId'],
                    params['outcome'],
                    buyerId: params['buyerId'],
                  ),
        ),
      },
    );
    connectors['meals'] = _is.EndpointConnector(
      name: 'meals',
      endpoint: endpoints['meals']!,
      methodConnectors: {
        'getMealsToday': _is.MethodConnector(
          name: 'getMealsToday',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['meals'] as _in1xbgu4.MealsEndpoint)
                  .getMealsToday(session),
        ),
        'offerMeal': _is.MethodConnector(
          name: 'offerMeal',
          params: {
            'type': _is.ParameterDescription(
              name: 'type',
              type: _is.getType<_idit98o6.MealType>(),
              nullable: false,
            ),
            'requestId': _is.ParameterDescription(
              name: 'requestId',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'dishId': _is.ParameterDescription(
              name: 'dishId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['meals'] as _in1xbgu4.MealsEndpoint).offerMeal(
                    session,
                    params['type'],
                    params['requestId'],
                    dishId: params['dishId'],
                  ),
        ),
        'withdrawMeal': _is.MethodConnector(
          name: 'withdrawMeal',
          params: {
            'offerId': _is.ParameterDescription(
              name: 'offerId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['meals'] as _in1xbgu4.MealsEndpoint).withdrawMeal(
                    session,
                    params['offerId'],
                  ),
        ),
        'claimMeal': _is.MethodConnector(
          name: 'claimMeal',
          params: {
            'offerId': _is.ParameterDescription(
              name: 'offerId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['meals'] as _in1xbgu4.MealsEndpoint).claimMeal(
                    session,
                    params['offerId'],
                  ),
        ),
        'releaseMeal': _is.MethodConnector(
          name: 'releaseMeal',
          params: {
            'offerId': _is.ParameterDescription(
              name: 'offerId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['meals'] as _in1xbgu4.MealsEndpoint).releaseMeal(
                    session,
                    params['offerId'],
                  ),
        ),
        'getMealPass': _is.MethodConnector(
          name: 'getMealPass',
          params: {
            'offerId': _is.ParameterDescription(
              name: 'offerId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['meals'] as _in1xbgu4.MealsEndpoint).getMealPass(
                    session,
                    params['offerId'],
                  ),
        ),
        'postMealAsk': _is.MethodConnector(
          name: 'postMealAsk',
          params: {
            'type': _is.ParameterDescription(
              name: 'type',
              type: _is.getType<_idit98o6.MealType>(),
              nullable: false,
            ),
            'requestId': _is.ParameterDescription(
              name: 'requestId',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'dishId': _is.ParameterDescription(
              name: 'dishId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'note': _is.ParameterDescription(
              name: 'note',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['meals'] as _in1xbgu4.MealsEndpoint).postMealAsk(
                    session,
                    params['type'],
                    params['requestId'],
                    dishId: params['dishId'],
                    note: params['note'],
                  ),
        ),
        'deleteMealAsk': _is.MethodConnector(
          name: 'deleteMealAsk',
          params: {
            'askId': _is.ParameterDescription(
              name: 'askId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['meals'] as _in1xbgu4.MealsEndpoint).deleteMealAsk(
                    session,
                    params['askId'],
                  ),
        ),
        'giveMealToAsk': _is.MethodConnector(
          name: 'giveMealToAsk',
          params: {
            'askId': _is.ParameterDescription(
              name: 'askId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'requestId': _is.ParameterDescription(
              name: 'requestId',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'dishId': _is.ParameterDescription(
              name: 'dishId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['meals'] as _in1xbgu4.MealsEndpoint).giveMealToAsk(
                    session,
                    params['askId'],
                    params['requestId'],
                    dishId: params['dishId'],
                  ),
        ),
        'postMealTrade': _is.MethodConnector(
          name: 'postMealTrade',
          params: {
            'type': _is.ParameterDescription(
              name: 'type',
              type: _is.getType<_idit98o6.MealType>(),
              nullable: false,
            ),
            'haveDishId': _is.ParameterDescription(
              name: 'haveDishId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'requestId': _is.ParameterDescription(
              name: 'requestId',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'wantDishId': _is.ParameterDescription(
              name: 'wantDishId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['meals'] as _in1xbgu4.MealsEndpoint).postMealTrade(
                    session,
                    params['type'],
                    params['haveDishId'],
                    params['requestId'],
                    wantDishId: params['wantDishId'],
                  ),
        ),
        'deleteMealTrade': _is.MethodConnector(
          name: 'deleteMealTrade',
          params: {
            'tradeId': _is.ParameterDescription(
              name: 'tradeId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['meals'] as _in1xbgu4.MealsEndpoint)
                  .deleteMealTrade(
                    session,
                    params['tradeId'],
                  ),
        ),
        'takeMealTrade': _is.MethodConnector(
          name: 'takeMealTrade',
          params: {
            'tradeId': _is.ParameterDescription(
              name: 'tradeId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'requestId': _is.ParameterDescription(
              name: 'requestId',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'haveDishId': _is.ParameterDescription(
              name: 'haveDishId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['meals'] as _in1xbgu4.MealsEndpoint).takeMealTrade(
                    session,
                    params['tradeId'],
                    params['requestId'],
                    haveDishId: params['haveDishId'],
                  ),
        ),
        'cancelMealTrade': _is.MethodConnector(
          name: 'cancelMealTrade',
          params: {
            'offerId': _is.ParameterDescription(
              name: 'offerId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['meals'] as _in1xbgu4.MealsEndpoint)
                  .cancelMealTrade(
                    session,
                    params['offerId'],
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
            'level': _is.ParameterDescription(
              name: 'level',
              type: _is.getType<int?>(),
              nullable: true,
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
                        level: params['level'],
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
        'markAllMyNotificationsRead': _is.MethodConnector(
          name: 'markAllMyNotificationsRead',
          params: {
            'level': _is.ParameterDescription(
              name: 'level',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['notifications']
                          as _iv7z3d3n.NotificationsEndpoint)
                      .markAllMyNotificationsRead(
                        session,
                        level: params['level'],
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
        'myNotificationKindsOff': _is.MethodConnector(
          name: 'myNotificationKindsOff',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['notifications']
                          as _iv7z3d3n.NotificationsEndpoint)
                      .myNotificationKindsOff(session),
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
        'startDatabase': _is.MethodConnector(
          name: 'startDatabase',
          params: {
            'passphrase': _is.ParameterDescription(
              name: 'passphrase',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['operations'] as _i76b48cj.OperationsEndpoint)
                      .startDatabase(
                        session,
                        params['passphrase'],
                      ),
        ),
      },
    );
    connectors['ratings'] = _is.EndpointConnector(
      name: 'ratings',
      endpoint: endpoints['ratings']!,
      methodConnectors: {
        'getServiceRatings': _is.MethodConnector(
          name: 'getServiceRatings',
          params: {
            'serviceId': _is.ParameterDescription(
              name: 'serviceId',
              type: _is.getType<int>(),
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
              ) async => (endpoints['ratings'] as _iqlvx3y7.RatingsEndpoint)
                  .getServiceRatings(
                    session,
                    params['serviceId'],
                    cursor: params['cursor'],
                    pageSize: params['pageSize'],
                  ),
        ),
        'rateService': _is.MethodConnector(
          name: 'rateService',
          params: {
            'serviceId': _is.ParameterDescription(
              name: 'serviceId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'stars': _is.ParameterDescription(
              name: 'stars',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'body': _is.ParameterDescription(
              name: 'body',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['ratings'] as _iqlvx3y7.RatingsEndpoint)
                  .rateService(
                    session,
                    params['serviceId'],
                    params['stars'],
                    body: params['body'],
                  ),
        ),
        'rateListingSeller': _is.MethodConnector(
          name: 'rateListingSeller',
          params: {
            'listingId': _is.ParameterDescription(
              name: 'listingId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'stars': _is.ParameterDescription(
              name: 'stars',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'body': _is.ParameterDescription(
              name: 'body',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['ratings'] as _iqlvx3y7.RatingsEndpoint)
                  .rateListingSeller(
                    session,
                    params['listingId'],
                    params['stars'],
                    body: params['body'],
                  ),
        ),
        'getListingSellerRating': _is.MethodConnector(
          name: 'getListingSellerRating',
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
              ) async => (endpoints['ratings'] as _iqlvx3y7.RatingsEndpoint)
                  .getListingSellerRating(
                    session,
                    params['listingId'],
                  ),
        ),
        'getRatingsAboutMe': _is.MethodConnector(
          name: 'getRatingsAboutMe',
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
              ) async => (endpoints['ratings'] as _iqlvx3y7.RatingsEndpoint)
                  .getRatingsAboutMe(
                    session,
                    cursor: params['cursor'],
                    pageSize: params['pageSize'],
                  ),
        ),
        'reportRating': _is.MethodConnector(
          name: 'reportRating',
          params: {
            'ratingId': _is.ParameterDescription(
              name: 'ratingId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['ratings'] as _iqlvx3y7.RatingsEndpoint)
                  .reportRating(
                    session,
                    params['ratingId'],
                  ),
        ),
      },
    );
  }
}
