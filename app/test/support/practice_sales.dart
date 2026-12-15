// Test helper: the demo build's starting chats WITHOUT the demo student's practice chats about the listings of the
// practice sales (features/auth/data/demo_sales.dart). The tests of messaging and Looking For rules were written for a
// demo student whose Chat Archives start empty; they hand this in so their counts stay about what they test. The
// practice chats themselves are tested in test/features/sale_ratings_test.dart.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/demo_conversations.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';

/// Starts the chats as the demo build does, less the demo student's practice sale chats.
final Override withoutPracticeSaleChats = startingConversationsProvider.overrideWith((Ref ref) {
  final DateTime launchedAt = ref.read(wallClockProvider)();
  return List<Conversation>.unmodifiable(<Conversation>[
    ...demoConversations(launchedAt),
    ...demoCustomerConversations(launchedAt),
  ]);
});
