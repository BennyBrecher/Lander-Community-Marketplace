// Helpers the tests of the hourly clean-up share (export F, spec section 3): a fingerprint of every table, for
// "a count-only run leaves every table as it was", the clean-up's printed lines, and a chat both students deleted.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/shared/housekeeping.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

/// Every table of LCM's as it stands now: its name, with how many rows it has and a hash of all of them. Two
/// answers are equal exactly when no row of any table was added, changed or removed in between. Serverpod's own
/// tables (its session log, its health figures) are left out: they change by themselves.
Future<Map<String, String>> tableFingerprints(Session session) async {
  final tables = await session.db.unsafeQuery(
    "SELECT tablename FROM pg_tables WHERE schemaname = 'public' "
    r"AND tablename NOT LIKE 'serverpod\_%' ORDER BY tablename",
  );
  final prints = <String, String>{};
  for (final row in tables) {
    final table = row[0] as String;
    final print = await session.db.unsafeQuery(
      'SELECT count(*), '
      "md5(COALESCE(string_agg(t::text, '|' ORDER BY t::text), '')) "
      'FROM "$table" t',
    );
    prints[table] = '${print.first[0]} rows, ${print.first[1]}';
  }
  return prints;
}

/// Keeps the clean-up's lines while a test runs, instead of printing them.
class HousekeeperLines {
  /// What went to standard output, and what went to standard error.
  final List<String> said = [];
  final List<String> complained = [];

  final _usualSay = Housekeeping.say;
  final _usualComplain = Housekeeping.complain;

  /// Starts keeping the lines. Hand [stop] to tearDown.
  void listen() {
    said.clear();
    complained.clear();
    Housekeeping.say = said.add;
    Housekeeping.complain = complained.add;
  }

  void stop() {
    Housekeeping.say = _usualSay;
    Housekeeping.complain = _usualComplain;
  }
}

/// The chat helpers of one test group: its endpoints and the session its rows are read through.
class ChatTools {
  ChatTools(this.endpoints, this.session);

  final TestEndpoints endpoints;
  final Session session;

  /// [who] writes [text] in the chat.
  Future<SendMessageResult> say(
    TestStudent who,
    int chatId, [
    String text = 'Sounds good.',
  ]) async {
    final sent = await endpoints.chat.sendMessage(
      who.calls,
      chatId,
      text,
      requestId(),
    );
    return sent;
  }

  /// [who] deletes the chat for themselves.
  Future<void> deleteFor(TestStudent who, int chatId) async {
    final done = await endpoints.chat.deleteMyConversation(who.calls, chatId);
    expect(done.outcome.code, OutcomeCode.success);
  }

  /// Makes every message of the chat so far [age] old, the way a test makes an auction due: by writing the date.
  Future<void> age(
    int chatId, [
    Duration age = const Duration(hours: 25),
  ]) async {
    final at = DateTime.now().toUtc().subtract(age);
    await Message.db.updateWhere(
      session,
      columnValues: (t) => [t.createdAt(at)],
      where: (t) => t.conversationId.equals(chatId),
    );
  }

  /// Both students delete the chat, and its messages are made a day and an hour old: what the clean-up looks for.
  Future<void> goneForBoth(
    int chatId,
    TestStudent one,
    TestStudent other,
  ) async {
    await deleteFor(one, chatId);
    await deleteFor(other, chatId);
    await age(chatId);
  }

  Future<bool> exists(int chatId) async =>
      await Conversation.db.findById(session, chatId) != null;

  Future<int> messageCount(int chatId) => Message.db.count(
    session,
    where: (t) => t.conversationId.equals(chatId),
  );

  /// How many notices there are about the chat itself.
  Future<int> noticeCount(int chatId) => Notification.db.count(
    session,
    where: (t) =>
        t.subjectKind.equals(NotificationSubjectKind.conversation) &
        t.subjectId.equals(chatId),
  );
}
