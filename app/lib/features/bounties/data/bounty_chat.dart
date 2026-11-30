// How a Looking For post is named in a conversation (SRS 3.7, Claiming A Bounty; 4.1.3, Conversations: "when a
// conversation began from an item, service, or Looking For entry, show that context"): as plain values, so the
// messages feature never has to import a post.
import '../../../core/router/route_paths.dart';
import '../../messages/data/conversation.dart';
import 'bounty.dart';

/// [bounty] as the subject of a conversation: "Looking For · Mini fridge", opening the post, and naming who asked.
ChatSubject bountyChatSubject(Bounty bounty) => ChatSubject(
  kind: ChatSubjectKind.lookingFor,
  id: bounty.id,
  title: bounty.title,
  route: RoutePaths.bounty(bounty.id),
  ownerId: bounty.ownerId,
);
