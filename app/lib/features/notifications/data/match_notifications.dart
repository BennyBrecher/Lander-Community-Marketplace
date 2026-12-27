// The practice copy's notice that a new listing or service may answer a student's own open Looking For request, in the server
// build's words (server_notification_words.dart, requestMatchServerTitle).
import '../../settings/data/notification_settings.dart';
import 'notifications_repository.dart';

extension MatchNotifications on NotificationsStore {
  /// Tells [requesterId] that [thingTitle], a new [what] ("listing", "service") of [posterId]'s, may match their request. It
  /// opens the listing or the service.
  void mayMatchRequest({
    required String requesterId,
    required String posterId,
    required String requestTitle,
    required String what,
    required String thingTitle,
    required String route,
  }) =>
      raise(
        recipientId: requesterId,
        kind: NotificationKind.lookingFor,
        title: 'A new $what may match your request \u201C$requestTitle\u201D',
        body: thingTitle,
        route: route,
        actorId: posterId,
      );
}
