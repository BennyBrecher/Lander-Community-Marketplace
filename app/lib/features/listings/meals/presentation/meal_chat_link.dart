// Opening the two students' chat about a meal, from the pass and from Home's row.
//
// In the server build the conversation was made by the SERVER a moment ago (its status line is the chat's first
// message), so the app may not hold it yet: Chat Archives reads its list again first, and the conversation is there
// when its page opens. The practice copy holds it already.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/backend/backend.dart';
import '../../../../core/router/route_paths.dart';
import '../../../messages/data/server_chat.dart';

/// Opens the conversation [conversationId] over the page in front.
void openMealChat(BuildContext context, WidgetRef ref, String conversationId) {
  if (usesServer) unawaited(ref.read(serverChatProvider).refreshList());
  unawaited(context.push(RoutePaths.chat(conversationId)));
}
