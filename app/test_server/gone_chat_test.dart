// A chat about something that is gone for good, in the SERVER build (export F, spec 4.8): LCM deletes a taken-down
// listing or service after its days and an old meal after 30, and the chats about them stay. The chat's title then
// says what is gone ("Item no longer available", "Service…", "Post…", "Meal…"), where every kind used to read "No
// longer available" after its kind's word ("Item · No longer available"): the server's row translated, then the
// Chats list and the open chat on a 390-wide phone and in a 1280-wide laptop window.
// Run with the command in README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/messages/data/serverpod_chat_api.dart';
import 'package:lcm/features/messages/presentation/message_someone.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/dashboard_driver.dart';
import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

/// One conversation as the server lists it: about [kind] number 40, whose title the server still has ([title]) or
/// no longer has (null: the thing is gone).
api.ConversationView _row(int id, api.ConversationContextKind kind, {String? title}) => api.ConversationView(
      id: id,
      contextKind: kind,
      contextId: 40,
      contextTitle: title,
      contextAvailable: false,
      otherStudentId: 31,
      otherUsername: 'covy',
      lastMessageAt: noon.toUtc(),
      lastMessagePreview: 'Still have it?',
      lastMessageSenderId: 12,
      unreadCount: 0,
    );

/// What each kind of chat says once its subject is gone.
const Map<api.ConversationContextKind, String> _gone = <api.ConversationContextKind, String>{
  api.ConversationContextKind.listing: 'Item no longer available',
  api.ConversationContextKind.service: 'Service no longer available',
  api.ConversationContextKind.looking_for: 'Post no longer available',
  api.ConversationContextKind.meal: 'Meal no longer available',
};

/// sara's Chat Archives: one chat of each kind whose subject is gone (ids 501 to 504), and one about a listing
/// that is still there (505).
FakeChat _chats() {
  int id = 500;
  ChatSummary summary(api.ConversationView row) => ChatSummary(
        id: '${row.id}',
        peerId: '31',
        peerName: 'covy',
        subject: ServerpodChatApi.subjectOf(row),
        lastAt: noon,
        lastText: 'Still have it?',
        lastSenderId: '12',
        unread: 0,
        pinned: false,
      );
  return FakeChat()
    ..list = <ChatSummary>[
      for (final api.ConversationContextKind kind in _gone.keys) summary(_row(id += 1, kind)),
      summary(_row(505, api.ConversationContextKind.listing, title: 'Desk lamp')),
    ];
}

List<Override> _fakes() => <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(FakeListings()),
      chatApiProvider.overrideWithValue(_chats()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
    ];

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

String? _said(WidgetTester tester, Finder within) =>
    tester.widget<Text>(find.descendant(of: within, matching: find.byType(Text), matchRoot: true).first).data;

void main() {
  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  group('FA 4.8, what the server sends', () {
    test('no title: the subject is gone, and the chat\'s title says what is gone', () {
      for (final MapEntry<api.ConversationContextKind, String> e in _gone.entries) {
        final ChatSubject subject = ServerpodChatApi.subjectOf(_row(1, e.key));
        expect(subject.gone, isTrue, reason: e.key.name);
        expect(subjectLine(subject), e.value, reason: 'the whole line, with no "Item · " in front');
        expect(subject.title, e.value);
        expect(subject.id, '40', reason: 'what it was about is still named by its number');
      }
    });

    test('a title: the subject is there, and the line is its kind and its name, as before', () {
      const Map<api.ConversationContextKind, String> lines = <api.ConversationContextKind, String>{
        api.ConversationContextKind.listing: 'Item · Desk lamp',
        api.ConversationContextKind.service: 'Service · Desk lamp',
        api.ConversationContextKind.looking_for: 'Looking For · Desk lamp',
        api.ConversationContextKind.meal: 'Meal · Desk lamp',
      };
      for (final MapEntry<api.ConversationContextKind, String> e in lines.entries) {
        final ChatSubject subject = ServerpodChatApi.subjectOf(_row(1, e.key, title: 'Desk lamp'));
        expect(subject.gone, isFalse, reason: e.key.name);
        expect(subject.title, 'Desk lamp');
        expect(subjectLine(subject), e.value);
      }
    });

    test('the old words are gone: no kind reads "No longer available" after its kind\'s word', () {
      for (final api.ConversationContextKind kind in api.ConversationContextKind.values) {
        final String line = subjectLine(ServerpodChatApi.subjectOf(_row(1, kind)));
        expect(line, isNot(contains('·')), reason: kind.name);
        expect(line, isNot(contains('No longer available')), reason: kind.name);
        expect(line, endsWith(' no longer available'), reason: kind.name);
      }
    });
  });

  group('FA 4.8, the pages', () {
    setUpAll(loadRealFontOnPhone);

    testOnPhone('phone: Chat Archives names what is gone on each row, and the open chat says it on its chip', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, now: noon, overrides: _fakes());
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(390, 844) * 3;
      await tester.pumpAndSettle();
      await tester.tap(tab('Chats'));
      await tester.pumpAndSettle();
      int id = 500;
      for (final String words in _gone.values) {
        id += 1;
        expect(_said(tester, _keyed('chat-subject-$id')), words);
        // The whole of it shows: the row is wide enough for the longest of the four.
        final Finder line = _keyed('chat-subject-$id');
        expect(tester.getSize(line).width, lessThanOrEqualTo(390));
      }
      expect(_said(tester, _keyed('chat-subject-505')), 'Item · Desk lamp');
      expect(find.textContaining('· No longer available', skipOffstage: false), findsNothing);

      await openAddress(tester, RoutePaths.chat('502'));
      expect(_said(tester, _keyed('chat-subject')), 'Service no longer available');
      expect(find.bySemanticsLabel('About Service no longer available. Opens it.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('laptop: the list pane names what is gone, and so does the open chat\'s link', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, now: noon, overrides: _fakes());
      await useWindow(tester, const Size(1280, 800));
      await openAddress(tester, RoutePaths.chat('501'));
      int id = 500;
      for (final String words in _gone.values) {
        id += 1;
        expect(_said(tester, _keyed('chat-subject-$id')), words);
      }
      expect(_said(tester, _keyed('chat-subject-505')), 'Item · Desk lamp');
      expect(_said(tester, _keyed('chat-subject')), 'Item no longer available');
      expect(find.textContaining('· No longer available', skipOffstage: false), findsNothing);
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  });
}
