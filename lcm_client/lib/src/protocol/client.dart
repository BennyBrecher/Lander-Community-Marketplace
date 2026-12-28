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
import 'package:lcm_client/src/protocol/accounts/majors_result.dart'
    as _iopedyxl;
import 'package:lcm_client/src/protocol/accounts/my_posts_result.dart'
    as _i3vqvzdu;
import 'package:lcm_client/src/protocol/accounts/student_role.dart'
    as _ik239y9q;
import 'package:lcm_client/src/protocol/admin/admin_access_result.dart'
    as _ibm4na59;
import 'package:lcm_client/src/protocol/admin/admin_categories_result.dart'
    as _ie3pd6pr;
import 'package:lcm_client/src/protocol/admin/admin_colleges_result.dart'
    as _i6cm8883;
import 'package:lcm_client/src/protocol/admin/admin_listings_result.dart'
    as _iaw8n30d;
import 'package:lcm_client/src/protocol/admin/admin_majors_result.dart'
    as _ibdysx6o;
import 'package:lcm_client/src/protocol/admin/admin_requests_result.dart'
    as _i9357q2f;
import 'package:lcm_client/src/protocol/admin/admin_services_result.dart'
    as _iqiw705l;
import 'package:lcm_client/src/protocol/admin/admin_students_result.dart'
    as _ij2k7oxo;
import 'package:lcm_client/src/protocol/admin/audit_log_result.dart'
    as _ip73h6pk;
import 'package:lcm_client/src/protocol/admin/college_summary_result.dart'
    as _ih06wnb3;
import 'package:lcm_client/src/protocol/admin/lifetime_activity_result.dart'
    as _ib7jdhcs;
import 'package:lcm_client/src/protocol/admin/logins_result.dart' as _id4t4mvr;
import 'package:lcm_client/src/protocol/admin/purge_report.dart' as _ih5cdbgt;
import 'package:lcm_client/src/protocol/admin/review_queue_result.dart'
    as _it0x008w;
import 'package:lcm_client/src/protocol/admin/staff_invite_result.dart'
    as _i2ru78wh;
import 'package:lcm_client/src/protocol/admin/staff_invites_result.dart'
    as _iek4j1en;
import 'package:lcm_client/src/protocol/bookmarks/bookmark_ids_result.dart'
    as _io5xhpfy;
import 'package:lcm_client/src/protocol/bookmarks/bookmark_target_kind.dart'
    as _izs46d0v;
import 'package:lcm_client/src/protocol/bookmarks/my_bookmarks_result.dart'
    as _inaz1w80;
import 'package:lcm_client/src/protocol/businesses/answer_choice.dart'
    as _i7hhramm;
import 'package:lcm_client/src/protocol/businesses/answer_target_kind.dart'
    as _ix0u501z;
import 'package:lcm_client/src/protocol/businesses/claim_request_result.dart'
    as _ivzrqp07;
import 'package:lcm_client/src/protocol/businesses/create_request_result.dart'
    as _it4yoz6n;
import 'package:lcm_client/src/protocol/businesses/find_answers_result.dart'
    as _ir50rgux;
import 'package:lcm_client/src/protocol/businesses/looking_for_status.dart'
    as _i69w2nfk;
import 'package:lcm_client/src/protocol/businesses/my_business_history_result.dart'
    as _ikdt0m65;
import 'package:lcm_client/src/protocol/businesses/my_business_result.dart'
    as _id6lz1dc;
import 'package:lcm_client/src/protocol/businesses/my_requests_result.dart'
    as _imet7wni;
import 'package:lcm_client/src/protocol/businesses/request_draft.dart'
    as _il2cx50r;
import 'package:lcm_client/src/protocol/businesses/request_matches_result.dart'
    as _i4iwovm4;
import 'package:lcm_client/src/protocol/businesses/request_result.dart'
    as _iwzkjltg;
import 'package:lcm_client/src/protocol/businesses/request_search_result.dart'
    as _i37808vk;
import 'package:lcm_client/src/protocol/businesses/service_draft.dart'
    as _i8rphcb3;
import 'package:lcm_client/src/protocol/businesses/service_result.dart'
    as _i3blnr8w;
import 'package:lcm_client/src/protocol/businesses/service_search_result.dart'
    as _ixxr7pge;
import 'package:lcm_client/src/protocol/businesses/service_status.dart'
    as _i7cdc0tf;
import 'package:lcm_client/src/protocol/businesses/settle_request_result.dart'
    as _idbry5mf;
import 'package:lcm_client/src/protocol/businesses/submit_service_result.dart'
    as _ib5b5bo1;
import 'package:lcm_client/src/protocol/demo/demo_status_result.dart'
    as _i29w9bvj;
import 'package:lcm_client/src/protocol/listings/auction_event.dart'
    as _ixw45jzz;
import 'package:lcm_client/src/protocol/listings/auction_result.dart'
    as _iyyd8ihi;
import 'package:lcm_client/src/protocol/listings/bid_outcome.dart' as _i1p7u88b;
import 'package:lcm_client/src/protocol/listings/categories_result.dart'
    as _i26jkbnp;
import 'package:lcm_client/src/protocol/listings/category_kind.dart'
    as _i4r8njdj;
import 'package:lcm_client/src/protocol/listings/create_listing_result.dart'
    as _ivixpn7j;
import 'package:lcm_client/src/protocol/listings/listing_draft.dart'
    as _i8vfbggz;
import 'package:lcm_client/src/protocol/listings/listing_result.dart'
    as _ig7wp2i5;
import 'package:lcm_client/src/protocol/listings/listing_sale_outcome.dart'
    as _ik39k5bi;
import 'package:lcm_client/src/protocol/listings/listing_sale_result.dart'
    as _iodq24ue;
import 'package:lcm_client/src/protocol/listings/listing_search_result.dart'
    as _i30ix2kr;
import 'package:lcm_client/src/protocol/listings/listing_sort.dart'
    as _ira5y41c;
import 'package:lcm_client/src/protocol/listings/listing_status.dart'
    as _im8rjwac;
import 'package:lcm_client/src/protocol/listings/my_taken_down_listings_result.dart'
    as _i0z341or;
import 'package:lcm_client/src/protocol/listings/sale_candidates_result.dart'
    as _igyc0rcj;
import 'package:lcm_client/src/protocol/listings/sale_format.dart' as _iwc1y6gy;
import 'package:lcm_client/src/protocol/matching/matching_fill_result.dart'
    as _iyqdm3n9;
import 'package:lcm_client/src/protocol/matching/matching_status_result.dart'
    as _i51xki6j;
import 'package:lcm_client/src/protocol/meals/admin_meal_dishes_result.dart'
    as _itxo2mje;
import 'package:lcm_client/src/protocol/meals/meal_ask_result.dart'
    as _i3z213dk;
import 'package:lcm_client/src/protocol/meals/meal_offer_result.dart'
    as _io3b6e2i;
import 'package:lcm_client/src/protocol/meals/meal_pass_result.dart'
    as _i6bi52mo;
import 'package:lcm_client/src/protocol/meals/meal_trade_result.dart'
    as _itmsm39y;
import 'package:lcm_client/src/protocol/meals/meal_type.dart' as _icqbar6f;
import 'package:lcm_client/src/protocol/meals/meals_today_result.dart'
    as _i56ceidr;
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
import 'package:lcm_client/src/protocol/operations/cloud_overview_result.dart'
    as _ism26p4k;
import 'package:lcm_client/src/protocol/operations/cost_result.dart'
    as _i2kbdo5i;
import 'package:lcm_client/src/protocol/operations/database_action_result.dart'
    as _iy2d8348;
import 'package:lcm_client/src/protocol/operations/system_health_result.dart'
    as _ir4szf0z;
import 'package:lcm_client/src/protocol/operations/system_status.dart'
    as _ibns4jf2;
import 'package:lcm_client/src/protocol/ratings/admin_ratings_result.dart'
    as _ik52xar0;
import 'package:lcm_client/src/protocol/ratings/rate_result.dart' as _if9etpnd;
import 'package:lcm_client/src/protocol/ratings/rating_filter.dart'
    as _i2g5f4ks;
import 'package:lcm_client/src/protocol/ratings/ratings_about_me_result.dart'
    as _iym4jytl;
import 'package:lcm_client/src/protocol/ratings/seller_rating_status_result.dart'
    as _i3cljsfv;
import 'package:lcm_client/src/protocol/ratings/service_ratings_result.dart'
    as _ihosma4p;
import 'package:lcm_client/src/protocol/recommendations/recommended_listings.dart'
    as _ibukybwa;
import 'package:lcm_client/src/protocol/settings/settings_result.dart'
    as _i3aa8zfk;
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

  /// The list of majors, in order, retired ones included and marked. For anyone with a profile: the wizard asks
  /// for it before sign-up is finished.
  _ida.Future<_iopedyxl.MajorsResult> listMajors() =>
      caller.callServerEndpoint<_iopedyxl.MajorsResult>(
        'account',
        'listMajors',
        {},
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
class EndpointAdmin extends _isc.EndpointRef {
  EndpointAdmin(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'admin';

  /// What the caller may open. Any signed-in student may ask; a plain student is told they are one.
  _ida.Future<_ibm4na59.AdminAccessResult> getAccess() =>
      caller.callServerEndpoint<_ibm4na59.AdminAccessResult>(
        'admin',
        'getAccess',
        {},
      );

  /// The database server, SES, the machine, the alarms and the photo bucket, as AWS reports them.
  _ida.Future<_ism26p4k.CloudOverviewResult> getCloudOverview({
    required bool refresh,
  }) => caller.callServerEndpoint<_ism26p4k.CloudOverviewResult>(
    'admin',
    'getCloudOverview',
    {'refresh': refresh},
  );

  /// Stops the database server. Needs a fresh sign-in and the server's name typed as [confirm].
  _ida.Future<_iy2d8348.DatabaseActionResult> stopDatabase(String confirm) =>
      caller.callServerEndpoint<_iy2d8348.DatabaseActionResult>(
        'admin',
        'stopDatabase',
        {'confirm': confirm},
      );

  /// Saves a copy of the whole database now.
  _ida.Future<_iy2d8348.DatabaseActionResult> snapshotDatabase() =>
      caller.callServerEndpoint<_iy2d8348.DatabaseActionResult>(
        'admin',
        'snapshotDatabase',
        {},
      );

  /// Asks SES to email [address] a confirmation link, so that mail can reach it while SES is in its sandbox.
  _ida.Future<_ifehwmhh.ActionResult> addTesterEmail(String address) =>
      caller.callServerEndpoint<_ifehwmhh.ActionResult>(
        'admin',
        'addTesterEmail',
        {'address': address},
      );

  /// This month's AWS charges so far. Answers from a reading up to a day old unless [refresh]; each fresh
  /// reading costs one cent.
  _ida.Future<_i2kbdo5i.CostResult> getMonthCost({required bool refresh}) =>
      caller.callServerEndpoint<_i2kbdo5i.CostResult>(
        'admin',
        'getMonthCost',
        {'refresh': refresh},
      );

  /// The server, its database, Keycloak, the deployed build and the certificate.
  _ida.Future<_ir4szf0z.SystemHealthResult> getHealth() =>
      caller.callServerEndpoint<_ir4szf0z.SystemHealthResult>(
        'admin',
        'getHealth',
        {},
      );

  _ida.Future<_i6cm8883.AdminCollegesResult> listColleges() =>
      caller.callServerEndpoint<_i6cm8883.AdminCollegesResult>(
        'admin',
        'listColleges',
        {},
      );

  /// Adds a college and the school email endings that belong to it.
  _ida.Future<_i6cm8883.AdminCollegesResult> addCollege(
    String name,
    String shortName,
    List<String> emailDomains,
  ) => caller.callServerEndpoint<_i6cm8883.AdminCollegesResult>(
    'admin',
    'addCollege',
    {
      'name': name,
      'shortName': shortName,
      'emailDomains': emailDomains,
    },
  );

  /// One college's figures: counts only. Staff get their own college; a developer may name any.
  _ida.Future<_ih06wnb3.CollegeSummaryResult> getCollegeSummary({
    int? collegeId,
  }) => caller.callServerEndpoint<_ih06wnb3.CollegeSummaryResult>(
    'admin',
    'getCollegeSummary',
    {'collegeId': collegeId},
  );

  /// Sign-ups, listings and messages for every day since counting started, kept even when rows are deleted
  /// later. Staff get their own college; a developer may name one, or pass null for every real college added
  /// together (the test data college is never in it).
  _ida.Future<_ib7jdhcs.LifetimeActivityResult> getLifetimeActivity({
    int? collegeId,
  }) => caller.callServerEndpoint<_ib7jdhcs.LifetimeActivityResult>(
    'admin',
    'getLifetimeActivity',
    {'collegeId': collegeId},
  );

  /// Empties the lifetime chart and starts counting again now. Needs a fresh sign-in and the words
  /// "reset activity" typed as [confirm].
  _ida.Future<_ifehwmhh.ActionResult> resetLifetimeActivity(String confirm) =>
      caller.callServerEndpoint<_ifehwmhh.ActionResult>(
        'admin',
        'resetLifetimeActivity',
        {'confirm': confirm},
      );

  /// Students whose username or email holds [query], newest first, at most 50, with how many match in all.
  _ida.Future<_ij2k7oxo.AdminStudentsResult> findStudents({
    String? query,
    int? collegeId,
  }) => caller.callServerEndpoint<_ij2k7oxo.AdminStudentsResult>(
    'admin',
    'findStudents',
    {
      'query': query,
      'collegeId': collegeId,
    },
  );

  _ida.Future<_ifehwmhh.ActionResult> setStudentRole(
    int studentId,
    _ik239y9q.StudentRole role,
  ) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'admin',
    'setStudentRole',
    {
      'studentId': studentId,
      'role': role,
    },
  );

  /// Closes an account (the student can no longer use LCM, and their open auctions are canceled) or opens it again.
  _ida.Future<_ifehwmhh.ActionResult> setStudentClosed(
    int studentId,
    bool closed,
  ) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'admin',
    'setStudentClosed',
    {
      'studentId': studentId,
      'closed': closed,
    },
  );

  /// What deleting this student would remove. Nothing is kept: the delete is run and rolled back.
  _ida.Future<_ih5cdbgt.PurgeReport> previewDeleteStudent(int studentId) =>
      caller.callServerEndpoint<_ih5cdbgt.PurgeReport>(
        'admin',
        'previewDeleteStudent',
        {'studentId': studentId},
      );

  /// Deletes a student, everything of theirs, and their sign-in. Needs a fresh sign-in and the student's
  /// username typed as [confirm].
  _ida.Future<_ih5cdbgt.PurgeReport> deleteStudent(
    int studentId,
    String confirm,
  ) => caller.callServerEndpoint<_ih5cdbgt.PurgeReport>(
    'admin',
    'deleteStudent',
    {
      'studentId': studentId,
      'confirm': confirm,
    },
  );

  /// Listings whose title holds [query], newest first, at most 50, with how many match in all.
  _ida.Future<_iaw8n30d.AdminListingsResult> findListings({
    String? query,
    int? collegeId,
    _im8rjwac.ListingStatus? status,
  }) => caller.callServerEndpoint<_iaw8n30d.AdminListingsResult>(
    'admin',
    'findListings',
    {
      'query': query,
      'collegeId': collegeId,
      'status': status,
    },
  );

  /// Takes a listing off the board (restorable for 30 days unless the Rules page says otherwise), or puts it back.
  /// [reason] is why it is taken down, for its seller to read.
  _ida.Future<_ifehwmhh.ActionResult> setListingListed(
    int listingId,
    bool listed, {
    String? reason,
  }) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'admin',
    'setListingListed',
    {
      'listingId': listingId,
      'listed': listed,
      'reason': reason,
    },
  );

  /// Cancels a listing's open auction and tells its bidders. [reason] (3 to 300 characters) is kept in the audit
  /// log and never shown to them. [sellerReadsReason] true says the dashboard told its reader that the seller reads
  /// the reason; null comes from a dashboard that promised otherwise. For a developer, or that college's own staff.
  _ida.Future<_ifehwmhh.ActionResult> cancelAuction(
    int listingId,
    String reason, {
    bool? sellerReadsReason,
  }) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'admin',
    'cancelAuction',
    {
      'listingId': listingId,
      'reason': reason,
      'sellerReadsReason': sellerReadsReason,
    },
  );

  _ida.Future<_ih5cdbgt.PurgeReport> previewDeleteListing(int listingId) =>
      caller.callServerEndpoint<_ih5cdbgt.PurgeReport>(
        'admin',
        'previewDeleteListing',
        {'listingId': listingId},
      );

  /// Deletes a listing for good. Needs a fresh sign-in and the listing's title typed as [confirm].
  /// [reason] is why, for its seller to read.
  _ida.Future<_ih5cdbgt.PurgeReport> deleteListing(
    int listingId,
    String confirm, {
    String? reason,
  }) => caller.callServerEndpoint<_ih5cdbgt.PurgeReport>(
    'admin',
    'deleteListing',
    {
      'listingId': listingId,
      'confirm': confirm,
      'reason': reason,
    },
  );

  /// Services whose name holds [query], newest first, at most 50, with how many match in all.
  _ida.Future<_iqiw705l.AdminServicesResult> findServices({
    String? query,
    int? collegeId,
    _i7cdc0tf.ServiceStatus? status,
  }) => caller.callServerEndpoint<_iqiw705l.AdminServicesResult>(
    'admin',
    'findServices',
    {
      'query': query,
      'collegeId': collegeId,
      'status': status,
    },
  );

  /// Takes an approved service off the Service Hub (restorable for 30 days unless the Rules page says
  /// otherwise), or puts it back. [reason] is why it is taken down, for its owner to read.
  _ida.Future<_ifehwmhh.ActionResult> setServiceListed(
    int serviceId,
    bool listed, {
    String? reason,
  }) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'admin',
    'setServiceListed',
    {
      'serviceId': serviceId,
      'listed': listed,
      'reason': reason,
    },
  );

  /// What deleting this service would remove. Nothing is kept: the delete is run and rolled back.
  _ida.Future<_ih5cdbgt.PurgeReport> previewDeleteService(int serviceId) =>
      caller.callServerEndpoint<_ih5cdbgt.PurgeReport>(
        'admin',
        'previewDeleteService',
        {'serviceId': serviceId},
      );

  /// Deletes a service for good. Needs a fresh sign-in and the service's name typed as [confirm].
  /// [reason] is why, for its owner to read.
  _ida.Future<_ih5cdbgt.PurgeReport> deleteService(
    int serviceId,
    String confirm, {
    String? reason,
  }) => caller.callServerEndpoint<_ih5cdbgt.PurgeReport>(
    'admin',
    'deleteService',
    {
      'serviceId': serviceId,
      'confirm': confirm,
      'reason': reason,
    },
  );

  /// Looking For posts whose title holds [query], newest first, at most 50, with how many match in all.
  _ida.Future<_i9357q2f.AdminRequestsResult> findRequests({
    String? query,
    int? collegeId,
    _i69w2nfk.LookingForStatus? status,
  }) => caller.callServerEndpoint<_i9357q2f.AdminRequestsResult>(
    'admin',
    'findRequests',
    {
      'query': query,
      'collegeId': collegeId,
      'status': status,
    },
  );

  /// Takes an open Looking For post off the board: it is marked expired now. [reason] is why, for the
  /// student who posted it to read.
  _ida.Future<_ifehwmhh.ActionResult> closeRequest(
    int requestId, {
    String? reason,
  }) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'admin',
    'closeRequest',
    {
      'requestId': requestId,
      'reason': reason,
    },
  );

  /// What deleting this post would remove. Nothing is kept: the delete is run and rolled back.
  _ida.Future<_ih5cdbgt.PurgeReport> previewDeleteRequest(int requestId) =>
      caller.callServerEndpoint<_ih5cdbgt.PurgeReport>(
        'admin',
        'previewDeleteRequest',
        {'requestId': requestId},
      );

  /// Deletes a Looking For post for good. Needs a fresh sign-in and the post's title typed as [confirm].
  /// [reason] is why, for the student who posted it to read.
  _ida.Future<_ih5cdbgt.PurgeReport> deleteRequest(
    int requestId,
    String confirm, {
    String? reason,
  }) => caller.callServerEndpoint<_ih5cdbgt.PurgeReport>(
    'admin',
    'deleteRequest',
    {
      'requestId': requestId,
      'confirm': confirm,
      'reason': reason,
    },
  );

  /// Services waiting for review, oldest first, at most 50, with how many wait in all.
  _ida.Future<_it0x008w.ReviewQueueResult> listReviewQueue({int? collegeId}) =>
      caller.callServerEndpoint<_it0x008w.ReviewQueueResult>(
        'admin',
        'listReviewQueue',
        {'collegeId': collegeId},
      );

  /// Approves or turns down a waiting service. Turning it down needs a [reason] of 3 to 300 characters, which
  /// the owner is shown and the log keeps. The owner is notified either way.
  _ida.Future<_ifehwmhh.ActionResult> decideService(
    int serviceId,
    bool approve, {
    String? reason,
  }) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'admin',
    'decideService',
    {
      'serviceId': serviceId,
      'approve': approve,
      'reason': reason,
    },
  );

  /// Ratings with who wrote them, one page of at most 50 from [offset] (none or 0 for the first page, 50 for the next):
  /// open reports first, then the newest, with how many match in all. Staff see their own college; a developer
  /// sees every college, or [collegeId]. [filter] is all (null), reported (an open report) or removed.
  _ida.Future<_ik52xar0.AdminRatingsResult> findRatings({
    int? collegeId,
    _i2g5f4ks.RatingFilter? filter,
    int? offset,
  }) => caller.callServerEndpoint<_ik52xar0.AdminRatingsResult>(
    'admin',
    'findRatings',
    {
      'collegeId': collegeId,
      'filter': filter,
      'offset': offset,
    },
  );

  /// Removes a rating: it is no longer shown or counted, its writer is told, and they cannot rate that service
  /// or student again. Needs a [reason] of 3 to 300 characters, which the log keeps.
  _ida.Future<_ifehwmhh.ActionResult> removeRating(
    int ratingId,
    String reason,
  ) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'admin',
    'removeRating',
    {
      'ratingId': ratingId,
      'reason': reason,
    },
  );

  /// Puts a removed rating back as it was.
  _ida.Future<_ifehwmhh.ActionResult> restoreRating(int ratingId) =>
      caller.callServerEndpoint<_ifehwmhh.ActionResult>(
        'admin',
        'restoreRating',
        {'ratingId': ratingId},
      );

  /// Keeps a reported rating as it is and clears its report.
  _ida.Future<_ifehwmhh.ActionResult> keepRating(int ratingId) =>
      caller.callServerEndpoint<_ifehwmhh.ActionResult>(
        'admin',
        'keepRating',
        {'ratingId': ratingId},
      );

  /// Keycloak's sign-ins (at most 100) with Keycloak's own count of how many match.
  _ida.Future<_id4t4mvr.LoginsResult> listLogins({String? query}) =>
      caller.callServerEndpoint<_id4t4mvr.LoginsResult>(
        'admin',
        'listLogins',
        {'query': query},
      );

  /// Removes a sign-in that has no LCM profile.
  _ida.Future<_ifehwmhh.ActionResult> deleteLogin(String keycloakUserId) =>
      caller.callServerEndpoint<_ifehwmhh.ActionResult>(
        'admin',
        'deleteLogin',
        {'keycloakUserId': keycloakUserId},
      );

  _ida.Future<_ifehwmhh.ActionResult> resendVerification(
    String keycloakUserId,
  ) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'admin',
    'resendVerification',
    {'keycloakUserId': keycloakUserId},
  );

  /// Invites [email] to be staff of [collegeId]: makes their Keycloak sign-in and has Keycloak email them a
  /// link to set a password. When the email did not go, the invitation is kept and [StaffInviteResult.note]
  /// says so, for the dashboard to offer "Send again".
  _ida.Future<_i2ru78wh.StaffInviteResult> inviteStaff(
    int collegeId,
    String name,
    String email,
  ) => caller.callServerEndpoint<_i2ru78wh.StaffInviteResult>(
    'admin',
    'inviteStaff',
    {
      'collegeId': collegeId,
      'name': name,
      'email': email,
    },
  );

  /// Every staff invitation, or [collegeId]'s, newest first.
  _ida.Future<_iek4j1en.StaffInvitesResult> listStaffInvites({
    int? collegeId,
  }) => caller.callServerEndpoint<_iek4j1en.StaffInvitesResult>(
    'admin',
    'listStaffInvites',
    {'collegeId': collegeId},
  );

  /// Emails the link again and gives it the rule's days from now. Only while waiting or expired.
  _ida.Future<_i2ru78wh.StaffInviteResult> resendStaffInvite(int inviteId) =>
      caller.callServerEndpoint<_i2ru78wh.StaffInviteResult>(
        'admin',
        'resendStaffInvite',
        {'inviteId': inviteId},
      );

  /// Withdraws an invitation that was not accepted, and removes its unused sign-in.
  _ida.Future<_i2ru78wh.StaffInviteResult> withdrawStaffInvite(int inviteId) =>
      caller.callServerEndpoint<_i2ru78wh.StaffInviteResult>(
        'admin',
        'withdrawStaffInvite',
        {'inviteId': inviteId},
      );

  _ida.Future<_i29w9bvj.DemoStatusResult> getDemoStatus() =>
      caller.callServerEndpoint<_i29w9bvj.DemoStatusResult>(
        'admin',
        'getDemoStatus',
        {},
      );

  /// Creates the demo college if needed and loads the seed listings into it.
  _ida.Future<_i29w9bvj.DemoStatusResult> populateDemo() =>
      caller.callServerEndpoint<_i29w9bvj.DemoStatusResult>(
        'admin',
        'populateDemo',
        {},
      );

  /// Empties the demo college. Needs the words "clear test data" typed as [confirm].
  _ida.Future<_i29w9bvj.DemoStatusResult> clearDemo(String confirm) =>
      caller.callServerEndpoint<_i29w9bvj.DemoStatusResult>(
        'admin',
        'clearDemo',
        {'confirm': confirm},
      );

  /// Browse [collegeId] instead of your own college (read only), or pass null to go back.
  _ida.Future<_i29w9bvj.DemoStatusResult> setViewingCollege(int? collegeId) =>
      caller.callServerEndpoint<_i29w9bvj.DemoStatusResult>(
        'admin',
        'setViewingCollege',
        {'collegeId': collegeId},
      );

  /// Every category of [kind] (of every board when null), retired ones included, with how many posts use each.
  _ida.Future<_ie3pd6pr.AdminCategoriesResult> listCategoriesAdmin({
    _i4r8njdj.CategoryKind? kind,
  }) => caller.callServerEndpoint<_ie3pd6pr.AdminCategoriesResult>(
    'admin',
    'listCategoriesAdmin',
    {'kind': kind},
  );

  /// Adds a category last among its siblings. [parentId] null adds a top-level one; a child cannot be given
  /// children. The slug is made from [name] and never changes. Answers with the board's categories.
  _ida.Future<_ie3pd6pr.AdminCategoriesResult> addCategory(
    _i4r8njdj.CategoryKind kind,
    int? parentId,
    String name,
    bool freeOnly,
  ) => caller.callServerEndpoint<_ie3pd6pr.AdminCategoriesResult>(
    'admin',
    'addCategory',
    {
      'kind': kind,
      'parentId': parentId,
      'name': name,
      'freeOnly': freeOnly,
    },
  );

  /// Renames a category or changes its free-only flag. Answers with its board's categories.
  _ida.Future<_ie3pd6pr.AdminCategoriesResult> updateCategory(
    int id,
    String name,
    bool freeOnly,
  ) => caller.callServerEndpoint<_ie3pd6pr.AdminCategoriesResult>(
    'admin',
    'updateCategory',
    {
      'id': id,
      'name': name,
      'freeOnly': freeOnly,
    },
  );

  /// Puts one level of a board in the order of [orderedIds], which must name exactly the categories at that
  /// level ([parentId] null is the top level).
  _ida.Future<_ie3pd6pr.AdminCategoriesResult> reorderCategories(
    _i4r8njdj.CategoryKind kind,
    int? parentId,
    List<int> orderedIds,
  ) => caller.callServerEndpoint<_ie3pd6pr.AdminCategoriesResult>(
    'admin',
    'reorderCategories',
    {
      'kind': kind,
      'parentId': parentId,
      'orderedIds': orderedIds,
    },
  );

  /// Retires a category, or offers it again. The board's catch-all "Other" and a board's last open top-level
  /// category are refused.
  _ida.Future<_ie3pd6pr.AdminCategoriesResult> setCategoryRetired(
    int id,
    bool retired,
  ) => caller.callServerEndpoint<_ie3pd6pr.AdminCategoriesResult>(
    'admin',
    'setCategoryRetired',
    {
      'id': id,
      'retired': retired,
    },
  );

  /// Every major in order, retired ones included, with how many students and listings carry each.
  _ida.Future<_ibdysx6o.AdminMajorsResult> listMajorsAdmin() =>
      caller.callServerEndpoint<_ibdysx6o.AdminMajorsResult>(
        'admin',
        'listMajorsAdmin',
        {},
      );

  /// Adds a major last on the list. Answers with all majors, as every call here does.
  _ida.Future<_ibdysx6o.AdminMajorsResult> addMajor(String name) =>
      caller.callServerEndpoint<_ibdysx6o.AdminMajorsResult>(
        'admin',
        'addMajor',
        {'name': name},
      );

  /// Renames a major; the students and listings that carry it follow.
  _ida.Future<_ibdysx6o.AdminMajorsResult> updateMajor(
    int id,
    String name,
  ) => caller.callServerEndpoint<_ibdysx6o.AdminMajorsResult>(
    'admin',
    'updateMajor',
    {
      'id': id,
      'name': name,
    },
  );

  /// Puts the list in the order of [ids], which must name every major once.
  _ida.Future<_ibdysx6o.AdminMajorsResult> reorderMajors(List<int> ids) =>
      caller.callServerEndpoint<_ibdysx6o.AdminMajorsResult>(
        'admin',
        'reorderMajors',
        {'ids': ids},
      );

  /// Retires a major, or offers it again. The last open major cannot be retired.
  _ida.Future<_ibdysx6o.AdminMajorsResult> setMajorRetired(
    int id,
    bool retired,
  ) => caller.callServerEndpoint<_ibdysx6o.AdminMajorsResult>(
    'admin',
    'setMajorRetired',
    {
      'id': id,
      'retired': retired,
    },
  );

  /// Moves every student and listing under [fromId] to [intoId], and takes [fromId] off the list for good.
  _ida.Future<_ibdysx6o.AdminMajorsResult> mergeMajor(
    int fromId,
    int intoId,
  ) => caller.callServerEndpoint<_ibdysx6o.AdminMajorsResult>(
    'admin',
    'mergeMajor',
    {
      'fromId': fromId,
      'intoId': intoId,
    },
  );

  /// Every dish of [collegeId], switched-off ones included, lunch first, each meal in its order.
  _ida.Future<_itxo2mje.AdminMealDishesResult> listMealDishes(int collegeId) =>
      caller.callServerEndpoint<_itxo2mje.AdminMealDishesResult>(
        'admin',
        'listMealDishes',
        {'collegeId': collegeId},
      );

  /// Adds a dish last on [collegeId]'s [type] menu, served on [weekdays] (Monday 1 to Sunday 7).
  _ida.Future<_itxo2mje.AdminMealDishesResult> addMealDish(
    int collegeId,
    _icqbar6f.MealType type,
    String name,
    List<int> weekdays,
  ) => caller.callServerEndpoint<_itxo2mje.AdminMealDishesResult>(
    'admin',
    'addMealDish',
    {
      'collegeId': collegeId,
      'type': type,
      'name': name,
      'weekdays': weekdays,
    },
  );

  /// Renames a dish or changes its weekdays. Answers with its college's dishes.
  _ida.Future<_itxo2mje.AdminMealDishesResult> updateMealDish(
    int dishId,
    String name,
    List<int> weekdays,
  ) => caller.callServerEndpoint<_itxo2mje.AdminMealDishesResult>(
    'admin',
    'updateMealDish',
    {
      'dishId': dishId,
      'name': name,
      'weekdays': weekdays,
    },
  );

  /// Switches a dish off (it leaves today's menu) or on again. Answers with its college's dishes.
  _ida.Future<_itxo2mje.AdminMealDishesResult> setMealDishActive(
    int dishId,
    bool active,
  ) => caller.callServerEndpoint<_itxo2mje.AdminMealDishesResult>(
    'admin',
    'setMealDishActive',
    {
      'dishId': dishId,
      'active': active,
    },
  );

  /// Puts [collegeId]'s [type] menu in the order of [orderedIds], which must name every dish of that menu,
  /// switched-off ones included, exactly once.
  _ida.Future<_itxo2mje.AdminMealDishesResult> reorderMealDishes(
    int collegeId,
    _icqbar6f.MealType type,
    List<int> orderedIds,
  ) => caller.callServerEndpoint<_itxo2mje.AdminMealDishesResult>(
    'admin',
    'reorderMealDishes',
    {
      'collegeId': collegeId,
      'type': type,
      'orderedIds': orderedIds,
    },
  );

  /// Whether an embedder is set up and answers, its model, and how many available listings and services and
  /// open requests have a current vector, an out-of-date one, or none.
  _ida.Future<_i51xki6j.MatchingStatusResult> getMatchingStatus() =>
      caller.callServerEndpoint<_i51xki6j.MatchingStatusResult>(
        'admin',
        'getMatchingStatus',
        {},
      );

  /// Runs the filler now: embeds everything matching can search that lacks a current vector, and answers
  /// with what it did. The run is written to the dashboard's log.
  _ida.Future<_iyqdm3n9.MatchingFillResult> runMatchingFill() =>
      caller.callServerEndpoint<_iyqdm3n9.MatchingFillResult>(
        'admin',
        'runMatchingFill',
        {},
      );

  /// Every rule with its value now, its default and its limits.
  _ida.Future<_i3aa8zfk.SettingsResult> listSettings() =>
      caller.callServerEndpoint<_i3aa8zfk.SettingsResult>(
        'admin',
        'listSettings',
        {},
      );

  /// Changes one rule. [value] is text ("30", "2.5"); a value of the wrong kind or outside the rule's limits is
  /// refused as invalid_input with the rule's key as the field.
  _ida.Future<_i3aa8zfk.SettingsResult> setSetting(
    String key,
    String value,
  ) => caller.callServerEndpoint<_i3aa8zfk.SettingsResult>(
    'admin',
    'setSetting',
    {
      'key': key,
      'value': value,
    },
  );

  /// Puts one rule back to its default.
  _ida.Future<_i3aa8zfk.SettingsResult> resetSetting(String key) =>
      caller.callServerEndpoint<_i3aa8zfk.SettingsResult>(
        'admin',
        'resetSetting',
        {'key': key},
      );

  /// The newest 50 lines, or the 50 before [beforeId].
  _ida.Future<_ip73h6pk.AuditLogResult> listAuditLog({int? beforeId}) =>
      caller.callServerEndpoint<_ip73h6pk.AuditLogResult>(
        'admin',
        'listAuditLog',
        {'beforeId': beforeId},
      );
}

/// {@category Endpoint}
class EndpointBookmarks extends _isc.EndpointRef {
  EndpointBookmarks(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'bookmarks';

  /// Turns the caller's bookmark on [kind] [targetId] on or off. On when already on, or off when already off,
  /// succeeds and changes nothing, so a retry is safe without a request ID. Turning on needs onboarding and an
  /// available listing or service of the caller's college; it tells the owner the first time this student
  /// bookmarks it. Turning off is always allowed.
  _ida.Future<_ifehwmhh.ActionResult> setBookmark(
    _izs46d0v.BookmarkTargetKind kind,
    int targetId,
    bool on,
  ) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'bookmarks',
    'setBookmark',
    {
      'kind': kind,
      'targetId': targetId,
      'on': on,
    },
  );

  /// The ids of everything the caller has bookmarked, as two lists, newest bookmark first: enough for the app to
  /// draw each card's bookmark mark filled or empty.
  _ida.Future<_io5xhpfy.BookmarkIdsResult> getMyBookmarkIds() =>
      caller.callServerEndpoint<_io5xhpfy.BookmarkIdsResult>(
        'bookmarks',
        'getMyBookmarkIds',
        {},
      );

  /// One page of the caller's bookmarks of [kind], newest bookmark first, as full cards: a listing as the
  /// listings' search shows it, a service as searchServices shows it. One taken down but still kept comes with
  /// available = false; one that no longer exists is left out. At most 50 a page.
  _ida.Future<_inaz1w80.MyBookmarksResult> listMyBookmarks(
    _izs46d0v.BookmarkTargetKind kind, {
    String? cursor,
    required int pageSize,
  }) => caller.callServerEndpoint<_inaz1w80.MyBookmarksResult>(
    'bookmarks',
    'listMyBookmarks',
    {
      'kind': kind,
      'cursor': cursor,
      'pageSize': pageSize,
    },
  );
}

/// {@category Endpoint}
class EndpointBusiness extends _isc.EndpointRef {
  EndpointBusiness(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'business';

  /// A page of the Service Hub: the available services of the caller's college. With [query], the services that
  /// hold every word, best match first; without, most ratings first, then newest. [categoryId] narrows to one
  /// category. At most 50 a page. At most 60 searches a minute per student, shared with the listings' search.
  _ida.Future<_ixxr7pge.ServiceSearchResult> searchServices({
    String? query,
    int? categoryId,
    String? cursor,
    required int pageSize,
  }) => caller.callServerEndpoint<_ixxr7pge.ServiceSearchResult>(
    'business',
    'searchServices',
    {
      'query': query,
      'categoryId': categoryId,
      'cursor': cursor,
      'pageSize': pageSize,
    },
  );

  /// One service's page. An available service opens for any onboarded student of its college; any other state
  /// for its owner and staff only; an unlisted one also for a student who bookmarked it, until it is deleted.
  /// Everyone else is refused in the same words as for a service that does not exist.
  _ida.Future<_i3blnr8w.ServiceResult> getService(int serviceId) =>
      caller.callServerEndpoint<_i3blnr8w.ServiceResult>(
        'business',
        'getService',
        {'serviceId': serviceId},
      );

  /// Creates a service; it waits for staff review before it shows on the hub. Needs onboarding, and only a
  /// student may create one (a developer counts as one; college staff do not). A retry with the same request ID
  /// returns the first answer and saves nothing twice.
  _ida.Future<_ib5b5bo1.SubmitServiceResult> submitService(
    _i8rphcb3.ServiceDraft draft,
    String requestId,
  ) => caller.callServerEndpoint<_ib5b5bo1.SubmitServiceResult>(
    'business',
    'submitService',
    {
      'draft': draft,
      'requestId': requestId,
    },
  );

  /// Changes the caller's own service. An unlisted service cannot be changed; a turned-down one goes back to
  /// review. Another student's service and one that does not exist are refused in the same words.
  _ida.Future<_i3blnr8w.ServiceResult> updateMyService(
    int serviceId,
    _i8rphcb3.ServiceDraft draft,
  ) => caller.callServerEndpoint<_i3blnr8w.ServiceResult>(
    'business',
    'updateMyService',
    {
      'serviceId': serviceId,
      'draft': draft,
    },
  );

  /// Everything the caller's own services show their owner: the services with their views, bookmarks and chats
  /// (in all, in the last 14 days, and per day), the latest chats and notifications about them, the caller's
  /// rating and the unlisted-post rule. A student with no services gets empty lists.
  _ida.Future<_id6lz1dc.MyBusinessResult> getMyBusiness() =>
      caller.callServerEndpoint<_id6lz1dc.MyBusinessResult>(
        'business',
        'getMyBusiness',
        {},
      );

  /// The all-time views, bookmarks and chats of the caller's own service [serviceId], one entry per day since it
  /// was created; or, when [serviceId] is null, of the services the dashboard lists added together. Its totals
  /// equal the "in all" figures of getMyBusiness. Another student's service, or one that does not exist, is
  /// refused in the same words.
  _ida.Future<_ikdt0m65.MyBusinessHistoryResult> getMyBusinessHistory({
    int? serviceId,
  }) => caller.callServerEndpoint<_ikdt0m65.MyBusinessHistoryResult>(
    'business',
    'getMyBusinessHistory',
    {'serviceId': serviceId},
  );

  /// The owner takes their own service off the Service Hub. It is deleted for good after the Rules page's
  /// "Keeping an unlisted post" days, exactly as when a developer takes it down. There is no put-back for owners.
  _ida.Future<_ifehwmhh.ActionResult> delistMyService(int serviceId) =>
      caller.callServerEndpoint<_ifehwmhh.ActionResult>(
        'business',
        'delistMyService',
        {'serviceId': serviceId},
      );
}

/// {@category Endpoint}
class EndpointLookingFor extends _isc.EndpointRef {
  EndpointLookingFor(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'lookingFor';

  /// A page of the Bounty Board: the open, unexpired posts of the caller's college, newest first, at most 50.
  /// [query]: posts whose title or details hold every word. [categoryId]: one category. [kind]: item, service
  /// (services and the request-only categories) or request (the request-only categories alone). At most 60
  /// searches a minute per student, shared with the other searches.
  _ida.Future<_i37808vk.RequestSearchResult> searchRequests({
    String? query,
    int? categoryId,
    _i4r8njdj.CategoryKind? kind,
    String? cursor,
    required int pageSize,
  }) => caller.callServerEndpoint<_i37808vk.RequestSearchResult>(
    'lookingFor',
    'searchRequests',
    {
      'query': query,
      'categoryId': categoryId,
      'kind': kind,
      'cursor': cursor,
      'pageSize': pageSize,
    },
  );

  /// One post's page. An open post opens for any onboarded student of its college; a closed one for its
  /// requester, the students who claimed it, and staff. The claims are shown to the requester only. Everyone
  /// else is refused in the same words as for a post that does not exist.
  _ida.Future<_iwzkjltg.RequestResult> getRequest(int postId) =>
      caller.callServerEndpoint<_iwzkjltg.RequestResult>(
        'lookingFor',
        'getRequest',
        {'postId': postId},
      );

  /// Every post of the caller's, in every state, newest first, with claim counts (the Account page).
  _ida.Future<_imet7wni.MyRequestsResult> listMyRequests() =>
      caller.callServerEndpoint<_imet7wni.MyRequestsResult>(
        'lookingFor',
        'listMyRequests',
        {},
      );

  /// The "Already on LCM?" check the app runs when a student presses post: up to five available listings and
  /// services of their college that may already answer the request, best match first. [categoryId] is the
  /// category picked on the form; it sharpens the check and may be left out, in which case [wantsKind] alone
  /// says which kind of thing is wanted. When any are shown, the answer carries the id of the record of this
  /// showing, for recordAnswerChoice and createRequest.
  _ida.Future<_ir50rgux.FindAnswersResult> findAnswers(
    String title,
    String details,
    _i4r8njdj.CategoryKind? wantsKind, {
    int? categoryId,
  }) => caller.callServerEndpoint<_ir50rgux.FindAnswersResult>(
    'lookingFor',
    'findAnswers',
    {
      'title': title,
      'details': details,
      'wantsKind': wantsKind,
      'categoryId': categoryId,
    },
  );

  /// "N students are looking for this": the open requests of other students of the caller's college that the
  /// caller's own listing or service [id] may answer, best match first, at most five, each as its Bounty Board
  /// card with whether the caller already answered it. The app shows them right after a listing is posted and
  /// starts a chat with claimRequest. Empty while the thing is not available. Another student's thing is
  /// refused. Counts as a search for the rate limit.
  _ida.Future<_i4iwovm4.RequestMatchesResult> findRequestsFor(
    _ix0u501z.AnswerTargetKind kind,
    int id,
  ) => caller.callServerEndpoint<_i4iwovm4.RequestMatchesResult>(
    'lookingFor',
    'findRequestsFor',
    {
      'kind': kind,
      'id': id,
    },
  );

  /// What the student did after the "Already on LCM?" sheet: posted anyway, kept editing, or opened or messaged
  /// one of the answers shown ([targetKind] and [targetId] name it).
  _ida.Future<_ifehwmhh.ActionResult> recordAnswerChoice(
    int checkId,
    _i7hhramm.AnswerChoice choice, {
    _ix0u501z.AnswerTargetKind? targetKind,
    int? targetId,
  }) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'lookingFor',
    'recordAnswerChoice',
    {
      'checkId': checkId,
      'choice': choice,
      'targetKind': targetKind,
      'targetId': targetId,
    },
  );

  /// Posts a request on the Bounty Board of the caller's college, open for 30 days. Needs onboarding, and only
  /// a student may post (a developer counts as one; college staff do not). [answerCheckId] links the "Already on
  /// LCM?" record shown before it. A retry with the same request ID returns the first answer and saves nothing
  /// twice.
  _ida.Future<_it4yoz6n.CreateRequestResult> createRequest(
    _il2cx50r.RequestDraft draft,
    String requestId, {
    int? answerCheckId,
  }) => caller.callServerEndpoint<_it4yoz6n.CreateRequestResult>(
    'lookingFor',
    'createRequest',
    {
      'draft': draft,
      'requestId': requestId,
      'answerCheckId': answerCheckId,
    },
  );

  /// Changes the caller's own open post.
  _ida.Future<_iwzkjltg.RequestResult> updateMyRequest(
    int postId,
    _il2cx50r.RequestDraft draft,
  ) => caller.callServerEndpoint<_iwzkjltg.RequestResult>(
    'lookingFor',
    'updateMyRequest',
    {
      'postId': postId,
      'draft': draft,
    },
  );

  /// Answers a post: sends [text] to its requester in a chat about the post and records the claim. Claiming
  /// again sends the message into the same chat and records nothing more. At most 30 messages a minute. A retry
  /// with the same request ID returns the first answer.
  _ida.Future<_ivzrqp07.ClaimRequestResult> claimRequest(
    int postId,
    String text,
    String requestId,
  ) => caller.callServerEndpoint<_ivzrqp07.ClaimRequestResult>(
    'lookingFor',
    'claimRequest',
    {
      'postId': postId,
      'text': text,
      'requestId': requestId,
    },
  );

  /// The requester settles their open post with [claimantId], one of the students who claimed it, and rates
  /// them [stars] (1 to 5) with optional [body] (at most 300 characters). Once only: a second call is refused
  /// and changes nothing. When staff removed the requester's earlier rating of that student, the post settles
  /// without a rating and [stars] may be null.
  _ida.Future<_idbry5mf.SettleRequestResult> settleMyRequest(
    int postId,
    int claimantId,
    int? stars, {
    String? body,
  }) => caller.callServerEndpoint<_idbry5mf.SettleRequestResult>(
    'lookingFor',
    'settleMyRequest',
    {
      'postId': postId,
      'claimantId': claimantId,
      'stars': stars,
      'body': body,
    },
  );

  /// The requester takes their own open post off the board (status expired, expiry now).
  _ida.Future<_iwzkjltg.RequestResult> closeMyRequest(int postId) =>
      caller.callServerEndpoint<_iwzkjltg.RequestResult>(
        'lookingFor',
        'closeMyRequest',
        {'postId': postId},
      );

  /// The requester puts their own open or expired post back on the board for 30 days from now.
  _ida.Future<_iwzkjltg.RequestResult> renewMyRequest(int postId) =>
      caller.callServerEndpoint<_iwzkjltg.RequestResult>(
        'lookingFor',
        'renewMyRequest',
        {'postId': postId},
      );
}

/// {@category Endpoint}
class EndpointAuction extends _isc.EndpointRef {
  EndpointAuction(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'auction';

  /// Places the caller's bid of [amountCents] on an auction. A retry with the same request ID returns the first
  /// decision and saves nothing twice.
  _ida.Future<_i1p7u88b.BidOutcome> placeBid(
    int auctionId,
    int amountCents,
    String requestId,
  ) => caller.callServerEndpoint<_i1p7u88b.BidOutcome>(
    'auction',
    'placeBid',
    {
      'auctionId': auctionId,
      'amountCents': amountCents,
      'requestId': requestId,
    },
  );

  /// One auction as the caller may see it now.
  _ida.Future<_iyyd8ihi.AuctionResult> getAuction(int auctionId) =>
      caller.callServerEndpoint<_iyyd8ihi.AuctionResult>(
        'auction',
        'getAuction',
        {'auctionId': auctionId},
      );

  /// The live stream of one auction: first the auction as it stands, then one event for each saved change.
  _ida.Stream<_ixw45jzz.AuctionEvent> watchAuction(int auctionId) =>
      caller.callStreamingServerEndpoint<
        _ida.Stream<_ixw45jzz.AuctionEvent>,
        _ixw45jzz.AuctionEvent
      >(
        'auction',
        'watchAuction',
        {'auctionId': auctionId},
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

  /// The row "Recommended for you" on Home: listings ranked for the caller, best first. [limit] null means 8; at
  /// most 40, whatever is asked. At most 30 calls a minute per student, counted apart from the searches.
  ///
  /// The answer has no outcome. A refusal (too many calls, a closed account) and a failure both answer with no
  /// cards, and Home then works out a row of its own.
  _ida.Future<_ibukybwa.RecommendedListings> recommendedListings({
    int? limit,
  }) => caller.callServerEndpoint<_ibukybwa.RecommendedListings>(
    'listings',
    'recommendedListings',
    {'limit': limit},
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
  /// auction has an accepted bid. With [saleOutcome] (and [buyerId] for sold_to_student) the seller also says who
  /// bought it, as [setMyListingSale] does, in the same transaction: a refused sale leaves the listing up.
  _ida.Future<_ifehwmhh.ActionResult> delistMyListing(
    int listingId, {
    _ik39k5bi.ListingSaleOutcome? saleOutcome,
    int? buyerId,
  }) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'listings',
    'delistMyListing',
    {
      'listingId': listingId,
      'saleOutcome': saleOutcome,
      'buyerId': buyerId,
    },
  );

  /// Who the caller may name as the buyer of their listing: for a plain listing, each student who chatted with
  /// them about it where both wrote, the most recent chat first; for an auction, its winner only, once it closed
  /// with one. A listing that does not exist and one that is not the caller's are refused in the same words.
  _ida.Future<_igyc0rcj.SaleCandidatesResult> getMySaleCandidates(
    int listingId,
  ) => caller.callServerEndpoint<_igyc0rcj.SaleCandidatesResult>(
    'listings',
    'getMySaleCandidates',
    {'listingId': listingId},
  );

  /// The caller's own listing's sale: what they said became of it, the buyer, and whether it is locked. A
  /// listing that does not exist and one that is not the caller's are refused in the same words.
  _ida.Future<_iodq24ue.ListingSaleResult> getMyListingSale(int listingId) =>
      caller.callServerEndpoint<_iodq24ue.ListingSaleResult>(
        'listings',
        'getMyListingSale',
        {'listingId': listingId},
      );

  /// The caller's own taken-down listings that still exist (a listing is deleted 30 days after it is taken
  /// down), the latest taken down first, each with when it was taken down and its sale as getMyListingSale
  /// gives it: what the caller said became of it, the buyer, and whether it is locked. My listings shows these
  /// rows so a seller can say, or correct, who bought one later.
  _ida.Future<_i0z341or.MyTakenDownListingsResult> listMyTakenDownListings() =>
      caller.callServerEndpoint<_i0z341or.MyTakenDownListingsResult>(
        'listings',
        'listMyTakenDownListings',
        {},
      );

  /// Says, or corrects, who bought the caller's listing after it was taken down: sold_to_student with [buyerId]
  /// (one of getMySaleCandidates), sold_to_someone_else, or did_not_sell. An auction takes only its winner. The
  /// named student is asked to rate the seller; a student who is no longer the buyer loses the right and their
  /// ask. Refused (forbidden) for a listing that does not exist or is not the caller's (the same words), one still
  /// up, an auction's non-winner, and a sale its buyer has rated (locked); invalid_input names buyerId for a
  /// buyer who is not on the list or missing, or given with another outcome.
  _ida.Future<_iodq24ue.ListingSaleResult> setMyListingSale(
    int listingId,
    _ik39k5bi.ListingSaleOutcome outcome, {
    int? buyerId,
  }) => caller.callServerEndpoint<_iodq24ue.ListingSaleResult>(
    'listings',
    'setMyListingSale',
    {
      'listingId': listingId,
      'outcome': outcome,
      'buyerId': buyerId,
    },
  );
}

/// {@category Endpoint}
class EndpointMeals extends _isc.EndpointRef {
  EndpointMeals(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'meals';

  /// Today at the caller's college: the college's day (New York's calendar), the meals served that day, each
  /// with its release time and whether it is still open; the meals other students are giving that can be
  /// claimed now; and the caller's own, what they gave and what they hold today, in any state.
  _ida.Future<_i56ceidr.MealsTodayResult> getMealsToday() =>
      caller.callServerEndpoint<_i56ceidr.MealsTodayResult>(
        'meals',
        'getMealsToday',
        {},
      );

  /// Gives the caller's [type] meal of today, as the dish [dishId] of today's menu ("What did you order?") or
  /// with no dish (null, "Not sure"). It ends by itself at that meal's release time. Refused, in plain words,
  /// when that meal is not served today, when its release time has passed, when the caller already gave that
  /// meal today or has a trade up for it, when the dish is not on today's menu, and when the caller is college
  /// staff. Needs onboarding. A retry with the same request ID returns the first answer.
  _ida.Future<_io3b6e2i.MealOfferResult> offerMeal(
    _icqbar6f.MealType type,
    String requestId, {
    int? dishId,
  }) => caller.callServerEndpoint<_io3b6e2i.MealOfferResult>(
    'meals',
    'offerMeal',
    {
      'type': type,
      'requestId': requestId,
      'dishId': dishId,
    },
  );

  /// Takes the caller's own meal back. Only while nobody has claimed it.
  _ida.Future<_io3b6e2i.MealOfferResult> withdrawMeal(int offerId) =>
      caller.callServerEndpoint<_io3b6e2i.MealOfferResult>(
        'meals',
        'withdrawMeal',
        {'offerId': offerId},
      );

  /// Claims a meal for the caller. The first claim wins. On success LCM writes a status line into the chat
  /// between the two students and tells the giver. Refused, in plain words: the caller's own meal, someone was
  /// faster, the caller already holds a meal of that meal time today (while that rule is on), it is over or was
  /// taken back, another college's meal.
  _ida.Future<_io3b6e2i.MealOfferResult> claimMeal(int offerId) =>
      caller.callServerEndpoint<_io3b6e2i.MealOfferResult>(
        'meals',
        'claimMeal',
        {'offerId': offerId},
      );

  /// The caller gives back a meal they claimed. It is open for a claim again while its release time has not
  /// passed; a status line records it and the giver is told.
  _ida.Future<_io3b6e2i.MealOfferResult> releaseMeal(int offerId) =>
      caller.callServerEndpoint<_io3b6e2i.MealOfferResult>(
        'meals',
        'releaseMeal',
        {'offerId': offerId},
      );

  /// The meal pass of a claimed meal, for its giver and the student who claimed it only. Everyone else is refused
  /// in the same words as for a meal that does not exist.
  _ida.Future<_i6bi52mo.MealPassResult> getMealPass(int offerId) =>
      caller.callServerEndpoint<_i6bi52mo.MealPassResult>(
        'meals',
        'getMealPass',
        {'offerId': offerId},
      );

  /// Asks for the caller's [type] meal of today: one dish of today's menu ([dishId]) or any dish (null), with an
  /// optional short [note]. One live ask per meal time; it ends at the release time. Refused, in plain words:
  /// the meal is not served today or is already free, they already asked, they already hold one (one-claim rule
  /// on), they have a trade up for it, a dish not on today's menu, a note over 140 letters. A retry with the same
  /// request ID returns the first answer.
  _ida.Future<_i3z213dk.MealAskResult> postMealAsk(
    _icqbar6f.MealType type,
    String requestId, {
    int? dishId,
    String? note,
  }) => caller.callServerEndpoint<_i3z213dk.MealAskResult>(
    'meals',
    'postMealAsk',
    {
      'type': type,
      'requestId': requestId,
      'dishId': dishId,
      'note': note,
    },
  );

  /// Deletes the caller's own ask while it is up.
  _ida.Future<_i3z213dk.MealAskResult> deleteMealAsk(int askId) =>
      caller.callServerEndpoint<_i3z213dk.MealAskResult>(
        'meals',
        'deleteMealAsk',
        {'askId': askId},
      );

  /// "Give my meal" on an ask: gives the caller's meal straight to the asker, who holds it at once and is told.
  /// The dish is the one the ask named; for "Any dish", [dishId] of today's menu or none. Refused like offerMeal
  /// and claimMeal together, plus: their own ask, an ask no longer up. A retry with the same request ID returns
  /// the first answer.
  _ida.Future<_io3b6e2i.MealOfferResult> giveMealToAsk(
    int askId,
    String requestId, {
    int? dishId,
  }) => caller.callServerEndpoint<_io3b6e2i.MealOfferResult>(
    'meals',
    'giveMealToAsk',
    {
      'askId': askId,
      'requestId': requestId,
      'dishId': dishId,
    },
  );

  /// Posts a trade of the caller's [type] meal of today: [haveDishId] for [wantDishId] or anything else (null).
  /// LCM pairs it at once with the oldest live post that fits; then the answer carries the meal the caller gets ("received").
  /// A retry with the same request ID returns the first answer.
  _ida.Future<_itmsm39y.MealTradeResult> postMealTrade(
    _icqbar6f.MealType type,
    int haveDishId,
    String requestId, {
    int? wantDishId,
  }) => caller.callServerEndpoint<_itmsm39y.MealTradeResult>(
    'meals',
    'postMealTrade',
    {
      'type': type,
      'haveDishId': haveDishId,
      'requestId': requestId,
      'wantDishId': wantDishId,
    },
  );

  /// Deletes the caller's own trade post while it is up and unpaired.
  _ida.Future<_itmsm39y.MealTradeResult> deleteMealTrade(int tradeId) =>
      caller.callServerEndpoint<_itmsm39y.MealTradeResult>(
        'meals',
        'deleteMealTrade',
        {'tradeId': tradeId},
      );

  /// "Trade" on another student's live post. When it wants one dish the caller gives that dish; when it wants
  /// anything else, [haveDishId] is what the caller has. First tap wins. The answer carries the meal the caller
  /// gets ("received", open its pass). A retry with the same request ID returns the first answer.
  _ida.Future<_itmsm39y.MealTradeResult> takeMealTrade(
    int tradeId,
    String requestId, {
    int? haveDishId,
  }) => caller.callServerEndpoint<_itmsm39y.MealTradeResult>(
    'meals',
    'takeMealTrade',
    {
      'tradeId': tradeId,
      'requestId': requestId,
      'haveDishId': haveDishId,
    },
  );

  /// "Cancel trade" from the pass: [offerId] is either meal of the pair. Both meals go back; the other side is
  /// told and their post (if any) goes back up. Answers with the meal the caller gave, now taken back.
  _ida.Future<_io3b6e2i.MealOfferResult> cancelMealTrade(int offerId) =>
      caller.callServerEndpoint<_io3b6e2i.MealOfferResult>(
        'meals',
        'cancelMealTrade',
        {'offerId': offerId},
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

  /// A page of the caller's notifications, newest first, with the unread count for the bell. [level] is the
  /// caller's app's notice level (notice_levels.dart); null, from an app that knows no levels, counts as 0.
  _ida.Future<_itkgz3gi.NotificationListResult> listMyNotifications({
    String? cursor,
    required int pageSize,
    int? level,
  }) => caller.callServerEndpoint<_itkgz3gi.NotificationListResult>(
    'notifications',
    'listMyNotifications',
    {
      'cursor': cursor,
      'pageSize': pageSize,
      'level': level,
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

  /// Marks every unread notification of the caller as read: the bell's "Mark all read". [level] as in
  /// [listMyNotifications]: what the caller's app cannot show stays unread.
  _ida.Future<_ifehwmhh.ActionResult> markAllMyNotificationsRead({
    int? level,
  }) => caller.callServerEndpoint<_ifehwmhh.ActionResult>(
    'notifications',
    'markAllMyNotificationsRead',
    {'level': level},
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

  /// Turns the Settings switch that covers [kind] on or off, for every kind of that switch at once: the banner, the
  /// bell's number and the push. The in-app notification is saved and listed either way. The kind unknown belongs to
  /// no switch and is refused in words.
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

  /// The kinds the caller has switched off in Settings: every kind of each switch that is off. The bare list has no
  /// room for an outcome, and an empty one would read as "nothing is off", so a failure ends the call with an
  /// LcmFailure.
  _ida.Future<List<_ibcqkenl.NotificationKind>> myNotificationKindsOff() =>
      caller.callServerEndpoint<List<_ibcqkenl.NotificationKind>>(
        'notifications',
        'myNotificationKindsOff',
        {},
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

  /// Starts a stopped database server. It asks for the start passphrase instead of a sign-in, because
  /// while the database is stopped nobody can sign in (ops_service.dart explains). Answers the database
  /// server's status: "starting" right after, "available" a few minutes later. Calling it again while the
  /// server is starting or running changes nothing.
  _ida.Future<_iy2d8348.DatabaseActionResult> startDatabase(
    String passphrase,
  ) => caller.callServerEndpoint<_iy2d8348.DatabaseActionResult>(
    'operations',
    'startDatabase',
    {'passphrase': passphrase},
  );
}

/// {@category Endpoint}
class EndpointRatings extends _isc.EndpointRef {
  EndpointRatings(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'ratings';

  /// A service's average, count and one page of its shown ratings (newest first; [cursor] is the nextCursor of
  /// the page before), the caller's own rating, and whether the caller may rate it and why not. Any student of
  /// the service's college may read an available or unlisted service; its owner may read it in any state, and
  /// may report a rating. A service that does not exist and one the caller may not read are refused alike.
  _ida.Future<_ihosma4p.ServiceRatingsResult> getServiceRatings(
    int serviceId, {
    String? cursor,
    required int pageSize,
  }) => caller.callServerEndpoint<_ihosma4p.ServiceRatingsResult>(
    'ratings',
    'getServiceRatings',
    {
      'serviceId': serviceId,
      'cursor': cursor,
      'pageSize': pageSize,
    },
  );

  /// Rates a service with [stars] (1 to 5) and an optional [body] of up to 300 characters. Rating it again
  /// replaces the earlier stars and text. Refused, with the rule in refusal: not_onboarded, not_found,
  /// own_service, removed (staff removed the caller's rating of it), chat_first.
  _ida.Future<_if9etpnd.RateResult> rateService(
    int serviceId,
    int stars, {
    String? body,
  }) => caller.callServerEndpoint<_if9etpnd.RateResult>(
    'ratings',
    'rateService',
    {
      'serviceId': serviceId,
      'stars': stars,
      'body': body,
    },
  );

  /// The buyer of a listing rates its seller, as [rateService] does: the student the seller named as its buyer,
  /// or the winner of its closed auction, once the two have both written in a chat about the listing. Rating the
  /// seller again replaces the earlier rating, whatever it was based on. Refused, with the rule in refusal:
  /// not_onboarded, not_found (no such listing, or the caller is not its named buyer or its auction's winner;
  /// the two read the same), self (the caller's own listing), canceled (its auction was canceled), not_closed
  /// (its auction is still open), removed (staff removed the caller's rating of this seller), chat_first.
  _ida.Future<_if9etpnd.RateResult> rateListingSeller(
    int listingId,
    int stars, {
    String? body,
  }) => caller.callServerEndpoint<_if9etpnd.RateResult>(
    'ratings',
    'rateListingSeller',
    {
      'listingId': listingId,
      'stars': stars,
      'body': body,
    },
  );

  /// Whether the caller may rate the seller of [listingId] now and why not, with their own rating of that
  /// seller: the chat page's read, which works for an unlisted listing too. A listing that does not exist and
  /// one of another college are refused alike.
  _ida.Future<_i3cljsfv.SellerRatingStatusResult> getListingSellerRating(
    int listingId,
  ) => caller.callServerEndpoint<_i3cljsfv.SellerRatingStatusResult>(
    'ratings',
    'getListingSellerRating',
    {'listingId': listingId},
  );

  /// The caller's own average and count, and one page of the shown ratings about them, newest first, with what
  /// each was based on.
  _ida.Future<_iym4jytl.RatingsAboutMeResult> getRatingsAboutMe({
    String? cursor,
    required int pageSize,
  }) => caller.callServerEndpoint<_iym4jytl.RatingsAboutMeResult>(
    'ratings',
    'getRatingsAboutMe',
    {
      'cursor': cursor,
      'pageSize': pageSize,
    },
  );

  /// Reports a rating of the caller's own service, or about the caller, to staff. Reporting it again changes
  /// nothing. Any other rating is refused in the same words as one that does not exist.
  _ida.Future<_ifehwmhh.ActionResult> reportRating(int ratingId) =>
      caller.callServerEndpoint<_ifehwmhh.ActionResult>(
        'ratings',
        'reportRating',
        {'ratingId': ratingId},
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
    admin = EndpointAdmin(this);
    bookmarks = EndpointBookmarks(this);
    business = EndpointBusiness(this);
    lookingFor = EndpointLookingFor(this);
    auction = EndpointAuction(this);
    listings = EndpointListings(this);
    meals = EndpointMeals(this);
    chat = EndpointChat(this);
    notifications = EndpointNotifications(this);
    operations = EndpointOperations(this);
    ratings = EndpointRatings(this);
  }

  late final EndpointAccount account;

  late final EndpointAdmin admin;

  late final EndpointBookmarks bookmarks;

  late final EndpointBusiness business;

  late final EndpointLookingFor lookingFor;

  late final EndpointAuction auction;

  late final EndpointListings listings;

  late final EndpointMeals meals;

  late final EndpointChat chat;

  late final EndpointNotifications notifications;

  late final EndpointOperations operations;

  late final EndpointRatings ratings;

  @override
  Map<String, _isc.EndpointRef> get endpointRefLookup => {
    'account': account,
    'admin': admin,
    'bookmarks': bookmarks,
    'business': business,
    'lookingFor': lookingFor,
    'auction': auction,
    'listings': listings,
    'meals': meals,
    'chat': chat,
    'notifications': notifications,
    'operations': operations,
    'ratings': ratings,
  };

  @override
  Map<String, _isc.ModuleEndpointCaller> get moduleLookup => {};
}
