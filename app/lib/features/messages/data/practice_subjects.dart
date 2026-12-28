// What the PRACTICE copy's chats need to know of the worlds the messages feature may not import (AGENTS.md rule 7):
// whether the listing, service or meal a chat is about is gone for good. The router, the one file that reaches them
// all, fills it in as the app opens. The server build leaves it empty: there the server sends no title for a subject
// that is gone (serverpod_chat_api.dart).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'conversation.dart';

class PracticeSubjects {
  /// True once [subject] is gone for good, followed by whoever asks with a provider's own [Ref].
  bool Function(Ref ref, ChatSubject subject)? isGone;
}

final Provider<PracticeSubjects> practiceSubjectsProvider =
    Provider<PracticeSubjects>((Ref ref) => PracticeSubjects());

/// [copy] as its owner reads it now: with its subject marked gone once it is (export F, spec 4.8). The store keeps the
/// subject as it was when the chat began, so a clock set back brings its name back.
Conversation asItStands(Ref ref, Conversation copy) {
  final bool gone = ref.watch(practiceSubjectsProvider).isGone?.call(ref, copy.subject) ?? false;
  return gone ? copy.copyWith(subject: copy.subject.asGone()) : copy;
}
