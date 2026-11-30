// How a service is named in a conversation (SRS 3.5; 4.1.3, Conversations: "when a conversation began from ... a
// service ... show that context"): as plain values, the kind, the id, the name and the flyer's address, so the
// messages feature never has to import a business.
import '../../../core/router/route_paths.dart';
import '../../messages/data/conversation.dart';
import 'business.dart';

/// [business] as the subject of a conversation: "Service · Fade Street", opening its flyer.
ChatSubject serviceChatSubject(Business business) => ChatSubject(
      kind: ChatSubjectKind.service,
      id: business.id,
      title: business.name,
      route: RoutePaths.service(business.id),
    );
