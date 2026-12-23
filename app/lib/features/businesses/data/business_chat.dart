// How a service is named in a conversation (SRS 3.5; 4.1.3, Conversations: "when a conversation began from ... a
// service ... show that context"): as plain values, the kind, the id, the name and the flyer's address, so the
// messages feature never has to import a business.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/route_paths.dart';
import '../../auth/data/session.dart';
import '../../messages/data/chat_message.dart';
import '../../messages/data/conversation.dart';
import '../../messages/data/messages_repository.dart';
import 'business.dart';

/// [business] as the subject of a conversation: "Service · Fade Street", opening its flyer.
ChatSubject serviceChatSubject(Business business) => ChatSubject(
      kind: ChatSubjectKind.service,
      id: business.id,
      title: business.name,
      route: RoutePaths.service(business.id),
    );

/// The signed-in student's chats about services, each as "service id : how many people wrote in it", sorted. It
/// changes when such a chat starts and when the other side first answers: the moments a service's "message the owner
/// first" can turn into "rate it". service_ratings_providers.dart reads it, so a service's page asks for its ratings
/// again (and so whether the student may rate) while the chat was open over it, and shows the answer on coming back.
/// The same in both builds: the server build's chats are fetched and kept fresh by the messages feature.
final Provider<String> serviceChatProgressProvider = Provider<String>((Ref ref) {
  final String? me = ref.watch(signedInStudentIdProvider);
  if (me == null) return '';
  return ref.watch(
    messagesStoreProvider.select((List<Conversation> all) {
      final List<String> progress = <String>[
        for (final Conversation c in all)
          if (c.ownerId == me && c.subject.kind == ChatSubjectKind.service)
            '${c.subject.id}:${<String>{for (final ChatMessage m in c.messages) m.senderId}.length}',
      ]..sort();
      return progress.join(',');
    }),
  );
});
