// The services half of the Looking For suggestions (SRS 2.2: "show them the top 5 items/services already in our
// database that they may have missed"). The Bounty Board asks how well each service's name answers the request; this
// file answers with the services on the Service Hub that may already do what the student needs.
//
// It answers in PLAIN VALUES (an id, a name, one line of detail, the flyer's address, a score, who runs it), never a
// Business, and it never imports the Bounty Board: the router hands the board this function (AGENTS.md rule 7). The
// record type is the same one the listings' half returns, so the board reads both without importing either.
//
// THE RULE IS THE BOARD'S. This file is handed a function, `score`, that says how well a title answers the request
// (0: it does not), and keeps every service it does not say 0 about. It never sees the request's words. A service is
// read by its NAME AND ITS KIND ("Calc Clinic Tutoring"), as the server reads it, and the rule behind the function is
// strict (features/bounties/data/match_words.dart): those words must hold most of the request title's meaningful
// words. The earlier rule here suggested any service that shared ONE word with the request, in its description too,
// so a request "for the stats final" was offered the coffee stand Finals Fuel: the defect the strict rule replaced.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/route_paths.dart';
import '../../auth/data/session.dart';
import 'business.dart';
import 'businesses_providers.dart';

/// One suggested service, in plain values: the board's own record type, spelled out here because this file may not
/// import the board.
typedef SuggestedService = ({
  String id,
  String title,
  String detail,
  String route,
  int score,
  String ownerId,
  String ownerName,
});

/// Those of [from] whose name and kind [score] says may answer the request (above 0): the highest score first, then
/// the name in character order, then the id; at most [limit]. A service run by [notBy] (the student asking) is left
/// out: nobody is shown their own service as the answer.
List<SuggestedService> suggestServices(
  List<Business> from,
  int Function(String title) score, {
  String? notBy,
  int limit = 5,
}) {
  final List<SuggestedService> found = <SuggestedService>[];
  for (final Business b in from) {
    if (b.ownerId == notBy) continue;
    final int matched = score(serviceWords(b));
    if (matched <= 0) continue;
    found.add(_row(b, matched));
  }
  found.sort((SuggestedService a, SuggestedService b) {
    final int byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final int byTitle = a.title.compareTo(b.title);
    return byTitle != 0 ? byTitle : a.id.compareTo(b.id);
  });
  return List<SuggestedService>.unmodifiable(found.take(limit));
}

/// The services that may answer a Looking For request, by [score]: only ones the student can browse (Available,
/// their own college), and never one of their own; given [among], only those ids.
List<SuggestedService> serviceSuggestions(WidgetRef ref, int Function(String title) score, {Set<String>? among}) =>
    suggestServices(
      <Business>[
        for (final Business b in ref.read(browsableBusinessesProvider))
          if (among == null || among.contains(b.id)) b,
      ],
      score,
      notBy: ref.read(currentAccountProvider)?.id,
    );

/// The words a service is read by: its name and its kind.
String serviceWords(Business b) => '${b.name} ${b.category.label}';

/// [b] as one row of the suggestions.
SuggestedService _row(Business b, int score) => (
      id: b.id,
      title: b.name,
      detail: '${b.category.label} · ${b.priceNote}',
      route: RoutePaths.service(b.id),
      score: score,
      ownerId: b.ownerId,
      ownerName: b.ownerName,
    );

/// The PRACTICE copy's same services for the board's meaning engine (features/bounties/data/practice_meaning.dart,
/// `MatchCandidate`): each one's row, its category, the parts of the text the model reads, and its words. None has a score yet.
List<({SuggestedService suggestion, String? category, List<String> textParts, String wordsTitle})> serviceCandidates(WidgetRef ref) {
  final String? me = ref.read(currentAccountProvider)?.id;
  return <({SuggestedService suggestion, String? category, List<String> textParts, String wordsTitle})>[
    for (final Business b in ref.read(browsableBusinessesProvider))
      if (b.ownerId != me)
        (
          suggestion: _row(b, 0),
          category: sharedCategoryOf(b),
          textParts: serviceTextParts(b),
          wordsTitle: serviceWords(b),
        ),
  ];
}

/// The parts of [b]'s text the model reads.
List<String> serviceTextParts(Business b) => <String>[b.name, b.category.label, b.description];

/// The short name [b]'s category has in the shared category list (the one requests are filed under): each of the practice
/// copy's seven has its own there.
String? sharedCategoryOf(Business b) => switch (b.category) {
      BusinessCategory.barbers => 'barber-grooming',
      BusinessCategory.tailoring => 'tailoring-alterations',
      BusinessCategory.food => 'food-catering',
      BusinessCategory.techRepair => 'tech-repair',
      BusinessCategory.bookBinding => 'design-printing-book-binding',
      BusinessCategory.tutoring => 'tutoring-lessons',
      BusinessCategory.sukkahBuilding => 'sukkah-building-holiday-help',
      _ => null,
    };
