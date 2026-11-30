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
import 'agents/bid_request_status.dart' as _i8lfm64t;
import 'bookmarks/bookmark_target_kind.dart' as _ifljhz6n;
import 'businesses/looking_for_status.dart' as _ik6o21dl;
import 'businesses/service_status.dart' as _i8a1nub1;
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
import 'listings/listing_search_result.dart' as _i4yqqw9m;
import 'listings/listing_sort.dart' as _ita16vni;
import 'listings/listing_status.dart' as _ija20qpq;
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
import 'operations/system_status.dart' as _ijy4q1g0;
import 'photos/photo_purpose.dart' as _ip6eua7a;
import 'photos/photo_status.dart' as _inyq1lch;
import 'shared/action_result.dart' as _izix4pg5;
import 'shared/lcm_failure.dart' as _igem3nan;
import 'shared/outcome.dart' as _iuxtutzl;
import 'shared/outcome_code.dart' as _ie6uhax6;
export 'accounts/account_result.dart';
export 'accounts/account_view.dart';
export 'accounts/my_posts_result.dart';
export 'accounts/student_role.dart';
export 'agents/bid_request_status.dart';
export 'bookmarks/bookmark_target_kind.dart';
export 'businesses/looking_for_status.dart';
export 'businesses/service_status.dart';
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
export 'listings/listing_search_result.dart';
export 'listings/listing_sort.dart';
export 'listings/listing_status.dart';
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
export 'operations/system_status.dart';
export 'photos/photo_purpose.dart';
export 'photos/photo_status.dart';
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
          _isc.getType<_i8lfm64t.BidRequestStatus>,
          _isc.getType<_ifljhz6n.BookmarkTargetKind>,
          _isc.getType<_ik6o21dl.LookingForStatus>,
          _isc.getType<_i8a1nub1.ServiceStatus>,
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
          _isc.getType<_i4yqqw9m.ListingSearchResult>,
          _isc.getType<_ita16vni.ListingSort>,
          _isc.getType<_ija20qpq.ListingStatus>,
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
          _isc.getType<_ijy4q1g0.SystemStatus>,
          _isc.getType<_ip6eua7a.PhotoPurpose>,
          _isc.getType<_inyq1lch.PhotoStatus>,
          _isc.getType<_izix4pg5.ActionResult>,
          _isc.getType<_igem3nan.LcmFailure>,
          _isc.getType<_iuxtutzl.Outcome>,
          _isc.getType<_ie6uhax6.OutcomeCode>,
          _isc.getType<_izdtrbpe.AccountResult?>,
          _isc.getType<_i054pu60.AccountView?>,
          _isc.getType<_iq6j3n7c.MyPostsResult?>,
          _isc.getType<_idobj5w4.StudentRole?>,
          _isc.getType<_i8lfm64t.BidRequestStatus?>,
          _isc.getType<_ifljhz6n.BookmarkTargetKind?>,
          _isc.getType<_ik6o21dl.LookingForStatus?>,
          _isc.getType<_i8a1nub1.ServiceStatus?>,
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
          _isc.getType<_i4yqqw9m.ListingSearchResult?>,
          _isc.getType<_ita16vni.ListingSort?>,
          _isc.getType<_ija20qpq.ListingStatus?>,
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
          _isc.getType<_ijy4q1g0.SystemStatus?>,
          _isc.getType<_ip6eua7a.PhotoPurpose?>,
          _isc.getType<_inyq1lch.PhotoStatus?>,
          _isc.getType<_izix4pg5.ActionResult?>,
          _isc.getType<_igem3nan.LcmFailure?>,
          _isc.getType<_iuxtutzl.Outcome?>,
          _isc.getType<_ie6uhax6.OutcomeCode?>,
          _isc.getType<List<_ibqw6njw.ListingCard>>,
          _isc.getType<List<_itj1uida.CategoryView>>,
          _isc.getType<List<String>>,
          _isc.getType<List<int>>,
          _isc.getType<List<_ii3y65f1.ConversationView>>,
          _isc.getType<List<_ihqd1ayt.MessageView>>,
          _isc.getType<List<_ic8owd4q.NotificationView>>,
          _isc.getType<List<String>>,
          _isc.getType<List<String>?>,
        ],
        modules: const [],
        classNames: const [
          'AccountResult',
          'AccountView',
          'MyPostsResult',
          'StudentRole',
          'BidRequestStatus',
          'BookmarkTargetKind',
          'LookingForStatus',
          'ServiceStatus',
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
          'ListingSearchResult',
          'ListingSort',
          'ListingStatus',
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
          'SystemStatus',
          'PhotoPurpose',
          'PhotoStatus',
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
    if (t == _i8lfm64t.BidRequestStatus) {
      return _i8lfm64t.BidRequestStatus.fromJson(data) as T;
    }
    if (t == _ifljhz6n.BookmarkTargetKind) {
      return _ifljhz6n.BookmarkTargetKind.fromJson(data) as T;
    }
    if (t == _ik6o21dl.LookingForStatus) {
      return _ik6o21dl.LookingForStatus.fromJson(data) as T;
    }
    if (t == _i8a1nub1.ServiceStatus) {
      return _i8a1nub1.ServiceStatus.fromJson(data) as T;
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
    if (t == _i4yqqw9m.ListingSearchResult) {
      return _i4yqqw9m.ListingSearchResult.fromJson(data) as T;
    }
    if (t == _ita16vni.ListingSort) {
      return _ita16vni.ListingSort.fromJson(data) as T;
    }
    if (t == _ija20qpq.ListingStatus) {
      return _ija20qpq.ListingStatus.fromJson(data) as T;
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
    if (t == _ijy4q1g0.SystemStatus) {
      return _ijy4q1g0.SystemStatus.fromJson(data) as T;
    }
    if (t == _ip6eua7a.PhotoPurpose) {
      return _ip6eua7a.PhotoPurpose.fromJson(data) as T;
    }
    if (t == _inyq1lch.PhotoStatus) {
      return _inyq1lch.PhotoStatus.fromJson(data) as T;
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
    if (t == _isc.getType<_i8lfm64t.BidRequestStatus?>()) {
      return (data != null ? _i8lfm64t.BidRequestStatus.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ifljhz6n.BookmarkTargetKind?>()) {
      return (data != null ? _ifljhz6n.BookmarkTargetKind.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ik6o21dl.LookingForStatus?>()) {
      return (data != null ? _ik6o21dl.LookingForStatus.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i8a1nub1.ServiceStatus?>()) {
      return (data != null ? _i8a1nub1.ServiceStatus.fromJson(data) : null)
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
    if (t == _isc.getType<_ijy4q1g0.SystemStatus?>()) {
      return (data != null ? _ijy4q1g0.SystemStatus.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ip6eua7a.PhotoPurpose?>()) {
      return (data != null ? _ip6eua7a.PhotoPurpose.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_inyq1lch.PhotoStatus?>()) {
      return (data != null ? _inyq1lch.PhotoStatus.fromJson(data) : null) as T;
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
    if (t == List<_itj1uida.CategoryView>) {
      return (data as List)
              .map((e) => deserialize<_itj1uida.CategoryView>(e))
              .toList()
          as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == List<int>) {
      return (data as List).map((e) => deserialize<int>(e)).toList() as T;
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
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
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
      _i8lfm64t.BidRequestStatus => 'BidRequestStatus',
      _ifljhz6n.BookmarkTargetKind => 'BookmarkTargetKind',
      _ik6o21dl.LookingForStatus => 'LookingForStatus',
      _i8a1nub1.ServiceStatus => 'ServiceStatus',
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
      _i4yqqw9m.ListingSearchResult => 'ListingSearchResult',
      _ita16vni.ListingSort => 'ListingSort',
      _ija20qpq.ListingStatus => 'ListingStatus',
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
      _ijy4q1g0.SystemStatus => 'SystemStatus',
      _ip6eua7a.PhotoPurpose => 'PhotoPurpose',
      _inyq1lch.PhotoStatus => 'PhotoStatus',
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
      case _i8lfm64t.BidRequestStatus():
        return 'BidRequestStatus';
      case _ifljhz6n.BookmarkTargetKind():
        return 'BookmarkTargetKind';
      case _ik6o21dl.LookingForStatus():
        return 'LookingForStatus';
      case _i8a1nub1.ServiceStatus():
        return 'ServiceStatus';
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
      case _i4yqqw9m.ListingSearchResult():
        return 'ListingSearchResult';
      case _ita16vni.ListingSort():
        return 'ListingSort';
      case _ija20qpq.ListingStatus():
        return 'ListingStatus';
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
      case _ijy4q1g0.SystemStatus():
        return 'SystemStatus';
      case _ip6eua7a.PhotoPurpose():
        return 'PhotoPurpose';
      case _inyq1lch.PhotoStatus():
        return 'PhotoStatus';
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
    if (dataClassName == 'BidRequestStatus') {
      return deserialize<_i8lfm64t.BidRequestStatus>(data['data']);
    }
    if (dataClassName == 'BookmarkTargetKind') {
      return deserialize<_ifljhz6n.BookmarkTargetKind>(data['data']);
    }
    if (dataClassName == 'LookingForStatus') {
      return deserialize<_ik6o21dl.LookingForStatus>(data['data']);
    }
    if (dataClassName == 'ServiceStatus') {
      return deserialize<_i8a1nub1.ServiceStatus>(data['data']);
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
    if (dataClassName == 'ListingSearchResult') {
      return deserialize<_i4yqqw9m.ListingSearchResult>(data['data']);
    }
    if (dataClassName == 'ListingSort') {
      return deserialize<_ita16vni.ListingSort>(data['data']);
    }
    if (dataClassName == 'ListingStatus') {
      return deserialize<_ija20qpq.ListingStatus>(data['data']);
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
    if (dataClassName == 'SystemStatus') {
      return deserialize<_ijy4q1g0.SystemStatus>(data['data']);
    }
    if (dataClassName == 'PhotoPurpose') {
      return deserialize<_ip6eua7a.PhotoPurpose>(data['data']);
    }
    if (dataClassName == 'PhotoStatus') {
      return deserialize<_inyq1lch.PhotoStatus>(data['data']);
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
