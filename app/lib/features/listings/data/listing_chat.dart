// How a listing is named in a conversation (SRS 3.5; 4.1.3, Conversations: "when a conversation began from an
// item ... show that context"): as plain values, the kind, the id, the title and the page address, so the messages
// feature never has to import a listing.
import '../../../core/router/route_paths.dart';
import '../../messages/data/conversation.dart';
import 'listing.dart';
import 'listing_words.dart';

/// [listing] as the subject of a conversation: "Item · Desk lamp", opening the listing's page.
ChatSubject listingChatSubject(Listing listing) => ChatSubject(
      kind: ChatSubjectKind.item,
      id: listing.id,
      title: displayTitle(listing),
      route: RoutePaths.listing(listing.id),
    );

/// The chat message an offer becomes (plan 2.7: "Make offer" is not in the SRS, so an offer is sent as a message to
/// the seller): "Offer: $40".
String offerMessage(String amount) => 'Offer: $amount';
