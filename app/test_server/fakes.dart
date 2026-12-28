// Stand-ins for Keycloak and Serverpod, for the tests of the SERVER build (README.md in this folder). Each fills in
// one of the small interfaces the app's server code is written against, and keeps a note of what it was asked.
import 'dart:async';

import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/majors.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/home_feed.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/data/server_search.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/server_chat.dart';

const String collegeId = 'college-1';
const String collegeName = 'Lander College for Men';

const SignedIn sara = SignedIn(
  subject: '7d0c',
  email: 'sara@student.touro.edu',
  emailVerified: true,
  username: 'sara_k',
  firstName: 'Sara',
  lastName: 'Klein',
);

Account saraAccount({String major = ''}) => Account(
      id: '12',
      username: 'sara_k',
      tenantId: collegeId,
      email: 'sara@student.touro.edu',
      major: major,
      name: 'Sara Klein',
    );

final DateTime noon = DateTime(2026, 11, 30, 12);

/// A listing another student (covy, id 31) posted.
Listing lamp({
  String id = '40',
  String title = 'Desk lamp',
  String sellerName = 'covy',
  RatingSummary? sellerRating,
}) =>
    Listing(
      id: id,
      title: title,
      price: 15,
      categorySlug: otherCategorySlug,
      condition: ListingCondition.good,
      description: 'Works well.',
      seller: Seller(id: '31', name: sellerName, major: '', verified: true, rating: sellerRating),
      pickupSpot: '',
      postedAt: noon,
      photoCount: 0,
      tenantId: collegeId,
    );

class FakeGateway implements SignInGateway {
  FakeGateway({this.remembered});

  SignedIn? remembered;
  final List<String> calls = <String>[];

  @override
  Future<SignedIn?> start() async => remembered;

  @override
  Stream<SignedIn?> get changes => const Stream<SignedIn?>.empty();

  @override
  Future<void> signIn({bool createAccount = false, Uri? returnTo}) async =>
      calls.add(createAccount ? 'sign-up' : 'sign-in');

  @override
  Future<void> signOut() async {
    calls.add('sign-out');
    remembered = null;
  }

  @override
  Future<String?> accessToken({bool forceRenew = false}) async => remembered == null ? null : 'token';
}

class FakeProfiles implements ProfileService {
  FakeProfiles({this.onboarded = true, this.refusal, this.rating});

  bool onboarded;
  String? major;

  /// The student's own rating the profile carries (the server's ratingSum and ratingCount), or null for none.
  RatingSummary? rating;

  /// Set to make LCM refuse the person a profile, with this sentence.
  String? refusal;

  @override
  Future<ProfileAnswer> me(SignedIn who) async {
    asked += 1;
    final String? no = refusal;
    if (no != null) return ProfileRefused(no);
    // The real service notes the college as it reads the profile (serverpod_profile_service.dart).
    rememberTenant(
      const Tenant(id: collegeId, name: collegeName, shortName: collegeName, emailDomains: <String>['student.touro.edu']),
    );
    return ProfileFound(
      account: saraAccount(major: major ?? ''),
      onboarded: onboarded,
      collegeName: collegeName,
      rating: rating,
    );
  }

  /// Set to make the next Done, or the next change of the major, answer this instead of saving.
  Outcome? nextMajorAnswer;

  /// How many times the profile was read, and every major sent, at Done or from Account.
  int asked = 0;
  final List<String> sentMajors = <String>[];

  Outcome _save(String major) {
    sentMajors.add(major);
    final Outcome? answer = nextMajorAnswer;
    nextMajorAnswer = null;
    if (answer != null) return answer;
    this.major = major;
    return const Succeeded();
  }

  @override
  Future<Outcome> completeOnboarding({required String major}) async {
    final Outcome saved = _save(major);
    if (saved.succeeded) onboarded = true;
    return saved;
  }

  @override
  Future<Outcome> changeMajor(String major) async => _save(major);

  /// What listMajors answers: the "server's" list, or null for a call that did not get through.
  List<Major>? majorList;

  /// How many times the list was asked for.
  int majorFetches = 0;

  @override
  Future<List<Major>?> majors() async {
    majorFetches += 1;
    return majorList;
  }
}

class FakeListings implements ListingsApi {
  FakeListings([List<Listing>? up]) : up = up ?? <Listing>[];

  /// What is up on the "server".
  final List<Listing> up;

  /// Up on the "server" too, but older than the newest listings Home is given: only a search, or the listing's own
  /// page, finds one of these.
  final List<Listing> older = <Listing>[];
  final List<String> requestIds = <String>[];

  /// Every search that arrived, in order: the question, and the page marker it carried (null = the first page).
  final List<({ListingSearchRequest request, String? cursor})> searches =
      <({ListingSearchRequest request, String? cursor})>[];

  /// What a search answers. A test sets it; left alone, a search finds nothing.
  FutureOr<ListingSearchAnswer> Function(ListingSearchRequest request, String? cursor) onSearch =
      (ListingSearchRequest request, String? cursor) => const ListingSearchAnswer.page(<Listing>[]);

  /// The student's own taken-down listings on the "server", the latest taken down first, as listMyTakenDownListings
  /// answers them. A take-down here (delist) does not add to it; a test puts its rows in.
  final List<TakenDownListing> takenDown = <TakenDownListing>[];

  /// How many times the taken-down listings were asked for.
  int takenDownFetches = 0;

  /// Set to make listMyTakenDownListings not get through.
  bool takenDownFails = false;

  /// Set to make the next create answer this instead of posting.
  Outcome? nextCreate;
  int _nextId = 50;

  /// What listCategories answers: the "server's" category list, or null for a call that did not get through.
  List<CatalogCategory>? categoryList;

  /// How many times the category list was asked for.
  int categoryFetches = 0;

  @override
  Future<List<CatalogCategory>?> categories() async {
    categoryFetches += 1;
    return categoryList;
  }

  @override
  Future<List<Listing>?> newest({required String tenantId}) async => List<Listing>.of(up);

  /// What recommendedListings answers, given how many cards were asked for. Left alone it does not come, as from a
  /// server too old to know the call: Home then works its first row out itself.
  FutureOr<RecommendedRow?> Function(int limit) onRecommended = (int _) => null;

  /// How many cards each ask for the first row wanted, in order.
  final List<int> recommendedAsks = <int>[];

  @override
  Future<RecommendedRow?> recommended({required int limit, required String tenantId}) async {
    recommendedAsks.add(limit);
    return onRecommended(limit);
  }

  @override
  Future<List<TakenDownListing>?> mineTakenDown({required String tenantId}) async {
    takenDownFetches += 1;
    return takenDownFails ? null : List<TakenDownListing>.of(takenDown);
  }

  /// Every listing the student ever posted on the "server", as listMyPosts answers. A test puts its rows in.
  final List<Listing> posted = <Listing>[];

  @override
  Future<List<Listing>?> mine({required String tenantId}) async => List<Listing>.of(posted);

  @override
  Future<ListingSearchAnswer> search(
    ListingSearchRequest request, {
    String? cursor,
    required String tenantId,
  }) async {
    searches.add((request: request, cursor: cursor));
    return onSearch(request, cursor);
  }

  @override
  Future<ListingAnswer> detail(String id, {required String tenantId}) async {
    for (final Listing l in <Listing>[...up, ...older]) {
      if (l.id == id) return ListingAnswer.found(l);
    }
    return const ListingAnswer.gone();
  }

  @override
  Future<Outcome> create(ListingDraft draft, {required String requestId}) async {
    requestIds.add(requestId);
    final Outcome? refusal = nextCreate;
    if (refusal != null) {
      nextCreate = null;
      return refusal;
    }
    final String id = '${_nextId++}';
    up.insert(
      0,
      Listing(
        id: id,
        title: draft.title.trim(),
        price: draft.isFree ? 0 : draft.price!,
        categorySlug: draft.categorySlug!,
        condition: draft.condition,
        description: draft.description,
        seller: const Seller(id: '12', name: 'sara_k', major: '', verified: true),
        pickupSpot: '',
        postedAt: noon,
        photoCount: 0,
        tenantId: collegeId,
      ),
    );
    return Succeeded(id: id);
  }

  @override
  Future<Outcome> update(String id, ListingDraft draft) async => const Succeeded();

  @override
  Future<Outcome> delist(String id) async {
    up.removeWhere((Listing l) => l.id == id);
    return const Succeeded();
  }
}

class FakeChat implements ChatApi {
  List<ChatSummary> list = <ChatSummary>[];
  final Map<String, List<ChatMessage>> saved = <String, List<ChatMessage>>{};
  final Map<String, List<StreamController<ChatMessage>>> streams = <String, List<StreamController<ChatMessage>>>{};
  final List<ChatSubject> started = <ChatSubject>[];
  int _nextId = 100;

  ChatMessage _save(String conversationId, String from, String text) {
    final ChatMessage made = ChatMessage(id: '${_nextId++}', senderId: from, text: text, at: noon);
    (saved[conversationId] ??= <ChatMessage>[]).add(made);
    return made;
  }

  @override
  Future<List<ChatSummary>?> conversations() async => list;

  @override
  Future<SentAnswer> start({required ChatSubject subject, required String text, required String requestId}) async {
    started.add(subject);
    return SentAnswer(const Succeeded(id: '7'), conversationId: '7', message: _save('7', '12', text));
  }

  @override
  Future<SentAnswer> send({required String conversationId, required String text, required String requestId}) async =>
      SentAnswer(Succeeded(id: conversationId), conversationId: conversationId, message: _save(conversationId, '12', text));

  @override
  Future<List<ChatMessage>?> messages(String conversationId, {String? afterId}) async {
    final int after = int.tryParse(afterId ?? '') ?? -1;
    return <ChatMessage>[
      for (final ChatMessage m in saved[conversationId] ?? const <ChatMessage>[])
        if (int.parse(m.id) > after) m,
    ];
  }

  @override
  Stream<ChatMessage> watch(String conversationId) {
    final StreamController<ChatMessage> controller = StreamController<ChatMessage>();
    (streams[conversationId] ??= <StreamController<ChatMessage>>[]).add(controller);
    return controller.stream;
  }

  @override
  Stream<({String conversationId, ChatMessage message})> watchAll() =>
      const Stream<({String conversationId, ChatMessage message})>.empty();

  @override
  Future<Outcome> setPinned(String conversationId, {required bool pinned}) async => const Succeeded();

  @override
  Future<Outcome> delete(String conversationId) async => const Succeeded();

  @override
  Future<void> markRead(String conversationId, String upToMessageId) async {}
}
