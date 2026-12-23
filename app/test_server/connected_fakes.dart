// Stand-ins for the server's services, business dashboard and bookmarks, for the tests of the SERVER build whose
// pages reach them without being about them (README.md in this folder): Services, Bookmarks and Account's My services
// are connected, so a test that opens the app must not let them reach the network. Each answers with nothing.
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/features/businesses/data/my_business.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/businesses/data/serverpod_my_business.dart';
import 'package:lcm/features/businesses/data/service_draft.dart';
import 'package:lcm_client/lcm_client.dart' as api;

/// The server's services, for a test that does not look at them: none on the hub, none found.
class NoServices implements ServicesApi {
  @override
  Future<List<ServiceCategoryRow>?> categories() async => const <ServiceCategoryRow>[];

  @override
  Future<ServicesPage> browse({String? cursor}) async => const ServicesPage.page(<ServiceRecord>[]);

  @override
  Future<ServicesPage> search(String words, {String? cursor}) async => const ServicesPage.page(<ServiceRecord>[]);

  @override
  Future<ServiceAnswer> detail(String id) async => const ServiceAnswer.gone();

  @override
  Future<Outcome> submit(ServiceDraft draft, {required String requestId}) async => const NotAllowed('No.');

  @override
  Future<ServiceWriteAnswer> update(String id, ServiceDraft draft) async =>
      const ServiceWriteAnswer(NotAllowed('No.'));

  @override
  Future<Outcome> delist(String id) async => const NotAllowed('No.');
}

/// Her business dashboard, for a test that does not look at it: no services of her own.
class NoBusiness implements MyBusinessApi {
  @override
  Future<MyBusinessAnswer> load() async => const MyBusinessLoaded(
        MyBusiness(
          services: <MyService>[],
          inbox: <MyServiceChat>[],
          events: <MyServiceEvent>[],
          rating: null,
          unlistedDays: 30,
        ),
      );

  @override
  Future<MyBusinessHistoryAnswer> history({String? serviceId}) async =>
      const MyBusinessHistoryNotLoaded(serverEmptyAnswer);

  @override
  Future<MyBusinessProblem?> delist(String serviceId) async => null;
}

/// The server's bookmarks, for a test that does not look at them: none, and every change goes through.
class NoBookmarks implements BookmarksApi {
  @override
  Future<BookmarkIds?> ids() async => const BookmarkIds(listingIds: <String>[], serviceIds: <String>[]);

  @override
  Future<Outcome> set(BookmarkKind kind, String id, {required bool on}) async => const Succeeded();

  @override
  Future<BookmarkPage> page(BookmarkKind kind, {String? cursor}) async =>
      const BookmarkPage.page(<api.BookmarkEntry>[]);
}
