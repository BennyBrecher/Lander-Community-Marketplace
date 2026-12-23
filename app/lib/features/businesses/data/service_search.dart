// Searching services by the words typed in Home's search box (SRS 3.3, Search: "a specific item/service"). Home's
// results show matching services in their own section, below the matching listings; this file decides which
// services match and in what order. It knows nothing about listings: the router hands Home a function built from
// it (AGENTS.md rule 7).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import 'business.dart';
import 'businesses_providers.dart';
import 'server_services.dart';

/// How much a word counts where it is found: in the name most, then the kind of service, what they do, the price,
/// the owner's name and where they work. The same idea as the listings' "Best match", with the services' fields.
const int _nameWeight = 16;
const int _categoryWeight = 8;
const int _descriptionWeight = 4;
const int _priceWeight = 2;
const int _ownerWeight = 1;
const int _areaWeight = 1;

/// [from] narrowed to the services that hold EVERY word of [query] (capitals ignored), best match first. A name
/// that holds the whole phrase gets 8 more, and one that starts with the first word 4 more. Ties keep the name's
/// alphabetical order. A blank query matches nothing.
List<Business> searchServices(List<Business> from, String query) {
  final List<String> words =
      query.toLowerCase().split(RegExp(r'\s+')).where((String w) => w.isNotEmpty).toList(growable: false);
  if (words.isEmpty) return const <Business>[];
  final String phrase = words.join(' ');
  final List<(Business, int)> scored = <(Business, int)>[];
  for (final Business b in from) {
    final String name = b.name.toLowerCase();
    final List<(String, int)> fields = <(String, int)>[
      (name, _nameWeight),
      (b.category.label.toLowerCase(), _categoryWeight),
      (b.description.toLowerCase(), _descriptionWeight),
      (b.priceNote.toLowerCase(), _priceWeight),
      (b.ownerName.toLowerCase(), _ownerWeight),
      (b.area.toLowerCase(), _areaWeight),
    ];
    int score = 0;
    bool everyWord = true;
    for (final String word in words) {
      int found = 0;
      for (final (String text, int weight) in fields) {
        if (text.contains(word)) found += weight;
      }
      if (found == 0) {
        everyWord = false;
        break;
      }
      score += found;
    }
    if (!everyWord) continue;
    if (name.contains(phrase)) score += 8;
    if (name.startsWith(words.first)) score += 4;
    scored.add((b, score));
  }
  scored.sort(((Business, int) a, (Business, int) b) {
    final int byScore = b.$2.compareTo(a.$2);
    return byScore != 0 ? byScore : a.$1.name.compareTo(b.$1.name);
  });
  return List<Business>.unmodifiable(<Business>[for (final (Business b, int _) in scored) b]);
}

/// The services Home's results show for [query]: only ones the student can browse (Available, their own college),
/// so a service waiting for review, delisted, or at another college never appears (SRS 3.4, 4.1.3).
///
/// The server build asks the server's search (searchServices with the words; server_services.dart), which applies the
/// same rule, and shows its matches in its order; nothing until it answers. "autoDispose": a question no screen shows
/// any more is thrown away, so a word typed letter by letter asks the server once.
final serviceSearchProvider = Provider.autoDispose.family<List<Business>, String>((Ref ref, String query) {
  if (!usesServer) return searchServices(ref.watch(browsableBusinessesProvider), query);
  final List<String> ids = ref.watch(serverServiceSearchProvider(query).select((ServiceSearchState s) => s.ids));
  final Map<String, Business> byId = ref.watch(serverBusinessesByIdProvider);
  return List<Business>.unmodifiable(<Business>[
    for (final String id in ids)
      if (byId[id] case final Business b? when b.isAvailable) b,
  ]);
});
