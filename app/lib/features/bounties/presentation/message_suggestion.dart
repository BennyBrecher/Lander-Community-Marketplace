// "Message seller" on a row of "Is it already on LCM?" (suggestions_sheet.dart): the shared message sheet, opened to
// whoever posted the thing suggested (a listing's seller, a service's owner), about that thing, with the request's
// own words already in the box for the student to change or send as they are. One tap to resolve the need without
// posting a request at all.
//
// The Bounty Board holds no listing and no service (AGENTS.md rule 7): a suggestion is plain values (its id, title,
// page, and who posted it), and the conversation is named with the same plain values the two worlds use themselves
// (messages/data/conversation.dart, ChatSubject), so the message lands in the SAME chat "Message seller" on the
// listing's own page would open.
//
// Send works as it does everywhere: this file hands the sheet's opening, its Send and its "Try again" to the one
// opener every "Message" button uses (messages/presentation/message_someone.dart, [showMessageSheetTo]), with the
// words to start the box with. (Until 2026-12-17 it carried a copy of that wiring, because the opener took no words.)
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../messages/data/conversation.dart';
import '../../messages/data/server_chat.dart';
import '../../messages/presentation/message_someone.dart';
import '../data/bounty.dart';
import '../data/bounty_draft.dart';
import '../data/bounty_suggestions.dart';

/// The first message a student sends about something suggested: what they typed on the request form, as one short
/// greeting. "Hi, I am looking for: Mini fridge for my dorm room. Anything that fits under a desk."
String requestWordsFor(BountyDraft draft) {
  final String title = draft.title.trim();
  final String details = draft.details.trim();
  final String asked = RegExp(r'[.!?]$').hasMatch(title) ? title : '$title.';
  return details.isEmpty ? 'Hi, I am looking for: $asked' : 'Hi, I am looking for: $asked $details';
}

/// What a suggestion is called as the subject of a conversation: the same kind, id, title and page its own world
/// names it with, so an earlier chat about it is continued.
ChatSubject suggestionChatSubject(KindedSuggestion suggestion) => ChatSubject(
      kind: suggestion.kind == BountyKind.item ? ChatSubjectKind.item : ChatSubjectKind.service,
      id: suggestion.match.id,
      title: suggestion.match.title,
      route: suggestion.match.route,
    );

/// Opens the message sheet to whoever posted [suggestion], about it, with [words] in the box.
Future<void> showMessageToSuggestion(
  BuildContext context, {
  required KindedSuggestion suggestion,
  required String words,
}) {
  final ProviderContainer container = ProviderScope.containerOf(context, listen: false);
  final MatchSuggestion m = suggestion.match;
  final bool item = suggestion.kind == BountyKind.item;
  // The server's listing answers name no seller: the sheet then says who they are to the listing.
  final bool named = m.ownerName.isNotEmpty;
  return showMessageSheetTo(
    context,
    peerId: m.ownerId,
    // Until the server names the other student, the new chat is called by what they are to the student.
    peerName: named ? m.ownerName : (item ? 'Seller' : 'Owner'),
    addressedAs: named ? null : (item ? 'the seller' : 'the owner'),
    subject: suggestionChatSubject(suggestion),
    startingText: words,
    // The server build: Chat Archives reads its list again, so the new chat carries the other student's name.
    onSent: () {
      if (usesServer && container.exists(serverChatProvider)) {
        unawaited(container.read(serverChatProvider).refreshList());
      }
    },
  );
}
