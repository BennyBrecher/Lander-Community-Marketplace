// What a simulated student writes back (plan section 4, "Simulated replies"). There is no second phone in a class
// demo, so when you message one of the demo sellers or service owners (features/auth/data/people.dart), they answer
// by themselves a few seconds after LCM accepts your message (simulatedReplyDelay in core/demo/demo_simulation.dart).
//
// The lines are fixed and plain: one set per kind of conversation, used in order, the last one repeated. Nothing
// here pretends to understand what you wrote; the conversation page says the other student is simulated.
import 'conversation.dart';

/// The lines a simulated student uses, by what the conversation is about. The first answers your first message.
const Map<ChatSubjectKind, List<String>> simulatedReplies = <ChatSubjectKind, List<String>>{
  ChatSubjectKind.item: <String>[
    "Hi! Yes, it's still available. When could you pick it up?",
    'That works for me. Meet at the pickup spot?',
    'Sounds good, see you then.',
  ],
  ChatSubjectKind.service: <String>[
    'Thanks for reaching out! What day and time work for you this week?',
    'Great, I can do that. I will see you then.',
    'Sounds good.',
  ],
  ChatSubjectKind.lookingFor: <String>[
    'Thanks for answering my post! Can you tell me a bit more about it?',
    'That sounds like what I need. When can we meet?',
    'Sounds good.',
  ],
  // A conversation LCM opened with a status line (chat_message.dart): the lines fit whatever it is about.
  ChatSubjectKind.other: <String>[
    'Sure thing!',
    'Sounds good.',
  ],
};

/// What a simulated student who CLAIMED your Looking For post writes (slice 5): the first line is their claim, the
/// rest answer you.
const List<String> simulatedClaimerLines = <String>[
  'Hi! I saw your Looking For post. I think I can help with that.',
  'Great. When works for you?',
  'Sounds good, see you then.',
];

/// What a simulated student who wrote to YOU about your service answers when you write back (the demo business
/// owner's made-up conversations, demo_conversations.dart): they are the customer, not the one offering.
const List<String> simulatedCustomerLines = <String>[
  'Thanks! That works for me.',
  'Great, see you then.',
  'Sounds good.',
];

/// The line a simulated student sends in a conversation about [kind] when they have already sent [sentBefore]
/// messages in it. [claimer] is true when the conversation is about a Looking For post they claimed (someone else's
/// request), so they answer as the helper, not as the one asking. [customer] is true when it is about a service
/// that is not theirs, so they answer as the one asking about it.
String simulatedReply(ChatSubjectKind kind, int sentBefore, {bool claimer = false, bool customer = false}) {
  final List<String> lines =
      claimer ? simulatedClaimerLines : (customer ? simulatedCustomerLines : simulatedReplies[kind]!);
  return lines[sentBefore < lines.length ? sentBefore : lines.length - 1];
}
