/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'accounts/account_result.dart' as _izdtrbpe;
import 'accounts/account_view.dart' as _i054pu60;
import 'accounts/my_posts_result.dart' as _iq6j3n7c;
import 'accounts/student_role.dart' as _idobj5w4;
import 'admin/admin_access.dart' as _ihuj30ec;
import 'admin/admin_access_result.dart' as _il1q3124;
import 'admin/admin_categories_result.dart' as _ior5pmz3;
import 'admin/admin_category_row.dart' as _idru9aqz;
import 'admin/admin_college_row.dart' as _ipnfnqb3;
import 'admin/admin_colleges_result.dart' as _ivanjio6;
import 'admin/admin_listing_row.dart' as _ifefb393;
import 'admin/admin_listings_result.dart' as _is1g8qho;
import 'admin/admin_request_row.dart' as _izpxbjk8;
import 'admin/admin_requests_result.dart' as _i1hg0uwv;
import 'admin/admin_service_row.dart' as _i3l1tmlp;
import 'admin/admin_services_result.dart' as _ixhlb9m9;
import 'admin/admin_student_row.dart' as _ie2p3com;
import 'admin/admin_students_result.dart' as _is1xraia;
import 'admin/audit_entry.dart' as _i9ofkwf2;
import 'admin/audit_log_result.dart' as _ij2hhfrr;
import 'admin/college_summary.dart' as _ibf1q9ir;
import 'admin/college_summary_result.dart' as _ixsjulev;
import 'admin/daily_count.dart' as _id8qceti;
import 'admin/lifetime_activity.dart' as _it3hf7am;
import 'admin/lifetime_activity_result.dart' as _in1lsguy;
import 'admin/login_row.dart' as _i8mekzzt;
import 'admin/logins_result.dart' as _idmfy4ju;
import 'admin/purge_count.dart' as _ialal72z;
import 'admin/purge_report.dart' as _ilv1t6yq;
import 'admin/review_queue_result.dart' as _iysoqd3v;
import 'admin/review_service_row.dart' as _il46wtko;
import 'agents/bid_request_status.dart' as _i8lfm64t;
import 'bookmarks/bookmark_entry.dart' as _irg4fz7g;
import 'bookmarks/bookmark_ids_result.dart' as _i4mxvy5p;
import 'bookmarks/bookmark_target_kind.dart' as _ifljhz6n;
import 'bookmarks/my_bookmarks_result.dart' as _ixhn6gbw;
import 'businesses/looking_for_status.dart' as _ik6o21dl;
import 'businesses/my_business.dart' as _irejowj6;
import 'businesses/my_business_history.dart' as _ikprke15;
import 'businesses/my_business_history_result.dart' as _idxo7mrz;
import 'businesses/my_business_result.dart' as _idp9blpl;
import 'businesses/my_service_chat.dart' as _iv495axd;
import 'businesses/my_service_day.dart' as _iyc928bj;
import 'businesses/my_service_event.dart' as _i71m8snr;
import 'businesses/my_service_row.dart' as _iubkja83;
import 'businesses/service_card.dart' as _il23z3hs;
import 'businesses/service_detail.dart' as _i442y4bm;
import 'businesses/service_draft.dart' as _irnkjocb;
import 'businesses/service_result.dart' as _i82zjzgr;
import 'businesses/service_search_result.dart' as _iuivqpjh;
import 'businesses/service_status.dart' as _i8a1nub1;
import 'businesses/submit_service_result.dart' as _i55y8d6i;
import 'demo/demo_status.dart' as _irx6y4ay;
import 'demo/demo_status_result.dart' as _iwy1aicm;
import 'listings/auction_status.dart' as _i3arxpje;
import 'listings/auction_view.dart' as _iup484e1;
import 'listings/categories_result.dart' as _iu4pwvel;
import 'listings/category_kind.dart' as _iahsstuf;
import 'listings/category_view.dart' as _itj1uida;
import 'listings/create_listing_result.dart' as _ibemcb8w;
import 'listings/listing_card.dart' as _ibqw6njw;
import 'listings/listing_condition.dart' as _ifdcsenh;
import 'listings/listing_detail.dart' as _itqpf1ob;
import 'listings/listing_draft.dart' as _isn2cauo;
import 'listings/listing_result.dart' as _i7s6pip6;
import 'listings/listing_sale.dart' as _i6vqk0sp;
import 'listings/listing_sale_outcome.dart' as _ibu45440;
import 'listings/listing_sale_result.dart' as _if4tv81r;
import 'listings/listing_search_result.dart' as _i4yqqw9m;
import 'listings/listing_sort.dart' as _ita16vni;
import 'listings/listing_status.dart' as _ija20qpq;
import 'listings/my_taken_down_listing.dart' as _io8q3w39;
import 'listings/my_taken_down_listings_result.dart' as _i83a8p76;
import 'listings/sale_candidate.dart' as _ip7pd4jc;
import 'listings/sale_candidates_result.dart' as _i42h0t82;
import 'listings/sale_format.dart' as _i3mfd3q0;
import 'messaging/conversation_context_kind.dart' as _ieb9jydl;
import 'messaging/conversation_event.dart' as _ixyfm4me;
import 'messaging/conversation_list_result.dart' as _ib3lslba;
import 'messaging/conversation_view.dart' as _ii3y65f1;
import 'messaging/message_view.dart' as _ihqd1ayt;
import 'messaging/messages_result.dart' as _i9xjigu6;
import 'messaging/send_message_result.dart' as _ibdlmd0d;
import 'messaging/start_conversation_result.dart' as _iot78jrg;
import 'notifications/auction_follow_source.dart' as _i97wbvux;
import 'notifications/notification_kind.dart' as _ihfeodge;
import 'notifications/notification_list_result.dart' as _ijtu1wmc;
import 'notifications/notification_subject_kind.dart' as _ilkfkruk;
import 'notifications/notification_view.dart' as _ic8owd4q;
import 'operations/cloud_alarm.dart' as _isf66gd5;
import 'operations/cloud_overview.dart' as _imcqazi3;
import 'operations/cloud_overview_result.dart' as _iol6dxvd;
import 'operations/cost_result.dart' as _imyc5ar6;
import 'operations/database_action_result.dart' as _ia251cpc;
import 'operations/database_power.dart' as _iy3j49qa;
import 'operations/email_identity_row.dart' as _icge4g56;
import 'operations/email_service_status.dart' as _im9zz142;
import 'operations/machine_health.dart' as _ixfdbmbf;
import 'operations/photo_storage.dart' as _ixpz4n7x;
import 'operations/queue_figures.dart' as _il3yxiqb;
import 'operations/system_health.dart' as _i6dcmj6f;
import 'operations/system_health_result.dart' as _id8dlru1;
import 'operations/system_status.dart' as _ijy4q1g0;
import 'photos/photo_purpose.dart' as _ip6eua7a;
import 'photos/photo_status.dart' as _inyq1lch;
import 'ratings/admin_rating_row.dart' as _iapl6s3f;
import 'ratings/admin_ratings_result.dart' as _iotdm0by;
import 'ratings/rate_result.dart' as _ir2bma66;
import 'ratings/rating_about_me.dart' as _iaimgji7;
import 'ratings/rating_basis_kind.dart' as _ib0yy6oh;
import 'ratings/rating_filter.dart' as _i94ot426;
import 'ratings/rating_refusal.dart' as _ijg6gjp5;
import 'ratings/rating_view.dart' as _if5zv7kj;
import 'ratings/ratings_about_me_result.dart' as _iagsx27f;
import 'ratings/seller_rating_status.dart' as _iot0z26f;
import 'ratings/seller_rating_status_result.dart' as _ido7zqey;
import 'ratings/service_ratings.dart' as _izoq6r0n;
import 'ratings/service_ratings_result.dart' as _ixa1s228;
import 'settings/setting_kind.dart' as _i15d2qcx;
import 'settings/setting_row.dart' as _iccmge69;
import 'settings/settings_result.dart' as _icnqc47d;
import 'shared/action_result.dart' as _izix4pg5;
import 'shared/lcm_failure.dart' as _igem3nan;
import 'shared/outcome.dart' as _iuxtutzl;
import 'shared/outcome_code.dart' as _ie6uhax6;
export 'accounts/account_result.dart';
export 'accounts/account_view.dart';
export 'accounts/my_posts_result.dart';
export 'accounts/student_role.dart';
export 'admin/admin_access.dart';
export 'admin/admin_access_result.dart';
export 'admin/admin_categories_result.dart';
export 'admin/admin_category_row.dart';
export 'admin/admin_college_row.dart';
export 'admin/admin_colleges_result.dart';
export 'admin/admin_listing_row.dart';
export 'admin/admin_listings_result.dart';
export 'admin/admin_request_row.dart';
export 'admin/admin_requests_result.dart';
export 'admin/admin_service_row.dart';
export 'admin/admin_services_result.dart';
export 'admin/admin_student_row.dart';
export 'admin/admin_students_result.dart';
export 'admin/audit_entry.dart';
export 'admin/audit_log_result.dart';
export 'admin/college_summary.dart';
export 'admin/college_summary_result.dart';
export 'admin/daily_count.dart';
export 'admin/lifetime_activity.dart';
export 'admin/lifetime_activity_result.dart';
export 'admin/login_row.dart';
export 'admin/logins_result.dart';
export 'admin/purge_count.dart';
export 'admin/purge_report.dart';
export 'admin/review_queue_result.dart';
export 'admin/review_service_row.dart';
export 'agents/bid_request_status.dart';
export 'bookmarks/bookmark_entry.dart';
export 'bookmarks/bookmark_ids_result.dart';
export 'bookmarks/bookmark_target_kind.dart';
export 'bookmarks/my_bookmarks_result.dart';
export 'businesses/looking_for_status.dart';
export 'businesses/my_business.dart';
export 'businesses/my_business_history.dart';
export 'businesses/my_business_history_result.dart';
export 'businesses/my_business_result.dart';
export 'businesses/my_service_chat.dart';
export 'businesses/my_service_day.dart';
export 'businesses/my_service_event.dart';
export 'businesses/my_service_row.dart';
export 'businesses/service_card.dart';
export 'businesses/service_detail.dart';
export 'businesses/service_draft.dart';
export 'businesses/service_result.dart';
export 'businesses/service_search_result.dart';
export 'businesses/service_status.dart';
export 'businesses/submit_service_result.dart';
export 'demo/demo_status.dart';
export 'demo/demo_status_result.dart';
export 'listings/auction_status.dart';
export 'listings/auction_view.dart';
export 'listings/categories_result.dart';
export 'listings/category_kind.dart';
export 'listings/category_view.dart';
export 'listings/create_listing_result.dart';
export 'listings/listing_card.dart';
export 'listings/listing_condition.dart';
export 'listings/listing_detail.dart';
export 'listings/listing_draft.dart';
export 'listings/listing_result.dart';
export 'listings/listing_sale.dart';
export 'listings/listing_sale_outcome.dart';
export 'listings/listing_sale_result.dart';
export 'listings/listing_search_result.dart';
export 'listings/listing_sort.dart';
export 'listings/listing_status.dart';
export 'listings/my_taken_down_listing.dart';
export 'listings/my_taken_down_listings_result.dart';
export 'listings/sale_candidate.dart';
export 'listings/sale_candidates_result.dart';
export 'listings/sale_format.dart';
export 'messaging/conversation_context_kind.dart';
export 'messaging/conversation_event.dart';
export 'messaging/conversation_list_result.dart';
export 'messaging/conversation_view.dart';
export 'messaging/message_view.dart';
export 'messaging/messages_result.dart';
export 'messaging/send_message_result.dart';
export 'messaging/start_conversation_result.dart';
export 'notifications/auction_follow_source.dart';
export 'notifications/notification_kind.dart';
export 'notifications/notification_list_result.dart';
export 'notifications/notification_subject_kind.dart';
export 'notifications/notification_view.dart';
export 'operations/cloud_alarm.dart';
export 'operations/cloud_overview.dart';
export 'operations/cloud_overview_result.dart';
export 'operations/cost_result.dart';
export 'operations/database_action_result.dart';
export 'operations/database_power.dart';
export 'operations/email_identity_row.dart';
export 'operations/email_service_status.dart';
export 'operations/machine_health.dart';
export 'operations/photo_storage.dart';
export 'operations/queue_figures.dart';
export 'operations/system_health.dart';
export 'operations/system_health_result.dart';
export 'operations/system_status.dart';
export 'photos/photo_purpose.dart';
export 'photos/photo_status.dart';
export 'ratings/admin_rating_row.dart';
export 'ratings/admin_ratings_result.dart';
export 'ratings/rate_result.dart';
export 'ratings/rating_about_me.dart';
export 'ratings/rating_basis_kind.dart';
export 'ratings/rating_filter.dart';
export 'ratings/rating_refusal.dart';
export 'ratings/rating_view.dart';
export 'ratings/ratings_about_me_result.dart';
export 'ratings/seller_rating_status.dart';
export 'ratings/seller_rating_status_result.dart';
export 'ratings/service_ratings.dart';
export 'ratings/service_ratings_result.dart';
export 'settings/setting_kind.dart';
export 'settings/setting_row.dart';
export 'settings/settings_result.dart';
export 'shared/action_result.dart';
export 'shared/lcm_failure.dart';
export 'shared/outcome.dart';
export 'shared/outcome_code.dart';
export 'client.dart';

class Protocol extends _isc.SerializationManager
    implements _isc.ProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._();

  @override
  _isc.ProtocolDeserialization get deserializationMetadata =>
      _isc.ProtocolDeserialization.cached(
        this,
        types: const [
          _isc.getType<_izdtrbpe.AccountResult>,
          _isc.getType<_i054pu60.AccountView>,
          _isc.getType<_iq6j3n7c.MyPostsResult>,
          _isc.getType<_idobj5w4.StudentRole>,
          _isc.getType<_ihuj30ec.AdminAccess>,
          _isc.getType<_il1q3124.AdminAccessResult>,
          _isc.getType<_ior5pmz3.AdminCategoriesResult>,
          _isc.getType<_idru9aqz.AdminCategoryRow>,
          _isc.getType<_ipnfnqb3.AdminCollegeRow>,
          _isc.getType<_ivanjio6.AdminCollegesResult>,
          _isc.getType<_ifefb393.AdminListingRow>,
          _isc.getType<_is1g8qho.AdminListingsResult>,
          _isc.getType<_izpxbjk8.AdminRequestRow>,
          _isc.getType<_i1hg0uwv.AdminRequestsResult>,
          _isc.getType<_i3l1tmlp.AdminServiceRow>,
          _isc.getType<_ixhlb9m9.AdminServicesResult>,
          _isc.getType<_ie2p3com.AdminStudentRow>,
          _isc.getType<_is1xraia.AdminStudentsResult>,
          _isc.getType<_i9ofkwf2.AuditEntry>,
          _isc.getType<_ij2hhfrr.AuditLogResult>,
          _isc.getType<_ibf1q9ir.CollegeSummary>,
          _isc.getType<_ixsjulev.CollegeSummaryResult>,
          _isc.getType<_id8qceti.DailyCount>,
          _isc.getType<_it3hf7am.LifetimeActivity>,
          _isc.getType<_in1lsguy.LifetimeActivityResult>,
          _isc.getType<_i8mekzzt.LoginRow>,
          _isc.getType<_idmfy4ju.LoginsResult>,
          _isc.getType<_ialal72z.PurgeCount>,
          _isc.getType<_ilv1t6yq.PurgeReport>,
          _isc.getType<_iysoqd3v.ReviewQueueResult>,
          _isc.getType<_il46wtko.ReviewServiceRow>,
          _isc.getType<_i8lfm64t.BidRequestStatus>,
          _isc.getType<_irg4fz7g.BookmarkEntry>,
          _isc.getType<_i4mxvy5p.BookmarkIdsResult>,
          _isc.getType<_ifljhz6n.BookmarkTargetKind>,
          _isc.getType<_ixhn6gbw.MyBookmarksResult>,
          _isc.getType<_ik6o21dl.LookingForStatus>,
          _isc.getType<_irejowj6.MyBusiness>,
          _isc.getType<_ikprke15.MyBusinessHistory>,
          _isc.getType<_idxo7mrz.MyBusinessHistoryResult>,
          _isc.getType<_idp9blpl.MyBusinessResult>,
          _isc.getType<_iv495axd.MyServiceChat>,
          _isc.getType<_iyc928bj.MyServiceDay>,
          _isc.getType<_i71m8snr.MyServiceEvent>,
          _isc.getType<_iubkja83.MyServiceRow>,
          _isc.getType<_il23z3hs.ServiceCard>,
          _isc.getType<_i442y4bm.ServiceDetail>,
          _isc.getType<_irnkjocb.ServiceDraft>,
          _isc.getType<_i82zjzgr.ServiceResult>,
          _isc.getType<_iuivqpjh.ServiceSearchResult>,
          _isc.getType<_i8a1nub1.ServiceStatus>,
          _isc.getType<_i55y8d6i.SubmitServiceResult>,
          _isc.getType<_irx6y4ay.DemoStatus>,
          _isc.getType<_iwy1aicm.DemoStatusResult>,
          _isc.getType<_i3arxpje.AuctionStatus>,
          _isc.getType<_iup484e1.AuctionView>,
          _isc.getType<_iu4pwvel.CategoriesResult>,
          _isc.getType<_iahsstuf.CategoryKind>,
          _isc.getType<_itj1uida.CategoryView>,
          _isc.getType<_ibemcb8w.CreateListingResult>,
          _isc.getType<_ibqw6njw.ListingCard>,
          _isc.getType<_ifdcsenh.ListingCondition>,
          _isc.getType<_itqpf1ob.ListingDetail>,
          _isc.getType<_isn2cauo.ListingDraft>,
          _isc.getType<_i7s6pip6.ListingResult>,
          _isc.getType<_i6vqk0sp.ListingSale>,
          _isc.getType<_ibu45440.ListingSaleOutcome>,
          _isc.getType<_if4tv81r.ListingSaleResult>,
          _isc.getType<_i4yqqw9m.ListingSearchResult>,
          _isc.getType<_ita16vni.ListingSort>,
          _isc.getType<_ija20qpq.ListingStatus>,
          _isc.getType<_io8q3w39.MyTakenDownListing>,
          _isc.getType<_i83a8p76.MyTakenDownListingsResult>,
          _isc.getType<_ip7pd4jc.SaleCandidate>,
          _isc.getType<_i42h0t82.SaleCandidatesResult>,
          _isc.getType<_i3mfd3q0.SaleFormat>,
          _isc.getType<_ieb9jydl.ConversationContextKind>,
          _isc.getType<_ixyfm4me.ConversationEvent>,
          _isc.getType<_ib3lslba.ConversationListResult>,
          _isc.getType<_ii3y65f1.ConversationView>,
          _isc.getType<_ihqd1ayt.MessageView>,
          _isc.getType<_i9xjigu6.MessagesResult>,
          _isc.getType<_ibdlmd0d.SendMessageResult>,
          _isc.getType<_iot78jrg.StartConversationResult>,
          _isc.getType<_i97wbvux.AuctionFollowSource>,
          _isc.getType<_ihfeodge.NotificationKind>,
          _isc.getType<_ijtu1wmc.NotificationListResult>,
          _isc.getType<_ilkfkruk.NotificationSubjectKind>,
          _isc.getType<_ic8owd4q.NotificationView>,
          _isc.getType<_isf66gd5.CloudAlarm>,
          _isc.getType<_imcqazi3.CloudOverview>,
          _isc.getType<_iol6dxvd.CloudOverviewResult>,
          _isc.getType<_imyc5ar6.CostResult>,
          _isc.getType<_ia251cpc.DatabaseActionResult>,
          _isc.getType<_iy3j49qa.DatabasePower>,
          _isc.getType<_icge4g56.EmailIdentityRow>,
          _isc.getType<_im9zz142.EmailServiceStatus>,
          _isc.getType<_ixfdbmbf.MachineHealth>,
          _isc.getType<_ixpz4n7x.PhotoStorage>,
          _isc.getType<_il3yxiqb.QueueFigures>,
          _isc.getType<_i6dcmj6f.SystemHealth>,
          _isc.getType<_id8dlru1.SystemHealthResult>,
          _isc.getType<_ijy4q1g0.SystemStatus>,
          _isc.getType<_ip6eua7a.PhotoPurpose>,
          _isc.getType<_inyq1lch.PhotoStatus>,
          _isc.getType<_iapl6s3f.AdminRatingRow>,
          _isc.getType<_iotdm0by.AdminRatingsResult>,
          _isc.getType<_ir2bma66.RateResult>,
          _isc.getType<_iaimgji7.RatingAboutMe>,
          _isc.getType<_ib0yy6oh.RatingBasisKind>,
          _isc.getType<_i94ot426.RatingFilter>,
          _isc.getType<_ijg6gjp5.RatingRefusal>,
          _isc.getType<_if5zv7kj.RatingView>,
          _isc.getType<_iagsx27f.RatingsAboutMeResult>,
          _isc.getType<_iot0z26f.SellerRatingStatus>,
          _isc.getType<_ido7zqey.SellerRatingStatusResult>,
          _isc.getType<_izoq6r0n.ServiceRatings>,
          _isc.getType<_ixa1s228.ServiceRatingsResult>,
          _isc.getType<_i15d2qcx.SettingKind>,
          _isc.getType<_iccmge69.SettingRow>,
          _isc.getType<_icnqc47d.SettingsResult>,
          _isc.getType<_izix4pg5.ActionResult>,
          _isc.getType<_igem3nan.LcmFailure>,
          _isc.getType<_iuxtutzl.Outcome>,
          _isc.getType<_ie6uhax6.OutcomeCode>,
          _isc.getType<_izdtrbpe.AccountResult?>,
          _isc.getType<_i054pu60.AccountView?>,
          _isc.getType<_iq6j3n7c.MyPostsResult?>,
          _isc.getType<_idobj5w4.StudentRole?>,
          _isc.getType<_ihuj30ec.AdminAccess?>,
          _isc.getType<_il1q3124.AdminAccessResult?>,
          _isc.getType<_ior5pmz3.AdminCategoriesResult?>,
          _isc.getType<_idru9aqz.AdminCategoryRow?>,
          _isc.getType<_ipnfnqb3.AdminCollegeRow?>,
          _isc.getType<_ivanjio6.AdminCollegesResult?>,
          _isc.getType<_ifefb393.AdminListingRow?>,
          _isc.getType<_is1g8qho.AdminListingsResult?>,
          _isc.getType<_izpxbjk8.AdminRequestRow?>,
          _isc.getType<_i1hg0uwv.AdminRequestsResult?>,
          _isc.getType<_i3l1tmlp.AdminServiceRow?>,
          _isc.getType<_ixhlb9m9.AdminServicesResult?>,
          _isc.getType<_ie2p3com.AdminStudentRow?>,
          _isc.getType<_is1xraia.AdminStudentsResult?>,
          _isc.getType<_i9ofkwf2.AuditEntry?>,
          _isc.getType<_ij2hhfrr.AuditLogResult?>,
          _isc.getType<_ibf1q9ir.CollegeSummary?>,
          _isc.getType<_ixsjulev.CollegeSummaryResult?>,
          _isc.getType<_id8qceti.DailyCount?>,
          _isc.getType<_it3hf7am.LifetimeActivity?>,
          _isc.getType<_in1lsguy.LifetimeActivityResult?>,
          _isc.getType<_i8mekzzt.LoginRow?>,
          _isc.getType<_idmfy4ju.LoginsResult?>,
          _isc.getType<_ialal72z.PurgeCount?>,
          _isc.getType<_ilv1t6yq.PurgeReport?>,
          _isc.getType<_iysoqd3v.ReviewQueueResult?>,
          _isc.getType<_il46wtko.ReviewServiceRow?>,
          _isc.getType<_i8lfm64t.BidRequestStatus?>,
          _isc.getType<_irg4fz7g.BookmarkEntry?>,
          _isc.getType<_i4mxvy5p.BookmarkIdsResult?>,
          _isc.getType<_ifljhz6n.BookmarkTargetKind?>,
          _isc.getType<_ixhn6gbw.MyBookmarksResult?>,
          _isc.getType<_ik6o21dl.LookingForStatus?>,
          _isc.getType<_irejowj6.MyBusiness?>,
          _isc.getType<_ikprke15.MyBusinessHistory?>,
          _isc.getType<_idxo7mrz.MyBusinessHistoryResult?>,
          _isc.getType<_idp9blpl.MyBusinessResult?>,
          _isc.getType<_iv495axd.MyServiceChat?>,
          _isc.getType<_iyc928bj.MyServiceDay?>,
          _isc.getType<_i71m8snr.MyServiceEvent?>,
          _isc.getType<_iubkja83.MyServiceRow?>,
          _isc.getType<_il23z3hs.ServiceCard?>,
          _isc.getType<_i442y4bm.ServiceDetail?>,
          _isc.getType<_irnkjocb.ServiceDraft?>,
          _isc.getType<_i82zjzgr.ServiceResult?>,
          _isc.getType<_iuivqpjh.ServiceSearchResult?>,
          _isc.getType<_i8a1nub1.ServiceStatus?>,
          _isc.getType<_i55y8d6i.SubmitServiceResult?>,
          _isc.getType<_irx6y4ay.DemoStatus?>,
          _isc.getType<_iwy1aicm.DemoStatusResult?>,
          _isc.getType<_i3arxpje.AuctionStatus?>,
          _isc.getType<_iup484e1.AuctionView?>,
          _isc.getType<_iu4pwvel.CategoriesResult?>,
          _isc.getType<_iahsstuf.CategoryKind?>,
          _isc.getType<_itj1uida.CategoryView?>,
          _isc.getType<_ibemcb8w.CreateListingResult?>,
          _isc.getType<_ibqw6njw.ListingCard?>,
          _isc.getType<_ifdcsenh.ListingCondition?>,
          _isc.getType<_itqpf1ob.ListingDetail?>,
          _isc.getType<_isn2cauo.ListingDraft?>,
          _isc.getType<_i7s6pip6.ListingResult?>,
          _isc.getType<_i6vqk0sp.ListingSale?>,
          _isc.getType<_ibu45440.ListingSaleOutcome?>,
          _isc.getType<_if4tv81r.ListingSaleResult?>,
          _isc.getType<_i4yqqw9m.ListingSearchResult?>,
          _isc.getType<_ita16vni.ListingSort?>,
          _isc.getType<_ija20qpq.ListingStatus?>,
          _isc.getType<_io8q3w39.MyTakenDownListing?>,
          _isc.getType<_i83a8p76.MyTakenDownListingsResult?>,
          _isc.getType<_ip7pd4jc.SaleCandidate?>,
          _isc.getType<_i42h0t82.SaleCandidatesResult?>,
          _isc.getType<_i3mfd3q0.SaleFormat?>,
          _isc.getType<_ieb9jydl.ConversationContextKind?>,
          _isc.getType<_ixyfm4me.ConversationEvent?>,
          _isc.getType<_ib3lslba.ConversationListResult?>,
          _isc.getType<_ii3y65f1.ConversationView?>,
          _isc.getType<_ihqd1ayt.MessageView?>,
          _isc.getType<_i9xjigu6.MessagesResult?>,
          _isc.getType<_ibdlmd0d.SendMessageResult?>,
          _isc.getType<_iot78jrg.StartConversationResult?>,
          _isc.getType<_i97wbvux.AuctionFollowSource?>,
          _isc.getType<_ihfeodge.NotificationKind?>,
          _isc.getType<_ijtu1wmc.NotificationListResult?>,
          _isc.getType<_ilkfkruk.NotificationSubjectKind?>,
          _isc.getType<_ic8owd4q.NotificationView?>,
          _isc.getType<_isf66gd5.CloudAlarm?>,
          _isc.getType<_imcqazi3.CloudOverview?>,
          _isc.getType<_iol6dxvd.CloudOverviewResult?>,
          _isc.getType<_imyc5ar6.CostResult?>,
          _isc.getType<_ia251cpc.DatabaseActionResult?>,
          _isc.getType<_iy3j49qa.DatabasePower?>,
          _isc.getType<_icge4g56.EmailIdentityRow?>,
          _isc.getType<_im9zz142.EmailServiceStatus?>,
          _isc.getType<_ixfdbmbf.MachineHealth?>,
          _isc.getType<_ixpz4n7x.PhotoStorage?>,
          _isc.getType<_il3yxiqb.QueueFigures?>,
          _isc.getType<_i6dcmj6f.SystemHealth?>,
          _isc.getType<_id8dlru1.SystemHealthResult?>,
          _isc.getType<_ijy4q1g0.SystemStatus?>,
          _isc.getType<_ip6eua7a.PhotoPurpose?>,
          _isc.getType<_inyq1lch.PhotoStatus?>,
          _isc.getType<_iapl6s3f.AdminRatingRow?>,
          _isc.getType<_iotdm0by.AdminRatingsResult?>,
          _isc.getType<_ir2bma66.RateResult?>,
          _isc.getType<_iaimgji7.RatingAboutMe?>,
          _isc.getType<_ib0yy6oh.RatingBasisKind?>,
          _isc.getType<_i94ot426.RatingFilter?>,
          _isc.getType<_ijg6gjp5.RatingRefusal?>,
          _isc.getType<_if5zv7kj.RatingView?>,
          _isc.getType<_iagsx27f.RatingsAboutMeResult?>,
          _isc.getType<_iot0z26f.SellerRatingStatus?>,
          _isc.getType<_ido7zqey.SellerRatingStatusResult?>,
          _isc.getType<_izoq6r0n.ServiceRatings?>,
          _isc.getType<_ixa1s228.ServiceRatingsResult?>,
          _isc.getType<_i15d2qcx.SettingKind?>,
          _isc.getType<_iccmge69.SettingRow?>,
          _isc.getType<_icnqc47d.SettingsResult?>,
          _isc.getType<_izix4pg5.ActionResult?>,
          _isc.getType<_igem3nan.LcmFailure?>,
          _isc.getType<_iuxtutzl.Outcome?>,
          _isc.getType<_ie6uhax6.OutcomeCode?>,
          _isc.getType<List<_ibqw6njw.ListingCard>>,
          _isc.getType<List<_idru9aqz.AdminCategoryRow>>,
          _isc.getType<List<String>>,
          _isc.getType<List<_ipnfnqb3.AdminCollegeRow>>,
          _isc.getType<List<_ifefb393.AdminListingRow>>,
          _isc.getType<List<_izpxbjk8.AdminRequestRow>>,
          _isc.getType<List<_i3l1tmlp.AdminServiceRow>>,
          _isc.getType<List<_ie2p3com.AdminStudentRow>>,
          _isc.getType<List<_i9ofkwf2.AuditEntry>>,
          _isc.getType<List<_id8qceti.DailyCount>>,
          _isc.getType<List<_i8mekzzt.LoginRow>>,
          _isc.getType<List<_ialal72z.PurgeCount>>,
          _isc.getType<List<_il46wtko.ReviewServiceRow>>,
          _isc.getType<List<int>>,
          _isc.getType<List<_irg4fz7g.BookmarkEntry>>,
          _isc.getType<List<_iubkja83.MyServiceRow>>,
          _isc.getType<List<_iv495axd.MyServiceChat>>,
          _isc.getType<List<_i71m8snr.MyServiceEvent>>,
          _isc.getType<List<_iyc928bj.MyServiceDay>>,
          _isc.getType<List<_il23z3hs.ServiceCard>>,
          _isc.getType<List<_itj1uida.CategoryView>>,
          _isc.getType<List<_io8q3w39.MyTakenDownListing>>,
          _isc.getType<List<_ip7pd4jc.SaleCandidate>>,
          _isc.getType<List<_ii3y65f1.ConversationView>>,
          _isc.getType<List<_ihqd1ayt.MessageView>>,
          _isc.getType<List<_ic8owd4q.NotificationView>>,
          _isc.getType<List<_isf66gd5.CloudAlarm>>,
          _isc.getType<List<_isf66gd5.CloudAlarm>?>,
          _isc.getType<List<_il3yxiqb.QueueFigures>>,
          _isc.getType<List<_icge4g56.EmailIdentityRow>>,
          _isc.getType<List<_iapl6s3f.AdminRatingRow>>,
          _isc.getType<List<_iaimgji7.RatingAboutMe>>,
          _isc.getType<List<_if5zv7kj.RatingView>>,
          _isc.getType<List<_iccmge69.SettingRow>>,
          _isc.getType<List<String>>,
          _isc.getType<List<int>>,
          _isc.getType<List<String>?>,
        ],
        modules: const [],
        classNames: const [
          'AccountResult',
          'AccountView',
          'MyPostsResult',
          'StudentRole',
          'AdminAccess',
          'AdminAccessResult',
          'AdminCategoriesResult',
          'AdminCategoryRow',
          'AdminCollegeRow',
          'AdminCollegesResult',
          'AdminListingRow',
          'AdminListingsResult',
          'AdminRequestRow',
          'AdminRequestsResult',
          'AdminServiceRow',
          'AdminServicesResult',
          'AdminStudentRow',
          'AdminStudentsResult',
          'AuditEntry',
          'AuditLogResult',
          'CollegeSummary',
          'CollegeSummaryResult',
          'DailyCount',
          'LifetimeActivity',
          'LifetimeActivityResult',
          'LoginRow',
          'LoginsResult',
          'PurgeCount',
          'PurgeReport',
          'ReviewQueueResult',
          'ReviewServiceRow',
          'BidRequestStatus',
          'BookmarkEntry',
          'BookmarkIdsResult',
          'BookmarkTargetKind',
          'MyBookmarksResult',
          'LookingForStatus',
          'MyBusiness',
          'MyBusinessHistory',
          'MyBusinessHistoryResult',
          'MyBusinessResult',
          'MyServiceChat',
          'MyServiceDay',
          'MyServiceEvent',
          'MyServiceRow',
          'ServiceCard',
          'ServiceDetail',
          'ServiceDraft',
          'ServiceResult',
          'ServiceSearchResult',
          'ServiceStatus',
          'SubmitServiceResult',
          'DemoStatus',
          'DemoStatusResult',
          'AuctionStatus',
          'AuctionView',
          'CategoriesResult',
          'CategoryKind',
          'CategoryView',
          'CreateListingResult',
          'ListingCard',
          'ListingCondition',
          'ListingDetail',
          'ListingDraft',
          'ListingResult',
          'ListingSale',
          'ListingSaleOutcome',
          'ListingSaleResult',
          'ListingSearchResult',
          'ListingSort',
          'ListingStatus',
          'MyTakenDownListing',
          'MyTakenDownListingsResult',
          'SaleCandidate',
          'SaleCandidatesResult',
          'SaleFormat',
          'ConversationContextKind',
          'ConversationEvent',
          'ConversationListResult',
          'ConversationView',
          'MessageView',
          'MessagesResult',
          'SendMessageResult',
          'StartConversationResult',
          'AuctionFollowSource',
          'NotificationKind',
          'NotificationListResult',
          'NotificationSubjectKind',
          'NotificationView',
          'CloudAlarm',
          'CloudOverview',
          'CloudOverviewResult',
          'CostResult',
          'DatabaseActionResult',
          'DatabasePower',
          'EmailIdentityRow',
          'EmailServiceStatus',
          'MachineHealth',
          'PhotoStorage',
          'QueueFigures',
          'SystemHealth',
          'SystemHealthResult',
          'SystemStatus',
          'PhotoPurpose',
          'PhotoStatus',
          'AdminRatingRow',
          'AdminRatingsResult',
          'RateResult',
          'RatingAboutMe',
          'RatingBasisKind',
          'RatingFilter',
          'RatingRefusal',
          'RatingView',
          'RatingsAboutMeResult',
          'SellerRatingStatus',
          'SellerRatingStatusResult',
          'ServiceRatings',
          'ServiceRatingsResult',
          'SettingKind',
          'SettingRow',
          'SettingsResult',
          'ActionResult',
          'LcmFailure',
          'Outcome',
          'OutcomeCode',
        ],
      );

  static String? getClassNameFromObjectJson(dynamic data) =>
      _isc.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _isc.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _isc.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _izdtrbpe.AccountResult) {
      return _izdtrbpe.AccountResult.fromJson(data) as T;
    }
    if (t == _i054pu60.AccountView) {
      return _i054pu60.AccountView.fromJson(data) as T;
    }
    if (t == _iq6j3n7c.MyPostsResult) {
      return _iq6j3n7c.MyPostsResult.fromJson(data) as T;
    }
    if (t == _idobj5w4.StudentRole) {
      return _idobj5w4.StudentRole.fromJson(data) as T;
    }
    if (t == _ihuj30ec.AdminAccess) {
      return _ihuj30ec.AdminAccess.fromJson(data) as T;
    }
    if (t == _il1q3124.AdminAccessResult) {
      return _il1q3124.AdminAccessResult.fromJson(data) as T;
    }
    if (t == _ior5pmz3.AdminCategoriesResult) {
      return _ior5pmz3.AdminCategoriesResult.fromJson(data) as T;
    }
    if (t == _idru9aqz.AdminCategoryRow) {
      return _idru9aqz.AdminCategoryRow.fromJson(data) as T;
    }
    if (t == _ipnfnqb3.AdminCollegeRow) {
      return _ipnfnqb3.AdminCollegeRow.fromJson(data) as T;
    }
    if (t == _ivanjio6.AdminCollegesResult) {
      return _ivanjio6.AdminCollegesResult.fromJson(data) as T;
    }
    if (t == _ifefb393.AdminListingRow) {
      return _ifefb393.AdminListingRow.fromJson(data) as T;
    }
    if (t == _is1g8qho.AdminListingsResult) {
      return _is1g8qho.AdminListingsResult.fromJson(data) as T;
    }
    if (t == _izpxbjk8.AdminRequestRow) {
      return _izpxbjk8.AdminRequestRow.fromJson(data) as T;
    }
    if (t == _i1hg0uwv.AdminRequestsResult) {
      return _i1hg0uwv.AdminRequestsResult.fromJson(data) as T;
    }
    if (t == _i3l1tmlp.AdminServiceRow) {
      return _i3l1tmlp.AdminServiceRow.fromJson(data) as T;
    }
    if (t == _ixhlb9m9.AdminServicesResult) {
      return _ixhlb9m9.AdminServicesResult.fromJson(data) as T;
    }
    if (t == _ie2p3com.AdminStudentRow) {
      return _ie2p3com.AdminStudentRow.fromJson(data) as T;
    }
    if (t == _is1xraia.AdminStudentsResult) {
      return _is1xraia.AdminStudentsResult.fromJson(data) as T;
    }
    if (t == _i9ofkwf2.AuditEntry) {
      return _i9ofkwf2.AuditEntry.fromJson(data) as T;
    }
    if (t == _ij2hhfrr.AuditLogResult) {
      return _ij2hhfrr.AuditLogResult.fromJson(data) as T;
    }
    if (t == _ibf1q9ir.CollegeSummary) {
      return _ibf1q9ir.CollegeSummary.fromJson(data) as T;
    }
    if (t == _ixsjulev.CollegeSummaryResult) {
      return _ixsjulev.CollegeSummaryResult.fromJson(data) as T;
    }
    if (t == _id8qceti.DailyCount) {
      return _id8qceti.DailyCount.fromJson(data) as T;
    }
    if (t == _it3hf7am.LifetimeActivity) {
      return _it3hf7am.LifetimeActivity.fromJson(data) as T;
    }
    if (t == _in1lsguy.LifetimeActivityResult) {
      return _in1lsguy.LifetimeActivityResult.fromJson(data) as T;
    }
    if (t == _i8mekzzt.LoginRow) {
      return _i8mekzzt.LoginRow.fromJson(data) as T;
    }
    if (t == _idmfy4ju.LoginsResult) {
      return _idmfy4ju.LoginsResult.fromJson(data) as T;
    }
    if (t == _ialal72z.PurgeCount) {
      return _ialal72z.PurgeCount.fromJson(data) as T;
    }
    if (t == _ilv1t6yq.PurgeReport) {
      return _ilv1t6yq.PurgeReport.fromJson(data) as T;
    }
    if (t == _iysoqd3v.ReviewQueueResult) {
      return _iysoqd3v.ReviewQueueResult.fromJson(data) as T;
    }
    if (t == _il46wtko.ReviewServiceRow) {
      return _il46wtko.ReviewServiceRow.fromJson(data) as T;
    }
    if (t == _i8lfm64t.BidRequestStatus) {
      return _i8lfm64t.BidRequestStatus.fromJson(data) as T;
    }
    if (t == _irg4fz7g.BookmarkEntry) {
      return _irg4fz7g.BookmarkEntry.fromJson(data) as T;
    }
    if (t == _i4mxvy5p.BookmarkIdsResult) {
      return _i4mxvy5p.BookmarkIdsResult.fromJson(data) as T;
    }
    if (t == _ifljhz6n.BookmarkTargetKind) {
      return _ifljhz6n.BookmarkTargetKind.fromJson(data) as T;
    }
    if (t == _ixhn6gbw.MyBookmarksResult) {
      return _ixhn6gbw.MyBookmarksResult.fromJson(data) as T;
    }
    if (t == _ik6o21dl.LookingForStatus) {
      return _ik6o21dl.LookingForStatus.fromJson(data) as T;
    }
    if (t == _irejowj6.MyBusiness) {
      return _irejowj6.MyBusiness.fromJson(data) as T;
    }
    if (t == _ikprke15.MyBusinessHistory) {
      return _ikprke15.MyBusinessHistory.fromJson(data) as T;
    }
    if (t == _idxo7mrz.MyBusinessHistoryResult) {
      return _idxo7mrz.MyBusinessHistoryResult.fromJson(data) as T;
    }
    if (t == _idp9blpl.MyBusinessResult) {
      return _idp9blpl.MyBusinessResult.fromJson(data) as T;
    }
    if (t == _iv495axd.MyServiceChat) {
      return _iv495axd.MyServiceChat.fromJson(data) as T;
    }
    if (t == _iyc928bj.MyServiceDay) {
      return _iyc928bj.MyServiceDay.fromJson(data) as T;
    }
    if (t == _i71m8snr.MyServiceEvent) {
      return _i71m8snr.MyServiceEvent.fromJson(data) as T;
    }
    if (t == _iubkja83.MyServiceRow) {
      return _iubkja83.MyServiceRow.fromJson(data) as T;
    }
    if (t == _il23z3hs.ServiceCard) {
      return _il23z3hs.ServiceCard.fromJson(data) as T;
    }
    if (t == _i442y4bm.ServiceDetail) {
      return _i442y4bm.ServiceDetail.fromJson(data) as T;
    }
    if (t == _irnkjocb.ServiceDraft) {
      return _irnkjocb.ServiceDraft.fromJson(data) as T;
    }
    if (t == _i82zjzgr.ServiceResult) {
      return _i82zjzgr.ServiceResult.fromJson(data) as T;
    }
    if (t == _iuivqpjh.ServiceSearchResult) {
      return _iuivqpjh.ServiceSearchResult.fromJson(data) as T;
    }
    if (t == _i8a1nub1.ServiceStatus) {
      return _i8a1nub1.ServiceStatus.fromJson(data) as T;
    }
    if (t == _i55y8d6i.SubmitServiceResult) {
      return _i55y8d6i.SubmitServiceResult.fromJson(data) as T;
    }
    if (t == _irx6y4ay.DemoStatus) {
      return _irx6y4ay.DemoStatus.fromJson(data) as T;
    }
    if (t == _iwy1aicm.DemoStatusResult) {
      return _iwy1aicm.DemoStatusResult.fromJson(data) as T;
    }
    if (t == _i3arxpje.AuctionStatus) {
      return _i3arxpje.AuctionStatus.fromJson(data) as T;
    }
    if (t == _iup484e1.AuctionView) {
      return _iup484e1.AuctionView.fromJson(data) as T;
    }
    if (t == _iu4pwvel.CategoriesResult) {
      return _iu4pwvel.CategoriesResult.fromJson(data) as T;
    }
    if (t == _iahsstuf.CategoryKind) {
      return _iahsstuf.CategoryKind.fromJson(data) as T;
    }
    if (t == _itj1uida.CategoryView) {
      return _itj1uida.CategoryView.fromJson(data) as T;
    }
    if (t == _ibemcb8w.CreateListingResult) {
      return _ibemcb8w.CreateListingResult.fromJson(data) as T;
    }
    if (t == _ibqw6njw.ListingCard) {
      return _ibqw6njw.ListingCard.fromJson(data) as T;
    }
    if (t == _ifdcsenh.ListingCondition) {
      return _ifdcsenh.ListingCondition.fromJson(data) as T;
    }
    if (t == _itqpf1ob.ListingDetail) {
      return _itqpf1ob.ListingDetail.fromJson(data) as T;
    }
    if (t == _isn2cauo.ListingDraft) {
      return _isn2cauo.ListingDraft.fromJson(data) as T;
    }
    if (t == _i7s6pip6.ListingResult) {
      return _i7s6pip6.ListingResult.fromJson(data) as T;
    }
    if (t == _i6vqk0sp.ListingSale) {
      return _i6vqk0sp.ListingSale.fromJson(data) as T;
    }
    if (t == _ibu45440.ListingSaleOutcome) {
      return _ibu45440.ListingSaleOutcome.fromJson(data) as T;
    }
    if (t == _if4tv81r.ListingSaleResult) {
      return _if4tv81r.ListingSaleResult.fromJson(data) as T;
    }
    if (t == _i4yqqw9m.ListingSearchResult) {
      return _i4yqqw9m.ListingSearchResult.fromJson(data) as T;
    }
    if (t == _ita16vni.ListingSort) {
      return _ita16vni.ListingSort.fromJson(data) as T;
    }
    if (t == _ija20qpq.ListingStatus) {
      return _ija20qpq.ListingStatus.fromJson(data) as T;
    }
    if (t == _io8q3w39.MyTakenDownListing) {
      return _io8q3w39.MyTakenDownListing.fromJson(data) as T;
    }
    if (t == _i83a8p76.MyTakenDownListingsResult) {
      return _i83a8p76.MyTakenDownListingsResult.fromJson(data) as T;
    }
    if (t == _ip7pd4jc.SaleCandidate) {
      return _ip7pd4jc.SaleCandidate.fromJson(data) as T;
    }
    if (t == _i42h0t82.SaleCandidatesResult) {
      return _i42h0t82.SaleCandidatesResult.fromJson(data) as T;
    }
    if (t == _i3mfd3q0.SaleFormat) {
      return _i3mfd3q0.SaleFormat.fromJson(data) as T;
    }
    if (t == _ieb9jydl.ConversationContextKind) {
      return _ieb9jydl.ConversationContextKind.fromJson(data) as T;
    }
    if (t == _ixyfm4me.ConversationEvent) {
      return _ixyfm4me.ConversationEvent.fromJson(data) as T;
    }
    if (t == _ib3lslba.ConversationListResult) {
      return _ib3lslba.ConversationListResult.fromJson(data) as T;
    }
    if (t == _ii3y65f1.ConversationView) {
      return _ii3y65f1.ConversationView.fromJson(data) as T;
    }
    if (t == _ihqd1ayt.MessageView) {
      return _ihqd1ayt.MessageView.fromJson(data) as T;
    }
    if (t == _i9xjigu6.MessagesResult) {
      return _i9xjigu6.MessagesResult.fromJson(data) as T;
    }
    if (t == _ibdlmd0d.SendMessageResult) {
      return _ibdlmd0d.SendMessageResult.fromJson(data) as T;
    }
    if (t == _iot78jrg.StartConversationResult) {
      return _iot78jrg.StartConversationResult.fromJson(data) as T;
    }
    if (t == _i97wbvux.AuctionFollowSource) {
      return _i97wbvux.AuctionFollowSource.fromJson(data) as T;
    }
    if (t == _ihfeodge.NotificationKind) {
      return _ihfeodge.NotificationKind.fromJson(data) as T;
    }
    if (t == _ijtu1wmc.NotificationListResult) {
      return _ijtu1wmc.NotificationListResult.fromJson(data) as T;
    }
    if (t == _ilkfkruk.NotificationSubjectKind) {
      return _ilkfkruk.NotificationSubjectKind.fromJson(data) as T;
    }
    if (t == _ic8owd4q.NotificationView) {
      return _ic8owd4q.NotificationView.fromJson(data) as T;
    }
    if (t == _isf66gd5.CloudAlarm) {
      return _isf66gd5.CloudAlarm.fromJson(data) as T;
    }
    if (t == _imcqazi3.CloudOverview) {
      return _imcqazi3.CloudOverview.fromJson(data) as T;
    }
    if (t == _iol6dxvd.CloudOverviewResult) {
      return _iol6dxvd.CloudOverviewResult.fromJson(data) as T;
    }
    if (t == _imyc5ar6.CostResult) {
      return _imyc5ar6.CostResult.fromJson(data) as T;
    }
    if (t == _ia251cpc.DatabaseActionResult) {
      return _ia251cpc.DatabaseActionResult.fromJson(data) as T;
    }
    if (t == _iy3j49qa.DatabasePower) {
      return _iy3j49qa.DatabasePower.fromJson(data) as T;
    }
    if (t == _icge4g56.EmailIdentityRow) {
      return _icge4g56.EmailIdentityRow.fromJson(data) as T;
    }
    if (t == _im9zz142.EmailServiceStatus) {
      return _im9zz142.EmailServiceStatus.fromJson(data) as T;
    }
    if (t == _ixfdbmbf.MachineHealth) {
      return _ixfdbmbf.MachineHealth.fromJson(data) as T;
    }
    if (t == _ixpz4n7x.PhotoStorage) {
      return _ixpz4n7x.PhotoStorage.fromJson(data) as T;
    }
    if (t == _il3yxiqb.QueueFigures) {
      return _il3yxiqb.QueueFigures.fromJson(data) as T;
    }
    if (t == _i6dcmj6f.SystemHealth) {
      return _i6dcmj6f.SystemHealth.fromJson(data) as T;
    }
    if (t == _id8dlru1.SystemHealthResult) {
      return _id8dlru1.SystemHealthResult.fromJson(data) as T;
    }
    if (t == _ijy4q1g0.SystemStatus) {
      return _ijy4q1g0.SystemStatus.fromJson(data) as T;
    }
    if (t == _ip6eua7a.PhotoPurpose) {
      return _ip6eua7a.PhotoPurpose.fromJson(data) as T;
    }
    if (t == _inyq1lch.PhotoStatus) {
      return _inyq1lch.PhotoStatus.fromJson(data) as T;
    }
    if (t == _iapl6s3f.AdminRatingRow) {
      return _iapl6s3f.AdminRatingRow.fromJson(data) as T;
    }
    if (t == _iotdm0by.AdminRatingsResult) {
      return _iotdm0by.AdminRatingsResult.fromJson(data) as T;
    }
    if (t == _ir2bma66.RateResult) {
      return _ir2bma66.RateResult.fromJson(data) as T;
    }
    if (t == _iaimgji7.RatingAboutMe) {
      return _iaimgji7.RatingAboutMe.fromJson(data) as T;
    }
    if (t == _ib0yy6oh.RatingBasisKind) {
      return _ib0yy6oh.RatingBasisKind.fromJson(data) as T;
    }
    if (t == _i94ot426.RatingFilter) {
      return _i94ot426.RatingFilter.fromJson(data) as T;
    }
    if (t == _ijg6gjp5.RatingRefusal) {
      return _ijg6gjp5.RatingRefusal.fromJson(data) as T;
    }
    if (t == _if5zv7kj.RatingView) {
      return _if5zv7kj.RatingView.fromJson(data) as T;
    }
    if (t == _iagsx27f.RatingsAboutMeResult) {
      return _iagsx27f.RatingsAboutMeResult.fromJson(data) as T;
    }
    if (t == _iot0z26f.SellerRatingStatus) {
      return _iot0z26f.SellerRatingStatus.fromJson(data) as T;
    }
    if (t == _ido7zqey.SellerRatingStatusResult) {
      return _ido7zqey.SellerRatingStatusResult.fromJson(data) as T;
    }
    if (t == _izoq6r0n.ServiceRatings) {
      return _izoq6r0n.ServiceRatings.fromJson(data) as T;
    }
    if (t == _ixa1s228.ServiceRatingsResult) {
      return _ixa1s228.ServiceRatingsResult.fromJson(data) as T;
    }
    if (t == _i15d2qcx.SettingKind) {
      return _i15d2qcx.SettingKind.fromJson(data) as T;
    }
    if (t == _iccmge69.SettingRow) {
      return _iccmge69.SettingRow.fromJson(data) as T;
    }
    if (t == _icnqc47d.SettingsResult) {
      return _icnqc47d.SettingsResult.fromJson(data) as T;
    }
    if (t == _izix4pg5.ActionResult) {
      return _izix4pg5.ActionResult.fromJson(data) as T;
    }
    if (t == _igem3nan.LcmFailure) {
      return _igem3nan.LcmFailure.fromJson(data) as T;
    }
    if (t == _iuxtutzl.Outcome) {
      return _iuxtutzl.Outcome.fromJson(data) as T;
    }
    if (t == _ie6uhax6.OutcomeCode) {
      return _ie6uhax6.OutcomeCode.fromJson(data) as T;
    }
    if (t == _isc.getType<_izdtrbpe.AccountResult?>()) {
      return (data != null ? _izdtrbpe.AccountResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i054pu60.AccountView?>()) {
      return (data != null ? _i054pu60.AccountView.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iq6j3n7c.MyPostsResult?>()) {
      return (data != null ? _iq6j3n7c.MyPostsResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_idobj5w4.StudentRole?>()) {
      return (data != null ? _idobj5w4.StudentRole.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ihuj30ec.AdminAccess?>()) {
      return (data != null ? _ihuj30ec.AdminAccess.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_il1q3124.AdminAccessResult?>()) {
      return (data != null ? _il1q3124.AdminAccessResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ior5pmz3.AdminCategoriesResult?>()) {
      return (data != null
              ? _ior5pmz3.AdminCategoriesResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_idru9aqz.AdminCategoryRow?>()) {
      return (data != null ? _idru9aqz.AdminCategoryRow.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ipnfnqb3.AdminCollegeRow?>()) {
      return (data != null ? _ipnfnqb3.AdminCollegeRow.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ivanjio6.AdminCollegesResult?>()) {
      return (data != null
              ? _ivanjio6.AdminCollegesResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ifefb393.AdminListingRow?>()) {
      return (data != null ? _ifefb393.AdminListingRow.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_is1g8qho.AdminListingsResult?>()) {
      return (data != null
              ? _is1g8qho.AdminListingsResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_izpxbjk8.AdminRequestRow?>()) {
      return (data != null ? _izpxbjk8.AdminRequestRow.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i1hg0uwv.AdminRequestsResult?>()) {
      return (data != null
              ? _i1hg0uwv.AdminRequestsResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i3l1tmlp.AdminServiceRow?>()) {
      return (data != null ? _i3l1tmlp.AdminServiceRow.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ixhlb9m9.AdminServicesResult?>()) {
      return (data != null
              ? _ixhlb9m9.AdminServicesResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ie2p3com.AdminStudentRow?>()) {
      return (data != null ? _ie2p3com.AdminStudentRow.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_is1xraia.AdminStudentsResult?>()) {
      return (data != null
              ? _is1xraia.AdminStudentsResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i9ofkwf2.AuditEntry?>()) {
      return (data != null ? _i9ofkwf2.AuditEntry.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ij2hhfrr.AuditLogResult?>()) {
      return (data != null ? _ij2hhfrr.AuditLogResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ibf1q9ir.CollegeSummary?>()) {
      return (data != null ? _ibf1q9ir.CollegeSummary.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ixsjulev.CollegeSummaryResult?>()) {
      return (data != null
              ? _ixsjulev.CollegeSummaryResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_id8qceti.DailyCount?>()) {
      return (data != null ? _id8qceti.DailyCount.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_it3hf7am.LifetimeActivity?>()) {
      return (data != null ? _it3hf7am.LifetimeActivity.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_in1lsguy.LifetimeActivityResult?>()) {
      return (data != null
              ? _in1lsguy.LifetimeActivityResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i8mekzzt.LoginRow?>()) {
      return (data != null ? _i8mekzzt.LoginRow.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_idmfy4ju.LoginsResult?>()) {
      return (data != null ? _idmfy4ju.LoginsResult.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ialal72z.PurgeCount?>()) {
      return (data != null ? _ialal72z.PurgeCount.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ilv1t6yq.PurgeReport?>()) {
      return (data != null ? _ilv1t6yq.PurgeReport.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iysoqd3v.ReviewQueueResult?>()) {
      return (data != null ? _iysoqd3v.ReviewQueueResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_il46wtko.ReviewServiceRow?>()) {
      return (data != null ? _il46wtko.ReviewServiceRow.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i8lfm64t.BidRequestStatus?>()) {
      return (data != null ? _i8lfm64t.BidRequestStatus.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_irg4fz7g.BookmarkEntry?>()) {
      return (data != null ? _irg4fz7g.BookmarkEntry.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i4mxvy5p.BookmarkIdsResult?>()) {
      return (data != null ? _i4mxvy5p.BookmarkIdsResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ifljhz6n.BookmarkTargetKind?>()) {
      return (data != null ? _ifljhz6n.BookmarkTargetKind.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ixhn6gbw.MyBookmarksResult?>()) {
      return (data != null ? _ixhn6gbw.MyBookmarksResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ik6o21dl.LookingForStatus?>()) {
      return (data != null ? _ik6o21dl.LookingForStatus.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_irejowj6.MyBusiness?>()) {
      return (data != null ? _irejowj6.MyBusiness.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ikprke15.MyBusinessHistory?>()) {
      return (data != null ? _ikprke15.MyBusinessHistory.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_idxo7mrz.MyBusinessHistoryResult?>()) {
      return (data != null
              ? _idxo7mrz.MyBusinessHistoryResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_idp9blpl.MyBusinessResult?>()) {
      return (data != null ? _idp9blpl.MyBusinessResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iv495axd.MyServiceChat?>()) {
      return (data != null ? _iv495axd.MyServiceChat.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iyc928bj.MyServiceDay?>()) {
      return (data != null ? _iyc928bj.MyServiceDay.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i71m8snr.MyServiceEvent?>()) {
      return (data != null ? _i71m8snr.MyServiceEvent.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iubkja83.MyServiceRow?>()) {
      return (data != null ? _iubkja83.MyServiceRow.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_il23z3hs.ServiceCard?>()) {
      return (data != null ? _il23z3hs.ServiceCard.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i442y4bm.ServiceDetail?>()) {
      return (data != null ? _i442y4bm.ServiceDetail.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_irnkjocb.ServiceDraft?>()) {
      return (data != null ? _irnkjocb.ServiceDraft.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i82zjzgr.ServiceResult?>()) {
      return (data != null ? _i82zjzgr.ServiceResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iuivqpjh.ServiceSearchResult?>()) {
      return (data != null
              ? _iuivqpjh.ServiceSearchResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i8a1nub1.ServiceStatus?>()) {
      return (data != null ? _i8a1nub1.ServiceStatus.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i55y8d6i.SubmitServiceResult?>()) {
      return (data != null
              ? _i55y8d6i.SubmitServiceResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_irx6y4ay.DemoStatus?>()) {
      return (data != null ? _irx6y4ay.DemoStatus.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iwy1aicm.DemoStatusResult?>()) {
      return (data != null ? _iwy1aicm.DemoStatusResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i3arxpje.AuctionStatus?>()) {
      return (data != null ? _i3arxpje.AuctionStatus.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iup484e1.AuctionView?>()) {
      return (data != null ? _iup484e1.AuctionView.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iu4pwvel.CategoriesResult?>()) {
      return (data != null ? _iu4pwvel.CategoriesResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iahsstuf.CategoryKind?>()) {
      return (data != null ? _iahsstuf.CategoryKind.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_itj1uida.CategoryView?>()) {
      return (data != null ? _itj1uida.CategoryView.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ibemcb8w.CreateListingResult?>()) {
      return (data != null
              ? _ibemcb8w.CreateListingResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ibqw6njw.ListingCard?>()) {
      return (data != null ? _ibqw6njw.ListingCard.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ifdcsenh.ListingCondition?>()) {
      return (data != null ? _ifdcsenh.ListingCondition.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_itqpf1ob.ListingDetail?>()) {
      return (data != null ? _itqpf1ob.ListingDetail.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_isn2cauo.ListingDraft?>()) {
      return (data != null ? _isn2cauo.ListingDraft.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i7s6pip6.ListingResult?>()) {
      return (data != null ? _i7s6pip6.ListingResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i6vqk0sp.ListingSale?>()) {
      return (data != null ? _i6vqk0sp.ListingSale.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ibu45440.ListingSaleOutcome?>()) {
      return (data != null ? _ibu45440.ListingSaleOutcome.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_if4tv81r.ListingSaleResult?>()) {
      return (data != null ? _if4tv81r.ListingSaleResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i4yqqw9m.ListingSearchResult?>()) {
      return (data != null
              ? _i4yqqw9m.ListingSearchResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ita16vni.ListingSort?>()) {
      return (data != null ? _ita16vni.ListingSort.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ija20qpq.ListingStatus?>()) {
      return (data != null ? _ija20qpq.ListingStatus.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_io8q3w39.MyTakenDownListing?>()) {
      return (data != null ? _io8q3w39.MyTakenDownListing.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i83a8p76.MyTakenDownListingsResult?>()) {
      return (data != null
              ? _i83a8p76.MyTakenDownListingsResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ip7pd4jc.SaleCandidate?>()) {
      return (data != null ? _ip7pd4jc.SaleCandidate.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i42h0t82.SaleCandidatesResult?>()) {
      return (data != null
              ? _i42h0t82.SaleCandidatesResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i3mfd3q0.SaleFormat?>()) {
      return (data != null ? _i3mfd3q0.SaleFormat.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ieb9jydl.ConversationContextKind?>()) {
      return (data != null
              ? _ieb9jydl.ConversationContextKind.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ixyfm4me.ConversationEvent?>()) {
      return (data != null ? _ixyfm4me.ConversationEvent.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ib3lslba.ConversationListResult?>()) {
      return (data != null
              ? _ib3lslba.ConversationListResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ii3y65f1.ConversationView?>()) {
      return (data != null ? _ii3y65f1.ConversationView.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ihqd1ayt.MessageView?>()) {
      return (data != null ? _ihqd1ayt.MessageView.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i9xjigu6.MessagesResult?>()) {
      return (data != null ? _i9xjigu6.MessagesResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ibdlmd0d.SendMessageResult?>()) {
      return (data != null ? _ibdlmd0d.SendMessageResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iot78jrg.StartConversationResult?>()) {
      return (data != null
              ? _iot78jrg.StartConversationResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i97wbvux.AuctionFollowSource?>()) {
      return (data != null
              ? _i97wbvux.AuctionFollowSource.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ihfeodge.NotificationKind?>()) {
      return (data != null ? _ihfeodge.NotificationKind.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ijtu1wmc.NotificationListResult?>()) {
      return (data != null
              ? _ijtu1wmc.NotificationListResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ilkfkruk.NotificationSubjectKind?>()) {
      return (data != null
              ? _ilkfkruk.NotificationSubjectKind.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ic8owd4q.NotificationView?>()) {
      return (data != null ? _ic8owd4q.NotificationView.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_isf66gd5.CloudAlarm?>()) {
      return (data != null ? _isf66gd5.CloudAlarm.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_imcqazi3.CloudOverview?>()) {
      return (data != null ? _imcqazi3.CloudOverview.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iol6dxvd.CloudOverviewResult?>()) {
      return (data != null
              ? _iol6dxvd.CloudOverviewResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_imyc5ar6.CostResult?>()) {
      return (data != null ? _imyc5ar6.CostResult.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ia251cpc.DatabaseActionResult?>()) {
      return (data != null
              ? _ia251cpc.DatabaseActionResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_iy3j49qa.DatabasePower?>()) {
      return (data != null ? _iy3j49qa.DatabasePower.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_icge4g56.EmailIdentityRow?>()) {
      return (data != null ? _icge4g56.EmailIdentityRow.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_im9zz142.EmailServiceStatus?>()) {
      return (data != null ? _im9zz142.EmailServiceStatus.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ixfdbmbf.MachineHealth?>()) {
      return (data != null ? _ixfdbmbf.MachineHealth.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ixpz4n7x.PhotoStorage?>()) {
      return (data != null ? _ixpz4n7x.PhotoStorage.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_il3yxiqb.QueueFigures?>()) {
      return (data != null ? _il3yxiqb.QueueFigures.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i6dcmj6f.SystemHealth?>()) {
      return (data != null ? _i6dcmj6f.SystemHealth.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_id8dlru1.SystemHealthResult?>()) {
      return (data != null ? _id8dlru1.SystemHealthResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ijy4q1g0.SystemStatus?>()) {
      return (data != null ? _ijy4q1g0.SystemStatus.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ip6eua7a.PhotoPurpose?>()) {
      return (data != null ? _ip6eua7a.PhotoPurpose.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_inyq1lch.PhotoStatus?>()) {
      return (data != null ? _inyq1lch.PhotoStatus.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iapl6s3f.AdminRatingRow?>()) {
      return (data != null ? _iapl6s3f.AdminRatingRow.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iotdm0by.AdminRatingsResult?>()) {
      return (data != null ? _iotdm0by.AdminRatingsResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ir2bma66.RateResult?>()) {
      return (data != null ? _ir2bma66.RateResult.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iaimgji7.RatingAboutMe?>()) {
      return (data != null ? _iaimgji7.RatingAboutMe.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ib0yy6oh.RatingBasisKind?>()) {
      return (data != null ? _ib0yy6oh.RatingBasisKind.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i94ot426.RatingFilter?>()) {
      return (data != null ? _i94ot426.RatingFilter.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ijg6gjp5.RatingRefusal?>()) {
      return (data != null ? _ijg6gjp5.RatingRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_if5zv7kj.RatingView?>()) {
      return (data != null ? _if5zv7kj.RatingView.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iagsx27f.RatingsAboutMeResult?>()) {
      return (data != null
              ? _iagsx27f.RatingsAboutMeResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_iot0z26f.SellerRatingStatus?>()) {
      return (data != null ? _iot0z26f.SellerRatingStatus.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ido7zqey.SellerRatingStatusResult?>()) {
      return (data != null
              ? _ido7zqey.SellerRatingStatusResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_izoq6r0n.ServiceRatings?>()) {
      return (data != null ? _izoq6r0n.ServiceRatings.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ixa1s228.ServiceRatingsResult?>()) {
      return (data != null
              ? _ixa1s228.ServiceRatingsResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i15d2qcx.SettingKind?>()) {
      return (data != null ? _i15d2qcx.SettingKind.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iccmge69.SettingRow?>()) {
      return (data != null ? _iccmge69.SettingRow.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_icnqc47d.SettingsResult?>()) {
      return (data != null ? _icnqc47d.SettingsResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_izix4pg5.ActionResult?>()) {
      return (data != null ? _izix4pg5.ActionResult.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_igem3nan.LcmFailure?>()) {
      return (data != null ? _igem3nan.LcmFailure.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iuxtutzl.Outcome?>()) {
      return (data != null ? _iuxtutzl.Outcome.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ie6uhax6.OutcomeCode?>()) {
      return (data != null ? _ie6uhax6.OutcomeCode.fromJson(data) : null) as T;
    }
    if (t == List<_ibqw6njw.ListingCard>) {
      return (data as List)
              .map((e) => deserialize<_ibqw6njw.ListingCard>(e))
              .toList()
          as T;
    }
    if (t == List<_idru9aqz.AdminCategoryRow>) {
      return (data as List)
              .map((e) => deserialize<_idru9aqz.AdminCategoryRow>(e))
              .toList()
          as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == List<_ipnfnqb3.AdminCollegeRow>) {
      return (data as List)
              .map((e) => deserialize<_ipnfnqb3.AdminCollegeRow>(e))
              .toList()
          as T;
    }
    if (t == List<_ifefb393.AdminListingRow>) {
      return (data as List)
              .map((e) => deserialize<_ifefb393.AdminListingRow>(e))
              .toList()
          as T;
    }
    if (t == List<_izpxbjk8.AdminRequestRow>) {
      return (data as List)
              .map((e) => deserialize<_izpxbjk8.AdminRequestRow>(e))
              .toList()
          as T;
    }
    if (t == List<_i3l1tmlp.AdminServiceRow>) {
      return (data as List)
              .map((e) => deserialize<_i3l1tmlp.AdminServiceRow>(e))
              .toList()
          as T;
    }
    if (t == List<_ie2p3com.AdminStudentRow>) {
      return (data as List)
              .map((e) => deserialize<_ie2p3com.AdminStudentRow>(e))
              .toList()
          as T;
    }
    if (t == List<_i9ofkwf2.AuditEntry>) {
      return (data as List)
              .map((e) => deserialize<_i9ofkwf2.AuditEntry>(e))
              .toList()
          as T;
    }
    if (t == List<_id8qceti.DailyCount>) {
      return (data as List)
              .map((e) => deserialize<_id8qceti.DailyCount>(e))
              .toList()
          as T;
    }
    if (t == List<_i8mekzzt.LoginRow>) {
      return (data as List)
              .map((e) => deserialize<_i8mekzzt.LoginRow>(e))
              .toList()
          as T;
    }
    if (t == List<_ialal72z.PurgeCount>) {
      return (data as List)
              .map((e) => deserialize<_ialal72z.PurgeCount>(e))
              .toList()
          as T;
    }
    if (t == List<_il46wtko.ReviewServiceRow>) {
      return (data as List)
              .map((e) => deserialize<_il46wtko.ReviewServiceRow>(e))
              .toList()
          as T;
    }
    if (t == List<int>) {
      return (data as List).map((e) => deserialize<int>(e)).toList() as T;
    }
    if (t == List<_irg4fz7g.BookmarkEntry>) {
      return (data as List)
              .map((e) => deserialize<_irg4fz7g.BookmarkEntry>(e))
              .toList()
          as T;
    }
    if (t == List<_iubkja83.MyServiceRow>) {
      return (data as List)
              .map((e) => deserialize<_iubkja83.MyServiceRow>(e))
              .toList()
          as T;
    }
    if (t == List<_iv495axd.MyServiceChat>) {
      return (data as List)
              .map((e) => deserialize<_iv495axd.MyServiceChat>(e))
              .toList()
          as T;
    }
    if (t == List<_i71m8snr.MyServiceEvent>) {
      return (data as List)
              .map((e) => deserialize<_i71m8snr.MyServiceEvent>(e))
              .toList()
          as T;
    }
    if (t == List<_iyc928bj.MyServiceDay>) {
      return (data as List)
              .map((e) => deserialize<_iyc928bj.MyServiceDay>(e))
              .toList()
          as T;
    }
    if (t == List<_il23z3hs.ServiceCard>) {
      return (data as List)
              .map((e) => deserialize<_il23z3hs.ServiceCard>(e))
              .toList()
          as T;
    }
    if (t == List<_itj1uida.CategoryView>) {
      return (data as List)
              .map((e) => deserialize<_itj1uida.CategoryView>(e))
              .toList()
          as T;
    }
    if (t == List<_io8q3w39.MyTakenDownListing>) {
      return (data as List)
              .map((e) => deserialize<_io8q3w39.MyTakenDownListing>(e))
              .toList()
          as T;
    }
    if (t == List<_ip7pd4jc.SaleCandidate>) {
      return (data as List)
              .map((e) => deserialize<_ip7pd4jc.SaleCandidate>(e))
              .toList()
          as T;
    }
    if (t == List<_ii3y65f1.ConversationView>) {
      return (data as List)
              .map((e) => deserialize<_ii3y65f1.ConversationView>(e))
              .toList()
          as T;
    }
    if (t == List<_ihqd1ayt.MessageView>) {
      return (data as List)
              .map((e) => deserialize<_ihqd1ayt.MessageView>(e))
              .toList()
          as T;
    }
    if (t == List<_ic8owd4q.NotificationView>) {
      return (data as List)
              .map((e) => deserialize<_ic8owd4q.NotificationView>(e))
              .toList()
          as T;
    }
    if (t == List<_isf66gd5.CloudAlarm>) {
      return (data as List)
              .map((e) => deserialize<_isf66gd5.CloudAlarm>(e))
              .toList()
          as T;
    }
    if (t == _isc.getType<List<_isf66gd5.CloudAlarm>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_isf66gd5.CloudAlarm>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_il3yxiqb.QueueFigures>) {
      return (data as List)
              .map((e) => deserialize<_il3yxiqb.QueueFigures>(e))
              .toList()
          as T;
    }
    if (t == List<_icge4g56.EmailIdentityRow>) {
      return (data as List)
              .map((e) => deserialize<_icge4g56.EmailIdentityRow>(e))
              .toList()
          as T;
    }
    if (t == List<_iapl6s3f.AdminRatingRow>) {
      return (data as List)
              .map((e) => deserialize<_iapl6s3f.AdminRatingRow>(e))
              .toList()
          as T;
    }
    if (t == List<_iaimgji7.RatingAboutMe>) {
      return (data as List)
              .map((e) => deserialize<_iaimgji7.RatingAboutMe>(e))
              .toList()
          as T;
    }
    if (t == List<_if5zv7kj.RatingView>) {
      return (data as List)
              .map((e) => deserialize<_if5zv7kj.RatingView>(e))
              .toList()
          as T;
    }
    if (t == List<_iccmge69.SettingRow>) {
      return (data as List)
              .map((e) => deserialize<_iccmge69.SettingRow>(e))
              .toList()
          as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == List<int>) {
      return (data as List).map((e) => deserialize<int>(e)).toList() as T;
    }
    if (t == _isc.getType<List<String>?>()) {
      return (data != null
              ? (data as List).map((e) => deserialize<String>(e)).toList()
              : null)
          as T;
    }
    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _izdtrbpe.AccountResult => 'AccountResult',
      _i054pu60.AccountView => 'AccountView',
      _iq6j3n7c.MyPostsResult => 'MyPostsResult',
      _idobj5w4.StudentRole => 'StudentRole',
      _ihuj30ec.AdminAccess => 'AdminAccess',
      _il1q3124.AdminAccessResult => 'AdminAccessResult',
      _ior5pmz3.AdminCategoriesResult => 'AdminCategoriesResult',
      _idru9aqz.AdminCategoryRow => 'AdminCategoryRow',
      _ipnfnqb3.AdminCollegeRow => 'AdminCollegeRow',
      _ivanjio6.AdminCollegesResult => 'AdminCollegesResult',
      _ifefb393.AdminListingRow => 'AdminListingRow',
      _is1g8qho.AdminListingsResult => 'AdminListingsResult',
      _izpxbjk8.AdminRequestRow => 'AdminRequestRow',
      _i1hg0uwv.AdminRequestsResult => 'AdminRequestsResult',
      _i3l1tmlp.AdminServiceRow => 'AdminServiceRow',
      _ixhlb9m9.AdminServicesResult => 'AdminServicesResult',
      _ie2p3com.AdminStudentRow => 'AdminStudentRow',
      _is1xraia.AdminStudentsResult => 'AdminStudentsResult',
      _i9ofkwf2.AuditEntry => 'AuditEntry',
      _ij2hhfrr.AuditLogResult => 'AuditLogResult',
      _ibf1q9ir.CollegeSummary => 'CollegeSummary',
      _ixsjulev.CollegeSummaryResult => 'CollegeSummaryResult',
      _id8qceti.DailyCount => 'DailyCount',
      _it3hf7am.LifetimeActivity => 'LifetimeActivity',
      _in1lsguy.LifetimeActivityResult => 'LifetimeActivityResult',
      _i8mekzzt.LoginRow => 'LoginRow',
      _idmfy4ju.LoginsResult => 'LoginsResult',
      _ialal72z.PurgeCount => 'PurgeCount',
      _ilv1t6yq.PurgeReport => 'PurgeReport',
      _iysoqd3v.ReviewQueueResult => 'ReviewQueueResult',
      _il46wtko.ReviewServiceRow => 'ReviewServiceRow',
      _i8lfm64t.BidRequestStatus => 'BidRequestStatus',
      _irg4fz7g.BookmarkEntry => 'BookmarkEntry',
      _i4mxvy5p.BookmarkIdsResult => 'BookmarkIdsResult',
      _ifljhz6n.BookmarkTargetKind => 'BookmarkTargetKind',
      _ixhn6gbw.MyBookmarksResult => 'MyBookmarksResult',
      _ik6o21dl.LookingForStatus => 'LookingForStatus',
      _irejowj6.MyBusiness => 'MyBusiness',
      _ikprke15.MyBusinessHistory => 'MyBusinessHistory',
      _idxo7mrz.MyBusinessHistoryResult => 'MyBusinessHistoryResult',
      _idp9blpl.MyBusinessResult => 'MyBusinessResult',
      _iv495axd.MyServiceChat => 'MyServiceChat',
      _iyc928bj.MyServiceDay => 'MyServiceDay',
      _i71m8snr.MyServiceEvent => 'MyServiceEvent',
      _iubkja83.MyServiceRow => 'MyServiceRow',
      _il23z3hs.ServiceCard => 'ServiceCard',
      _i442y4bm.ServiceDetail => 'ServiceDetail',
      _irnkjocb.ServiceDraft => 'ServiceDraft',
      _i82zjzgr.ServiceResult => 'ServiceResult',
      _iuivqpjh.ServiceSearchResult => 'ServiceSearchResult',
      _i8a1nub1.ServiceStatus => 'ServiceStatus',
      _i55y8d6i.SubmitServiceResult => 'SubmitServiceResult',
      _irx6y4ay.DemoStatus => 'DemoStatus',
      _iwy1aicm.DemoStatusResult => 'DemoStatusResult',
      _i3arxpje.AuctionStatus => 'AuctionStatus',
      _iup484e1.AuctionView => 'AuctionView',
      _iu4pwvel.CategoriesResult => 'CategoriesResult',
      _iahsstuf.CategoryKind => 'CategoryKind',
      _itj1uida.CategoryView => 'CategoryView',
      _ibemcb8w.CreateListingResult => 'CreateListingResult',
      _ibqw6njw.ListingCard => 'ListingCard',
      _ifdcsenh.ListingCondition => 'ListingCondition',
      _itqpf1ob.ListingDetail => 'ListingDetail',
      _isn2cauo.ListingDraft => 'ListingDraft',
      _i7s6pip6.ListingResult => 'ListingResult',
      _i6vqk0sp.ListingSale => 'ListingSale',
      _ibu45440.ListingSaleOutcome => 'ListingSaleOutcome',
      _if4tv81r.ListingSaleResult => 'ListingSaleResult',
      _i4yqqw9m.ListingSearchResult => 'ListingSearchResult',
      _ita16vni.ListingSort => 'ListingSort',
      _ija20qpq.ListingStatus => 'ListingStatus',
      _io8q3w39.MyTakenDownListing => 'MyTakenDownListing',
      _i83a8p76.MyTakenDownListingsResult => 'MyTakenDownListingsResult',
      _ip7pd4jc.SaleCandidate => 'SaleCandidate',
      _i42h0t82.SaleCandidatesResult => 'SaleCandidatesResult',
      _i3mfd3q0.SaleFormat => 'SaleFormat',
      _ieb9jydl.ConversationContextKind => 'ConversationContextKind',
      _ixyfm4me.ConversationEvent => 'ConversationEvent',
      _ib3lslba.ConversationListResult => 'ConversationListResult',
      _ii3y65f1.ConversationView => 'ConversationView',
      _ihqd1ayt.MessageView => 'MessageView',
      _i9xjigu6.MessagesResult => 'MessagesResult',
      _ibdlmd0d.SendMessageResult => 'SendMessageResult',
      _iot78jrg.StartConversationResult => 'StartConversationResult',
      _i97wbvux.AuctionFollowSource => 'AuctionFollowSource',
      _ihfeodge.NotificationKind => 'NotificationKind',
      _ijtu1wmc.NotificationListResult => 'NotificationListResult',
      _ilkfkruk.NotificationSubjectKind => 'NotificationSubjectKind',
      _ic8owd4q.NotificationView => 'NotificationView',
      _isf66gd5.CloudAlarm => 'CloudAlarm',
      _imcqazi3.CloudOverview => 'CloudOverview',
      _iol6dxvd.CloudOverviewResult => 'CloudOverviewResult',
      _imyc5ar6.CostResult => 'CostResult',
      _ia251cpc.DatabaseActionResult => 'DatabaseActionResult',
      _iy3j49qa.DatabasePower => 'DatabasePower',
      _icge4g56.EmailIdentityRow => 'EmailIdentityRow',
      _im9zz142.EmailServiceStatus => 'EmailServiceStatus',
      _ixfdbmbf.MachineHealth => 'MachineHealth',
      _ixpz4n7x.PhotoStorage => 'PhotoStorage',
      _il3yxiqb.QueueFigures => 'QueueFigures',
      _i6dcmj6f.SystemHealth => 'SystemHealth',
      _id8dlru1.SystemHealthResult => 'SystemHealthResult',
      _ijy4q1g0.SystemStatus => 'SystemStatus',
      _ip6eua7a.PhotoPurpose => 'PhotoPurpose',
      _inyq1lch.PhotoStatus => 'PhotoStatus',
      _iapl6s3f.AdminRatingRow => 'AdminRatingRow',
      _iotdm0by.AdminRatingsResult => 'AdminRatingsResult',
      _ir2bma66.RateResult => 'RateResult',
      _iaimgji7.RatingAboutMe => 'RatingAboutMe',
      _ib0yy6oh.RatingBasisKind => 'RatingBasisKind',
      _i94ot426.RatingFilter => 'RatingFilter',
      _ijg6gjp5.RatingRefusal => 'RatingRefusal',
      _if5zv7kj.RatingView => 'RatingView',
      _iagsx27f.RatingsAboutMeResult => 'RatingsAboutMeResult',
      _iot0z26f.SellerRatingStatus => 'SellerRatingStatus',
      _ido7zqey.SellerRatingStatusResult => 'SellerRatingStatusResult',
      _izoq6r0n.ServiceRatings => 'ServiceRatings',
      _ixa1s228.ServiceRatingsResult => 'ServiceRatingsResult',
      _i15d2qcx.SettingKind => 'SettingKind',
      _iccmge69.SettingRow => 'SettingRow',
      _icnqc47d.SettingsResult => 'SettingsResult',
      _izix4pg5.ActionResult => 'ActionResult',
      _igem3nan.LcmFailure => 'LcmFailure',
      _iuxtutzl.Outcome => 'Outcome',
      _ie6uhax6.OutcomeCode => 'OutcomeCode',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst('lcm.', '');
    }

    switch (data) {
      case _izdtrbpe.AccountResult():
        return 'AccountResult';
      case _i054pu60.AccountView():
        return 'AccountView';
      case _iq6j3n7c.MyPostsResult():
        return 'MyPostsResult';
      case _idobj5w4.StudentRole():
        return 'StudentRole';
      case _ihuj30ec.AdminAccess():
        return 'AdminAccess';
      case _il1q3124.AdminAccessResult():
        return 'AdminAccessResult';
      case _ior5pmz3.AdminCategoriesResult():
        return 'AdminCategoriesResult';
      case _idru9aqz.AdminCategoryRow():
        return 'AdminCategoryRow';
      case _ipnfnqb3.AdminCollegeRow():
        return 'AdminCollegeRow';
      case _ivanjio6.AdminCollegesResult():
        return 'AdminCollegesResult';
      case _ifefb393.AdminListingRow():
        return 'AdminListingRow';
      case _is1g8qho.AdminListingsResult():
        return 'AdminListingsResult';
      case _izpxbjk8.AdminRequestRow():
        return 'AdminRequestRow';
      case _i1hg0uwv.AdminRequestsResult():
        return 'AdminRequestsResult';
      case _i3l1tmlp.AdminServiceRow():
        return 'AdminServiceRow';
      case _ixhlb9m9.AdminServicesResult():
        return 'AdminServicesResult';
      case _ie2p3com.AdminStudentRow():
        return 'AdminStudentRow';
      case _is1xraia.AdminStudentsResult():
        return 'AdminStudentsResult';
      case _i9ofkwf2.AuditEntry():
        return 'AuditEntry';
      case _ij2hhfrr.AuditLogResult():
        return 'AuditLogResult';
      case _ibf1q9ir.CollegeSummary():
        return 'CollegeSummary';
      case _ixsjulev.CollegeSummaryResult():
        return 'CollegeSummaryResult';
      case _id8qceti.DailyCount():
        return 'DailyCount';
      case _it3hf7am.LifetimeActivity():
        return 'LifetimeActivity';
      case _in1lsguy.LifetimeActivityResult():
        return 'LifetimeActivityResult';
      case _i8mekzzt.LoginRow():
        return 'LoginRow';
      case _idmfy4ju.LoginsResult():
        return 'LoginsResult';
      case _ialal72z.PurgeCount():
        return 'PurgeCount';
      case _ilv1t6yq.PurgeReport():
        return 'PurgeReport';
      case _iysoqd3v.ReviewQueueResult():
        return 'ReviewQueueResult';
      case _il46wtko.ReviewServiceRow():
        return 'ReviewServiceRow';
      case _i8lfm64t.BidRequestStatus():
        return 'BidRequestStatus';
      case _irg4fz7g.BookmarkEntry():
        return 'BookmarkEntry';
      case _i4mxvy5p.BookmarkIdsResult():
        return 'BookmarkIdsResult';
      case _ifljhz6n.BookmarkTargetKind():
        return 'BookmarkTargetKind';
      case _ixhn6gbw.MyBookmarksResult():
        return 'MyBookmarksResult';
      case _ik6o21dl.LookingForStatus():
        return 'LookingForStatus';
      case _irejowj6.MyBusiness():
        return 'MyBusiness';
      case _ikprke15.MyBusinessHistory():
        return 'MyBusinessHistory';
      case _idxo7mrz.MyBusinessHistoryResult():
        return 'MyBusinessHistoryResult';
      case _idp9blpl.MyBusinessResult():
        return 'MyBusinessResult';
      case _iv495axd.MyServiceChat():
        return 'MyServiceChat';
      case _iyc928bj.MyServiceDay():
        return 'MyServiceDay';
      case _i71m8snr.MyServiceEvent():
        return 'MyServiceEvent';
      case _iubkja83.MyServiceRow():
        return 'MyServiceRow';
      case _il23z3hs.ServiceCard():
        return 'ServiceCard';
      case _i442y4bm.ServiceDetail():
        return 'ServiceDetail';
      case _irnkjocb.ServiceDraft():
        return 'ServiceDraft';
      case _i82zjzgr.ServiceResult():
        return 'ServiceResult';
      case _iuivqpjh.ServiceSearchResult():
        return 'ServiceSearchResult';
      case _i8a1nub1.ServiceStatus():
        return 'ServiceStatus';
      case _i55y8d6i.SubmitServiceResult():
        return 'SubmitServiceResult';
      case _irx6y4ay.DemoStatus():
        return 'DemoStatus';
      case _iwy1aicm.DemoStatusResult():
        return 'DemoStatusResult';
      case _i3arxpje.AuctionStatus():
        return 'AuctionStatus';
      case _iup484e1.AuctionView():
        return 'AuctionView';
      case _iu4pwvel.CategoriesResult():
        return 'CategoriesResult';
      case _iahsstuf.CategoryKind():
        return 'CategoryKind';
      case _itj1uida.CategoryView():
        return 'CategoryView';
      case _ibemcb8w.CreateListingResult():
        return 'CreateListingResult';
      case _ibqw6njw.ListingCard():
        return 'ListingCard';
      case _ifdcsenh.ListingCondition():
        return 'ListingCondition';
      case _itqpf1ob.ListingDetail():
        return 'ListingDetail';
      case _isn2cauo.ListingDraft():
        return 'ListingDraft';
      case _i7s6pip6.ListingResult():
        return 'ListingResult';
      case _i6vqk0sp.ListingSale():
        return 'ListingSale';
      case _ibu45440.ListingSaleOutcome():
        return 'ListingSaleOutcome';
      case _if4tv81r.ListingSaleResult():
        return 'ListingSaleResult';
      case _i4yqqw9m.ListingSearchResult():
        return 'ListingSearchResult';
      case _ita16vni.ListingSort():
        return 'ListingSort';
      case _ija20qpq.ListingStatus():
        return 'ListingStatus';
      case _io8q3w39.MyTakenDownListing():
        return 'MyTakenDownListing';
      case _i83a8p76.MyTakenDownListingsResult():
        return 'MyTakenDownListingsResult';
      case _ip7pd4jc.SaleCandidate():
        return 'SaleCandidate';
      case _i42h0t82.SaleCandidatesResult():
        return 'SaleCandidatesResult';
      case _i3mfd3q0.SaleFormat():
        return 'SaleFormat';
      case _ieb9jydl.ConversationContextKind():
        return 'ConversationContextKind';
      case _ixyfm4me.ConversationEvent():
        return 'ConversationEvent';
      case _ib3lslba.ConversationListResult():
        return 'ConversationListResult';
      case _ii3y65f1.ConversationView():
        return 'ConversationView';
      case _ihqd1ayt.MessageView():
        return 'MessageView';
      case _i9xjigu6.MessagesResult():
        return 'MessagesResult';
      case _ibdlmd0d.SendMessageResult():
        return 'SendMessageResult';
      case _iot78jrg.StartConversationResult():
        return 'StartConversationResult';
      case _i97wbvux.AuctionFollowSource():
        return 'AuctionFollowSource';
      case _ihfeodge.NotificationKind():
        return 'NotificationKind';
      case _ijtu1wmc.NotificationListResult():
        return 'NotificationListResult';
      case _ilkfkruk.NotificationSubjectKind():
        return 'NotificationSubjectKind';
      case _ic8owd4q.NotificationView():
        return 'NotificationView';
      case _isf66gd5.CloudAlarm():
        return 'CloudAlarm';
      case _imcqazi3.CloudOverview():
        return 'CloudOverview';
      case _iol6dxvd.CloudOverviewResult():
        return 'CloudOverviewResult';
      case _imyc5ar6.CostResult():
        return 'CostResult';
      case _ia251cpc.DatabaseActionResult():
        return 'DatabaseActionResult';
      case _iy3j49qa.DatabasePower():
        return 'DatabasePower';
      case _icge4g56.EmailIdentityRow():
        return 'EmailIdentityRow';
      case _im9zz142.EmailServiceStatus():
        return 'EmailServiceStatus';
      case _ixfdbmbf.MachineHealth():
        return 'MachineHealth';
      case _ixpz4n7x.PhotoStorage():
        return 'PhotoStorage';
      case _il3yxiqb.QueueFigures():
        return 'QueueFigures';
      case _i6dcmj6f.SystemHealth():
        return 'SystemHealth';
      case _id8dlru1.SystemHealthResult():
        return 'SystemHealthResult';
      case _ijy4q1g0.SystemStatus():
        return 'SystemStatus';
      case _ip6eua7a.PhotoPurpose():
        return 'PhotoPurpose';
      case _inyq1lch.PhotoStatus():
        return 'PhotoStatus';
      case _iapl6s3f.AdminRatingRow():
        return 'AdminRatingRow';
      case _iotdm0by.AdminRatingsResult():
        return 'AdminRatingsResult';
      case _ir2bma66.RateResult():
        return 'RateResult';
      case _iaimgji7.RatingAboutMe():
        return 'RatingAboutMe';
      case _ib0yy6oh.RatingBasisKind():
        return 'RatingBasisKind';
      case _i94ot426.RatingFilter():
        return 'RatingFilter';
      case _ijg6gjp5.RatingRefusal():
        return 'RatingRefusal';
      case _if5zv7kj.RatingView():
        return 'RatingView';
      case _iagsx27f.RatingsAboutMeResult():
        return 'RatingsAboutMeResult';
      case _iot0z26f.SellerRatingStatus():
        return 'SellerRatingStatus';
      case _ido7zqey.SellerRatingStatusResult():
        return 'SellerRatingStatusResult';
      case _izoq6r0n.ServiceRatings():
        return 'ServiceRatings';
      case _ixa1s228.ServiceRatingsResult():
        return 'ServiceRatingsResult';
      case _i15d2qcx.SettingKind():
        return 'SettingKind';
      case _iccmge69.SettingRow():
        return 'SettingRow';
      case _icnqc47d.SettingsResult():
        return 'SettingsResult';
      case _izix4pg5.ActionResult():
        return 'ActionResult';
      case _igem3nan.LcmFailure():
        return 'LcmFailure';
      case _iuxtutzl.Outcome():
        return 'Outcome';
      case _ie6uhax6.OutcomeCode():
        return 'OutcomeCode';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'AccountResult') {
      return deserialize<_izdtrbpe.AccountResult>(data['data']);
    }
    if (dataClassName == 'AccountView') {
      return deserialize<_i054pu60.AccountView>(data['data']);
    }
    if (dataClassName == 'MyPostsResult') {
      return deserialize<_iq6j3n7c.MyPostsResult>(data['data']);
    }
    if (dataClassName == 'StudentRole') {
      return deserialize<_idobj5w4.StudentRole>(data['data']);
    }
    if (dataClassName == 'AdminAccess') {
      return deserialize<_ihuj30ec.AdminAccess>(data['data']);
    }
    if (dataClassName == 'AdminAccessResult') {
      return deserialize<_il1q3124.AdminAccessResult>(data['data']);
    }
    if (dataClassName == 'AdminCategoriesResult') {
      return deserialize<_ior5pmz3.AdminCategoriesResult>(data['data']);
    }
    if (dataClassName == 'AdminCategoryRow') {
      return deserialize<_idru9aqz.AdminCategoryRow>(data['data']);
    }
    if (dataClassName == 'AdminCollegeRow') {
      return deserialize<_ipnfnqb3.AdminCollegeRow>(data['data']);
    }
    if (dataClassName == 'AdminCollegesResult') {
      return deserialize<_ivanjio6.AdminCollegesResult>(data['data']);
    }
    if (dataClassName == 'AdminListingRow') {
      return deserialize<_ifefb393.AdminListingRow>(data['data']);
    }
    if (dataClassName == 'AdminListingsResult') {
      return deserialize<_is1g8qho.AdminListingsResult>(data['data']);
    }
    if (dataClassName == 'AdminRequestRow') {
      return deserialize<_izpxbjk8.AdminRequestRow>(data['data']);
    }
    if (dataClassName == 'AdminRequestsResult') {
      return deserialize<_i1hg0uwv.AdminRequestsResult>(data['data']);
    }
    if (dataClassName == 'AdminServiceRow') {
      return deserialize<_i3l1tmlp.AdminServiceRow>(data['data']);
    }
    if (dataClassName == 'AdminServicesResult') {
      return deserialize<_ixhlb9m9.AdminServicesResult>(data['data']);
    }
    if (dataClassName == 'AdminStudentRow') {
      return deserialize<_ie2p3com.AdminStudentRow>(data['data']);
    }
    if (dataClassName == 'AdminStudentsResult') {
      return deserialize<_is1xraia.AdminStudentsResult>(data['data']);
    }
    if (dataClassName == 'AuditEntry') {
      return deserialize<_i9ofkwf2.AuditEntry>(data['data']);
    }
    if (dataClassName == 'AuditLogResult') {
      return deserialize<_ij2hhfrr.AuditLogResult>(data['data']);
    }
    if (dataClassName == 'CollegeSummary') {
      return deserialize<_ibf1q9ir.CollegeSummary>(data['data']);
    }
    if (dataClassName == 'CollegeSummaryResult') {
      return deserialize<_ixsjulev.CollegeSummaryResult>(data['data']);
    }
    if (dataClassName == 'DailyCount') {
      return deserialize<_id8qceti.DailyCount>(data['data']);
    }
    if (dataClassName == 'LifetimeActivity') {
      return deserialize<_it3hf7am.LifetimeActivity>(data['data']);
    }
    if (dataClassName == 'LifetimeActivityResult') {
      return deserialize<_in1lsguy.LifetimeActivityResult>(data['data']);
    }
    if (dataClassName == 'LoginRow') {
      return deserialize<_i8mekzzt.LoginRow>(data['data']);
    }
    if (dataClassName == 'LoginsResult') {
      return deserialize<_idmfy4ju.LoginsResult>(data['data']);
    }
    if (dataClassName == 'PurgeCount') {
      return deserialize<_ialal72z.PurgeCount>(data['data']);
    }
    if (dataClassName == 'PurgeReport') {
      return deserialize<_ilv1t6yq.PurgeReport>(data['data']);
    }
    if (dataClassName == 'ReviewQueueResult') {
      return deserialize<_iysoqd3v.ReviewQueueResult>(data['data']);
    }
    if (dataClassName == 'ReviewServiceRow') {
      return deserialize<_il46wtko.ReviewServiceRow>(data['data']);
    }
    if (dataClassName == 'BidRequestStatus') {
      return deserialize<_i8lfm64t.BidRequestStatus>(data['data']);
    }
    if (dataClassName == 'BookmarkEntry') {
      return deserialize<_irg4fz7g.BookmarkEntry>(data['data']);
    }
    if (dataClassName == 'BookmarkIdsResult') {
      return deserialize<_i4mxvy5p.BookmarkIdsResult>(data['data']);
    }
    if (dataClassName == 'BookmarkTargetKind') {
      return deserialize<_ifljhz6n.BookmarkTargetKind>(data['data']);
    }
    if (dataClassName == 'MyBookmarksResult') {
      return deserialize<_ixhn6gbw.MyBookmarksResult>(data['data']);
    }
    if (dataClassName == 'LookingForStatus') {
      return deserialize<_ik6o21dl.LookingForStatus>(data['data']);
    }
    if (dataClassName == 'MyBusiness') {
      return deserialize<_irejowj6.MyBusiness>(data['data']);
    }
    if (dataClassName == 'MyBusinessHistory') {
      return deserialize<_ikprke15.MyBusinessHistory>(data['data']);
    }
    if (dataClassName == 'MyBusinessHistoryResult') {
      return deserialize<_idxo7mrz.MyBusinessHistoryResult>(data['data']);
    }
    if (dataClassName == 'MyBusinessResult') {
      return deserialize<_idp9blpl.MyBusinessResult>(data['data']);
    }
    if (dataClassName == 'MyServiceChat') {
      return deserialize<_iv495axd.MyServiceChat>(data['data']);
    }
    if (dataClassName == 'MyServiceDay') {
      return deserialize<_iyc928bj.MyServiceDay>(data['data']);
    }
    if (dataClassName == 'MyServiceEvent') {
      return deserialize<_i71m8snr.MyServiceEvent>(data['data']);
    }
    if (dataClassName == 'MyServiceRow') {
      return deserialize<_iubkja83.MyServiceRow>(data['data']);
    }
    if (dataClassName == 'ServiceCard') {
      return deserialize<_il23z3hs.ServiceCard>(data['data']);
    }
    if (dataClassName == 'ServiceDetail') {
      return deserialize<_i442y4bm.ServiceDetail>(data['data']);
    }
    if (dataClassName == 'ServiceDraft') {
      return deserialize<_irnkjocb.ServiceDraft>(data['data']);
    }
    if (dataClassName == 'ServiceResult') {
      return deserialize<_i82zjzgr.ServiceResult>(data['data']);
    }
    if (dataClassName == 'ServiceSearchResult') {
      return deserialize<_iuivqpjh.ServiceSearchResult>(data['data']);
    }
    if (dataClassName == 'ServiceStatus') {
      return deserialize<_i8a1nub1.ServiceStatus>(data['data']);
    }
    if (dataClassName == 'SubmitServiceResult') {
      return deserialize<_i55y8d6i.SubmitServiceResult>(data['data']);
    }
    if (dataClassName == 'DemoStatus') {
      return deserialize<_irx6y4ay.DemoStatus>(data['data']);
    }
    if (dataClassName == 'DemoStatusResult') {
      return deserialize<_iwy1aicm.DemoStatusResult>(data['data']);
    }
    if (dataClassName == 'AuctionStatus') {
      return deserialize<_i3arxpje.AuctionStatus>(data['data']);
    }
    if (dataClassName == 'AuctionView') {
      return deserialize<_iup484e1.AuctionView>(data['data']);
    }
    if (dataClassName == 'CategoriesResult') {
      return deserialize<_iu4pwvel.CategoriesResult>(data['data']);
    }
    if (dataClassName == 'CategoryKind') {
      return deserialize<_iahsstuf.CategoryKind>(data['data']);
    }
    if (dataClassName == 'CategoryView') {
      return deserialize<_itj1uida.CategoryView>(data['data']);
    }
    if (dataClassName == 'CreateListingResult') {
      return deserialize<_ibemcb8w.CreateListingResult>(data['data']);
    }
    if (dataClassName == 'ListingCard') {
      return deserialize<_ibqw6njw.ListingCard>(data['data']);
    }
    if (dataClassName == 'ListingCondition') {
      return deserialize<_ifdcsenh.ListingCondition>(data['data']);
    }
    if (dataClassName == 'ListingDetail') {
      return deserialize<_itqpf1ob.ListingDetail>(data['data']);
    }
    if (dataClassName == 'ListingDraft') {
      return deserialize<_isn2cauo.ListingDraft>(data['data']);
    }
    if (dataClassName == 'ListingResult') {
      return deserialize<_i7s6pip6.ListingResult>(data['data']);
    }
    if (dataClassName == 'ListingSale') {
      return deserialize<_i6vqk0sp.ListingSale>(data['data']);
    }
    if (dataClassName == 'ListingSaleOutcome') {
      return deserialize<_ibu45440.ListingSaleOutcome>(data['data']);
    }
    if (dataClassName == 'ListingSaleResult') {
      return deserialize<_if4tv81r.ListingSaleResult>(data['data']);
    }
    if (dataClassName == 'ListingSearchResult') {
      return deserialize<_i4yqqw9m.ListingSearchResult>(data['data']);
    }
    if (dataClassName == 'ListingSort') {
      return deserialize<_ita16vni.ListingSort>(data['data']);
    }
    if (dataClassName == 'ListingStatus') {
      return deserialize<_ija20qpq.ListingStatus>(data['data']);
    }
    if (dataClassName == 'MyTakenDownListing') {
      return deserialize<_io8q3w39.MyTakenDownListing>(data['data']);
    }
    if (dataClassName == 'MyTakenDownListingsResult') {
      return deserialize<_i83a8p76.MyTakenDownListingsResult>(data['data']);
    }
    if (dataClassName == 'SaleCandidate') {
      return deserialize<_ip7pd4jc.SaleCandidate>(data['data']);
    }
    if (dataClassName == 'SaleCandidatesResult') {
      return deserialize<_i42h0t82.SaleCandidatesResult>(data['data']);
    }
    if (dataClassName == 'SaleFormat') {
      return deserialize<_i3mfd3q0.SaleFormat>(data['data']);
    }
    if (dataClassName == 'ConversationContextKind') {
      return deserialize<_ieb9jydl.ConversationContextKind>(data['data']);
    }
    if (dataClassName == 'ConversationEvent') {
      return deserialize<_ixyfm4me.ConversationEvent>(data['data']);
    }
    if (dataClassName == 'ConversationListResult') {
      return deserialize<_ib3lslba.ConversationListResult>(data['data']);
    }
    if (dataClassName == 'ConversationView') {
      return deserialize<_ii3y65f1.ConversationView>(data['data']);
    }
    if (dataClassName == 'MessageView') {
      return deserialize<_ihqd1ayt.MessageView>(data['data']);
    }
    if (dataClassName == 'MessagesResult') {
      return deserialize<_i9xjigu6.MessagesResult>(data['data']);
    }
    if (dataClassName == 'SendMessageResult') {
      return deserialize<_ibdlmd0d.SendMessageResult>(data['data']);
    }
    if (dataClassName == 'StartConversationResult') {
      return deserialize<_iot78jrg.StartConversationResult>(data['data']);
    }
    if (dataClassName == 'AuctionFollowSource') {
      return deserialize<_i97wbvux.AuctionFollowSource>(data['data']);
    }
    if (dataClassName == 'NotificationKind') {
      return deserialize<_ihfeodge.NotificationKind>(data['data']);
    }
    if (dataClassName == 'NotificationListResult') {
      return deserialize<_ijtu1wmc.NotificationListResult>(data['data']);
    }
    if (dataClassName == 'NotificationSubjectKind') {
      return deserialize<_ilkfkruk.NotificationSubjectKind>(data['data']);
    }
    if (dataClassName == 'NotificationView') {
      return deserialize<_ic8owd4q.NotificationView>(data['data']);
    }
    if (dataClassName == 'CloudAlarm') {
      return deserialize<_isf66gd5.CloudAlarm>(data['data']);
    }
    if (dataClassName == 'CloudOverview') {
      return deserialize<_imcqazi3.CloudOverview>(data['data']);
    }
    if (dataClassName == 'CloudOverviewResult') {
      return deserialize<_iol6dxvd.CloudOverviewResult>(data['data']);
    }
    if (dataClassName == 'CostResult') {
      return deserialize<_imyc5ar6.CostResult>(data['data']);
    }
    if (dataClassName == 'DatabaseActionResult') {
      return deserialize<_ia251cpc.DatabaseActionResult>(data['data']);
    }
    if (dataClassName == 'DatabasePower') {
      return deserialize<_iy3j49qa.DatabasePower>(data['data']);
    }
    if (dataClassName == 'EmailIdentityRow') {
      return deserialize<_icge4g56.EmailIdentityRow>(data['data']);
    }
    if (dataClassName == 'EmailServiceStatus') {
      return deserialize<_im9zz142.EmailServiceStatus>(data['data']);
    }
    if (dataClassName == 'MachineHealth') {
      return deserialize<_ixfdbmbf.MachineHealth>(data['data']);
    }
    if (dataClassName == 'PhotoStorage') {
      return deserialize<_ixpz4n7x.PhotoStorage>(data['data']);
    }
    if (dataClassName == 'QueueFigures') {
      return deserialize<_il3yxiqb.QueueFigures>(data['data']);
    }
    if (dataClassName == 'SystemHealth') {
      return deserialize<_i6dcmj6f.SystemHealth>(data['data']);
    }
    if (dataClassName == 'SystemHealthResult') {
      return deserialize<_id8dlru1.SystemHealthResult>(data['data']);
    }
    if (dataClassName == 'SystemStatus') {
      return deserialize<_ijy4q1g0.SystemStatus>(data['data']);
    }
    if (dataClassName == 'PhotoPurpose') {
      return deserialize<_ip6eua7a.PhotoPurpose>(data['data']);
    }
    if (dataClassName == 'PhotoStatus') {
      return deserialize<_inyq1lch.PhotoStatus>(data['data']);
    }
    if (dataClassName == 'AdminRatingRow') {
      return deserialize<_iapl6s3f.AdminRatingRow>(data['data']);
    }
    if (dataClassName == 'AdminRatingsResult') {
      return deserialize<_iotdm0by.AdminRatingsResult>(data['data']);
    }
    if (dataClassName == 'RateResult') {
      return deserialize<_ir2bma66.RateResult>(data['data']);
    }
    if (dataClassName == 'RatingAboutMe') {
      return deserialize<_iaimgji7.RatingAboutMe>(data['data']);
    }
    if (dataClassName == 'RatingBasisKind') {
      return deserialize<_ib0yy6oh.RatingBasisKind>(data['data']);
    }
    if (dataClassName == 'RatingFilter') {
      return deserialize<_i94ot426.RatingFilter>(data['data']);
    }
    if (dataClassName == 'RatingRefusal') {
      return deserialize<_ijg6gjp5.RatingRefusal>(data['data']);
    }
    if (dataClassName == 'RatingView') {
      return deserialize<_if5zv7kj.RatingView>(data['data']);
    }
    if (dataClassName == 'RatingsAboutMeResult') {
      return deserialize<_iagsx27f.RatingsAboutMeResult>(data['data']);
    }
    if (dataClassName == 'SellerRatingStatus') {
      return deserialize<_iot0z26f.SellerRatingStatus>(data['data']);
    }
    if (dataClassName == 'SellerRatingStatusResult') {
      return deserialize<_ido7zqey.SellerRatingStatusResult>(data['data']);
    }
    if (dataClassName == 'ServiceRatings') {
      return deserialize<_izoq6r0n.ServiceRatings>(data['data']);
    }
    if (dataClassName == 'ServiceRatingsResult') {
      return deserialize<_ixa1s228.ServiceRatingsResult>(data['data']);
    }
    if (dataClassName == 'SettingKind') {
      return deserialize<_i15d2qcx.SettingKind>(data['data']);
    }
    if (dataClassName == 'SettingRow') {
      return deserialize<_iccmge69.SettingRow>(data['data']);
    }
    if (dataClassName == 'SettingsResult') {
      return deserialize<_icnqc47d.SettingsResult>(data['data']);
    }
    if (dataClassName == 'ActionResult') {
      return deserialize<_izix4pg5.ActionResult>(data['data']);
    }
    if (dataClassName == 'LcmFailure') {
      return deserialize<_igem3nan.LcmFailure>(data['data']);
    }
    if (dataClassName == 'Outcome') {
      return deserialize<_iuxtutzl.Outcome>(data['data']);
    }
    if (dataClassName == 'OutcomeCode') {
      return deserialize<_ie6uhax6.OutcomeCode>(data['data']);
    }
    return super.deserializeByClassName(data);
  }

  @override
  String getModuleName() => 'lcm';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
