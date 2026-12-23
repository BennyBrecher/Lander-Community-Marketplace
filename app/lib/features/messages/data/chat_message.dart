// One message in a conversation, and whether LCM has accepted it yet (SRS 4.1.3, "Message status"; SRS 4.4,
// "Message exchange": the app never shows a message as sent until LCM has accepted it).
//
// Value-equal (its own `==` and `hashCode`) like every model a provider hands out, so a screen redraws only when a
// message really changed.
//
// A STATUS LINE is a message nobody typed: LCM itself writes it into a conversation to say that something happened
// between the two students ("Dov Brenner gave Tuesday's dinner to Ari Tennenbaum. Claimed 6:42 PM."). It is kept
// with the messages, in their order, and the conversation shows it as a small centred line of plain text: no
// bubble, no side. Any feature may have one written (MessagesWrites.statusLine); this feature does not know what
// they are about.
import 'package:flutter/foundation.dart';

import '../../../core/demo/outcome.dart';

/// Where a message stands on the sender's phone.
enum MessageStatus {
  /// Handed to LCM, no answer yet. Shown as "Sending…", never as sent.
  sending,

  /// LCM accepted it: it is stored and the other student has it.
  sent,

  /// It did not get through (no connection, a network filter). The words are kept so it can be sent again.
  failed,
}

/// The sender of a status line: LCM itself, which is nobody's account.
const String lcmSenderId = 'lcm';

@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.at,
    this.status = MessageStatus.sent,
    this.failure,
    this.bounty = false,
    this.statusLine = false,
  });

  /// Never changes; the same on both students' copies of the conversation.
  final String id;

  /// The account id of the student who wrote it.
  final String senderId;

  final String text;

  /// When it was written (the demo clock's time).
  final DateTime at;

  final MessageStatus status;

  /// Why it did not get through, while it is [MessageStatus.failed], so the page can say so (SRS 6.2: a network
  /// filter is named as such).
  final FailureReason? failure;

  /// True for a message that claims a Looking For post (SRS 3.7, "sent with BOUNTY metadata"). Slice 5 sets it; the
  /// conversation shows a "Bounty" tag on it.
  final bool bounty;

  /// True for a line LCM wrote itself (the top of this file): shown without a bubble, on neither student's side.
  final bool statusLine;

  /// The same message at [status] (with [failure] saying why, when it failed), with [text] when it was edited
  /// before trying again.
  ChatMessage copyWith({required MessageStatus status, FailureReason? failure, String? text, DateTime? at}) =>
      ChatMessage(
        id: id,
        senderId: senderId,
        text: text ?? this.text,
        at: at ?? this.at,
        status: status,
        failure: status == MessageStatus.failed ? failure : null,
        bounty: bounty,
        statusLine: statusLine,
      );

  @override
  bool operator ==(Object other) =>
      other is ChatMessage &&
      other.id == id &&
      other.senderId == senderId &&
      other.text == text &&
      other.at == at &&
      other.status == status &&
      other.failure == failure &&
      other.bounty == bounty &&
      other.statusLine == statusLine;

  @override
  int get hashCode => Object.hash(id, senderId, text, at, status, failure, bounty, statusLine);

  @override
  String toString() => 'ChatMessage($id, ${status.name}, "$text")';
}
