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
import 'package:lcm_server/src/generated/notifications/notification_kind.dart'
    as _iayfgna3;
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;
import 'accounts/account_result.dart' as _izdtrbpe;
import 'accounts/account_view.dart' as _i054pu60;
import 'accounts/college.dart' as _ih639b2v;
import 'accounts/major.dart' as _ijw7zzll;
import 'accounts/major_view.dart' as _ioepe6ie;
import 'accounts/majors_result.dart' as _iyoz796m;
import 'accounts/my_posts_result.dart' as _iq6j3n7c;
import 'accounts/student.dart' as _iogtxnrm;
import 'accounts/student_role.dart' as _idobj5w4;
import 'admin/activity_day.dart' as _iz2k992a;
import 'admin/admin_access.dart' as _ihuj30ec;
import 'admin/admin_access_result.dart' as _il1q3124;
import 'admin/admin_audit.dart' as _ir6ru3i8;
import 'admin/admin_categories_result.dart' as _ior5pmz3;
import 'admin/admin_category_row.dart' as _idru9aqz;
import 'admin/admin_college_row.dart' as _ipnfnqb3;
import 'admin/admin_colleges_result.dart' as _ivanjio6;
import 'admin/admin_listing_row.dart' as _ifefb393;
import 'admin/admin_listings_result.dart' as _is1g8qho;
import 'admin/admin_major_row.dart' as _iicrmxur;
import 'admin/admin_majors_result.dart' as _idiic5sz;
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
import 'admin/staff_invite.dart' as _i0ib5vuk;
import 'admin/staff_invite_result.dart' as _i6ggtmwy;
import 'admin/staff_invite_row.dart' as _idfl4y1y;
import 'admin/staff_invite_status.dart' as _i0k6bdpk;
import 'admin/staff_invites_result.dart' as _infd41gw;
import 'agents/agent_audit.dart' as _i6441epm;
import 'agents/agent_connection.dart' as _iyzx3v88;
import 'agents/auction_bid_grant.dart' as _ituadgc7;
import 'agents/bid_request.dart' as _ipb07khn;
import 'agents/bid_request_status.dart' as _i8lfm64t;
import 'bookmarks/bookmark.dart' as _i8pi4nai;
import 'bookmarks/bookmark_entry.dart' as _irg4fz7g;
import 'bookmarks/bookmark_ids_result.dart' as _i4mxvy5p;
import 'bookmarks/bookmark_target_kind.dart' as _ifljhz6n;
import 'bookmarks/my_bookmarks_result.dart' as _ixhn6gbw;
import 'businesses/answer_check.dart' as _i1ru33l3;
import 'businesses/answer_choice.dart' as _ivryottj;
import 'businesses/answer_engine.dart' as _ix7375x8;
import 'businesses/answer_entry.dart' as _ijvhl5m0;
import 'businesses/answer_target_kind.dart' as _i4onowgj;
import 'businesses/bounty_claim.dart' as _im0dobe4;
import 'businesses/claim_request_result.dart' as _i78mfthj;
import 'businesses/create_request_result.dart' as _iz8zo4w0;
import 'businesses/find_answers_result.dart' as _isxbvftx;
import 'businesses/looking_for_post.dart' as _i72n78kj;
import 'businesses/looking_for_status.dart' as _ik6o21dl;
import 'businesses/looking_for_view.dart' as _iolskz1g;
import 'businesses/my_business.dart' as _irejowj6;
import 'businesses/my_business_history.dart' as _ikprke15;
import 'businesses/my_business_history_result.dart' as _idxo7mrz;
import 'businesses/my_business_result.dart' as _idp9blpl;
import 'businesses/my_requests_result.dart' as _ikbhvwpz;
import 'businesses/my_service_chat.dart' as _iv495axd;
import 'businesses/my_service_day.dart' as _iyc928bj;
import 'businesses/my_service_event.dart' as _i71m8snr;
import 'businesses/my_service_row.dart' as _iubkja83;
import 'businesses/request_card.dart' as _ijnx3y4h;
import 'businesses/request_claim_view.dart' as _i08cdwf9;
import 'businesses/request_detail.dart' as _id70y8li;
import 'businesses/request_draft.dart' as _irx75y75;
import 'businesses/request_match.dart' as _i18p07lg;
import 'businesses/request_matches_result.dart' as _ixi1oitd;
import 'businesses/request_result.dart' as _ivz8mg5v;
import 'businesses/request_search_result.dart' as _ihlcriku;
import 'businesses/service.dart' as _ip3yjp2m;
import 'businesses/service_card.dart' as _il23z3hs;
import 'businesses/service_detail.dart' as _i442y4bm;
import 'businesses/service_draft.dart' as _irnkjocb;
import 'businesses/service_result.dart' as _i82zjzgr;
import 'businesses/service_search_result.dart' as _iuivqpjh;
import 'businesses/service_status.dart' as _i8a1nub1;
import 'businesses/settle_request_result.dart' as _i7cydsmp;
import 'businesses/submit_service_result.dart' as _i55y8d6i;
import 'demo/demo_status.dart' as _irx6y4ay;
import 'demo/demo_status_result.dart' as _iwy1aicm;
import 'listings/auction.dart' as _ic1ps7fk;
import 'listings/auction_event.dart' as _irek659e;
import 'listings/auction_result.dart' as _io2wcnww;
import 'listings/auction_status.dart' as _i3arxpje;
import 'listings/auction_view.dart' as _iup484e1;
import 'listings/bid.dart' as _isdz9m4y;
import 'listings/bid_outcome.dart' as _i02siv2c;
import 'listings/categories_result.dart' as _iu4pwvel;
import 'listings/category.dart' as _ir37zr0k;
import 'listings/category_kind.dart' as _iahsstuf;
import 'listings/category_view.dart' as _itj1uida;
import 'listings/create_listing_result.dart' as _ibemcb8w;
import 'listings/listing.dart' as _iycp0oqx;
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
import 'matching/embedding.dart' as _i2l87nvb;
import 'matching/embedding_kind.dart' as _i2mktkv4;
import 'matching/match_alert.dart' as _iy2f8dwt;
import 'matching/matching_fill_report.dart' as _ixggd7ka;
import 'matching/matching_fill_result.dart' as _isla6w3g;
import 'matching/matching_kind_count.dart' as _ip0ta1wj;
import 'matching/matching_kind_fill.dart' as _i015cfq7;
import 'matching/matching_status.dart' as _ixcqbrsz;
import 'matching/matching_status_result.dart' as _i0gtp9nx;
import 'meals/admin_meal_dish_row.dart' as _iv0yxre5;
import 'meals/admin_meal_dishes_result.dart' as _il1r0njd;
import 'meals/meal_ask.dart' as _i6vjv1tx;
import 'meals/meal_ask_result.dart' as _ilutsqjb;
import 'meals/meal_ask_state.dart' as _i3qupw0w;
import 'meals/meal_ask_view.dart' as _i3f4iw3z;
import 'meals/meal_dish.dart' as _i73jvvym;
import 'meals/meal_dish_view.dart' as _i27vjm97;
import 'meals/meal_offer.dart' as _ii79dlzl;
import 'meals/meal_offer_result.dart' as _ipis6dez;
import 'meals/meal_offer_state.dart' as _i5ct8ccb;
import 'meals/meal_offer_view.dart' as _i4q6ol24;
import 'meals/meal_pass_result.dart' as _i9zj1tfz;
import 'meals/meal_pass_view.dart' as _ia0vn2uu;
import 'meals/meal_period_view.dart' as _ihh9vwna;
import 'meals/meal_trade.dart' as _ilze854t;
import 'meals/meal_trade_result.dart' as _iryeilkq;
import 'meals/meal_trade_state.dart' as _i7o6uqny;
import 'meals/meal_trade_view.dart' as _ioz4cx58;
import 'meals/meal_type.dart' as _ixf7ygm9;
import 'meals/meals_today_result.dart' as _imlp01fi;
import 'messaging/conversation.dart' as _iv449end;
import 'messaging/conversation_context_kind.dart' as _ieb9jydl;
import 'messaging/conversation_event.dart' as _ixyfm4me;
import 'messaging/conversation_list_result.dart' as _ib3lslba;
import 'messaging/conversation_participant.dart' as _iy5mf3wc;
import 'messaging/conversation_view.dart' as _ii3y65f1;
import 'messaging/message.dart' as _iehwo93n;
import 'messaging/message_kind.dart' as _in2a6trn;
import 'messaging/message_view.dart' as _ihqd1ayt;
import 'messaging/messages_result.dart' as _i9xjigu6;
import 'messaging/send_message_result.dart' as _ibdlmd0d;
import 'messaging/start_conversation_result.dart' as _iot78jrg;
import 'notifications/auction_follow.dart' as _iyluubnb;
import 'notifications/auction_follow_source.dart' as _i97wbvux;
import 'notifications/notification.dart' as _i04nwpv1;
import 'notifications/notification_kind.dart' as _ihfeodge;
import 'notifications/notification_list_result.dart' as _ijtu1wmc;
import 'notifications/notification_setting.dart' as _izx2lnzd;
import 'notifications/notification_subject_kind.dart' as _ilkfkruk;
import 'notifications/notification_view.dart' as _ic8owd4q;
import 'notifications/push_subscription.dart' as _i7zwuthc;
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
import 'photos/photo.dart' as _iigyfod7;
import 'photos/photo_purpose.dart' as _ip6eua7a;
import 'photos/photo_status.dart' as _inyq1lch;
import 'ratings/admin_rating_row.dart' as _iapl6s3f;
import 'ratings/admin_ratings_result.dart' as _iotdm0by;
import 'ratings/rate_result.dart' as _ir2bma66;
import 'ratings/rating.dart' as _iwzardvb;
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
import 'recommendations/listing_view.dart' as _izcnvh7u;
import 'recommendations/recommended_listings.dart' as _irjmy5m3;
import 'recommendations/service_view.dart' as _i4ywbjbk;
import 'recommendations/user_category_interest.dart' as _iwx3biam;
import 'requests/idempotency_record.dart' as _i5ger5tj;
import 'settings/setting.dart' as _i39cnb7t;
import 'settings/setting_kind.dart' as _i15d2qcx;
import 'settings/setting_row.dart' as _iccmge69;
import 'settings/settings_result.dart' as _icnqc47d;
import 'shared/action_result.dart' as _izix4pg5;
import 'shared/lcm_failure.dart' as _igem3nan;
import 'shared/outcome.dart' as _iuxtutzl;
import 'shared/outcome_code.dart' as _ie6uhax6;
export 'accounts/account_result.dart';
export 'accounts/account_view.dart';
export 'accounts/college.dart';
export 'accounts/major.dart';
export 'accounts/major_view.dart';
export 'accounts/majors_result.dart';
export 'accounts/my_posts_result.dart';
export 'accounts/student.dart';
export 'accounts/student_role.dart';
export 'admin/activity_day.dart';
export 'admin/admin_access.dart';
export 'admin/admin_access_result.dart';
export 'admin/admin_audit.dart';
export 'admin/admin_categories_result.dart';
export 'admin/admin_category_row.dart';
export 'admin/admin_college_row.dart';
export 'admin/admin_colleges_result.dart';
export 'admin/admin_listing_row.dart';
export 'admin/admin_listings_result.dart';
export 'admin/admin_major_row.dart';
export 'admin/admin_majors_result.dart';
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
export 'admin/staff_invite.dart';
export 'admin/staff_invite_result.dart';
export 'admin/staff_invite_row.dart';
export 'admin/staff_invite_status.dart';
export 'admin/staff_invites_result.dart';
export 'agents/agent_audit.dart';
export 'agents/agent_connection.dart';
export 'agents/auction_bid_grant.dart';
export 'agents/bid_request.dart';
export 'agents/bid_request_status.dart';
export 'bookmarks/bookmark.dart';
export 'bookmarks/bookmark_entry.dart';
export 'bookmarks/bookmark_ids_result.dart';
export 'bookmarks/bookmark_target_kind.dart';
export 'bookmarks/my_bookmarks_result.dart';
export 'businesses/answer_check.dart';
export 'businesses/answer_choice.dart';
export 'businesses/answer_engine.dart';
export 'businesses/answer_entry.dart';
export 'businesses/answer_target_kind.dart';
export 'businesses/bounty_claim.dart';
export 'businesses/claim_request_result.dart';
export 'businesses/create_request_result.dart';
export 'businesses/find_answers_result.dart';
export 'businesses/looking_for_post.dart';
export 'businesses/looking_for_status.dart';
export 'businesses/looking_for_view.dart';
export 'businesses/my_business.dart';
export 'businesses/my_business_history.dart';
export 'businesses/my_business_history_result.dart';
export 'businesses/my_business_result.dart';
export 'businesses/my_requests_result.dart';
export 'businesses/my_service_chat.dart';
export 'businesses/my_service_day.dart';
export 'businesses/my_service_event.dart';
export 'businesses/my_service_row.dart';
export 'businesses/request_card.dart';
export 'businesses/request_claim_view.dart';
export 'businesses/request_detail.dart';
export 'businesses/request_draft.dart';
export 'businesses/request_match.dart';
export 'businesses/request_matches_result.dart';
export 'businesses/request_result.dart';
export 'businesses/request_search_result.dart';
export 'businesses/service.dart';
export 'businesses/service_card.dart';
export 'businesses/service_detail.dart';
export 'businesses/service_draft.dart';
export 'businesses/service_result.dart';
export 'businesses/service_search_result.dart';
export 'businesses/service_status.dart';
export 'businesses/settle_request_result.dart';
export 'businesses/submit_service_result.dart';
export 'demo/demo_status.dart';
export 'demo/demo_status_result.dart';
export 'listings/auction.dart';
export 'listings/auction_event.dart';
export 'listings/auction_result.dart';
export 'listings/auction_status.dart';
export 'listings/auction_view.dart';
export 'listings/bid.dart';
export 'listings/bid_outcome.dart';
export 'listings/categories_result.dart';
export 'listings/category.dart';
export 'listings/category_kind.dart';
export 'listings/category_view.dart';
export 'listings/create_listing_result.dart';
export 'listings/listing.dart';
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
export 'matching/embedding.dart';
export 'matching/embedding_kind.dart';
export 'matching/match_alert.dart';
export 'matching/matching_fill_report.dart';
export 'matching/matching_fill_result.dart';
export 'matching/matching_kind_count.dart';
export 'matching/matching_kind_fill.dart';
export 'matching/matching_status.dart';
export 'matching/matching_status_result.dart';
export 'meals/admin_meal_dish_row.dart';
export 'meals/admin_meal_dishes_result.dart';
export 'meals/meal_ask.dart';
export 'meals/meal_ask_result.dart';
export 'meals/meal_ask_state.dart';
export 'meals/meal_ask_view.dart';
export 'meals/meal_dish.dart';
export 'meals/meal_dish_view.dart';
export 'meals/meal_offer.dart';
export 'meals/meal_offer_result.dart';
export 'meals/meal_offer_state.dart';
export 'meals/meal_offer_view.dart';
export 'meals/meal_pass_result.dart';
export 'meals/meal_pass_view.dart';
export 'meals/meal_period_view.dart';
export 'meals/meal_trade.dart';
export 'meals/meal_trade_result.dart';
export 'meals/meal_trade_state.dart';
export 'meals/meal_trade_view.dart';
export 'meals/meal_type.dart';
export 'meals/meals_today_result.dart';
export 'messaging/conversation.dart';
export 'messaging/conversation_context_kind.dart';
export 'messaging/conversation_event.dart';
export 'messaging/conversation_list_result.dart';
export 'messaging/conversation_participant.dart';
export 'messaging/conversation_view.dart';
export 'messaging/message.dart';
export 'messaging/message_kind.dart';
export 'messaging/message_view.dart';
export 'messaging/messages_result.dart';
export 'messaging/send_message_result.dart';
export 'messaging/start_conversation_result.dart';
export 'notifications/auction_follow.dart';
export 'notifications/auction_follow_source.dart';
export 'notifications/notification.dart';
export 'notifications/notification_kind.dart';
export 'notifications/notification_list_result.dart';
export 'notifications/notification_setting.dart';
export 'notifications/notification_subject_kind.dart';
export 'notifications/notification_view.dart';
export 'notifications/push_subscription.dart';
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
export 'photos/photo.dart';
export 'photos/photo_purpose.dart';
export 'photos/photo_status.dart';
export 'ratings/admin_rating_row.dart';
export 'ratings/admin_ratings_result.dart';
export 'ratings/rate_result.dart';
export 'ratings/rating.dart';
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
export 'recommendations/listing_view.dart';
export 'recommendations/recommended_listings.dart';
export 'recommendations/service_view.dart';
export 'recommendations/user_category_interest.dart';
export 'requests/idempotency_record.dart';
export 'settings/setting.dart';
export 'settings/setting_kind.dart';
export 'settings/setting_row.dart';
export 'settings/settings_result.dart';
export 'shared/action_result.dart';
export 'shared/lcm_failure.dart';
export 'shared/outcome.dart';
export 'shared/outcome_code.dart';

class Protocol extends _is.DatabaseSerializationManager
    implements _is.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._();

  @override
  _is.ProtocolDeserialization get deserializationMetadata =>
      _is.ProtocolDeserialization.cached(
        this,
        types: const [
          _is.getType<_izdtrbpe.AccountResult>,
          _is.getType<_i054pu60.AccountView>,
          _is.getType<_ih639b2v.College>,
          _is.getType<_ijw7zzll.Major>,
          _is.getType<_ioepe6ie.MajorView>,
          _is.getType<_iyoz796m.MajorsResult>,
          _is.getType<_iq6j3n7c.MyPostsResult>,
          _is.getType<_iogtxnrm.Student>,
          _is.getType<_idobj5w4.StudentRole>,
          _is.getType<_iz2k992a.ActivityDay>,
          _is.getType<_ihuj30ec.AdminAccess>,
          _is.getType<_il1q3124.AdminAccessResult>,
          _is.getType<_ir6ru3i8.AdminAudit>,
          _is.getType<_ior5pmz3.AdminCategoriesResult>,
          _is.getType<_idru9aqz.AdminCategoryRow>,
          _is.getType<_ipnfnqb3.AdminCollegeRow>,
          _is.getType<_ivanjio6.AdminCollegesResult>,
          _is.getType<_ifefb393.AdminListingRow>,
          _is.getType<_is1g8qho.AdminListingsResult>,
          _is.getType<_iicrmxur.AdminMajorRow>,
          _is.getType<_idiic5sz.AdminMajorsResult>,
          _is.getType<_izpxbjk8.AdminRequestRow>,
          _is.getType<_i1hg0uwv.AdminRequestsResult>,
          _is.getType<_i3l1tmlp.AdminServiceRow>,
          _is.getType<_ixhlb9m9.AdminServicesResult>,
          _is.getType<_ie2p3com.AdminStudentRow>,
          _is.getType<_is1xraia.AdminStudentsResult>,
          _is.getType<_i9ofkwf2.AuditEntry>,
          _is.getType<_ij2hhfrr.AuditLogResult>,
          _is.getType<_ibf1q9ir.CollegeSummary>,
          _is.getType<_ixsjulev.CollegeSummaryResult>,
          _is.getType<_id8qceti.DailyCount>,
          _is.getType<_it3hf7am.LifetimeActivity>,
          _is.getType<_in1lsguy.LifetimeActivityResult>,
          _is.getType<_i8mekzzt.LoginRow>,
          _is.getType<_idmfy4ju.LoginsResult>,
          _is.getType<_ialal72z.PurgeCount>,
          _is.getType<_ilv1t6yq.PurgeReport>,
          _is.getType<_iysoqd3v.ReviewQueueResult>,
          _is.getType<_il46wtko.ReviewServiceRow>,
          _is.getType<_i0ib5vuk.StaffInvite>,
          _is.getType<_i6ggtmwy.StaffInviteResult>,
          _is.getType<_idfl4y1y.StaffInviteRow>,
          _is.getType<_i0k6bdpk.StaffInviteStatus>,
          _is.getType<_infd41gw.StaffInvitesResult>,
          _is.getType<_i6441epm.AgentAudit>,
          _is.getType<_iyzx3v88.AgentConnection>,
          _is.getType<_ituadgc7.AuctionBidGrant>,
          _is.getType<_ipb07khn.BidRequest>,
          _is.getType<_i8lfm64t.BidRequestStatus>,
          _is.getType<_i8pi4nai.Bookmark>,
          _is.getType<_irg4fz7g.BookmarkEntry>,
          _is.getType<_i4mxvy5p.BookmarkIdsResult>,
          _is.getType<_ifljhz6n.BookmarkTargetKind>,
          _is.getType<_ixhn6gbw.MyBookmarksResult>,
          _is.getType<_i1ru33l3.AnswerCheck>,
          _is.getType<_ivryottj.AnswerChoice>,
          _is.getType<_ix7375x8.AnswerEngine>,
          _is.getType<_ijvhl5m0.AnswerEntry>,
          _is.getType<_i4onowgj.AnswerTargetKind>,
          _is.getType<_im0dobe4.BountyClaim>,
          _is.getType<_i78mfthj.ClaimRequestResult>,
          _is.getType<_iz8zo4w0.CreateRequestResult>,
          _is.getType<_isxbvftx.FindAnswersResult>,
          _is.getType<_i72n78kj.LookingForPost>,
          _is.getType<_ik6o21dl.LookingForStatus>,
          _is.getType<_iolskz1g.LookingForView>,
          _is.getType<_irejowj6.MyBusiness>,
          _is.getType<_ikprke15.MyBusinessHistory>,
          _is.getType<_idxo7mrz.MyBusinessHistoryResult>,
          _is.getType<_idp9blpl.MyBusinessResult>,
          _is.getType<_ikbhvwpz.MyRequestsResult>,
          _is.getType<_iv495axd.MyServiceChat>,
          _is.getType<_iyc928bj.MyServiceDay>,
          _is.getType<_i71m8snr.MyServiceEvent>,
          _is.getType<_iubkja83.MyServiceRow>,
          _is.getType<_ijnx3y4h.RequestCard>,
          _is.getType<_i08cdwf9.RequestClaimView>,
          _is.getType<_id70y8li.RequestDetail>,
          _is.getType<_irx75y75.RequestDraft>,
          _is.getType<_i18p07lg.RequestMatch>,
          _is.getType<_ixi1oitd.RequestMatchesResult>,
          _is.getType<_ivz8mg5v.RequestResult>,
          _is.getType<_ihlcriku.RequestSearchResult>,
          _is.getType<_ip3yjp2m.Service>,
          _is.getType<_il23z3hs.ServiceCard>,
          _is.getType<_i442y4bm.ServiceDetail>,
          _is.getType<_irnkjocb.ServiceDraft>,
          _is.getType<_i82zjzgr.ServiceResult>,
          _is.getType<_iuivqpjh.ServiceSearchResult>,
          _is.getType<_i8a1nub1.ServiceStatus>,
          _is.getType<_i7cydsmp.SettleRequestResult>,
          _is.getType<_i55y8d6i.SubmitServiceResult>,
          _is.getType<_irx6y4ay.DemoStatus>,
          _is.getType<_iwy1aicm.DemoStatusResult>,
          _is.getType<_ic1ps7fk.Auction>,
          _is.getType<_irek659e.AuctionEvent>,
          _is.getType<_io2wcnww.AuctionResult>,
          _is.getType<_i3arxpje.AuctionStatus>,
          _is.getType<_iup484e1.AuctionView>,
          _is.getType<_isdz9m4y.Bid>,
          _is.getType<_i02siv2c.BidOutcome>,
          _is.getType<_iu4pwvel.CategoriesResult>,
          _is.getType<_ir37zr0k.Category>,
          _is.getType<_iahsstuf.CategoryKind>,
          _is.getType<_itj1uida.CategoryView>,
          _is.getType<_ibemcb8w.CreateListingResult>,
          _is.getType<_iycp0oqx.Listing>,
          _is.getType<_ibqw6njw.ListingCard>,
          _is.getType<_ifdcsenh.ListingCondition>,
          _is.getType<_itqpf1ob.ListingDetail>,
          _is.getType<_isn2cauo.ListingDraft>,
          _is.getType<_i7s6pip6.ListingResult>,
          _is.getType<_i6vqk0sp.ListingSale>,
          _is.getType<_ibu45440.ListingSaleOutcome>,
          _is.getType<_if4tv81r.ListingSaleResult>,
          _is.getType<_i4yqqw9m.ListingSearchResult>,
          _is.getType<_ita16vni.ListingSort>,
          _is.getType<_ija20qpq.ListingStatus>,
          _is.getType<_io8q3w39.MyTakenDownListing>,
          _is.getType<_i83a8p76.MyTakenDownListingsResult>,
          _is.getType<_ip7pd4jc.SaleCandidate>,
          _is.getType<_i42h0t82.SaleCandidatesResult>,
          _is.getType<_i3mfd3q0.SaleFormat>,
          _is.getType<_i2l87nvb.Embedding>,
          _is.getType<_i2mktkv4.EmbeddingKind>,
          _is.getType<_iy2f8dwt.MatchAlert>,
          _is.getType<_ixggd7ka.MatchingFillReport>,
          _is.getType<_isla6w3g.MatchingFillResult>,
          _is.getType<_ip0ta1wj.MatchingKindCount>,
          _is.getType<_i015cfq7.MatchingKindFill>,
          _is.getType<_ixcqbrsz.MatchingStatus>,
          _is.getType<_i0gtp9nx.MatchingStatusResult>,
          _is.getType<_iv0yxre5.AdminMealDishRow>,
          _is.getType<_il1r0njd.AdminMealDishesResult>,
          _is.getType<_i6vjv1tx.MealAsk>,
          _is.getType<_ilutsqjb.MealAskResult>,
          _is.getType<_i3qupw0w.MealAskState>,
          _is.getType<_i3f4iw3z.MealAskView>,
          _is.getType<_i73jvvym.MealDish>,
          _is.getType<_i27vjm97.MealDishView>,
          _is.getType<_ii79dlzl.MealOffer>,
          _is.getType<_ipis6dez.MealOfferResult>,
          _is.getType<_i5ct8ccb.MealOfferState>,
          _is.getType<_i4q6ol24.MealOfferView>,
          _is.getType<_i9zj1tfz.MealPassResult>,
          _is.getType<_ia0vn2uu.MealPassView>,
          _is.getType<_ihh9vwna.MealPeriodView>,
          _is.getType<_ilze854t.MealTrade>,
          _is.getType<_iryeilkq.MealTradeResult>,
          _is.getType<_i7o6uqny.MealTradeState>,
          _is.getType<_ioz4cx58.MealTradeView>,
          _is.getType<_ixf7ygm9.MealType>,
          _is.getType<_imlp01fi.MealsTodayResult>,
          _is.getType<_iv449end.Conversation>,
          _is.getType<_ieb9jydl.ConversationContextKind>,
          _is.getType<_ixyfm4me.ConversationEvent>,
          _is.getType<_ib3lslba.ConversationListResult>,
          _is.getType<_iy5mf3wc.ConversationParticipant>,
          _is.getType<_ii3y65f1.ConversationView>,
          _is.getType<_iehwo93n.Message>,
          _is.getType<_in2a6trn.MessageKind>,
          _is.getType<_ihqd1ayt.MessageView>,
          _is.getType<_i9xjigu6.MessagesResult>,
          _is.getType<_ibdlmd0d.SendMessageResult>,
          _is.getType<_iot78jrg.StartConversationResult>,
          _is.getType<_iyluubnb.AuctionFollow>,
          _is.getType<_i97wbvux.AuctionFollowSource>,
          _is.getType<_i04nwpv1.Notification>,
          _is.getType<_ihfeodge.NotificationKind>,
          _is.getType<_ijtu1wmc.NotificationListResult>,
          _is.getType<_izx2lnzd.NotificationSetting>,
          _is.getType<_ilkfkruk.NotificationSubjectKind>,
          _is.getType<_ic8owd4q.NotificationView>,
          _is.getType<_i7zwuthc.PushSubscription>,
          _is.getType<_isf66gd5.CloudAlarm>,
          _is.getType<_imcqazi3.CloudOverview>,
          _is.getType<_iol6dxvd.CloudOverviewResult>,
          _is.getType<_imyc5ar6.CostResult>,
          _is.getType<_ia251cpc.DatabaseActionResult>,
          _is.getType<_iy3j49qa.DatabasePower>,
          _is.getType<_icge4g56.EmailIdentityRow>,
          _is.getType<_im9zz142.EmailServiceStatus>,
          _is.getType<_ixfdbmbf.MachineHealth>,
          _is.getType<_ixpz4n7x.PhotoStorage>,
          _is.getType<_il3yxiqb.QueueFigures>,
          _is.getType<_i6dcmj6f.SystemHealth>,
          _is.getType<_id8dlru1.SystemHealthResult>,
          _is.getType<_ijy4q1g0.SystemStatus>,
          _is.getType<_iigyfod7.Photo>,
          _is.getType<_ip6eua7a.PhotoPurpose>,
          _is.getType<_inyq1lch.PhotoStatus>,
          _is.getType<_iapl6s3f.AdminRatingRow>,
          _is.getType<_iotdm0by.AdminRatingsResult>,
          _is.getType<_ir2bma66.RateResult>,
          _is.getType<_iwzardvb.Rating>,
          _is.getType<_iaimgji7.RatingAboutMe>,
          _is.getType<_ib0yy6oh.RatingBasisKind>,
          _is.getType<_i94ot426.RatingFilter>,
          _is.getType<_ijg6gjp5.RatingRefusal>,
          _is.getType<_if5zv7kj.RatingView>,
          _is.getType<_iagsx27f.RatingsAboutMeResult>,
          _is.getType<_iot0z26f.SellerRatingStatus>,
          _is.getType<_ido7zqey.SellerRatingStatusResult>,
          _is.getType<_izoq6r0n.ServiceRatings>,
          _is.getType<_ixa1s228.ServiceRatingsResult>,
          _is.getType<_izcnvh7u.ListingView>,
          _is.getType<_irjmy5m3.RecommendedListings>,
          _is.getType<_i4ywbjbk.ServiceView>,
          _is.getType<_iwx3biam.UserCategoryInterest>,
          _is.getType<_i5ger5tj.IdempotencyRecord>,
          _is.getType<_i39cnb7t.Setting>,
          _is.getType<_i15d2qcx.SettingKind>,
          _is.getType<_iccmge69.SettingRow>,
          _is.getType<_icnqc47d.SettingsResult>,
          _is.getType<_izix4pg5.ActionResult>,
          _is.getType<_igem3nan.LcmFailure>,
          _is.getType<_iuxtutzl.Outcome>,
          _is.getType<_ie6uhax6.OutcomeCode>,
          _is.getType<_izdtrbpe.AccountResult?>,
          _is.getType<_i054pu60.AccountView?>,
          _is.getType<_ih639b2v.College?>,
          _is.getType<_ijw7zzll.Major?>,
          _is.getType<_ioepe6ie.MajorView?>,
          _is.getType<_iyoz796m.MajorsResult?>,
          _is.getType<_iq6j3n7c.MyPostsResult?>,
          _is.getType<_iogtxnrm.Student?>,
          _is.getType<_idobj5w4.StudentRole?>,
          _is.getType<_iz2k992a.ActivityDay?>,
          _is.getType<_ihuj30ec.AdminAccess?>,
          _is.getType<_il1q3124.AdminAccessResult?>,
          _is.getType<_ir6ru3i8.AdminAudit?>,
          _is.getType<_ior5pmz3.AdminCategoriesResult?>,
          _is.getType<_idru9aqz.AdminCategoryRow?>,
          _is.getType<_ipnfnqb3.AdminCollegeRow?>,
          _is.getType<_ivanjio6.AdminCollegesResult?>,
          _is.getType<_ifefb393.AdminListingRow?>,
          _is.getType<_is1g8qho.AdminListingsResult?>,
          _is.getType<_iicrmxur.AdminMajorRow?>,
          _is.getType<_idiic5sz.AdminMajorsResult?>,
          _is.getType<_izpxbjk8.AdminRequestRow?>,
          _is.getType<_i1hg0uwv.AdminRequestsResult?>,
          _is.getType<_i3l1tmlp.AdminServiceRow?>,
          _is.getType<_ixhlb9m9.AdminServicesResult?>,
          _is.getType<_ie2p3com.AdminStudentRow?>,
          _is.getType<_is1xraia.AdminStudentsResult?>,
          _is.getType<_i9ofkwf2.AuditEntry?>,
          _is.getType<_ij2hhfrr.AuditLogResult?>,
          _is.getType<_ibf1q9ir.CollegeSummary?>,
          _is.getType<_ixsjulev.CollegeSummaryResult?>,
          _is.getType<_id8qceti.DailyCount?>,
          _is.getType<_it3hf7am.LifetimeActivity?>,
          _is.getType<_in1lsguy.LifetimeActivityResult?>,
          _is.getType<_i8mekzzt.LoginRow?>,
          _is.getType<_idmfy4ju.LoginsResult?>,
          _is.getType<_ialal72z.PurgeCount?>,
          _is.getType<_ilv1t6yq.PurgeReport?>,
          _is.getType<_iysoqd3v.ReviewQueueResult?>,
          _is.getType<_il46wtko.ReviewServiceRow?>,
          _is.getType<_i0ib5vuk.StaffInvite?>,
          _is.getType<_i6ggtmwy.StaffInviteResult?>,
          _is.getType<_idfl4y1y.StaffInviteRow?>,
          _is.getType<_i0k6bdpk.StaffInviteStatus?>,
          _is.getType<_infd41gw.StaffInvitesResult?>,
          _is.getType<_i6441epm.AgentAudit?>,
          _is.getType<_iyzx3v88.AgentConnection?>,
          _is.getType<_ituadgc7.AuctionBidGrant?>,
          _is.getType<_ipb07khn.BidRequest?>,
          _is.getType<_i8lfm64t.BidRequestStatus?>,
          _is.getType<_i8pi4nai.Bookmark?>,
          _is.getType<_irg4fz7g.BookmarkEntry?>,
          _is.getType<_i4mxvy5p.BookmarkIdsResult?>,
          _is.getType<_ifljhz6n.BookmarkTargetKind?>,
          _is.getType<_ixhn6gbw.MyBookmarksResult?>,
          _is.getType<_i1ru33l3.AnswerCheck?>,
          _is.getType<_ivryottj.AnswerChoice?>,
          _is.getType<_ix7375x8.AnswerEngine?>,
          _is.getType<_ijvhl5m0.AnswerEntry?>,
          _is.getType<_i4onowgj.AnswerTargetKind?>,
          _is.getType<_im0dobe4.BountyClaim?>,
          _is.getType<_i78mfthj.ClaimRequestResult?>,
          _is.getType<_iz8zo4w0.CreateRequestResult?>,
          _is.getType<_isxbvftx.FindAnswersResult?>,
          _is.getType<_i72n78kj.LookingForPost?>,
          _is.getType<_ik6o21dl.LookingForStatus?>,
          _is.getType<_iolskz1g.LookingForView?>,
          _is.getType<_irejowj6.MyBusiness?>,
          _is.getType<_ikprke15.MyBusinessHistory?>,
          _is.getType<_idxo7mrz.MyBusinessHistoryResult?>,
          _is.getType<_idp9blpl.MyBusinessResult?>,
          _is.getType<_ikbhvwpz.MyRequestsResult?>,
          _is.getType<_iv495axd.MyServiceChat?>,
          _is.getType<_iyc928bj.MyServiceDay?>,
          _is.getType<_i71m8snr.MyServiceEvent?>,
          _is.getType<_iubkja83.MyServiceRow?>,
          _is.getType<_ijnx3y4h.RequestCard?>,
          _is.getType<_i08cdwf9.RequestClaimView?>,
          _is.getType<_id70y8li.RequestDetail?>,
          _is.getType<_irx75y75.RequestDraft?>,
          _is.getType<_i18p07lg.RequestMatch?>,
          _is.getType<_ixi1oitd.RequestMatchesResult?>,
          _is.getType<_ivz8mg5v.RequestResult?>,
          _is.getType<_ihlcriku.RequestSearchResult?>,
          _is.getType<_ip3yjp2m.Service?>,
          _is.getType<_il23z3hs.ServiceCard?>,
          _is.getType<_i442y4bm.ServiceDetail?>,
          _is.getType<_irnkjocb.ServiceDraft?>,
          _is.getType<_i82zjzgr.ServiceResult?>,
          _is.getType<_iuivqpjh.ServiceSearchResult?>,
          _is.getType<_i8a1nub1.ServiceStatus?>,
          _is.getType<_i7cydsmp.SettleRequestResult?>,
          _is.getType<_i55y8d6i.SubmitServiceResult?>,
          _is.getType<_irx6y4ay.DemoStatus?>,
          _is.getType<_iwy1aicm.DemoStatusResult?>,
          _is.getType<_ic1ps7fk.Auction?>,
          _is.getType<_irek659e.AuctionEvent?>,
          _is.getType<_io2wcnww.AuctionResult?>,
          _is.getType<_i3arxpje.AuctionStatus?>,
          _is.getType<_iup484e1.AuctionView?>,
          _is.getType<_isdz9m4y.Bid?>,
          _is.getType<_i02siv2c.BidOutcome?>,
          _is.getType<_iu4pwvel.CategoriesResult?>,
          _is.getType<_ir37zr0k.Category?>,
          _is.getType<_iahsstuf.CategoryKind?>,
          _is.getType<_itj1uida.CategoryView?>,
          _is.getType<_ibemcb8w.CreateListingResult?>,
          _is.getType<_iycp0oqx.Listing?>,
          _is.getType<_ibqw6njw.ListingCard?>,
          _is.getType<_ifdcsenh.ListingCondition?>,
          _is.getType<_itqpf1ob.ListingDetail?>,
          _is.getType<_isn2cauo.ListingDraft?>,
          _is.getType<_i7s6pip6.ListingResult?>,
          _is.getType<_i6vqk0sp.ListingSale?>,
          _is.getType<_ibu45440.ListingSaleOutcome?>,
          _is.getType<_if4tv81r.ListingSaleResult?>,
          _is.getType<_i4yqqw9m.ListingSearchResult?>,
          _is.getType<_ita16vni.ListingSort?>,
          _is.getType<_ija20qpq.ListingStatus?>,
          _is.getType<_io8q3w39.MyTakenDownListing?>,
          _is.getType<_i83a8p76.MyTakenDownListingsResult?>,
          _is.getType<_ip7pd4jc.SaleCandidate?>,
          _is.getType<_i42h0t82.SaleCandidatesResult?>,
          _is.getType<_i3mfd3q0.SaleFormat?>,
          _is.getType<_i2l87nvb.Embedding?>,
          _is.getType<_i2mktkv4.EmbeddingKind?>,
          _is.getType<_iy2f8dwt.MatchAlert?>,
          _is.getType<_ixggd7ka.MatchingFillReport?>,
          _is.getType<_isla6w3g.MatchingFillResult?>,
          _is.getType<_ip0ta1wj.MatchingKindCount?>,
          _is.getType<_i015cfq7.MatchingKindFill?>,
          _is.getType<_ixcqbrsz.MatchingStatus?>,
          _is.getType<_i0gtp9nx.MatchingStatusResult?>,
          _is.getType<_iv0yxre5.AdminMealDishRow?>,
          _is.getType<_il1r0njd.AdminMealDishesResult?>,
          _is.getType<_i6vjv1tx.MealAsk?>,
          _is.getType<_ilutsqjb.MealAskResult?>,
          _is.getType<_i3qupw0w.MealAskState?>,
          _is.getType<_i3f4iw3z.MealAskView?>,
          _is.getType<_i73jvvym.MealDish?>,
          _is.getType<_i27vjm97.MealDishView?>,
          _is.getType<_ii79dlzl.MealOffer?>,
          _is.getType<_ipis6dez.MealOfferResult?>,
          _is.getType<_i5ct8ccb.MealOfferState?>,
          _is.getType<_i4q6ol24.MealOfferView?>,
          _is.getType<_i9zj1tfz.MealPassResult?>,
          _is.getType<_ia0vn2uu.MealPassView?>,
          _is.getType<_ihh9vwna.MealPeriodView?>,
          _is.getType<_ilze854t.MealTrade?>,
          _is.getType<_iryeilkq.MealTradeResult?>,
          _is.getType<_i7o6uqny.MealTradeState?>,
          _is.getType<_ioz4cx58.MealTradeView?>,
          _is.getType<_ixf7ygm9.MealType?>,
          _is.getType<_imlp01fi.MealsTodayResult?>,
          _is.getType<_iv449end.Conversation?>,
          _is.getType<_ieb9jydl.ConversationContextKind?>,
          _is.getType<_ixyfm4me.ConversationEvent?>,
          _is.getType<_ib3lslba.ConversationListResult?>,
          _is.getType<_iy5mf3wc.ConversationParticipant?>,
          _is.getType<_ii3y65f1.ConversationView?>,
          _is.getType<_iehwo93n.Message?>,
          _is.getType<_in2a6trn.MessageKind?>,
          _is.getType<_ihqd1ayt.MessageView?>,
          _is.getType<_i9xjigu6.MessagesResult?>,
          _is.getType<_ibdlmd0d.SendMessageResult?>,
          _is.getType<_iot78jrg.StartConversationResult?>,
          _is.getType<_iyluubnb.AuctionFollow?>,
          _is.getType<_i97wbvux.AuctionFollowSource?>,
          _is.getType<_i04nwpv1.Notification?>,
          _is.getType<_ihfeodge.NotificationKind?>,
          _is.getType<_ijtu1wmc.NotificationListResult?>,
          _is.getType<_izx2lnzd.NotificationSetting?>,
          _is.getType<_ilkfkruk.NotificationSubjectKind?>,
          _is.getType<_ic8owd4q.NotificationView?>,
          _is.getType<_i7zwuthc.PushSubscription?>,
          _is.getType<_isf66gd5.CloudAlarm?>,
          _is.getType<_imcqazi3.CloudOverview?>,
          _is.getType<_iol6dxvd.CloudOverviewResult?>,
          _is.getType<_imyc5ar6.CostResult?>,
          _is.getType<_ia251cpc.DatabaseActionResult?>,
          _is.getType<_iy3j49qa.DatabasePower?>,
          _is.getType<_icge4g56.EmailIdentityRow?>,
          _is.getType<_im9zz142.EmailServiceStatus?>,
          _is.getType<_ixfdbmbf.MachineHealth?>,
          _is.getType<_ixpz4n7x.PhotoStorage?>,
          _is.getType<_il3yxiqb.QueueFigures?>,
          _is.getType<_i6dcmj6f.SystemHealth?>,
          _is.getType<_id8dlru1.SystemHealthResult?>,
          _is.getType<_ijy4q1g0.SystemStatus?>,
          _is.getType<_iigyfod7.Photo?>,
          _is.getType<_ip6eua7a.PhotoPurpose?>,
          _is.getType<_inyq1lch.PhotoStatus?>,
          _is.getType<_iapl6s3f.AdminRatingRow?>,
          _is.getType<_iotdm0by.AdminRatingsResult?>,
          _is.getType<_ir2bma66.RateResult?>,
          _is.getType<_iwzardvb.Rating?>,
          _is.getType<_iaimgji7.RatingAboutMe?>,
          _is.getType<_ib0yy6oh.RatingBasisKind?>,
          _is.getType<_i94ot426.RatingFilter?>,
          _is.getType<_ijg6gjp5.RatingRefusal?>,
          _is.getType<_if5zv7kj.RatingView?>,
          _is.getType<_iagsx27f.RatingsAboutMeResult?>,
          _is.getType<_iot0z26f.SellerRatingStatus?>,
          _is.getType<_ido7zqey.SellerRatingStatusResult?>,
          _is.getType<_izoq6r0n.ServiceRatings?>,
          _is.getType<_ixa1s228.ServiceRatingsResult?>,
          _is.getType<_izcnvh7u.ListingView?>,
          _is.getType<_irjmy5m3.RecommendedListings?>,
          _is.getType<_i4ywbjbk.ServiceView?>,
          _is.getType<_iwx3biam.UserCategoryInterest?>,
          _is.getType<_i5ger5tj.IdempotencyRecord?>,
          _is.getType<_i39cnb7t.Setting?>,
          _is.getType<_i15d2qcx.SettingKind?>,
          _is.getType<_iccmge69.SettingRow?>,
          _is.getType<_icnqc47d.SettingsResult?>,
          _is.getType<_izix4pg5.ActionResult?>,
          _is.getType<_igem3nan.LcmFailure?>,
          _is.getType<_iuxtutzl.Outcome?>,
          _is.getType<_ie6uhax6.OutcomeCode?>,
          _is.getType<List<String>>,
          _is.getType<List<_ioepe6ie.MajorView>>,
          _is.getType<List<_ibqw6njw.ListingCard>>,
          _is.getType<List<_idru9aqz.AdminCategoryRow>>,
          _is.getType<List<_ipnfnqb3.AdminCollegeRow>>,
          _is.getType<List<_ifefb393.AdminListingRow>>,
          _is.getType<List<_iicrmxur.AdminMajorRow>>,
          _is.getType<List<_izpxbjk8.AdminRequestRow>>,
          _is.getType<List<_i3l1tmlp.AdminServiceRow>>,
          _is.getType<List<_ie2p3com.AdminStudentRow>>,
          _is.getType<List<_i9ofkwf2.AuditEntry>>,
          _is.getType<List<_id8qceti.DailyCount>>,
          _is.getType<List<_i8mekzzt.LoginRow>>,
          _is.getType<List<_ialal72z.PurgeCount>>,
          _is.getType<List<_il46wtko.ReviewServiceRow>>,
          _is.getType<List<_idfl4y1y.StaffInviteRow>>,
          _is.getType<List<int>>,
          _is.getType<List<_irg4fz7g.BookmarkEntry>>,
          _is.getType<List<double>>,
          _is.getType<List<double>?>,
          _is.getType<List<_ijvhl5m0.AnswerEntry>>,
          _is.getType<List<_iubkja83.MyServiceRow>>,
          _is.getType<List<_iv495axd.MyServiceChat>>,
          _is.getType<List<_i71m8snr.MyServiceEvent>>,
          _is.getType<List<_iyc928bj.MyServiceDay>>,
          _is.getType<List<_ijnx3y4h.RequestCard>>,
          _is.getType<List<_i08cdwf9.RequestClaimView>>,
          _is.getType<List<_i08cdwf9.RequestClaimView>?>,
          _is.getType<List<_i18p07lg.RequestMatch>>,
          _is.getType<List<_il23z3hs.ServiceCard>>,
          _is.getType<List<_itj1uida.CategoryView>>,
          _is.getType<List<String>?>,
          _is.getType<List<_io8q3w39.MyTakenDownListing>>,
          _is.getType<List<_ip7pd4jc.SaleCandidate>>,
          _is.getType<List<_i015cfq7.MatchingKindFill>>,
          _is.getType<List<_ip0ta1wj.MatchingKindCount>>,
          _is.getType<List<_iv0yxre5.AdminMealDishRow>>,
          _is.getType<List<_ihh9vwna.MealPeriodView>>,
          _is.getType<List<_i4q6ol24.MealOfferView>>,
          _is.getType<List<_i27vjm97.MealDishView>>,
          _is.getType<List<_i27vjm97.MealDishView>?>,
          _is.getType<List<_i3f4iw3z.MealAskView>>,
          _is.getType<List<_i3f4iw3z.MealAskView>?>,
          _is.getType<List<_ioz4cx58.MealTradeView>>,
          _is.getType<List<_ioz4cx58.MealTradeView>?>,
          _is.getType<List<_ii3y65f1.ConversationView>>,
          _is.getType<List<_ihqd1ayt.MessageView>>,
          _is.getType<List<_ic8owd4q.NotificationView>>,
          _is.getType<List<_isf66gd5.CloudAlarm>>,
          _is.getType<List<_isf66gd5.CloudAlarm>?>,
          _is.getType<List<_il3yxiqb.QueueFigures>>,
          _is.getType<List<_icge4g56.EmailIdentityRow>>,
          _is.getType<List<_iapl6s3f.AdminRatingRow>>,
          _is.getType<List<_iaimgji7.RatingAboutMe>>,
          _is.getType<List<_if5zv7kj.RatingView>>,
          _is.getType<List<_iccmge69.SettingRow>>,
          _is.getType<List<String>>,
          _is.getType<List<int>>,
          _is.getType<List<String>?>,
          _is.getType<List<_iayfgna3.NotificationKind>>,
        ],
        modules: const [_isp.Protocol.new],
        classNames: const [
          'AccountResult',
          'AccountView',
          'College',
          'Major',
          'MajorView',
          'MajorsResult',
          'MyPostsResult',
          'Student',
          'StudentRole',
          'ActivityDay',
          'AdminAccess',
          'AdminAccessResult',
          'AdminAudit',
          'AdminCategoriesResult',
          'AdminCategoryRow',
          'AdminCollegeRow',
          'AdminCollegesResult',
          'AdminListingRow',
          'AdminListingsResult',
          'AdminMajorRow',
          'AdminMajorsResult',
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
          'StaffInvite',
          'StaffInviteResult',
          'StaffInviteRow',
          'StaffInviteStatus',
          'StaffInvitesResult',
          'AgentAudit',
          'AgentConnection',
          'AuctionBidGrant',
          'BidRequest',
          'BidRequestStatus',
          'Bookmark',
          'BookmarkEntry',
          'BookmarkIdsResult',
          'BookmarkTargetKind',
          'MyBookmarksResult',
          'AnswerCheck',
          'AnswerChoice',
          'AnswerEngine',
          'AnswerEntry',
          'AnswerTargetKind',
          'BountyClaim',
          'ClaimRequestResult',
          'CreateRequestResult',
          'FindAnswersResult',
          'LookingForPost',
          'LookingForStatus',
          'LookingForView',
          'MyBusiness',
          'MyBusinessHistory',
          'MyBusinessHistoryResult',
          'MyBusinessResult',
          'MyRequestsResult',
          'MyServiceChat',
          'MyServiceDay',
          'MyServiceEvent',
          'MyServiceRow',
          'RequestCard',
          'RequestClaimView',
          'RequestDetail',
          'RequestDraft',
          'RequestMatch',
          'RequestMatchesResult',
          'RequestResult',
          'RequestSearchResult',
          'Service',
          'ServiceCard',
          'ServiceDetail',
          'ServiceDraft',
          'ServiceResult',
          'ServiceSearchResult',
          'ServiceStatus',
          'SettleRequestResult',
          'SubmitServiceResult',
          'DemoStatus',
          'DemoStatusResult',
          'Auction',
          'AuctionEvent',
          'AuctionResult',
          'AuctionStatus',
          'AuctionView',
          'Bid',
          'BidOutcome',
          'CategoriesResult',
          'Category',
          'CategoryKind',
          'CategoryView',
          'CreateListingResult',
          'Listing',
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
          'Embedding',
          'EmbeddingKind',
          'MatchAlert',
          'MatchingFillReport',
          'MatchingFillResult',
          'MatchingKindCount',
          'MatchingKindFill',
          'MatchingStatus',
          'MatchingStatusResult',
          'AdminMealDishRow',
          'AdminMealDishesResult',
          'MealAsk',
          'MealAskResult',
          'MealAskState',
          'MealAskView',
          'MealDish',
          'MealDishView',
          'MealOffer',
          'MealOfferResult',
          'MealOfferState',
          'MealOfferView',
          'MealPassResult',
          'MealPassView',
          'MealPeriodView',
          'MealTrade',
          'MealTradeResult',
          'MealTradeState',
          'MealTradeView',
          'MealType',
          'MealsTodayResult',
          'Conversation',
          'ConversationContextKind',
          'ConversationEvent',
          'ConversationListResult',
          'ConversationParticipant',
          'ConversationView',
          'Message',
          'MessageKind',
          'MessageView',
          'MessagesResult',
          'SendMessageResult',
          'StartConversationResult',
          'AuctionFollow',
          'AuctionFollowSource',
          'Notification',
          'NotificationKind',
          'NotificationListResult',
          'NotificationSetting',
          'NotificationSubjectKind',
          'NotificationView',
          'PushSubscription',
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
          'Photo',
          'PhotoPurpose',
          'PhotoStatus',
          'AdminRatingRow',
          'AdminRatingsResult',
          'RateResult',
          'Rating',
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
          'ListingView',
          'RecommendedListings',
          'ServiceView',
          'UserCategoryInterest',
          'IdempotencyRecord',
          'Setting',
          'SettingKind',
          'SettingRow',
          'SettingsResult',
          'ActionResult',
          'LcmFailure',
          'Outcome',
          'OutcomeCode',
        ],
      );

  static List<_isp.TableDefinition> get targetTableDefinitions => [
    ..._ownTableDefinitions,
    ..._isp.Protocol.targetTableDefinitions,
  ];

  static List<_isp.TableDefinition> get _ownTableDefinitions => [
    _isp.TableDefinition(
      name: 'activity_day',
      dartName: 'ActivityDay',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'day',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'sign_ups',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'listings',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'messages',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'activity_day_fk_0',
          columns: ['college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'activity_day_college_day_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'day',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'admin_audit',
      dartName: 'AdminAudit',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'actor_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'actor_name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'action',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'target_kind',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'target_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'detail',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'admin_audit_created_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'created_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'agent_audit',
      dartName: 'AgentAudit',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'agent_connection_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'tool',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'target_kind',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'target_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'outcome',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'agent_audit_fk_0',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'agent_audit_fk_1',
          columns: ['agent_connection_id'],
          referenceTable: 'agent_connection',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'agent_audit_student_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'created_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'agent_audit_agent_connection_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'agent_connection_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'agent_connection',
      dartName: 'AgentConnection',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'agent_client_id',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'agent_name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'scopes',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<String>',
        ),
        _isp.ColumnDefinition(
          name: 'last_used_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'revoked_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'agent_connection_fk_0',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'agent_connection_student_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'revoked_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'answer_check',
      dartName: 'AnswerCheck',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'wants_kind',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'protocol:CategoryKind?',
        ),
        _isp.ColumnDefinition(
          name: 'words',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<String>',
        ),
        _isp.ColumnDefinition(
          name: 'listing_ids',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<int>',
        ),
        _isp.ColumnDefinition(
          name: 'service_ids',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<int>',
        ),
        _isp.ColumnDefinition(
          name: 'choice',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'protocol:AnswerChoice?',
        ),
        _isp.ColumnDefinition(
          name: 'choice_target_kind',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'protocol:AnswerTargetKind?',
        ),
        _isp.ColumnDefinition(
          name: 'choice_target_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'choice_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'post_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'engine',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'protocol:AnswerEngine?',
        ),
        _isp.ColumnDefinition(
          name: 'bar',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: true,
          dartType: 'double?',
        ),
        _isp.ColumnDefinition(
          name: 'listing_scores',
          columnType: _isp.ColumnType.json,
          isNullable: true,
          dartType: 'List<double>?',
        ),
        _isp.ColumnDefinition(
          name: 'service_scores',
          columnType: _isp.ColumnType.json,
          isNullable: true,
          dartType: 'List<double>?',
        ),
        _isp.ColumnDefinition(
          name: 'category_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'answer_check_fk_0',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'answer_check_fk_1',
          columns: ['college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'answer_check_fk_2',
          columns: ['post_id'],
          referenceTable: 'looking_for_post',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'answer_check_student_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'answer_check_college_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'answer_check_post_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'post_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'auction',
      dartName: 'Auction',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'listing_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'starting_price_cents',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'min_increment_cents',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'ends_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:AuctionStatus',
          columnDefault: '\'open\'',
        ),
        _isp.ColumnDefinition(
          name: 'current_bid_cents',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'leader_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'last_bid_seq',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'winner_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'closed_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'auction_fk_0',
          columns: ['listing_id'],
          referenceTable: 'listing',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'auction_fk_1',
          columns: ['leader_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'auction_fk_2',
          columns: ['winner_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'auction_listing_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'listing_id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'auction_closing_sweep_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'ends_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'auction_leader_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'leader_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'auction_winner_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'winner_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'auction_bid_grant',
      dartName: 'AuctionBidGrant',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'agent_connection_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'auction_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'max_amount_cents',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'expires_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'revoked_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'auction_bid_grant_fk_0',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'auction_bid_grant_fk_1',
          columns: ['agent_connection_id'],
          referenceTable: 'agent_connection',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'auction_bid_grant_fk_2',
          columns: ['auction_id'],
          referenceTable: 'auction',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'auction_bid_grant_agent_auction_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'agent_connection_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'auction_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'auction_bid_grant_student_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'auction_bid_grant_auction_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'auction_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'auction_follow',
      dartName: 'AuctionFollow',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'auction_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'source',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:AuctionFollowSource',
        ),
        _isp.ColumnDefinition(
          name: 'notify',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'true',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'auction_follow_fk_0',
          columns: ['auction_id'],
          referenceTable: 'auction',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'auction_follow_fk_1',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'auction_follow_pair_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'auction_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'auction_follow_student_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'bid',
      dartName: 'Bid',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'auction_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'bidder_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'amount_cents',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'seq',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'bid_fk_0',
          columns: ['auction_id'],
          referenceTable: 'auction',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'bid_fk_1',
          columns: ['bidder_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'bid_auction_seq_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'auction_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'seq',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'bid_bidder_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'bidder_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'bid_request',
      dartName: 'BidRequest',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'agent_connection_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'auction_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'amount_cents',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:BidRequestStatus',
          columnDefault: '\'pending\'',
        ),
        _isp.ColumnDefinition(
          name: 'expires_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'decided_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'outcome_reason',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'bid_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'bid_request_fk_0',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'bid_request_fk_1',
          columns: ['agent_connection_id'],
          referenceTable: 'agent_connection',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'bid_request_fk_2',
          columns: ['auction_id'],
          referenceTable: 'auction',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'bid_request_fk_3',
          columns: ['bid_id'],
          referenceTable: 'bid',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'bid_request_student_status_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'bid_request_expiry_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'expires_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'bid_request_agent_connection_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'agent_connection_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'bid_request_auction_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'auction_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'bid_request_bid_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'bid_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'bookmark',
      dartName: 'Bookmark',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'target_kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:BookmarkTargetKind',
        ),
        _isp.ColumnDefinition(
          name: 'target_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'bookmark_fk_0',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'bookmark_student_target_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'target_kind',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'target_id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'bookmark_target_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'target_kind',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'target_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'bounty_claim',
      dartName: 'BountyClaim',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'post_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'claimant_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'message_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'bounty_claim_fk_0',
          columns: ['post_id'],
          referenceTable: 'looking_for_post',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'bounty_claim_fk_1',
          columns: ['claimant_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'bounty_claim_fk_2',
          columns: ['message_id'],
          referenceTable: 'message',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'bounty_claim_post_claimant_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'post_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'claimant_id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'bounty_claim_message_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'message_id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'bounty_claim_claimant_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'claimant_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'category',
      dartName: 'Category',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'parent_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:CategoryKind',
        ),
        _isp.ColumnDefinition(
          name: 'slug',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'sort_order',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'free_only',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'retired_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'category_fk_0',
          columns: ['parent_id'],
          referenceTable: 'category',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'category_slug_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'slug',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'category_parent_name_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'parent_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'name',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'college',
      dartName: 'College',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'short_name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'email_domains',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<String>',
        ),
        _isp.ColumnDefinition(
          name: 'is_demo',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'college_short_name_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'short_name',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'conversation',
      dartName: 'Conversation',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'context_kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:ConversationContextKind',
        ),
        _isp.ColumnDefinition(
          name: 'context_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'last_message_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_fk_0',
          columns: ['college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'conversation_context_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'context_kind',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'context_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_college_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'conversation_participant',
      dartName: 'ConversationParticipant',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'conversation_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'pinned_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'hidden_before_message_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'last_read_message_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_participant_fk_0',
          columns: ['conversation_id'],
          referenceTable: 'conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_participant_fk_1',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'conversation_participant_pair_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'conversation_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_participant_chats_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'pinned_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'embedding',
      dartName: 'Embedding',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:EmbeddingKind',
        ),
        _isp.ColumnDefinition(
          name: 'target_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'model',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'embedding',
          columnType: _isp.ColumnType.vector,
          isNullable: false,
          dartType: 'Vector(768)',
          vectorDimension: 768,
        ),
        _isp.ColumnDefinition(
          name: 'fingerprint',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'embedded_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'alert_checked_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'embedding_fk_0',
          columns: ['college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'embedding_target_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'kind',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'target_id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'embedding_college_kind_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'kind',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'idempotency_record',
      dartName: 'IdempotencyRecord',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'operation',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'request_id',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'result',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'idempotency_record_fk_0',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'idempotency_record_key_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'operation',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'request_id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'idempotency_record_created_at_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'created_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'listing',
      dartName: 'Listing',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'seller_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'category_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'title',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'description',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'condition',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:ListingCondition',
        ),
        _isp.ColumnDefinition(
          name: 'sale_format',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:SaleFormat',
        ),
        _isp.ColumnDefinition(
          name: 'price_cents',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:ListingStatus',
          columnDefault: '\'available\'',
        ),
        _isp.ColumnDefinition(
          name: 'unlisted_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'delete_after',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'updated_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'sold_to_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'sale_outcome',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'protocol:ListingSaleOutcome?',
        ),
        _isp.ColumnDefinition(
          name: 'sale_marked_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'sale_via_post_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'majors',
          columnType: _isp.ColumnType.json,
          isNullable: true,
          dartType: 'List<String>?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'listing_fk_0',
          columns: ['college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'listing_fk_1',
          columns: ['seller_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'listing_fk_2',
          columns: ['category_id'],
          referenceTable: 'category',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'listing_fk_3',
          columns: ['sold_to_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'listing_browse_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'category_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'created_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'listing_seller_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'seller_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'listing_category_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'category_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'listing_delete_after_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'delete_after',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'listing_sold_to_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sold_to_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'listing_view',
      dartName: 'ListingView',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'listing_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'viewed_on',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'listing_view_fk_0',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'listing_view_fk_1',
          columns: ['listing_id'],
          referenceTable: 'listing',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'listing_view_day_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'listing_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'viewed_on',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'listing_view_listing_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'listing_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'looking_for_post',
      dartName: 'LookingForPost',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'requester_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'category_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'title',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'details',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'budget_cents',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:LookingForStatus',
          columnDefault: '\'open\'',
        ),
        _isp.ColumnDefinition(
          name: 'expires_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'settled_claimant_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'settled_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'looking_for_post_fk_0',
          columns: ['college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'looking_for_post_fk_1',
          columns: ['requester_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'looking_for_post_fk_2',
          columns: ['category_id'],
          referenceTable: 'category',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'looking_for_post_fk_3',
          columns: ['settled_claimant_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'looking_for_post_board_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'category_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'created_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'looking_for_post_expiry_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'expires_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'looking_for_post_requester_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'requester_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'looking_for_post_category_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'category_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'looking_for_post_settled_claimant_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'settled_claimant_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'looking_for_view',
      dartName: 'LookingForView',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'post_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'viewed_on',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'looking_for_view_fk_0',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'looking_for_view_fk_1',
          columns: ['post_id'],
          referenceTable: 'looking_for_post',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'looking_for_view_day_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'post_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'viewed_on',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'looking_for_view_post_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'post_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'major',
      dartName: 'Major',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'former_names',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<String>',
        ),
        _isp.ColumnDefinition(
          name: 'sort_order',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'retired_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'major_name_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'name',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'match_alert',
      dartName: 'MatchAlert',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'post_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'recipient_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'target_kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:AnswerTargetKind',
        ),
        _isp.ColumnDefinition(
          name: 'target_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'notification_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'score',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: false,
          dartType: 'double',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'match_alert_fk_0',
          columns: ['post_id'],
          referenceTable: 'looking_for_post',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'match_alert_fk_1',
          columns: ['recipient_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'match_alert_pair_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'post_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'target_kind',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'target_id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'match_alert_recipient_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'recipient_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'created_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'match_alert_notification_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'notification_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'meal_ask',
      dartName: 'MealAsk',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'asker_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'meal_type',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:MealType',
        ),
        _isp.ColumnDefinition(
          name: 'day',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'release_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'dish_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'dish_name',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'note',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:MealAskState',
          columnDefault: '\'open\'',
        ),
        _isp.ColumnDefinition(
          name: 'offer_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'closed_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'meal_ask_fk_0',
          columns: ['college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'meal_ask_fk_1',
          columns: ['asker_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'meal_ask_today_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'day',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'meal_ask_asker_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'asker_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'day',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'meal_dish',
      dartName: 'MealDish',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'meal_type',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:MealType',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'weekdays',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<int>',
        ),
        _isp.ColumnDefinition(
          name: 'active',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'true',
        ),
        _isp.ColumnDefinition(
          name: 'sort_order',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'meal_dish_fk_0',
          columns: ['college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'meal_dish_menu_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'meal_type',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sort_order',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'meal_dish_name_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'meal_type',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'name',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'meal_offer',
      dartName: 'MealOffer',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'giver_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'meal_type',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:MealType',
        ),
        _isp.ColumnDefinition(
          name: 'day',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'release_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:MealOfferState',
          columnDefault: '\'open\'',
        ),
        _isp.ColumnDefinition(
          name: 'claimer_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'claimed_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'conversation_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'dish_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'dish_name',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'paired_offer_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'ask_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'trade_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'meal_offer_fk_0',
          columns: ['college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'meal_offer_fk_1',
          columns: ['giver_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'meal_offer_fk_2',
          columns: ['claimer_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'meal_offer_fk_3',
          columns: ['conversation_id'],
          referenceTable: 'conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'meal_offer_today_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'day',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'meal_offer_giver_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'giver_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'day',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'meal_offer_claimer_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'claimer_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'day',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'meal_offer_release_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'release_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'meal_offer_conversation_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'conversation_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'meal_trade',
      dartName: 'MealTrade',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'owner_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'meal_type',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:MealType',
        ),
        _isp.ColumnDefinition(
          name: 'day',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'release_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'have_dish_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'have_dish_name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'want_dish_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'want_dish_name',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:MealTradeState',
          columnDefault: '\'open\'',
        ),
        _isp.ColumnDefinition(
          name: 'partner_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'paired_trade_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'give_offer_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'get_offer_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'paired_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'closed_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'meal_trade_fk_0',
          columns: ['college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'meal_trade_fk_1',
          columns: ['owner_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'meal_trade_fk_2',
          columns: ['partner_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'meal_trade_today_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'day',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'meal_type',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'meal_trade_owner_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'owner_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'day',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'message',
      dartName: 'Message',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'conversation_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'sender_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'body',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:MessageKind',
          columnDefault: '\'text\'',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'message_fk_0',
          columns: ['conversation_id'],
          referenceTable: 'conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'message_fk_1',
          columns: ['sender_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'message_conversation_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'conversation_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'message_sender_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sender_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'notification',
      dartName: 'Notification',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'recipient_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'actor_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:NotificationKind',
        ),
        _isp.ColumnDefinition(
          name: 'subject_kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:NotificationSubjectKind',
        ),
        _isp.ColumnDefinition(
          name: 'subject_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'subject_title',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'staff_reason',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'read_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'notification_fk_0',
          columns: ['recipient_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'notification_fk_1',
          columns: ['actor_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'notification_bell_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'recipient_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'created_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'notification_unread_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'recipient_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'read_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'notification_actor_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'actor_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'notification_setting',
      dartName: 'NotificationSetting',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:NotificationKind',
        ),
        _isp.ColumnDefinition(
          name: 'push_enabled',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'notification_setting_fk_0',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'notification_setting_student_kind_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'kind',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'photo',
      dartName: 'Photo',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'owner_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'listing_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'purpose',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:PhotoPurpose',
        ),
        _isp.ColumnDefinition(
          name: 'position',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'object_key',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'thumb_key',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'content_type',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'bytes',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'width',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'height',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:PhotoStatus',
          columnDefault: '\'uploading\'',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'photo_fk_0',
          columns: ['owner_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'photo_fk_1',
          columns: ['listing_id'],
          referenceTable: 'listing',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'photo_object_key_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'object_key',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'photo_listing_position_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'listing_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'position',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'photo_owner_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'owner_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'push_subscription',
      dartName: 'PushSubscription',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'endpoint',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'p256dh_key',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'auth_key',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'last_success_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'failure_count',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'revoked_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'push_subscription_fk_0',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'push_subscription_endpoint_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'endpoint',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'push_subscription_student_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'rating',
      dartName: 'Rating',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'rater_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'rated_student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'service_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'stars',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'body',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'based_on_kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:RatingBasisKind',
        ),
        _isp.ColumnDefinition(
          name: 'based_on_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'updated_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'removed_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'removed_by',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'removed_reason',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'reported_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'reported_by',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'rating_fk_0',
          columns: ['college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'rating_fk_1',
          columns: ['rater_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'rating_fk_2',
          columns: ['rated_student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'rating_fk_3',
          columns: ['service_id'],
          referenceTable: 'service',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'rating_fk_4',
          columns: ['removed_by'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'rating_fk_5',
          columns: ['reported_by'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'rating_rater_service_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'rater_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'service_id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'rating_rater_student_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'rater_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'rated_student_id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'rating_service_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'service_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'rating_rated_student_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'rated_student_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'rating_staff_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'reported_at',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'rating_removed_by_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'removed_by',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'rating_reported_by_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'reported_by',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'service',
      dartName: 'Service',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'owner_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'category_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'description',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'contact_note',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'price_note',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'hours',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'area',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'poster_photo_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:ServiceStatus',
          columnDefault: '\'pending_review\'',
        ),
        _isp.ColumnDefinition(
          name: 'reviewed_by',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'reviewed_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'review_note',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'unlisted_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'delete_after',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'rating_sum',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'rating_count',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'service_fk_0',
          columns: ['college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'service_fk_1',
          columns: ['owner_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'service_fk_2',
          columns: ['category_id'],
          referenceTable: 'category',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'service_fk_3',
          columns: ['poster_photo_id'],
          referenceTable: 'photo',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'service_fk_4',
          columns: ['reviewed_by'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'service_college_status_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'service_delete_after_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'delete_after',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'service_owner_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'owner_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'service_category_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'category_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'service_poster_photo_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'poster_photo_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'service_reviewed_by_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'reviewed_by',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'service_view',
      dartName: 'ServiceView',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'service_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'viewed_on',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'service_view_fk_0',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'service_view_fk_1',
          columns: ['service_id'],
          referenceTable: 'service',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'service_view_day_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'service_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'viewed_on',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'service_view_service_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'service_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'setting',
      dartName: 'Setting',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'key',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'value',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'updated_by',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'updated_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'setting_fk_0',
          columns: ['updated_by'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'setting_key_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'key',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'setting_updated_by_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'updated_by',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'staff_invite',
      dartName: 'StaffInvite',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'email',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'keycloak_user_id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'invited_by_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'invited_by_name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'expires_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'last_sent_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'send_count',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'accepted_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'revoked_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'staff_invite_fk_0',
          columns: ['college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'staff_invite_email_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'email',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'staff_invite_keycloak_user_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'keycloak_user_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'staff_invite_college_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'student',
      dartName: 'Student',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'keycloak_user_id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'email',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'username',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'major',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'avatar_photo_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'role',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:StudentRole',
          columnDefault: '\'student\'',
        ),
        _isp.ColumnDefinition(
          name: 'viewing_college_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'onboarding_completed_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'rating_sum',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'rating_count',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'deleted_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'student_fk_0',
          columns: ['college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'student_fk_1',
          columns: ['avatar_photo_id'],
          referenceTable: 'photo',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'student_fk_2',
          columns: ['viewing_college_id'],
          referenceTable: 'college',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'student_keycloak_user_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'keycloak_user_id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'student_email_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'email',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'student_college_username_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'college_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'username',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'student_avatar_photo_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'avatar_photo_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'student_viewing_college_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'viewing_college_id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'user_category_interest',
      dartName: 'UserCategoryInterest',
      schema: 'public',
      module: 'lcm',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'student_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'category_id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'score',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: false,
          dartType: 'double',
          columnDefault: '0.0',
        ),
        _isp.ColumnDefinition(
          name: 'updated_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'created_at',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'user_category_interest_fk_0',
          columns: ['student_id'],
          referenceTable: 'student',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'user_category_interest_fk_1',
          columns: ['category_id'],
          referenceTable: 'category',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'user_category_interest_pair_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'category_id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'user_category_interest_top_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'student_id',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'score',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
  ];

  static String? getClassNameFromObjectJson(dynamic data) =>
      _is.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _is.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _is.DeserializationClassNameNotFoundException catch (_) {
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
    if (t == _ih639b2v.College) {
      return _ih639b2v.College.fromJson(data) as T;
    }
    if (t == _ijw7zzll.Major) {
      return _ijw7zzll.Major.fromJson(data) as T;
    }
    if (t == _ioepe6ie.MajorView) {
      return _ioepe6ie.MajorView.fromJson(data) as T;
    }
    if (t == _iyoz796m.MajorsResult) {
      return _iyoz796m.MajorsResult.fromJson(data) as T;
    }
    if (t == _iq6j3n7c.MyPostsResult) {
      return _iq6j3n7c.MyPostsResult.fromJson(data) as T;
    }
    if (t == _iogtxnrm.Student) {
      return _iogtxnrm.Student.fromJson(data) as T;
    }
    if (t == _idobj5w4.StudentRole) {
      return _idobj5w4.StudentRole.fromJson(data) as T;
    }
    if (t == _iz2k992a.ActivityDay) {
      return _iz2k992a.ActivityDay.fromJson(data) as T;
    }
    if (t == _ihuj30ec.AdminAccess) {
      return _ihuj30ec.AdminAccess.fromJson(data) as T;
    }
    if (t == _il1q3124.AdminAccessResult) {
      return _il1q3124.AdminAccessResult.fromJson(data) as T;
    }
    if (t == _ir6ru3i8.AdminAudit) {
      return _ir6ru3i8.AdminAudit.fromJson(data) as T;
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
    if (t == _iicrmxur.AdminMajorRow) {
      return _iicrmxur.AdminMajorRow.fromJson(data) as T;
    }
    if (t == _idiic5sz.AdminMajorsResult) {
      return _idiic5sz.AdminMajorsResult.fromJson(data) as T;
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
    if (t == _i0ib5vuk.StaffInvite) {
      return _i0ib5vuk.StaffInvite.fromJson(data) as T;
    }
    if (t == _i6ggtmwy.StaffInviteResult) {
      return _i6ggtmwy.StaffInviteResult.fromJson(data) as T;
    }
    if (t == _idfl4y1y.StaffInviteRow) {
      return _idfl4y1y.StaffInviteRow.fromJson(data) as T;
    }
    if (t == _i0k6bdpk.StaffInviteStatus) {
      return _i0k6bdpk.StaffInviteStatus.fromJson(data) as T;
    }
    if (t == _infd41gw.StaffInvitesResult) {
      return _infd41gw.StaffInvitesResult.fromJson(data) as T;
    }
    if (t == _i6441epm.AgentAudit) {
      return _i6441epm.AgentAudit.fromJson(data) as T;
    }
    if (t == _iyzx3v88.AgentConnection) {
      return _iyzx3v88.AgentConnection.fromJson(data) as T;
    }
    if (t == _ituadgc7.AuctionBidGrant) {
      return _ituadgc7.AuctionBidGrant.fromJson(data) as T;
    }
    if (t == _ipb07khn.BidRequest) {
      return _ipb07khn.BidRequest.fromJson(data) as T;
    }
    if (t == _i8lfm64t.BidRequestStatus) {
      return _i8lfm64t.BidRequestStatus.fromJson(data) as T;
    }
    if (t == _i8pi4nai.Bookmark) {
      return _i8pi4nai.Bookmark.fromJson(data) as T;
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
    if (t == _i1ru33l3.AnswerCheck) {
      return _i1ru33l3.AnswerCheck.fromJson(data) as T;
    }
    if (t == _ivryottj.AnswerChoice) {
      return _ivryottj.AnswerChoice.fromJson(data) as T;
    }
    if (t == _ix7375x8.AnswerEngine) {
      return _ix7375x8.AnswerEngine.fromJson(data) as T;
    }
    if (t == _ijvhl5m0.AnswerEntry) {
      return _ijvhl5m0.AnswerEntry.fromJson(data) as T;
    }
    if (t == _i4onowgj.AnswerTargetKind) {
      return _i4onowgj.AnswerTargetKind.fromJson(data) as T;
    }
    if (t == _im0dobe4.BountyClaim) {
      return _im0dobe4.BountyClaim.fromJson(data) as T;
    }
    if (t == _i78mfthj.ClaimRequestResult) {
      return _i78mfthj.ClaimRequestResult.fromJson(data) as T;
    }
    if (t == _iz8zo4w0.CreateRequestResult) {
      return _iz8zo4w0.CreateRequestResult.fromJson(data) as T;
    }
    if (t == _isxbvftx.FindAnswersResult) {
      return _isxbvftx.FindAnswersResult.fromJson(data) as T;
    }
    if (t == _i72n78kj.LookingForPost) {
      return _i72n78kj.LookingForPost.fromJson(data) as T;
    }
    if (t == _ik6o21dl.LookingForStatus) {
      return _ik6o21dl.LookingForStatus.fromJson(data) as T;
    }
    if (t == _iolskz1g.LookingForView) {
      return _iolskz1g.LookingForView.fromJson(data) as T;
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
    if (t == _ikbhvwpz.MyRequestsResult) {
      return _ikbhvwpz.MyRequestsResult.fromJson(data) as T;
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
    if (t == _ijnx3y4h.RequestCard) {
      return _ijnx3y4h.RequestCard.fromJson(data) as T;
    }
    if (t == _i08cdwf9.RequestClaimView) {
      return _i08cdwf9.RequestClaimView.fromJson(data) as T;
    }
    if (t == _id70y8li.RequestDetail) {
      return _id70y8li.RequestDetail.fromJson(data) as T;
    }
    if (t == _irx75y75.RequestDraft) {
      return _irx75y75.RequestDraft.fromJson(data) as T;
    }
    if (t == _i18p07lg.RequestMatch) {
      return _i18p07lg.RequestMatch.fromJson(data) as T;
    }
    if (t == _ixi1oitd.RequestMatchesResult) {
      return _ixi1oitd.RequestMatchesResult.fromJson(data) as T;
    }
    if (t == _ivz8mg5v.RequestResult) {
      return _ivz8mg5v.RequestResult.fromJson(data) as T;
    }
    if (t == _ihlcriku.RequestSearchResult) {
      return _ihlcriku.RequestSearchResult.fromJson(data) as T;
    }
    if (t == _ip3yjp2m.Service) {
      return _ip3yjp2m.Service.fromJson(data) as T;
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
    if (t == _i7cydsmp.SettleRequestResult) {
      return _i7cydsmp.SettleRequestResult.fromJson(data) as T;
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
    if (t == _ic1ps7fk.Auction) {
      return _ic1ps7fk.Auction.fromJson(data) as T;
    }
    if (t == _irek659e.AuctionEvent) {
      return _irek659e.AuctionEvent.fromJson(data) as T;
    }
    if (t == _io2wcnww.AuctionResult) {
      return _io2wcnww.AuctionResult.fromJson(data) as T;
    }
    if (t == _i3arxpje.AuctionStatus) {
      return _i3arxpje.AuctionStatus.fromJson(data) as T;
    }
    if (t == _iup484e1.AuctionView) {
      return _iup484e1.AuctionView.fromJson(data) as T;
    }
    if (t == _isdz9m4y.Bid) {
      return _isdz9m4y.Bid.fromJson(data) as T;
    }
    if (t == _i02siv2c.BidOutcome) {
      return _i02siv2c.BidOutcome.fromJson(data) as T;
    }
    if (t == _iu4pwvel.CategoriesResult) {
      return _iu4pwvel.CategoriesResult.fromJson(data) as T;
    }
    if (t == _ir37zr0k.Category) {
      return _ir37zr0k.Category.fromJson(data) as T;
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
    if (t == _iycp0oqx.Listing) {
      return _iycp0oqx.Listing.fromJson(data) as T;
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
    if (t == _i2l87nvb.Embedding) {
      return _i2l87nvb.Embedding.fromJson(data) as T;
    }
    if (t == _i2mktkv4.EmbeddingKind) {
      return _i2mktkv4.EmbeddingKind.fromJson(data) as T;
    }
    if (t == _iy2f8dwt.MatchAlert) {
      return _iy2f8dwt.MatchAlert.fromJson(data) as T;
    }
    if (t == _ixggd7ka.MatchingFillReport) {
      return _ixggd7ka.MatchingFillReport.fromJson(data) as T;
    }
    if (t == _isla6w3g.MatchingFillResult) {
      return _isla6w3g.MatchingFillResult.fromJson(data) as T;
    }
    if (t == _ip0ta1wj.MatchingKindCount) {
      return _ip0ta1wj.MatchingKindCount.fromJson(data) as T;
    }
    if (t == _i015cfq7.MatchingKindFill) {
      return _i015cfq7.MatchingKindFill.fromJson(data) as T;
    }
    if (t == _ixcqbrsz.MatchingStatus) {
      return _ixcqbrsz.MatchingStatus.fromJson(data) as T;
    }
    if (t == _i0gtp9nx.MatchingStatusResult) {
      return _i0gtp9nx.MatchingStatusResult.fromJson(data) as T;
    }
    if (t == _iv0yxre5.AdminMealDishRow) {
      return _iv0yxre5.AdminMealDishRow.fromJson(data) as T;
    }
    if (t == _il1r0njd.AdminMealDishesResult) {
      return _il1r0njd.AdminMealDishesResult.fromJson(data) as T;
    }
    if (t == _i6vjv1tx.MealAsk) {
      return _i6vjv1tx.MealAsk.fromJson(data) as T;
    }
    if (t == _ilutsqjb.MealAskResult) {
      return _ilutsqjb.MealAskResult.fromJson(data) as T;
    }
    if (t == _i3qupw0w.MealAskState) {
      return _i3qupw0w.MealAskState.fromJson(data) as T;
    }
    if (t == _i3f4iw3z.MealAskView) {
      return _i3f4iw3z.MealAskView.fromJson(data) as T;
    }
    if (t == _i73jvvym.MealDish) {
      return _i73jvvym.MealDish.fromJson(data) as T;
    }
    if (t == _i27vjm97.MealDishView) {
      return _i27vjm97.MealDishView.fromJson(data) as T;
    }
    if (t == _ii79dlzl.MealOffer) {
      return _ii79dlzl.MealOffer.fromJson(data) as T;
    }
    if (t == _ipis6dez.MealOfferResult) {
      return _ipis6dez.MealOfferResult.fromJson(data) as T;
    }
    if (t == _i5ct8ccb.MealOfferState) {
      return _i5ct8ccb.MealOfferState.fromJson(data) as T;
    }
    if (t == _i4q6ol24.MealOfferView) {
      return _i4q6ol24.MealOfferView.fromJson(data) as T;
    }
    if (t == _i9zj1tfz.MealPassResult) {
      return _i9zj1tfz.MealPassResult.fromJson(data) as T;
    }
    if (t == _ia0vn2uu.MealPassView) {
      return _ia0vn2uu.MealPassView.fromJson(data) as T;
    }
    if (t == _ihh9vwna.MealPeriodView) {
      return _ihh9vwna.MealPeriodView.fromJson(data) as T;
    }
    if (t == _ilze854t.MealTrade) {
      return _ilze854t.MealTrade.fromJson(data) as T;
    }
    if (t == _iryeilkq.MealTradeResult) {
      return _iryeilkq.MealTradeResult.fromJson(data) as T;
    }
    if (t == _i7o6uqny.MealTradeState) {
      return _i7o6uqny.MealTradeState.fromJson(data) as T;
    }
    if (t == _ioz4cx58.MealTradeView) {
      return _ioz4cx58.MealTradeView.fromJson(data) as T;
    }
    if (t == _ixf7ygm9.MealType) {
      return _ixf7ygm9.MealType.fromJson(data) as T;
    }
    if (t == _imlp01fi.MealsTodayResult) {
      return _imlp01fi.MealsTodayResult.fromJson(data) as T;
    }
    if (t == _iv449end.Conversation) {
      return _iv449end.Conversation.fromJson(data) as T;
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
    if (t == _iy5mf3wc.ConversationParticipant) {
      return _iy5mf3wc.ConversationParticipant.fromJson(data) as T;
    }
    if (t == _ii3y65f1.ConversationView) {
      return _ii3y65f1.ConversationView.fromJson(data) as T;
    }
    if (t == _iehwo93n.Message) {
      return _iehwo93n.Message.fromJson(data) as T;
    }
    if (t == _in2a6trn.MessageKind) {
      return _in2a6trn.MessageKind.fromJson(data) as T;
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
    if (t == _iyluubnb.AuctionFollow) {
      return _iyluubnb.AuctionFollow.fromJson(data) as T;
    }
    if (t == _i97wbvux.AuctionFollowSource) {
      return _i97wbvux.AuctionFollowSource.fromJson(data) as T;
    }
    if (t == _i04nwpv1.Notification) {
      return _i04nwpv1.Notification.fromJson(data) as T;
    }
    if (t == _ihfeodge.NotificationKind) {
      return _ihfeodge.NotificationKind.fromJson(data) as T;
    }
    if (t == _ijtu1wmc.NotificationListResult) {
      return _ijtu1wmc.NotificationListResult.fromJson(data) as T;
    }
    if (t == _izx2lnzd.NotificationSetting) {
      return _izx2lnzd.NotificationSetting.fromJson(data) as T;
    }
    if (t == _ilkfkruk.NotificationSubjectKind) {
      return _ilkfkruk.NotificationSubjectKind.fromJson(data) as T;
    }
    if (t == _ic8owd4q.NotificationView) {
      return _ic8owd4q.NotificationView.fromJson(data) as T;
    }
    if (t == _i7zwuthc.PushSubscription) {
      return _i7zwuthc.PushSubscription.fromJson(data) as T;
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
    if (t == _iigyfod7.Photo) {
      return _iigyfod7.Photo.fromJson(data) as T;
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
    if (t == _iwzardvb.Rating) {
      return _iwzardvb.Rating.fromJson(data) as T;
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
    if (t == _izcnvh7u.ListingView) {
      return _izcnvh7u.ListingView.fromJson(data) as T;
    }
    if (t == _irjmy5m3.RecommendedListings) {
      return _irjmy5m3.RecommendedListings.fromJson(data) as T;
    }
    if (t == _i4ywbjbk.ServiceView) {
      return _i4ywbjbk.ServiceView.fromJson(data) as T;
    }
    if (t == _iwx3biam.UserCategoryInterest) {
      return _iwx3biam.UserCategoryInterest.fromJson(data) as T;
    }
    if (t == _i5ger5tj.IdempotencyRecord) {
      return _i5ger5tj.IdempotencyRecord.fromJson(data) as T;
    }
    if (t == _i39cnb7t.Setting) {
      return _i39cnb7t.Setting.fromJson(data) as T;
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
    if (t == _is.getType<_izdtrbpe.AccountResult?>()) {
      return (data != null ? _izdtrbpe.AccountResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i054pu60.AccountView?>()) {
      return (data != null ? _i054pu60.AccountView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ih639b2v.College?>()) {
      return (data != null ? _ih639b2v.College.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ijw7zzll.Major?>()) {
      return (data != null ? _ijw7zzll.Major.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ioepe6ie.MajorView?>()) {
      return (data != null ? _ioepe6ie.MajorView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iyoz796m.MajorsResult?>()) {
      return (data != null ? _iyoz796m.MajorsResult.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iq6j3n7c.MyPostsResult?>()) {
      return (data != null ? _iq6j3n7c.MyPostsResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iogtxnrm.Student?>()) {
      return (data != null ? _iogtxnrm.Student.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_idobj5w4.StudentRole?>()) {
      return (data != null ? _idobj5w4.StudentRole.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iz2k992a.ActivityDay?>()) {
      return (data != null ? _iz2k992a.ActivityDay.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ihuj30ec.AdminAccess?>()) {
      return (data != null ? _ihuj30ec.AdminAccess.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_il1q3124.AdminAccessResult?>()) {
      return (data != null ? _il1q3124.AdminAccessResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ir6ru3i8.AdminAudit?>()) {
      return (data != null ? _ir6ru3i8.AdminAudit.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ior5pmz3.AdminCategoriesResult?>()) {
      return (data != null
              ? _ior5pmz3.AdminCategoriesResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_idru9aqz.AdminCategoryRow?>()) {
      return (data != null ? _idru9aqz.AdminCategoryRow.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ipnfnqb3.AdminCollegeRow?>()) {
      return (data != null ? _ipnfnqb3.AdminCollegeRow.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ivanjio6.AdminCollegesResult?>()) {
      return (data != null
              ? _ivanjio6.AdminCollegesResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ifefb393.AdminListingRow?>()) {
      return (data != null ? _ifefb393.AdminListingRow.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_is1g8qho.AdminListingsResult?>()) {
      return (data != null
              ? _is1g8qho.AdminListingsResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iicrmxur.AdminMajorRow?>()) {
      return (data != null ? _iicrmxur.AdminMajorRow.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_idiic5sz.AdminMajorsResult?>()) {
      return (data != null ? _idiic5sz.AdminMajorsResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_izpxbjk8.AdminRequestRow?>()) {
      return (data != null ? _izpxbjk8.AdminRequestRow.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i1hg0uwv.AdminRequestsResult?>()) {
      return (data != null
              ? _i1hg0uwv.AdminRequestsResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i3l1tmlp.AdminServiceRow?>()) {
      return (data != null ? _i3l1tmlp.AdminServiceRow.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ixhlb9m9.AdminServicesResult?>()) {
      return (data != null
              ? _ixhlb9m9.AdminServicesResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ie2p3com.AdminStudentRow?>()) {
      return (data != null ? _ie2p3com.AdminStudentRow.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_is1xraia.AdminStudentsResult?>()) {
      return (data != null
              ? _is1xraia.AdminStudentsResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i9ofkwf2.AuditEntry?>()) {
      return (data != null ? _i9ofkwf2.AuditEntry.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ij2hhfrr.AuditLogResult?>()) {
      return (data != null ? _ij2hhfrr.AuditLogResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ibf1q9ir.CollegeSummary?>()) {
      return (data != null ? _ibf1q9ir.CollegeSummary.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ixsjulev.CollegeSummaryResult?>()) {
      return (data != null
              ? _ixsjulev.CollegeSummaryResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_id8qceti.DailyCount?>()) {
      return (data != null ? _id8qceti.DailyCount.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_it3hf7am.LifetimeActivity?>()) {
      return (data != null ? _it3hf7am.LifetimeActivity.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_in1lsguy.LifetimeActivityResult?>()) {
      return (data != null
              ? _in1lsguy.LifetimeActivityResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i8mekzzt.LoginRow?>()) {
      return (data != null ? _i8mekzzt.LoginRow.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_idmfy4ju.LoginsResult?>()) {
      return (data != null ? _idmfy4ju.LoginsResult.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ialal72z.PurgeCount?>()) {
      return (data != null ? _ialal72z.PurgeCount.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ilv1t6yq.PurgeReport?>()) {
      return (data != null ? _ilv1t6yq.PurgeReport.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iysoqd3v.ReviewQueueResult?>()) {
      return (data != null ? _iysoqd3v.ReviewQueueResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_il46wtko.ReviewServiceRow?>()) {
      return (data != null ? _il46wtko.ReviewServiceRow.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i0ib5vuk.StaffInvite?>()) {
      return (data != null ? _i0ib5vuk.StaffInvite.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i6ggtmwy.StaffInviteResult?>()) {
      return (data != null ? _i6ggtmwy.StaffInviteResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_idfl4y1y.StaffInviteRow?>()) {
      return (data != null ? _idfl4y1y.StaffInviteRow.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i0k6bdpk.StaffInviteStatus?>()) {
      return (data != null ? _i0k6bdpk.StaffInviteStatus.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_infd41gw.StaffInvitesResult?>()) {
      return (data != null ? _infd41gw.StaffInvitesResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i6441epm.AgentAudit?>()) {
      return (data != null ? _i6441epm.AgentAudit.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iyzx3v88.AgentConnection?>()) {
      return (data != null ? _iyzx3v88.AgentConnection.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ituadgc7.AuctionBidGrant?>()) {
      return (data != null ? _ituadgc7.AuctionBidGrant.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ipb07khn.BidRequest?>()) {
      return (data != null ? _ipb07khn.BidRequest.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i8lfm64t.BidRequestStatus?>()) {
      return (data != null ? _i8lfm64t.BidRequestStatus.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i8pi4nai.Bookmark?>()) {
      return (data != null ? _i8pi4nai.Bookmark.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_irg4fz7g.BookmarkEntry?>()) {
      return (data != null ? _irg4fz7g.BookmarkEntry.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i4mxvy5p.BookmarkIdsResult?>()) {
      return (data != null ? _i4mxvy5p.BookmarkIdsResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ifljhz6n.BookmarkTargetKind?>()) {
      return (data != null ? _ifljhz6n.BookmarkTargetKind.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ixhn6gbw.MyBookmarksResult?>()) {
      return (data != null ? _ixhn6gbw.MyBookmarksResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i1ru33l3.AnswerCheck?>()) {
      return (data != null ? _i1ru33l3.AnswerCheck.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ivryottj.AnswerChoice?>()) {
      return (data != null ? _ivryottj.AnswerChoice.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ix7375x8.AnswerEngine?>()) {
      return (data != null ? _ix7375x8.AnswerEngine.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ijvhl5m0.AnswerEntry?>()) {
      return (data != null ? _ijvhl5m0.AnswerEntry.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i4onowgj.AnswerTargetKind?>()) {
      return (data != null ? _i4onowgj.AnswerTargetKind.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_im0dobe4.BountyClaim?>()) {
      return (data != null ? _im0dobe4.BountyClaim.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i78mfthj.ClaimRequestResult?>()) {
      return (data != null ? _i78mfthj.ClaimRequestResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iz8zo4w0.CreateRequestResult?>()) {
      return (data != null
              ? _iz8zo4w0.CreateRequestResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_isxbvftx.FindAnswersResult?>()) {
      return (data != null ? _isxbvftx.FindAnswersResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i72n78kj.LookingForPost?>()) {
      return (data != null ? _i72n78kj.LookingForPost.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ik6o21dl.LookingForStatus?>()) {
      return (data != null ? _ik6o21dl.LookingForStatus.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iolskz1g.LookingForView?>()) {
      return (data != null ? _iolskz1g.LookingForView.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_irejowj6.MyBusiness?>()) {
      return (data != null ? _irejowj6.MyBusiness.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ikprke15.MyBusinessHistory?>()) {
      return (data != null ? _ikprke15.MyBusinessHistory.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_idxo7mrz.MyBusinessHistoryResult?>()) {
      return (data != null
              ? _idxo7mrz.MyBusinessHistoryResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_idp9blpl.MyBusinessResult?>()) {
      return (data != null ? _idp9blpl.MyBusinessResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ikbhvwpz.MyRequestsResult?>()) {
      return (data != null ? _ikbhvwpz.MyRequestsResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iv495axd.MyServiceChat?>()) {
      return (data != null ? _iv495axd.MyServiceChat.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iyc928bj.MyServiceDay?>()) {
      return (data != null ? _iyc928bj.MyServiceDay.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i71m8snr.MyServiceEvent?>()) {
      return (data != null ? _i71m8snr.MyServiceEvent.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iubkja83.MyServiceRow?>()) {
      return (data != null ? _iubkja83.MyServiceRow.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ijnx3y4h.RequestCard?>()) {
      return (data != null ? _ijnx3y4h.RequestCard.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i08cdwf9.RequestClaimView?>()) {
      return (data != null ? _i08cdwf9.RequestClaimView.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_id70y8li.RequestDetail?>()) {
      return (data != null ? _id70y8li.RequestDetail.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_irx75y75.RequestDraft?>()) {
      return (data != null ? _irx75y75.RequestDraft.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i18p07lg.RequestMatch?>()) {
      return (data != null ? _i18p07lg.RequestMatch.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ixi1oitd.RequestMatchesResult?>()) {
      return (data != null
              ? _ixi1oitd.RequestMatchesResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ivz8mg5v.RequestResult?>()) {
      return (data != null ? _ivz8mg5v.RequestResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ihlcriku.RequestSearchResult?>()) {
      return (data != null
              ? _ihlcriku.RequestSearchResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ip3yjp2m.Service?>()) {
      return (data != null ? _ip3yjp2m.Service.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_il23z3hs.ServiceCard?>()) {
      return (data != null ? _il23z3hs.ServiceCard.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i442y4bm.ServiceDetail?>()) {
      return (data != null ? _i442y4bm.ServiceDetail.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_irnkjocb.ServiceDraft?>()) {
      return (data != null ? _irnkjocb.ServiceDraft.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i82zjzgr.ServiceResult?>()) {
      return (data != null ? _i82zjzgr.ServiceResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iuivqpjh.ServiceSearchResult?>()) {
      return (data != null
              ? _iuivqpjh.ServiceSearchResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i8a1nub1.ServiceStatus?>()) {
      return (data != null ? _i8a1nub1.ServiceStatus.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i7cydsmp.SettleRequestResult?>()) {
      return (data != null
              ? _i7cydsmp.SettleRequestResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i55y8d6i.SubmitServiceResult?>()) {
      return (data != null
              ? _i55y8d6i.SubmitServiceResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_irx6y4ay.DemoStatus?>()) {
      return (data != null ? _irx6y4ay.DemoStatus.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iwy1aicm.DemoStatusResult?>()) {
      return (data != null ? _iwy1aicm.DemoStatusResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ic1ps7fk.Auction?>()) {
      return (data != null ? _ic1ps7fk.Auction.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_irek659e.AuctionEvent?>()) {
      return (data != null ? _irek659e.AuctionEvent.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_io2wcnww.AuctionResult?>()) {
      return (data != null ? _io2wcnww.AuctionResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i3arxpje.AuctionStatus?>()) {
      return (data != null ? _i3arxpje.AuctionStatus.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iup484e1.AuctionView?>()) {
      return (data != null ? _iup484e1.AuctionView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_isdz9m4y.Bid?>()) {
      return (data != null ? _isdz9m4y.Bid.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i02siv2c.BidOutcome?>()) {
      return (data != null ? _i02siv2c.BidOutcome.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iu4pwvel.CategoriesResult?>()) {
      return (data != null ? _iu4pwvel.CategoriesResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ir37zr0k.Category?>()) {
      return (data != null ? _ir37zr0k.Category.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iahsstuf.CategoryKind?>()) {
      return (data != null ? _iahsstuf.CategoryKind.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_itj1uida.CategoryView?>()) {
      return (data != null ? _itj1uida.CategoryView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ibemcb8w.CreateListingResult?>()) {
      return (data != null
              ? _ibemcb8w.CreateListingResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iycp0oqx.Listing?>()) {
      return (data != null ? _iycp0oqx.Listing.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ibqw6njw.ListingCard?>()) {
      return (data != null ? _ibqw6njw.ListingCard.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ifdcsenh.ListingCondition?>()) {
      return (data != null ? _ifdcsenh.ListingCondition.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_itqpf1ob.ListingDetail?>()) {
      return (data != null ? _itqpf1ob.ListingDetail.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_isn2cauo.ListingDraft?>()) {
      return (data != null ? _isn2cauo.ListingDraft.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i7s6pip6.ListingResult?>()) {
      return (data != null ? _i7s6pip6.ListingResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i6vqk0sp.ListingSale?>()) {
      return (data != null ? _i6vqk0sp.ListingSale.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ibu45440.ListingSaleOutcome?>()) {
      return (data != null ? _ibu45440.ListingSaleOutcome.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_if4tv81r.ListingSaleResult?>()) {
      return (data != null ? _if4tv81r.ListingSaleResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i4yqqw9m.ListingSearchResult?>()) {
      return (data != null
              ? _i4yqqw9m.ListingSearchResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ita16vni.ListingSort?>()) {
      return (data != null ? _ita16vni.ListingSort.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ija20qpq.ListingStatus?>()) {
      return (data != null ? _ija20qpq.ListingStatus.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_io8q3w39.MyTakenDownListing?>()) {
      return (data != null ? _io8q3w39.MyTakenDownListing.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i83a8p76.MyTakenDownListingsResult?>()) {
      return (data != null
              ? _i83a8p76.MyTakenDownListingsResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ip7pd4jc.SaleCandidate?>()) {
      return (data != null ? _ip7pd4jc.SaleCandidate.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i42h0t82.SaleCandidatesResult?>()) {
      return (data != null
              ? _i42h0t82.SaleCandidatesResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i3mfd3q0.SaleFormat?>()) {
      return (data != null ? _i3mfd3q0.SaleFormat.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i2l87nvb.Embedding?>()) {
      return (data != null ? _i2l87nvb.Embedding.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i2mktkv4.EmbeddingKind?>()) {
      return (data != null ? _i2mktkv4.EmbeddingKind.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iy2f8dwt.MatchAlert?>()) {
      return (data != null ? _iy2f8dwt.MatchAlert.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ixggd7ka.MatchingFillReport?>()) {
      return (data != null ? _ixggd7ka.MatchingFillReport.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_isla6w3g.MatchingFillResult?>()) {
      return (data != null ? _isla6w3g.MatchingFillResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ip0ta1wj.MatchingKindCount?>()) {
      return (data != null ? _ip0ta1wj.MatchingKindCount.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i015cfq7.MatchingKindFill?>()) {
      return (data != null ? _i015cfq7.MatchingKindFill.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ixcqbrsz.MatchingStatus?>()) {
      return (data != null ? _ixcqbrsz.MatchingStatus.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i0gtp9nx.MatchingStatusResult?>()) {
      return (data != null
              ? _i0gtp9nx.MatchingStatusResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iv0yxre5.AdminMealDishRow?>()) {
      return (data != null ? _iv0yxre5.AdminMealDishRow.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_il1r0njd.AdminMealDishesResult?>()) {
      return (data != null
              ? _il1r0njd.AdminMealDishesResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i6vjv1tx.MealAsk?>()) {
      return (data != null ? _i6vjv1tx.MealAsk.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ilutsqjb.MealAskResult?>()) {
      return (data != null ? _ilutsqjb.MealAskResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i3qupw0w.MealAskState?>()) {
      return (data != null ? _i3qupw0w.MealAskState.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i3f4iw3z.MealAskView?>()) {
      return (data != null ? _i3f4iw3z.MealAskView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i73jvvym.MealDish?>()) {
      return (data != null ? _i73jvvym.MealDish.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i27vjm97.MealDishView?>()) {
      return (data != null ? _i27vjm97.MealDishView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ii79dlzl.MealOffer?>()) {
      return (data != null ? _ii79dlzl.MealOffer.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ipis6dez.MealOfferResult?>()) {
      return (data != null ? _ipis6dez.MealOfferResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i5ct8ccb.MealOfferState?>()) {
      return (data != null ? _i5ct8ccb.MealOfferState.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i4q6ol24.MealOfferView?>()) {
      return (data != null ? _i4q6ol24.MealOfferView.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i9zj1tfz.MealPassResult?>()) {
      return (data != null ? _i9zj1tfz.MealPassResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ia0vn2uu.MealPassView?>()) {
      return (data != null ? _ia0vn2uu.MealPassView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ihh9vwna.MealPeriodView?>()) {
      return (data != null ? _ihh9vwna.MealPeriodView.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ilze854t.MealTrade?>()) {
      return (data != null ? _ilze854t.MealTrade.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iryeilkq.MealTradeResult?>()) {
      return (data != null ? _iryeilkq.MealTradeResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i7o6uqny.MealTradeState?>()) {
      return (data != null ? _i7o6uqny.MealTradeState.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ioz4cx58.MealTradeView?>()) {
      return (data != null ? _ioz4cx58.MealTradeView.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ixf7ygm9.MealType?>()) {
      return (data != null ? _ixf7ygm9.MealType.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_imlp01fi.MealsTodayResult?>()) {
      return (data != null ? _imlp01fi.MealsTodayResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iv449end.Conversation?>()) {
      return (data != null ? _iv449end.Conversation.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ieb9jydl.ConversationContextKind?>()) {
      return (data != null
              ? _ieb9jydl.ConversationContextKind.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ixyfm4me.ConversationEvent?>()) {
      return (data != null ? _ixyfm4me.ConversationEvent.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ib3lslba.ConversationListResult?>()) {
      return (data != null
              ? _ib3lslba.ConversationListResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iy5mf3wc.ConversationParticipant?>()) {
      return (data != null
              ? _iy5mf3wc.ConversationParticipant.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ii3y65f1.ConversationView?>()) {
      return (data != null ? _ii3y65f1.ConversationView.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iehwo93n.Message?>()) {
      return (data != null ? _iehwo93n.Message.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_in2a6trn.MessageKind?>()) {
      return (data != null ? _in2a6trn.MessageKind.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ihqd1ayt.MessageView?>()) {
      return (data != null ? _ihqd1ayt.MessageView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i9xjigu6.MessagesResult?>()) {
      return (data != null ? _i9xjigu6.MessagesResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ibdlmd0d.SendMessageResult?>()) {
      return (data != null ? _ibdlmd0d.SendMessageResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iot78jrg.StartConversationResult?>()) {
      return (data != null
              ? _iot78jrg.StartConversationResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iyluubnb.AuctionFollow?>()) {
      return (data != null ? _iyluubnb.AuctionFollow.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i97wbvux.AuctionFollowSource?>()) {
      return (data != null
              ? _i97wbvux.AuctionFollowSource.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i04nwpv1.Notification?>()) {
      return (data != null ? _i04nwpv1.Notification.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ihfeodge.NotificationKind?>()) {
      return (data != null ? _ihfeodge.NotificationKind.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ijtu1wmc.NotificationListResult?>()) {
      return (data != null
              ? _ijtu1wmc.NotificationListResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_izx2lnzd.NotificationSetting?>()) {
      return (data != null
              ? _izx2lnzd.NotificationSetting.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ilkfkruk.NotificationSubjectKind?>()) {
      return (data != null
              ? _ilkfkruk.NotificationSubjectKind.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ic8owd4q.NotificationView?>()) {
      return (data != null ? _ic8owd4q.NotificationView.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i7zwuthc.PushSubscription?>()) {
      return (data != null ? _i7zwuthc.PushSubscription.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_isf66gd5.CloudAlarm?>()) {
      return (data != null ? _isf66gd5.CloudAlarm.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_imcqazi3.CloudOverview?>()) {
      return (data != null ? _imcqazi3.CloudOverview.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iol6dxvd.CloudOverviewResult?>()) {
      return (data != null
              ? _iol6dxvd.CloudOverviewResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_imyc5ar6.CostResult?>()) {
      return (data != null ? _imyc5ar6.CostResult.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ia251cpc.DatabaseActionResult?>()) {
      return (data != null
              ? _ia251cpc.DatabaseActionResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iy3j49qa.DatabasePower?>()) {
      return (data != null ? _iy3j49qa.DatabasePower.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_icge4g56.EmailIdentityRow?>()) {
      return (data != null ? _icge4g56.EmailIdentityRow.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_im9zz142.EmailServiceStatus?>()) {
      return (data != null ? _im9zz142.EmailServiceStatus.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ixfdbmbf.MachineHealth?>()) {
      return (data != null ? _ixfdbmbf.MachineHealth.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ixpz4n7x.PhotoStorage?>()) {
      return (data != null ? _ixpz4n7x.PhotoStorage.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_il3yxiqb.QueueFigures?>()) {
      return (data != null ? _il3yxiqb.QueueFigures.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i6dcmj6f.SystemHealth?>()) {
      return (data != null ? _i6dcmj6f.SystemHealth.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_id8dlru1.SystemHealthResult?>()) {
      return (data != null ? _id8dlru1.SystemHealthResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ijy4q1g0.SystemStatus?>()) {
      return (data != null ? _ijy4q1g0.SystemStatus.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iigyfod7.Photo?>()) {
      return (data != null ? _iigyfod7.Photo.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ip6eua7a.PhotoPurpose?>()) {
      return (data != null ? _ip6eua7a.PhotoPurpose.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_inyq1lch.PhotoStatus?>()) {
      return (data != null ? _inyq1lch.PhotoStatus.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iapl6s3f.AdminRatingRow?>()) {
      return (data != null ? _iapl6s3f.AdminRatingRow.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iotdm0by.AdminRatingsResult?>()) {
      return (data != null ? _iotdm0by.AdminRatingsResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ir2bma66.RateResult?>()) {
      return (data != null ? _ir2bma66.RateResult.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iwzardvb.Rating?>()) {
      return (data != null ? _iwzardvb.Rating.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iaimgji7.RatingAboutMe?>()) {
      return (data != null ? _iaimgji7.RatingAboutMe.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ib0yy6oh.RatingBasisKind?>()) {
      return (data != null ? _ib0yy6oh.RatingBasisKind.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i94ot426.RatingFilter?>()) {
      return (data != null ? _i94ot426.RatingFilter.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ijg6gjp5.RatingRefusal?>()) {
      return (data != null ? _ijg6gjp5.RatingRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_if5zv7kj.RatingView?>()) {
      return (data != null ? _if5zv7kj.RatingView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iagsx27f.RatingsAboutMeResult?>()) {
      return (data != null
              ? _iagsx27f.RatingsAboutMeResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iot0z26f.SellerRatingStatus?>()) {
      return (data != null ? _iot0z26f.SellerRatingStatus.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ido7zqey.SellerRatingStatusResult?>()) {
      return (data != null
              ? _ido7zqey.SellerRatingStatusResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_izoq6r0n.ServiceRatings?>()) {
      return (data != null ? _izoq6r0n.ServiceRatings.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ixa1s228.ServiceRatingsResult?>()) {
      return (data != null
              ? _ixa1s228.ServiceRatingsResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_izcnvh7u.ListingView?>()) {
      return (data != null ? _izcnvh7u.ListingView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_irjmy5m3.RecommendedListings?>()) {
      return (data != null
              ? _irjmy5m3.RecommendedListings.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i4ywbjbk.ServiceView?>()) {
      return (data != null ? _i4ywbjbk.ServiceView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iwx3biam.UserCategoryInterest?>()) {
      return (data != null
              ? _iwx3biam.UserCategoryInterest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i5ger5tj.IdempotencyRecord?>()) {
      return (data != null ? _i5ger5tj.IdempotencyRecord.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i39cnb7t.Setting?>()) {
      return (data != null ? _i39cnb7t.Setting.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i15d2qcx.SettingKind?>()) {
      return (data != null ? _i15d2qcx.SettingKind.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iccmge69.SettingRow?>()) {
      return (data != null ? _iccmge69.SettingRow.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_icnqc47d.SettingsResult?>()) {
      return (data != null ? _icnqc47d.SettingsResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_izix4pg5.ActionResult?>()) {
      return (data != null ? _izix4pg5.ActionResult.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_igem3nan.LcmFailure?>()) {
      return (data != null ? _igem3nan.LcmFailure.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iuxtutzl.Outcome?>()) {
      return (data != null ? _iuxtutzl.Outcome.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ie6uhax6.OutcomeCode?>()) {
      return (data != null ? _ie6uhax6.OutcomeCode.fromJson(data) : null) as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == List<_ioepe6ie.MajorView>) {
      return (data as List)
              .map((e) => deserialize<_ioepe6ie.MajorView>(e))
              .toList()
          as T;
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
    if (t == List<_iicrmxur.AdminMajorRow>) {
      return (data as List)
              .map((e) => deserialize<_iicrmxur.AdminMajorRow>(e))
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
    if (t == List<_idfl4y1y.StaffInviteRow>) {
      return (data as List)
              .map((e) => deserialize<_idfl4y1y.StaffInviteRow>(e))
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
    if (t == List<double>) {
      return (data as List).map((e) => deserialize<double>(e)).toList() as T;
    }
    if (t == _is.getType<List<double>?>()) {
      return (data != null
              ? (data as List).map((e) => deserialize<double>(e)).toList()
              : null)
          as T;
    }
    if (t == List<_ijvhl5m0.AnswerEntry>) {
      return (data as List)
              .map((e) => deserialize<_ijvhl5m0.AnswerEntry>(e))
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
    if (t == List<_ijnx3y4h.RequestCard>) {
      return (data as List)
              .map((e) => deserialize<_ijnx3y4h.RequestCard>(e))
              .toList()
          as T;
    }
    if (t == List<_i08cdwf9.RequestClaimView>) {
      return (data as List)
              .map((e) => deserialize<_i08cdwf9.RequestClaimView>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_i08cdwf9.RequestClaimView>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_i08cdwf9.RequestClaimView>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_i18p07lg.RequestMatch>) {
      return (data as List)
              .map((e) => deserialize<_i18p07lg.RequestMatch>(e))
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
    if (t == _is.getType<List<String>?>()) {
      return (data != null
              ? (data as List).map((e) => deserialize<String>(e)).toList()
              : null)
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
    if (t == List<_i015cfq7.MatchingKindFill>) {
      return (data as List)
              .map((e) => deserialize<_i015cfq7.MatchingKindFill>(e))
              .toList()
          as T;
    }
    if (t == List<_ip0ta1wj.MatchingKindCount>) {
      return (data as List)
              .map((e) => deserialize<_ip0ta1wj.MatchingKindCount>(e))
              .toList()
          as T;
    }
    if (t == List<_iv0yxre5.AdminMealDishRow>) {
      return (data as List)
              .map((e) => deserialize<_iv0yxre5.AdminMealDishRow>(e))
              .toList()
          as T;
    }
    if (t == List<_ihh9vwna.MealPeriodView>) {
      return (data as List)
              .map((e) => deserialize<_ihh9vwna.MealPeriodView>(e))
              .toList()
          as T;
    }
    if (t == List<_i4q6ol24.MealOfferView>) {
      return (data as List)
              .map((e) => deserialize<_i4q6ol24.MealOfferView>(e))
              .toList()
          as T;
    }
    if (t == List<_i27vjm97.MealDishView>) {
      return (data as List)
              .map((e) => deserialize<_i27vjm97.MealDishView>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_i27vjm97.MealDishView>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_i27vjm97.MealDishView>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_i3f4iw3z.MealAskView>) {
      return (data as List)
              .map((e) => deserialize<_i3f4iw3z.MealAskView>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_i3f4iw3z.MealAskView>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_i3f4iw3z.MealAskView>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_ioz4cx58.MealTradeView>) {
      return (data as List)
              .map((e) => deserialize<_ioz4cx58.MealTradeView>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_ioz4cx58.MealTradeView>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_ioz4cx58.MealTradeView>(e))
                    .toList()
              : null)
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
    if (t == _is.getType<List<_isf66gd5.CloudAlarm>?>()) {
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
    if (t == _is.getType<List<String>?>()) {
      return (data != null
              ? (data as List).map((e) => deserialize<String>(e)).toList()
              : null)
          as T;
    }
    if (t == List<_iayfgna3.NotificationKind>) {
      return (data as List)
              .map((e) => deserialize<_iayfgna3.NotificationKind>(e))
              .toList()
          as T;
    }
    final modules = deserializationMetadata.modulesForDeserialization(
      t,
      className: rawDataClassName,
    );
    for (final module in modules) {
      try {
        return module.deserialize<T>(data, t);
      } on _is.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _izdtrbpe.AccountResult => 'AccountResult',
      _i054pu60.AccountView => 'AccountView',
      _ih639b2v.College => 'College',
      _ijw7zzll.Major => 'Major',
      _ioepe6ie.MajorView => 'MajorView',
      _iyoz796m.MajorsResult => 'MajorsResult',
      _iq6j3n7c.MyPostsResult => 'MyPostsResult',
      _iogtxnrm.Student => 'Student',
      _idobj5w4.StudentRole => 'StudentRole',
      _iz2k992a.ActivityDay => 'ActivityDay',
      _ihuj30ec.AdminAccess => 'AdminAccess',
      _il1q3124.AdminAccessResult => 'AdminAccessResult',
      _ir6ru3i8.AdminAudit => 'AdminAudit',
      _ior5pmz3.AdminCategoriesResult => 'AdminCategoriesResult',
      _idru9aqz.AdminCategoryRow => 'AdminCategoryRow',
      _ipnfnqb3.AdminCollegeRow => 'AdminCollegeRow',
      _ivanjio6.AdminCollegesResult => 'AdminCollegesResult',
      _ifefb393.AdminListingRow => 'AdminListingRow',
      _is1g8qho.AdminListingsResult => 'AdminListingsResult',
      _iicrmxur.AdminMajorRow => 'AdminMajorRow',
      _idiic5sz.AdminMajorsResult => 'AdminMajorsResult',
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
      _i0ib5vuk.StaffInvite => 'StaffInvite',
      _i6ggtmwy.StaffInviteResult => 'StaffInviteResult',
      _idfl4y1y.StaffInviteRow => 'StaffInviteRow',
      _i0k6bdpk.StaffInviteStatus => 'StaffInviteStatus',
      _infd41gw.StaffInvitesResult => 'StaffInvitesResult',
      _i6441epm.AgentAudit => 'AgentAudit',
      _iyzx3v88.AgentConnection => 'AgentConnection',
      _ituadgc7.AuctionBidGrant => 'AuctionBidGrant',
      _ipb07khn.BidRequest => 'BidRequest',
      _i8lfm64t.BidRequestStatus => 'BidRequestStatus',
      _i8pi4nai.Bookmark => 'Bookmark',
      _irg4fz7g.BookmarkEntry => 'BookmarkEntry',
      _i4mxvy5p.BookmarkIdsResult => 'BookmarkIdsResult',
      _ifljhz6n.BookmarkTargetKind => 'BookmarkTargetKind',
      _ixhn6gbw.MyBookmarksResult => 'MyBookmarksResult',
      _i1ru33l3.AnswerCheck => 'AnswerCheck',
      _ivryottj.AnswerChoice => 'AnswerChoice',
      _ix7375x8.AnswerEngine => 'AnswerEngine',
      _ijvhl5m0.AnswerEntry => 'AnswerEntry',
      _i4onowgj.AnswerTargetKind => 'AnswerTargetKind',
      _im0dobe4.BountyClaim => 'BountyClaim',
      _i78mfthj.ClaimRequestResult => 'ClaimRequestResult',
      _iz8zo4w0.CreateRequestResult => 'CreateRequestResult',
      _isxbvftx.FindAnswersResult => 'FindAnswersResult',
      _i72n78kj.LookingForPost => 'LookingForPost',
      _ik6o21dl.LookingForStatus => 'LookingForStatus',
      _iolskz1g.LookingForView => 'LookingForView',
      _irejowj6.MyBusiness => 'MyBusiness',
      _ikprke15.MyBusinessHistory => 'MyBusinessHistory',
      _idxo7mrz.MyBusinessHistoryResult => 'MyBusinessHistoryResult',
      _idp9blpl.MyBusinessResult => 'MyBusinessResult',
      _ikbhvwpz.MyRequestsResult => 'MyRequestsResult',
      _iv495axd.MyServiceChat => 'MyServiceChat',
      _iyc928bj.MyServiceDay => 'MyServiceDay',
      _i71m8snr.MyServiceEvent => 'MyServiceEvent',
      _iubkja83.MyServiceRow => 'MyServiceRow',
      _ijnx3y4h.RequestCard => 'RequestCard',
      _i08cdwf9.RequestClaimView => 'RequestClaimView',
      _id70y8li.RequestDetail => 'RequestDetail',
      _irx75y75.RequestDraft => 'RequestDraft',
      _i18p07lg.RequestMatch => 'RequestMatch',
      _ixi1oitd.RequestMatchesResult => 'RequestMatchesResult',
      _ivz8mg5v.RequestResult => 'RequestResult',
      _ihlcriku.RequestSearchResult => 'RequestSearchResult',
      _ip3yjp2m.Service => 'Service',
      _il23z3hs.ServiceCard => 'ServiceCard',
      _i442y4bm.ServiceDetail => 'ServiceDetail',
      _irnkjocb.ServiceDraft => 'ServiceDraft',
      _i82zjzgr.ServiceResult => 'ServiceResult',
      _iuivqpjh.ServiceSearchResult => 'ServiceSearchResult',
      _i8a1nub1.ServiceStatus => 'ServiceStatus',
      _i7cydsmp.SettleRequestResult => 'SettleRequestResult',
      _i55y8d6i.SubmitServiceResult => 'SubmitServiceResult',
      _irx6y4ay.DemoStatus => 'DemoStatus',
      _iwy1aicm.DemoStatusResult => 'DemoStatusResult',
      _ic1ps7fk.Auction => 'Auction',
      _irek659e.AuctionEvent => 'AuctionEvent',
      _io2wcnww.AuctionResult => 'AuctionResult',
      _i3arxpje.AuctionStatus => 'AuctionStatus',
      _iup484e1.AuctionView => 'AuctionView',
      _isdz9m4y.Bid => 'Bid',
      _i02siv2c.BidOutcome => 'BidOutcome',
      _iu4pwvel.CategoriesResult => 'CategoriesResult',
      _ir37zr0k.Category => 'Category',
      _iahsstuf.CategoryKind => 'CategoryKind',
      _itj1uida.CategoryView => 'CategoryView',
      _ibemcb8w.CreateListingResult => 'CreateListingResult',
      _iycp0oqx.Listing => 'Listing',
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
      _i2l87nvb.Embedding => 'Embedding',
      _i2mktkv4.EmbeddingKind => 'EmbeddingKind',
      _iy2f8dwt.MatchAlert => 'MatchAlert',
      _ixggd7ka.MatchingFillReport => 'MatchingFillReport',
      _isla6w3g.MatchingFillResult => 'MatchingFillResult',
      _ip0ta1wj.MatchingKindCount => 'MatchingKindCount',
      _i015cfq7.MatchingKindFill => 'MatchingKindFill',
      _ixcqbrsz.MatchingStatus => 'MatchingStatus',
      _i0gtp9nx.MatchingStatusResult => 'MatchingStatusResult',
      _iv0yxre5.AdminMealDishRow => 'AdminMealDishRow',
      _il1r0njd.AdminMealDishesResult => 'AdminMealDishesResult',
      _i6vjv1tx.MealAsk => 'MealAsk',
      _ilutsqjb.MealAskResult => 'MealAskResult',
      _i3qupw0w.MealAskState => 'MealAskState',
      _i3f4iw3z.MealAskView => 'MealAskView',
      _i73jvvym.MealDish => 'MealDish',
      _i27vjm97.MealDishView => 'MealDishView',
      _ii79dlzl.MealOffer => 'MealOffer',
      _ipis6dez.MealOfferResult => 'MealOfferResult',
      _i5ct8ccb.MealOfferState => 'MealOfferState',
      _i4q6ol24.MealOfferView => 'MealOfferView',
      _i9zj1tfz.MealPassResult => 'MealPassResult',
      _ia0vn2uu.MealPassView => 'MealPassView',
      _ihh9vwna.MealPeriodView => 'MealPeriodView',
      _ilze854t.MealTrade => 'MealTrade',
      _iryeilkq.MealTradeResult => 'MealTradeResult',
      _i7o6uqny.MealTradeState => 'MealTradeState',
      _ioz4cx58.MealTradeView => 'MealTradeView',
      _ixf7ygm9.MealType => 'MealType',
      _imlp01fi.MealsTodayResult => 'MealsTodayResult',
      _iv449end.Conversation => 'Conversation',
      _ieb9jydl.ConversationContextKind => 'ConversationContextKind',
      _ixyfm4me.ConversationEvent => 'ConversationEvent',
      _ib3lslba.ConversationListResult => 'ConversationListResult',
      _iy5mf3wc.ConversationParticipant => 'ConversationParticipant',
      _ii3y65f1.ConversationView => 'ConversationView',
      _iehwo93n.Message => 'Message',
      _in2a6trn.MessageKind => 'MessageKind',
      _ihqd1ayt.MessageView => 'MessageView',
      _i9xjigu6.MessagesResult => 'MessagesResult',
      _ibdlmd0d.SendMessageResult => 'SendMessageResult',
      _iot78jrg.StartConversationResult => 'StartConversationResult',
      _iyluubnb.AuctionFollow => 'AuctionFollow',
      _i97wbvux.AuctionFollowSource => 'AuctionFollowSource',
      _i04nwpv1.Notification => 'Notification',
      _ihfeodge.NotificationKind => 'NotificationKind',
      _ijtu1wmc.NotificationListResult => 'NotificationListResult',
      _izx2lnzd.NotificationSetting => 'NotificationSetting',
      _ilkfkruk.NotificationSubjectKind => 'NotificationSubjectKind',
      _ic8owd4q.NotificationView => 'NotificationView',
      _i7zwuthc.PushSubscription => 'PushSubscription',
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
      _iigyfod7.Photo => 'Photo',
      _ip6eua7a.PhotoPurpose => 'PhotoPurpose',
      _inyq1lch.PhotoStatus => 'PhotoStatus',
      _iapl6s3f.AdminRatingRow => 'AdminRatingRow',
      _iotdm0by.AdminRatingsResult => 'AdminRatingsResult',
      _ir2bma66.RateResult => 'RateResult',
      _iwzardvb.Rating => 'Rating',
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
      _izcnvh7u.ListingView => 'ListingView',
      _irjmy5m3.RecommendedListings => 'RecommendedListings',
      _i4ywbjbk.ServiceView => 'ServiceView',
      _iwx3biam.UserCategoryInterest => 'UserCategoryInterest',
      _i5ger5tj.IdempotencyRecord => 'IdempotencyRecord',
      _i39cnb7t.Setting => 'Setting',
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
      case _ih639b2v.College():
        return 'College';
      case _ijw7zzll.Major():
        return 'Major';
      case _ioepe6ie.MajorView():
        return 'MajorView';
      case _iyoz796m.MajorsResult():
        return 'MajorsResult';
      case _iq6j3n7c.MyPostsResult():
        return 'MyPostsResult';
      case _iogtxnrm.Student():
        return 'Student';
      case _idobj5w4.StudentRole():
        return 'StudentRole';
      case _iz2k992a.ActivityDay():
        return 'ActivityDay';
      case _ihuj30ec.AdminAccess():
        return 'AdminAccess';
      case _il1q3124.AdminAccessResult():
        return 'AdminAccessResult';
      case _ir6ru3i8.AdminAudit():
        return 'AdminAudit';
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
      case _iicrmxur.AdminMajorRow():
        return 'AdminMajorRow';
      case _idiic5sz.AdminMajorsResult():
        return 'AdminMajorsResult';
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
      case _i0ib5vuk.StaffInvite():
        return 'StaffInvite';
      case _i6ggtmwy.StaffInviteResult():
        return 'StaffInviteResult';
      case _idfl4y1y.StaffInviteRow():
        return 'StaffInviteRow';
      case _i0k6bdpk.StaffInviteStatus():
        return 'StaffInviteStatus';
      case _infd41gw.StaffInvitesResult():
        return 'StaffInvitesResult';
      case _i6441epm.AgentAudit():
        return 'AgentAudit';
      case _iyzx3v88.AgentConnection():
        return 'AgentConnection';
      case _ituadgc7.AuctionBidGrant():
        return 'AuctionBidGrant';
      case _ipb07khn.BidRequest():
        return 'BidRequest';
      case _i8lfm64t.BidRequestStatus():
        return 'BidRequestStatus';
      case _i8pi4nai.Bookmark():
        return 'Bookmark';
      case _irg4fz7g.BookmarkEntry():
        return 'BookmarkEntry';
      case _i4mxvy5p.BookmarkIdsResult():
        return 'BookmarkIdsResult';
      case _ifljhz6n.BookmarkTargetKind():
        return 'BookmarkTargetKind';
      case _ixhn6gbw.MyBookmarksResult():
        return 'MyBookmarksResult';
      case _i1ru33l3.AnswerCheck():
        return 'AnswerCheck';
      case _ivryottj.AnswerChoice():
        return 'AnswerChoice';
      case _ix7375x8.AnswerEngine():
        return 'AnswerEngine';
      case _ijvhl5m0.AnswerEntry():
        return 'AnswerEntry';
      case _i4onowgj.AnswerTargetKind():
        return 'AnswerTargetKind';
      case _im0dobe4.BountyClaim():
        return 'BountyClaim';
      case _i78mfthj.ClaimRequestResult():
        return 'ClaimRequestResult';
      case _iz8zo4w0.CreateRequestResult():
        return 'CreateRequestResult';
      case _isxbvftx.FindAnswersResult():
        return 'FindAnswersResult';
      case _i72n78kj.LookingForPost():
        return 'LookingForPost';
      case _ik6o21dl.LookingForStatus():
        return 'LookingForStatus';
      case _iolskz1g.LookingForView():
        return 'LookingForView';
      case _irejowj6.MyBusiness():
        return 'MyBusiness';
      case _ikprke15.MyBusinessHistory():
        return 'MyBusinessHistory';
      case _idxo7mrz.MyBusinessHistoryResult():
        return 'MyBusinessHistoryResult';
      case _idp9blpl.MyBusinessResult():
        return 'MyBusinessResult';
      case _ikbhvwpz.MyRequestsResult():
        return 'MyRequestsResult';
      case _iv495axd.MyServiceChat():
        return 'MyServiceChat';
      case _iyc928bj.MyServiceDay():
        return 'MyServiceDay';
      case _i71m8snr.MyServiceEvent():
        return 'MyServiceEvent';
      case _iubkja83.MyServiceRow():
        return 'MyServiceRow';
      case _ijnx3y4h.RequestCard():
        return 'RequestCard';
      case _i08cdwf9.RequestClaimView():
        return 'RequestClaimView';
      case _id70y8li.RequestDetail():
        return 'RequestDetail';
      case _irx75y75.RequestDraft():
        return 'RequestDraft';
      case _i18p07lg.RequestMatch():
        return 'RequestMatch';
      case _ixi1oitd.RequestMatchesResult():
        return 'RequestMatchesResult';
      case _ivz8mg5v.RequestResult():
        return 'RequestResult';
      case _ihlcriku.RequestSearchResult():
        return 'RequestSearchResult';
      case _ip3yjp2m.Service():
        return 'Service';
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
      case _i7cydsmp.SettleRequestResult():
        return 'SettleRequestResult';
      case _i55y8d6i.SubmitServiceResult():
        return 'SubmitServiceResult';
      case _irx6y4ay.DemoStatus():
        return 'DemoStatus';
      case _iwy1aicm.DemoStatusResult():
        return 'DemoStatusResult';
      case _ic1ps7fk.Auction():
        return 'Auction';
      case _irek659e.AuctionEvent():
        return 'AuctionEvent';
      case _io2wcnww.AuctionResult():
        return 'AuctionResult';
      case _i3arxpje.AuctionStatus():
        return 'AuctionStatus';
      case _iup484e1.AuctionView():
        return 'AuctionView';
      case _isdz9m4y.Bid():
        return 'Bid';
      case _i02siv2c.BidOutcome():
        return 'BidOutcome';
      case _iu4pwvel.CategoriesResult():
        return 'CategoriesResult';
      case _ir37zr0k.Category():
        return 'Category';
      case _iahsstuf.CategoryKind():
        return 'CategoryKind';
      case _itj1uida.CategoryView():
        return 'CategoryView';
      case _ibemcb8w.CreateListingResult():
        return 'CreateListingResult';
      case _iycp0oqx.Listing():
        return 'Listing';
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
      case _i2l87nvb.Embedding():
        return 'Embedding';
      case _i2mktkv4.EmbeddingKind():
        return 'EmbeddingKind';
      case _iy2f8dwt.MatchAlert():
        return 'MatchAlert';
      case _ixggd7ka.MatchingFillReport():
        return 'MatchingFillReport';
      case _isla6w3g.MatchingFillResult():
        return 'MatchingFillResult';
      case _ip0ta1wj.MatchingKindCount():
        return 'MatchingKindCount';
      case _i015cfq7.MatchingKindFill():
        return 'MatchingKindFill';
      case _ixcqbrsz.MatchingStatus():
        return 'MatchingStatus';
      case _i0gtp9nx.MatchingStatusResult():
        return 'MatchingStatusResult';
      case _iv0yxre5.AdminMealDishRow():
        return 'AdminMealDishRow';
      case _il1r0njd.AdminMealDishesResult():
        return 'AdminMealDishesResult';
      case _i6vjv1tx.MealAsk():
        return 'MealAsk';
      case _ilutsqjb.MealAskResult():
        return 'MealAskResult';
      case _i3qupw0w.MealAskState():
        return 'MealAskState';
      case _i3f4iw3z.MealAskView():
        return 'MealAskView';
      case _i73jvvym.MealDish():
        return 'MealDish';
      case _i27vjm97.MealDishView():
        return 'MealDishView';
      case _ii79dlzl.MealOffer():
        return 'MealOffer';
      case _ipis6dez.MealOfferResult():
        return 'MealOfferResult';
      case _i5ct8ccb.MealOfferState():
        return 'MealOfferState';
      case _i4q6ol24.MealOfferView():
        return 'MealOfferView';
      case _i9zj1tfz.MealPassResult():
        return 'MealPassResult';
      case _ia0vn2uu.MealPassView():
        return 'MealPassView';
      case _ihh9vwna.MealPeriodView():
        return 'MealPeriodView';
      case _ilze854t.MealTrade():
        return 'MealTrade';
      case _iryeilkq.MealTradeResult():
        return 'MealTradeResult';
      case _i7o6uqny.MealTradeState():
        return 'MealTradeState';
      case _ioz4cx58.MealTradeView():
        return 'MealTradeView';
      case _ixf7ygm9.MealType():
        return 'MealType';
      case _imlp01fi.MealsTodayResult():
        return 'MealsTodayResult';
      case _iv449end.Conversation():
        return 'Conversation';
      case _ieb9jydl.ConversationContextKind():
        return 'ConversationContextKind';
      case _ixyfm4me.ConversationEvent():
        return 'ConversationEvent';
      case _ib3lslba.ConversationListResult():
        return 'ConversationListResult';
      case _iy5mf3wc.ConversationParticipant():
        return 'ConversationParticipant';
      case _ii3y65f1.ConversationView():
        return 'ConversationView';
      case _iehwo93n.Message():
        return 'Message';
      case _in2a6trn.MessageKind():
        return 'MessageKind';
      case _ihqd1ayt.MessageView():
        return 'MessageView';
      case _i9xjigu6.MessagesResult():
        return 'MessagesResult';
      case _ibdlmd0d.SendMessageResult():
        return 'SendMessageResult';
      case _iot78jrg.StartConversationResult():
        return 'StartConversationResult';
      case _iyluubnb.AuctionFollow():
        return 'AuctionFollow';
      case _i97wbvux.AuctionFollowSource():
        return 'AuctionFollowSource';
      case _i04nwpv1.Notification():
        return 'Notification';
      case _ihfeodge.NotificationKind():
        return 'NotificationKind';
      case _ijtu1wmc.NotificationListResult():
        return 'NotificationListResult';
      case _izx2lnzd.NotificationSetting():
        return 'NotificationSetting';
      case _ilkfkruk.NotificationSubjectKind():
        return 'NotificationSubjectKind';
      case _ic8owd4q.NotificationView():
        return 'NotificationView';
      case _i7zwuthc.PushSubscription():
        return 'PushSubscription';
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
      case _iigyfod7.Photo():
        return 'Photo';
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
      case _iwzardvb.Rating():
        return 'Rating';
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
      case _izcnvh7u.ListingView():
        return 'ListingView';
      case _irjmy5m3.RecommendedListings():
        return 'RecommendedListings';
      case _i4ywbjbk.ServiceView():
        return 'ServiceView';
      case _iwx3biam.UserCategoryInterest():
        return 'UserCategoryInterest';
      case _i5ger5tj.IdempotencyRecord():
        return 'IdempotencyRecord';
      case _i39cnb7t.Setting():
        return 'Setting';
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
    className = _isp.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod.$className';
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
    if (dataClassName == 'College') {
      return deserialize<_ih639b2v.College>(data['data']);
    }
    if (dataClassName == 'Major') {
      return deserialize<_ijw7zzll.Major>(data['data']);
    }
    if (dataClassName == 'MajorView') {
      return deserialize<_ioepe6ie.MajorView>(data['data']);
    }
    if (dataClassName == 'MajorsResult') {
      return deserialize<_iyoz796m.MajorsResult>(data['data']);
    }
    if (dataClassName == 'MyPostsResult') {
      return deserialize<_iq6j3n7c.MyPostsResult>(data['data']);
    }
    if (dataClassName == 'Student') {
      return deserialize<_iogtxnrm.Student>(data['data']);
    }
    if (dataClassName == 'StudentRole') {
      return deserialize<_idobj5w4.StudentRole>(data['data']);
    }
    if (dataClassName == 'ActivityDay') {
      return deserialize<_iz2k992a.ActivityDay>(data['data']);
    }
    if (dataClassName == 'AdminAccess') {
      return deserialize<_ihuj30ec.AdminAccess>(data['data']);
    }
    if (dataClassName == 'AdminAccessResult') {
      return deserialize<_il1q3124.AdminAccessResult>(data['data']);
    }
    if (dataClassName == 'AdminAudit') {
      return deserialize<_ir6ru3i8.AdminAudit>(data['data']);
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
    if (dataClassName == 'AdminMajorRow') {
      return deserialize<_iicrmxur.AdminMajorRow>(data['data']);
    }
    if (dataClassName == 'AdminMajorsResult') {
      return deserialize<_idiic5sz.AdminMajorsResult>(data['data']);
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
    if (dataClassName == 'StaffInvite') {
      return deserialize<_i0ib5vuk.StaffInvite>(data['data']);
    }
    if (dataClassName == 'StaffInviteResult') {
      return deserialize<_i6ggtmwy.StaffInviteResult>(data['data']);
    }
    if (dataClassName == 'StaffInviteRow') {
      return deserialize<_idfl4y1y.StaffInviteRow>(data['data']);
    }
    if (dataClassName == 'StaffInviteStatus') {
      return deserialize<_i0k6bdpk.StaffInviteStatus>(data['data']);
    }
    if (dataClassName == 'StaffInvitesResult') {
      return deserialize<_infd41gw.StaffInvitesResult>(data['data']);
    }
    if (dataClassName == 'AgentAudit') {
      return deserialize<_i6441epm.AgentAudit>(data['data']);
    }
    if (dataClassName == 'AgentConnection') {
      return deserialize<_iyzx3v88.AgentConnection>(data['data']);
    }
    if (dataClassName == 'AuctionBidGrant') {
      return deserialize<_ituadgc7.AuctionBidGrant>(data['data']);
    }
    if (dataClassName == 'BidRequest') {
      return deserialize<_ipb07khn.BidRequest>(data['data']);
    }
    if (dataClassName == 'BidRequestStatus') {
      return deserialize<_i8lfm64t.BidRequestStatus>(data['data']);
    }
    if (dataClassName == 'Bookmark') {
      return deserialize<_i8pi4nai.Bookmark>(data['data']);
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
    if (dataClassName == 'AnswerCheck') {
      return deserialize<_i1ru33l3.AnswerCheck>(data['data']);
    }
    if (dataClassName == 'AnswerChoice') {
      return deserialize<_ivryottj.AnswerChoice>(data['data']);
    }
    if (dataClassName == 'AnswerEngine') {
      return deserialize<_ix7375x8.AnswerEngine>(data['data']);
    }
    if (dataClassName == 'AnswerEntry') {
      return deserialize<_ijvhl5m0.AnswerEntry>(data['data']);
    }
    if (dataClassName == 'AnswerTargetKind') {
      return deserialize<_i4onowgj.AnswerTargetKind>(data['data']);
    }
    if (dataClassName == 'BountyClaim') {
      return deserialize<_im0dobe4.BountyClaim>(data['data']);
    }
    if (dataClassName == 'ClaimRequestResult') {
      return deserialize<_i78mfthj.ClaimRequestResult>(data['data']);
    }
    if (dataClassName == 'CreateRequestResult') {
      return deserialize<_iz8zo4w0.CreateRequestResult>(data['data']);
    }
    if (dataClassName == 'FindAnswersResult') {
      return deserialize<_isxbvftx.FindAnswersResult>(data['data']);
    }
    if (dataClassName == 'LookingForPost') {
      return deserialize<_i72n78kj.LookingForPost>(data['data']);
    }
    if (dataClassName == 'LookingForStatus') {
      return deserialize<_ik6o21dl.LookingForStatus>(data['data']);
    }
    if (dataClassName == 'LookingForView') {
      return deserialize<_iolskz1g.LookingForView>(data['data']);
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
    if (dataClassName == 'MyRequestsResult') {
      return deserialize<_ikbhvwpz.MyRequestsResult>(data['data']);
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
    if (dataClassName == 'RequestCard') {
      return deserialize<_ijnx3y4h.RequestCard>(data['data']);
    }
    if (dataClassName == 'RequestClaimView') {
      return deserialize<_i08cdwf9.RequestClaimView>(data['data']);
    }
    if (dataClassName == 'RequestDetail') {
      return deserialize<_id70y8li.RequestDetail>(data['data']);
    }
    if (dataClassName == 'RequestDraft') {
      return deserialize<_irx75y75.RequestDraft>(data['data']);
    }
    if (dataClassName == 'RequestMatch') {
      return deserialize<_i18p07lg.RequestMatch>(data['data']);
    }
    if (dataClassName == 'RequestMatchesResult') {
      return deserialize<_ixi1oitd.RequestMatchesResult>(data['data']);
    }
    if (dataClassName == 'RequestResult') {
      return deserialize<_ivz8mg5v.RequestResult>(data['data']);
    }
    if (dataClassName == 'RequestSearchResult') {
      return deserialize<_ihlcriku.RequestSearchResult>(data['data']);
    }
    if (dataClassName == 'Service') {
      return deserialize<_ip3yjp2m.Service>(data['data']);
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
    if (dataClassName == 'SettleRequestResult') {
      return deserialize<_i7cydsmp.SettleRequestResult>(data['data']);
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
    if (dataClassName == 'Auction') {
      return deserialize<_ic1ps7fk.Auction>(data['data']);
    }
    if (dataClassName == 'AuctionEvent') {
      return deserialize<_irek659e.AuctionEvent>(data['data']);
    }
    if (dataClassName == 'AuctionResult') {
      return deserialize<_io2wcnww.AuctionResult>(data['data']);
    }
    if (dataClassName == 'AuctionStatus') {
      return deserialize<_i3arxpje.AuctionStatus>(data['data']);
    }
    if (dataClassName == 'AuctionView') {
      return deserialize<_iup484e1.AuctionView>(data['data']);
    }
    if (dataClassName == 'Bid') {
      return deserialize<_isdz9m4y.Bid>(data['data']);
    }
    if (dataClassName == 'BidOutcome') {
      return deserialize<_i02siv2c.BidOutcome>(data['data']);
    }
    if (dataClassName == 'CategoriesResult') {
      return deserialize<_iu4pwvel.CategoriesResult>(data['data']);
    }
    if (dataClassName == 'Category') {
      return deserialize<_ir37zr0k.Category>(data['data']);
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
    if (dataClassName == 'Listing') {
      return deserialize<_iycp0oqx.Listing>(data['data']);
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
    if (dataClassName == 'Embedding') {
      return deserialize<_i2l87nvb.Embedding>(data['data']);
    }
    if (dataClassName == 'EmbeddingKind') {
      return deserialize<_i2mktkv4.EmbeddingKind>(data['data']);
    }
    if (dataClassName == 'MatchAlert') {
      return deserialize<_iy2f8dwt.MatchAlert>(data['data']);
    }
    if (dataClassName == 'MatchingFillReport') {
      return deserialize<_ixggd7ka.MatchingFillReport>(data['data']);
    }
    if (dataClassName == 'MatchingFillResult') {
      return deserialize<_isla6w3g.MatchingFillResult>(data['data']);
    }
    if (dataClassName == 'MatchingKindCount') {
      return deserialize<_ip0ta1wj.MatchingKindCount>(data['data']);
    }
    if (dataClassName == 'MatchingKindFill') {
      return deserialize<_i015cfq7.MatchingKindFill>(data['data']);
    }
    if (dataClassName == 'MatchingStatus') {
      return deserialize<_ixcqbrsz.MatchingStatus>(data['data']);
    }
    if (dataClassName == 'MatchingStatusResult') {
      return deserialize<_i0gtp9nx.MatchingStatusResult>(data['data']);
    }
    if (dataClassName == 'AdminMealDishRow') {
      return deserialize<_iv0yxre5.AdminMealDishRow>(data['data']);
    }
    if (dataClassName == 'AdminMealDishesResult') {
      return deserialize<_il1r0njd.AdminMealDishesResult>(data['data']);
    }
    if (dataClassName == 'MealAsk') {
      return deserialize<_i6vjv1tx.MealAsk>(data['data']);
    }
    if (dataClassName == 'MealAskResult') {
      return deserialize<_ilutsqjb.MealAskResult>(data['data']);
    }
    if (dataClassName == 'MealAskState') {
      return deserialize<_i3qupw0w.MealAskState>(data['data']);
    }
    if (dataClassName == 'MealAskView') {
      return deserialize<_i3f4iw3z.MealAskView>(data['data']);
    }
    if (dataClassName == 'MealDish') {
      return deserialize<_i73jvvym.MealDish>(data['data']);
    }
    if (dataClassName == 'MealDishView') {
      return deserialize<_i27vjm97.MealDishView>(data['data']);
    }
    if (dataClassName == 'MealOffer') {
      return deserialize<_ii79dlzl.MealOffer>(data['data']);
    }
    if (dataClassName == 'MealOfferResult') {
      return deserialize<_ipis6dez.MealOfferResult>(data['data']);
    }
    if (dataClassName == 'MealOfferState') {
      return deserialize<_i5ct8ccb.MealOfferState>(data['data']);
    }
    if (dataClassName == 'MealOfferView') {
      return deserialize<_i4q6ol24.MealOfferView>(data['data']);
    }
    if (dataClassName == 'MealPassResult') {
      return deserialize<_i9zj1tfz.MealPassResult>(data['data']);
    }
    if (dataClassName == 'MealPassView') {
      return deserialize<_ia0vn2uu.MealPassView>(data['data']);
    }
    if (dataClassName == 'MealPeriodView') {
      return deserialize<_ihh9vwna.MealPeriodView>(data['data']);
    }
    if (dataClassName == 'MealTrade') {
      return deserialize<_ilze854t.MealTrade>(data['data']);
    }
    if (dataClassName == 'MealTradeResult') {
      return deserialize<_iryeilkq.MealTradeResult>(data['data']);
    }
    if (dataClassName == 'MealTradeState') {
      return deserialize<_i7o6uqny.MealTradeState>(data['data']);
    }
    if (dataClassName == 'MealTradeView') {
      return deserialize<_ioz4cx58.MealTradeView>(data['data']);
    }
    if (dataClassName == 'MealType') {
      return deserialize<_ixf7ygm9.MealType>(data['data']);
    }
    if (dataClassName == 'MealsTodayResult') {
      return deserialize<_imlp01fi.MealsTodayResult>(data['data']);
    }
    if (dataClassName == 'Conversation') {
      return deserialize<_iv449end.Conversation>(data['data']);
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
    if (dataClassName == 'ConversationParticipant') {
      return deserialize<_iy5mf3wc.ConversationParticipant>(data['data']);
    }
    if (dataClassName == 'ConversationView') {
      return deserialize<_ii3y65f1.ConversationView>(data['data']);
    }
    if (dataClassName == 'Message') {
      return deserialize<_iehwo93n.Message>(data['data']);
    }
    if (dataClassName == 'MessageKind') {
      return deserialize<_in2a6trn.MessageKind>(data['data']);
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
    if (dataClassName == 'AuctionFollow') {
      return deserialize<_iyluubnb.AuctionFollow>(data['data']);
    }
    if (dataClassName == 'AuctionFollowSource') {
      return deserialize<_i97wbvux.AuctionFollowSource>(data['data']);
    }
    if (dataClassName == 'Notification') {
      return deserialize<_i04nwpv1.Notification>(data['data']);
    }
    if (dataClassName == 'NotificationKind') {
      return deserialize<_ihfeodge.NotificationKind>(data['data']);
    }
    if (dataClassName == 'NotificationListResult') {
      return deserialize<_ijtu1wmc.NotificationListResult>(data['data']);
    }
    if (dataClassName == 'NotificationSetting') {
      return deserialize<_izx2lnzd.NotificationSetting>(data['data']);
    }
    if (dataClassName == 'NotificationSubjectKind') {
      return deserialize<_ilkfkruk.NotificationSubjectKind>(data['data']);
    }
    if (dataClassName == 'NotificationView') {
      return deserialize<_ic8owd4q.NotificationView>(data['data']);
    }
    if (dataClassName == 'PushSubscription') {
      return deserialize<_i7zwuthc.PushSubscription>(data['data']);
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
    if (dataClassName == 'Photo') {
      return deserialize<_iigyfod7.Photo>(data['data']);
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
    if (dataClassName == 'Rating') {
      return deserialize<_iwzardvb.Rating>(data['data']);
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
    if (dataClassName == 'ListingView') {
      return deserialize<_izcnvh7u.ListingView>(data['data']);
    }
    if (dataClassName == 'RecommendedListings') {
      return deserialize<_irjmy5m3.RecommendedListings>(data['data']);
    }
    if (dataClassName == 'ServiceView') {
      return deserialize<_i4ywbjbk.ServiceView>(data['data']);
    }
    if (dataClassName == 'UserCategoryInterest') {
      return deserialize<_iwx3biam.UserCategoryInterest>(data['data']);
    }
    if (dataClassName == 'IdempotencyRecord') {
      return deserialize<_i5ger5tj.IdempotencyRecord>(data['data']);
    }
    if (dataClassName == 'Setting') {
      return deserialize<_i39cnb7t.Setting>(data['data']);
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
    if (dataClassName.startsWith('serverpod.')) {
      return _isp.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(10),
      });
    }
    return super.deserializeByClassName(data);
  }

  @override
  _is.Table? getTableForType(Type t) {
    {
      var table = _isp.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    switch (t) {
      case _ih639b2v.College:
        return _ih639b2v.College.t;
      case _ijw7zzll.Major:
        return _ijw7zzll.Major.t;
      case _iogtxnrm.Student:
        return _iogtxnrm.Student.t;
      case _iz2k992a.ActivityDay:
        return _iz2k992a.ActivityDay.t;
      case _ir6ru3i8.AdminAudit:
        return _ir6ru3i8.AdminAudit.t;
      case _i0ib5vuk.StaffInvite:
        return _i0ib5vuk.StaffInvite.t;
      case _i6441epm.AgentAudit:
        return _i6441epm.AgentAudit.t;
      case _iyzx3v88.AgentConnection:
        return _iyzx3v88.AgentConnection.t;
      case _ituadgc7.AuctionBidGrant:
        return _ituadgc7.AuctionBidGrant.t;
      case _ipb07khn.BidRequest:
        return _ipb07khn.BidRequest.t;
      case _i8pi4nai.Bookmark:
        return _i8pi4nai.Bookmark.t;
      case _i1ru33l3.AnswerCheck:
        return _i1ru33l3.AnswerCheck.t;
      case _im0dobe4.BountyClaim:
        return _im0dobe4.BountyClaim.t;
      case _i72n78kj.LookingForPost:
        return _i72n78kj.LookingForPost.t;
      case _iolskz1g.LookingForView:
        return _iolskz1g.LookingForView.t;
      case _ip3yjp2m.Service:
        return _ip3yjp2m.Service.t;
      case _ic1ps7fk.Auction:
        return _ic1ps7fk.Auction.t;
      case _isdz9m4y.Bid:
        return _isdz9m4y.Bid.t;
      case _ir37zr0k.Category:
        return _ir37zr0k.Category.t;
      case _iycp0oqx.Listing:
        return _iycp0oqx.Listing.t;
      case _i2l87nvb.Embedding:
        return _i2l87nvb.Embedding.t;
      case _iy2f8dwt.MatchAlert:
        return _iy2f8dwt.MatchAlert.t;
      case _i6vjv1tx.MealAsk:
        return _i6vjv1tx.MealAsk.t;
      case _i73jvvym.MealDish:
        return _i73jvvym.MealDish.t;
      case _ii79dlzl.MealOffer:
        return _ii79dlzl.MealOffer.t;
      case _ilze854t.MealTrade:
        return _ilze854t.MealTrade.t;
      case _iv449end.Conversation:
        return _iv449end.Conversation.t;
      case _iy5mf3wc.ConversationParticipant:
        return _iy5mf3wc.ConversationParticipant.t;
      case _iehwo93n.Message:
        return _iehwo93n.Message.t;
      case _iyluubnb.AuctionFollow:
        return _iyluubnb.AuctionFollow.t;
      case _i04nwpv1.Notification:
        return _i04nwpv1.Notification.t;
      case _izx2lnzd.NotificationSetting:
        return _izx2lnzd.NotificationSetting.t;
      case _i7zwuthc.PushSubscription:
        return _i7zwuthc.PushSubscription.t;
      case _iigyfod7.Photo:
        return _iigyfod7.Photo.t;
      case _iwzardvb.Rating:
        return _iwzardvb.Rating.t;
      case _izcnvh7u.ListingView:
        return _izcnvh7u.ListingView.t;
      case _i4ywbjbk.ServiceView:
        return _i4ywbjbk.ServiceView.t;
      case _iwx3biam.UserCategoryInterest:
        return _iwx3biam.UserCategoryInterest.t;
      case _i5ger5tj.IdempotencyRecord:
        return _i5ger5tj.IdempotencyRecord.t;
      case _i39cnb7t.Setting:
        return _i39cnb7t.Setting.t;
    }
    return null;
  }

  @override
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isp.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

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
    try {
      return _isp.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
