// The real [ServicesApi]: the services calls of server_services.dart through the generated Serverpod client
// (`client.business.searchServices`, `getService`, `submitService`, `updateMyService`, `delistMyService`, and the
// shared category list `client.listings.listCategories`), and the translation between Serverpod's shapes and the
// app's own. Server build only.
//
// Differences the translation bridges:
// - Ids: Serverpod's are numbers; the app's are text, so "42" stands for 42. The owner is named by their username.
// - Categories: a service names its category by the server's id; server_services.dart looks it up in the server's
//   own list of service categories, fetched with [ServerpodServicesApi.categories].
// - Empty words: the server keeps a price, hours or area the owner left out as nothing; the app as an empty text.
// - An unlisted service's days in bookmarks: the server says when it will delete it (deleteAfter, set by the Rules
//   page's "Keeping an unlisted post"); the app counts [serviceBookmarkWindow] days from Business.unlistedAt. So the
//   app's unlistedAt is worked back from deleteAfter, which makes the count of days left the server's own.
// - The form's boxes: the server names the first wrong box by ITS field name ([serviceFormField]).
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/ratings.dart';
import 'business.dart';
import 'server_services.dart';
import 'serverpod_my_business.dart';
import 'service_draft.dart';

/// The form's box for each field name the server names in a refusal.
const Map<String, ServiceField> serviceFormField = <String, ServiceField>{
  'name': ServiceField.name,
  'categoryId': ServiceField.category,
  'description': ServiceField.description,
  'priceNote': ServiceField.price,
  'hours': ServiceField.hours,
  'area': ServiceField.area,
};

/// [outcome] with the server's field names turned into the form's, so a sentence lands under the right box. A name
/// the form does not know is kept as it is.
Outcome serviceOutcomeForForm(Outcome outcome) {
  if (outcome is! Invalid) return outcome;
  return Invalid(<String, String>{
    for (final MapEntry<String, String> problem in outcome.problems.entries)
      serviceFormField[problem.key]?.name ?? problem.key: problem.value,
  });
}

/// The start of an unlisted service's days in bookmarks, worked back from when the server deletes it; the time it
/// was taken down when the server did not say; null while it is not unlisted.
DateTime? bookmarkWindowStart({DateTime? unlistedAt, DateTime? deleteAfter}) {
  if (deleteAfter != null) return deleteAfter.toLocal().subtract(serviceBookmarkWindow);
  return unlistedAt?.toLocal();
}

String _words(String? text) => text ?? '';

/// A service as a card shows it (the hub, a search result, a bookmark).
ServiceRecord serviceFromCard(api.ServiceCard card, {DateTime? deleteAfter}) {
  final BusinessStatus status = statusFromApi(card.status);
  return ServiceRecord(
    id: '${card.id}',
    name: card.name,
    categoryId: card.categoryId,
    description: card.description,
    priceNote: _words(card.priceNote),
    hours: _words(card.hours),
    area: _words(card.area),
    ownerId: '${card.ownerId}',
    ownerName: card.ownerUsername,
    status: status,
    createdAt: card.createdAt.toLocal(),
    rating: RatingSummary.fromAverage(card.ratingAverage, card.ratingCount),
    unlistedAt: status == BusinessStatus.unlisted ? bookmarkWindowStart(deleteAfter: deleteAfter) : null,
  );
}

/// A service in full, as its own page shows it.
ServiceRecord serviceFromDetail(api.ServiceDetail d) {
  final BusinessStatus status = statusFromApi(d.status);
  return ServiceRecord(
    id: '${d.id}',
    name: d.name,
    categoryId: d.categoryId,
    description: d.description,
    priceNote: _words(d.priceNote),
    hours: _words(d.hours),
    area: _words(d.area),
    ownerId: '${d.ownerId}',
    ownerName: d.ownerUsername,
    status: status,
    createdAt: d.createdAt.toLocal(),
    rating: RatingSummary.fromAverage(d.ratingAverage, d.ratingCount),
    unlistedAt: status == BusinessStatus.unlisted
        ? bookmarkWindowStart(unlistedAt: d.unlistedAt, deleteAfter: d.deleteAfter)
        : null,
    reviewNote: d.reviewNote,
    full: true,
    // Sent to the owner alone, and true only while a staff take-down stands (putting it back clears it).
    takenDownByStaff: status == BusinessStatus.unlisted && (d.takenDownByStaff ?? false),
  );
}

/// What the service form sends.
api.ServiceDraft serviceDraftToApi(ServiceDraft draft) => api.ServiceDraft(
      name: draft.name.trim(),
      categoryId: draft.category?.serverId,
      description: draft.description.trim(),
      priceNote: draft.priceNote.trim(),
      hours: draft.hours.trim(),
      area: draft.area.trim(),
    );

class ServerpodServicesApi implements ServicesApi {
  /// [_business] and [_listings] are the generated client's Business and Listings endpoints (`client.business`,
  /// `client.listings`): the only parts of the client this needs, which also lets a test stand in for them.
  const ServerpodServicesApi(this._business, this._listings);

  final api.EndpointBusiness _business;
  final api.EndpointListings _listings;

  @override
  Future<List<ServiceCategoryRow>?> categories() async {
    try {
      final api.CategoriesResult result = await _listings.listCategories();
      if (outcomeFrom(result.outcome) is! Succeeded) return null;
      final List<api.CategoryView> services = <api.CategoryView>[
        for (final api.CategoryView c in result.categories)
          if (c.kind == api.CategoryKind.service) c,
      ];
      final Map<int, api.CategoryView> byId = <int, api.CategoryView>{
        for (final api.CategoryView c in services) c.id: c,
      };
      BusinessCategory of(api.CategoryView c) =>
          BusinessCategory.fromServer(id: c.id, name: c.slug, label: c.name, order: c.sortOrder);
      return <ServiceCategoryRow>[
        for (final api.CategoryView c in services)
          if (c.parentId == null)
            ServiceCategoryRow(c.id, of(c), retired: c.retired)
          else if (byId[c.parentId] case final api.CategoryView parent?)
            ServiceCategoryRow(c.id, of(parent), retired: c.retired || parent.retired, topLevel: false),
      ];
    } on Object catch (error) {
      failureFromError(error); // reported to the maintenance notice
      return null;
    }
  }

  Future<ServicesPage> _page({String? words, String? cursor}) async {
    try {
      final api.ServiceSearchResult result =
          await _business.searchServices(query: words, cursor: cursor, pageSize: servicesPageSize);
      return switch (outcomeFrom(result.outcome)) {
        Succeeded() => ServicesPage.page(
            <ServiceRecord>[for (final api.ServiceCard card in result.items) serviceFromCard(card)],
            nextCursor: result.nextCursor,
            spotlightMinRatings: result.spotlightMinRatings,
          ),
        final Failed failed => ServicesPage.failed(failed),
        // Refused (signed out, onboarding not finished, an entry it will not take): to the hub and the search box it
        // is a list that did not come.
        Invalid() || NotAllowed() => const ServicesPage.failed(Failed(FailureReason.serviceDown)),
      };
    } on Object catch (error) {
      return ServicesPage.failed(failureFromError(error));
    }
  }

  @override
  Future<ServicesPage> browse({String? cursor}) => _page(cursor: cursor);

  @override
  Future<ServicesPage> search(String words, {String? cursor}) => _page(words: words, cursor: cursor);

  @override
  Future<ServiceAnswer> detail(String id) async {
    final int? number = int.tryParse(id);
    if (number == null) return const ServiceAnswer.gone();
    try {
      final api.ServiceResult result = await _business.getService(number);
      final api.ServiceDetail? service = result.service;
      return switch (outcomeFrom(result.outcome)) {
        Succeeded() => service == null
            ? ServiceAnswer.gone(spotlightMinRatings: result.spotlightMinRatings)
            : ServiceAnswer.found(serviceFromDetail(service), spotlightMinRatings: result.spotlightMinRatings),
        final Failed failed => ServiceAnswer.failed(failed),
        // Another college's, one deleted for good, or one this student may not open: to them it is not there.
        Invalid() || NotAllowed() => const ServiceAnswer.gone(),
      };
    } on Object catch (error) {
      return ServiceAnswer.failed(failureFromError(error));
    }
  }

  @override
  Future<Outcome> submit(ServiceDraft draft, {required String requestId}) async {
    try {
      final api.SubmitServiceResult result = await _business.submitService(serviceDraftToApi(draft), requestId);
      final int? id = result.serviceId;
      return serviceOutcomeForForm(outcomeFrom(result.outcome, id: id == null ? null : '$id'));
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<ServiceWriteAnswer> update(String id, ServiceDraft draft) async {
    final int? number = int.tryParse(id);
    if (number == null) {
      return const ServiceWriteAnswer(NotAllowed('This service was delisted, so it cannot be changed.'));
    }
    try {
      final api.ServiceResult result = await _business.updateMyService(number, serviceDraftToApi(draft));
      final api.ServiceDetail? service = result.service;
      return ServiceWriteAnswer(
        serviceOutcomeForForm(outcomeFrom(result.outcome, id: id)),
        service: service == null ? null : serviceFromDetail(service),
      );
    } on Object catch (error) {
      return ServiceWriteAnswer(failureFromError(error));
    }
  }

  @override
  Future<Outcome> delist(String id) async {
    final int? number = int.tryParse(id);
    if (number == null) return const NotAllowed('This service was already delisted.');
    try {
      return outcomeFrom((await _business.delistMyService(number)).outcome);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }
}
