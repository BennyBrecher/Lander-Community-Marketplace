// "Message seller" on an item and "Message" on a service's flyer both come here (SRS 3.5, Sending A Message). It
// opens the shared message sheet (core/widgets/message_sheet.dart) and wires its Send to LCM's messages: the words go
// into a conversation about that item or service, the other student is told, and "Open chat" opens it.
//
// Listings and businesses import this file; it imports neither of them. They hand it plain values: who the message
// is to and a ChatSubject (what it is about, and the page that opens it).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_simulation.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/message_sheet.dart';
import '../../auth/data/people.dart';
import '../data/conversation.dart';
import '../data/messages_repository.dart';

/// The quiet line on the message sheet that says what the demo does with the message. Plan 2.7: the sheet stops
/// saying "nothing was sent", because now something is, in the phone's memory. [laptop] is true in a laptop-width
/// window, where the message is written in a dialog and the device is not called a phone.
String demoPeerNote(String peerId, String peerName, {required bool repliesOn, bool laptop = false}) {
  if (!isSimulatedPerson(peerId)) {
    return laptop
        ? 'Demo: messages stay on this device. Sign in as $peerName to read it and answer.'
        : 'Demo: messages stay on this phone. Sign in as $peerName to read it and answer.';
  }
  return repliesOn
      ? 'Demo: $peerName is a simulated student and answers by themselves.'
      : 'Demo: $peerName is a simulated student; their answers are off in Settings.';
}

/// The line under the sheet's title: "Item · Desk lamp". A subject with no word of its own is its title alone, and
/// one that is gone for good says what is gone ("Item no longer available").
String subjectLine(ChatSubject subject) {
  if (subject.gone) return subject.goneWords;
  final String label = subject.kindLabel;
  return label.isEmpty ? subject.title : '$label · ${subject.title}';
}

/// Opens the message sheet to [peerName] (account [peerId]) about [subject]. Send really sends; after a failure,
/// "Try again" sends the same message again (with any words changed in the box), so nothing is written twice.
///
/// Slice 5, a Looking For claim (SRS 3.7, Claiming A Bounty): [bounty] tags the message ("sent with BOUNTY
/// metadata"), and [beforeSend] is asked first, each time until a message is on its way: it records the claim and
/// answers with an Outcome, and a refusal ("this request was settled a moment ago") is shown instead of sending.
///
/// For "Message seller" on a row of "Is it already on LCM?" (bounties/presentation/message_suggestion.dart), which
/// used to carry a copy of this wiring: [startingText] is in the box when the sheet opens, for the student to change
/// or send as it is. [addressedAs] is what the sheet calls the other student when it has no name for them ("the
/// seller": the server's listing answers name nobody); the new chat is still named [peerName]. [onSent] runs each
/// time a message got through.
Future<void> showMessageSheetTo(
  BuildContext context, {
  required String peerId,
  required String peerName,
  required ChatSubject subject,
  bool bounty = false,
  Outcome Function()? beforeSend,
  String startingText = '',
  String? addressedAs,
  VoidCallback? onSent,
}) {
  final ProviderContainer container = ProviderScope.containerOf(context, listen: false);
  final GoRouter router = GoRouter.of(context);
  final String to = addressedAs ?? peerName;
  SendAttempt? last;

  Future<Outcome> send(String text) {
    final MessagesWrites writes = container.read(messagesWritesProvider);
    final SendAttempt? before = last;
    final bool retrying = before?.conversationId != null && before?.messageId != null;
    if (!retrying && beforeSend != null && text.trim().isNotEmpty) {
      final Outcome gate = beforeSend();
      if (!gate.succeeded) return Future<Outcome>.value(gate);
    }
    final SendAttempt attempt = retrying
        ? writes.retry(before!.conversationId!, before.messageId!, text: text)
        : writes.send(peerId: peerId, peerName: peerName, subject: subject, text: text, bounty: bounty);
    last = attempt;
    if (onSent == null) return attempt.outcome;
    return attempt.outcome.then((Outcome outcome) {
      if (outcome.succeeded) onSent();
      return outcome;
    });
  }

  return showMessageSheet(
    context,
    to: to,
    about: subjectLine(subject),
    // The server build sends to a real student, so the line says what really happens. (A sentence starts with a
    // capital: "The seller gets your message".)
    note: usesServer
        ? '${addressedAs == null ? peerName : '${to[0].toUpperCase()}${to.substring(1)}'} gets your message on LCM. '
            'Their answer shows in your Chats.'
        : demoPeerNote(
            peerId,
            to,
            repliesOn: container.read(simulatedStudentsProvider),
            laptop: isDesktopWidth(context),
          ),
    initialText: startingText,
    onSend: send,
    onOpenChat: (String id) => unawaited(router.push(RoutePaths.chat(id))),
    heading: bounty ? 'Claim Bounty' : null,
    sentTitle: bounty ? 'Claim sent' : 'Message sent',
  );
}
