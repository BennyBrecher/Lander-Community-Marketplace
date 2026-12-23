// The practice copy's notice that a new listing may answer a student's own open Looking For request, in the server
// build's words (server_notification_words.dart, requestMatchServerTitle).
import '../../settings/data/notification_settings.dart';
import 'notifications_repository.dart';

extension MatchNotifications on NotificationsStore {
  /// Tells [requesterId] that [listingTitle], just posted by [posterId], may match their request. It opens the listing.
  void mayMatchRequest({
    required String requesterId,
    required String posterId,
    required String requestTitle,
    required String listingTitle,
    required String route,
  }) =>
      raise(
        recipientId: requesterId,
        kind: NotificationKind.lookingFor,
        title: 'A new listing may match your request \u201C$requestTitle\u201D',
        body: listingTitle,
        route: route,
        actorId: posterId,
      );
}
