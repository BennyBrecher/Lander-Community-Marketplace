// Keeps LCM's two kinds of data apart: `flutter test` FAILS if listings and businesses reach each other, if Saved
// reaches businesses, if the corkboard names a listing's page, or if either side reads the other's stored data.
// It reads the source files as text; it does not run the app.
//
// Why: items for sale (listings) and student-run services (businesses) are different things. Benny's rule is that
// the services corkboard shows businesses only and the Saved tab holds listings only. If a listings file imported a
// businesses file (or the reverse), the two could start sharing data, and that is the "muddled borders" this test
// stops.
//
// How, in two halves:
// 1. The arrows. Every `import` / `export` / `part` directive in lib/ is read, including every file a conditional
//    import can pick (`import 'a.dart' if (dart.library.io) 'b.dart';` names two files), and turned into arrows
//    "file A uses file B". The arrows are followed all the way, not just one step, so a sneaky route is caught too:
//    a listings file importing core/router/app_router.dart would reach businesses THROUGH the router.
// 2. The words. Some crossings need no import at all. The page addresses live in core/router/route_paths.dart,
//    which any feature may import, so the corkboard could open a listing's page just by naming it. And both sides
//    keep data in the same phone storage, so one side could read the other's data by typing its key. So the text
//    of the files is searched too: for the listing pages' names, and for each side's storage-key prefix.
// Whole-line `//` comments are skipped, so a comment may NAME a rule without breaking it.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The app's own package name, from pubspec.yaml: `package:lcm/...` means a file under lib/.
const String packageName = 'lcm';

const String listingsDir = 'lib/features/listings/';
const String businessesDir = 'lib/features/businesses/';
const String savedDir = 'lib/features/saved/';

/// The ONE file allowed to reach both kinds of data: the route table has to know every screen to show it.
const String routerFile = 'lib/core/router/app_router.dart';

/// The start of every key each side stores on the phone ("lcm.listings.saved_ids", "lcm.businesses.pinned_ids").
const String listingsKeyPrefix = 'lcm.listings.';
const String businessesKeyPrefix = 'lcm.businesses.';

/// One whole import, export or part directive, from its first word to its semicolon, even across several lines.
/// Group 1 is everything in between, e.g. `'listing.dart' if (dart.library.io) 'other.dart' as x`.
final RegExp directive = RegExp(r'''^\s*(?:import|export|part)\s+((?:of\s+)?['"][^;]*);''', multiLine: true);

/// One quoted file name inside a directive. Every one counts: the first, and each one after an `if (...)`.
final RegExp quotedName = RegExp(r'''['"]([^'"]+)['"]''');

/// The ways to open a listing's page: its names in RoutePaths (`listing`, `listingPattern`, `listingRow`,
/// `listingRowPattern`, `postListing`, `editListing`), or the bare address typed in quotes ('/listing/t1',
/// '/listings/row/...', '/post').
final RegExp listingRoute = RegExp(
  r'''RoutePaths\s*\.\s*listing\b|\b(?:listingPattern|listingRowPattern|listingRow|postListing|editListing)\b'''
  r'''|['"]/(?:listing|listings|post)\b''',
);

/// Turns "lib/features/x/../y/z.dart" into "lib/features/y/z.dart".
String normalize(String path) {
  final List<String> out = <String>[];
  for (final String part in path.split('/')) {
    if (part.isEmpty || part == '.') continue;
    if (part == '..') {
      if (out.isNotEmpty) out.removeLast();
    } else {
      out.add(part);
    }
  }
  return out.join('/');
}

/// Where [target] (as written in a directive of [fromFile]) points inside lib/, or null if it points outside the
/// app (a `dart:` library or another package).
String? resolve(String fromFile, String target) {
  if (target.startsWith('package:$packageName/')) {
    return normalize('lib/${target.substring('package:$packageName/'.length)}');
  }
  if (target.startsWith('package:') || target.startsWith('dart:')) return null;
  final String folder = fromFile.substring(0, fromFile.lastIndexOf('/') + 1);
  return normalize('$folder$target');
}

/// [text] with every whole-line `//` comment blanked out. The line stays (empty) so line numbers still match.
String withoutCommentLines(String text) =>
    text.split('\n').map((String line) => line.trimLeft().startsWith('//') ? '' : line).join('\n');

/// Every .dart file under lib/, mapped to its text with whole-line comments blanked out.
Map<String, String> readSources() {
  final Map<String, String> sources = <String, String>{};
  final Iterable<File> files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((File f) => f.path.endsWith('.dart'));
  for (final File file in files) {
    sources[normalize(file.path.replaceAll(r'\', '/'))] = withoutCommentLines(file.readAsStringSync());
  }
  return sources;
}

/// Every file in [sources] mapped to the lib/ files its directives name: all of them, conditional ones included.
Map<String, Set<String>> importGraph(Map<String, String> sources) {
  final Map<String, Set<String>> graph = <String, Set<String>>{};
  for (final MapEntry<String, String> file in sources.entries) {
    final Set<String> uses = <String>{};
    for (final RegExpMatch d in directive.allMatches(file.value)) {
      for (final RegExpMatch name in quotedName.allMatches(d.group(1)!)) {
        final String? target = resolve(file.key, name.group(1)!);
        if (target != null) uses.add(target);
      }
    }
    graph[file.key] = uses;
  }
  return graph;
}

/// Follows the arrows from [start]. Returns one chain of files that reaches [forbiddenDir] (e.g. [listing.dart,
/// app_router.dart, services_screen.dart]), or null if none does. Arrows out of [wall] are not followed.
List<String>? chainFrom(Map<String, Set<String>> graph, String start, String forbiddenDir, {String? wall}) {
  // Breadth-first search: visit the start file's imports, then their imports, and so on, remembering how each
  // file was reached so the chain can be printed.
  final Map<String, String?> cameFrom = <String, String?>{start: null};
  final List<String> queue = <String>[start];
  while (queue.isNotEmpty) {
    final String current = queue.removeAt(0);
    if (current.startsWith(forbiddenDir)) {
      final List<String> chain = <String>[];
      for (String? f = current; f != null; f = cameFrom[f]) {
        chain.insert(0, f);
      }
      return chain;
    }
    if (current == wall && current != start) continue;
    for (final String next in graph[current] ?? const <String>{}) {
      if (!cameFrom.containsKey(next)) {
        cameFrom[next] = current;
        queue.add(next);
      }
    }
  }
  return null;
}

/// One chain from any file in [fromDir] to [forbiddenDir], or null if there is none.
List<String>? findCrossing(Map<String, Set<String>> graph, String fromDir, String forbiddenDir) {
  for (final String start in graph.keys.where((String f) => f.startsWith(fromDir))) {
    final List<String>? chain = chainFrom(graph, start, forbiddenDir);
    if (chain != null) return chain;
  }
  return null;
}

/// Every file outside the two feature folders, other than [routerFile], that reaches BOTH of them, with its two
/// chains. The router is a wall here: main.dart reaches everything THROUGH the router, and that is allowed.
List<String> filesReachingBoth(Map<String, Set<String>> graph) {
  final List<String> found = <String>[];
  for (final String start in graph.keys) {
    if (start.startsWith(listingsDir) || start.startsWith(businessesDir) || start == routerFile) continue;
    final List<String>? toListings = chainFrom(graph, start, listingsDir, wall: routerFile);
    final List<String>? toBusinesses = chainFrom(graph, start, businessesDir, wall: routerFile);
    if (toListings != null && toBusinesses != null) {
      found.add('${toListings.join(' -> ')}   AND   ${toBusinesses.join(' -> ')}');
    }
  }
  return found;
}

/// Every place in the files that [where] picks whose text matches [pattern], as "file:line  what matched".
List<String> findText(Map<String, String> sources, Pattern pattern, {required bool Function(String path) where}) {
  final List<String> found = <String>[];
  for (final MapEntry<String, String> file in sources.entries) {
    if (!where(file.key)) continue;
    for (final Match m in pattern.allMatches(file.value)) {
      final int line = '\n'.allMatches(file.value.substring(0, m.start)).length + 1;
      found.add('${file.key}:$line  ${m.group(0)}');
    }
  }
  return found;
}

/// The three word checks, as functions so the self-test below can run them on made-up files as well as on lib/.
List<String> businessesNamingListingPages(Map<String, String> s) =>
    findText(s, listingRoute, where: (String p) => p.startsWith(businessesDir));

List<String> businessesReadingListingsKeys(Map<String, String> s) =>
    findText(s, listingsKeyPrefix, where: (String p) => p.startsWith(businessesDir));

List<String> othersReadingBusinessesKeys(Map<String, String> s) =>
    findText(s, businessesKeyPrefix, where: (String p) => !p.startsWith(businessesDir));

void main() {
  final Map<String, String> sources = readSources();
  final Map<String, Set<String>> graph = importGraph(sources);

  test('the reader finds the feature folders, their imports and their keys (so no rule can pass by reading nothing)',
      () {
    for (final String dir in <String>[listingsDir, businessesDir, savedDir]) {
      expect(graph.keys.where((String f) => f.startsWith(dir)), isNotEmpty, reason: 'no .dart files found in $dir');
    }
    // A known, allowed arrow: the Saved tab's data reads the listings providers.
    expect(
      graph['lib/features/saved/data/saved_listings.dart'],
      contains('lib/features/listings/data/listings_providers.dart'),
    );
    // The router is known to reach businesses, so a feature importing the router WOULD be caught.
    expect(findCrossing(graph, 'lib/core/router/', businessesDir), isNotNull);
    // Each word search finds its words where they are allowed, so a misspelt pattern cannot pass quietly.
    expect(findText(sources, listingRoute, where: (String p) => p == 'lib/core/router/route_paths.dart'), isNotEmpty);
    expect(findText(sources, listingsKeyPrefix, where: (String p) => p.startsWith(listingsDir)), isNotEmpty);
    expect(findText(sources, businessesKeyPrefix, where: (String p) => p.startsWith(businessesDir)), isNotEmpty);
  });

  test('the checks themselves work: each one catches a crossing planted in made-up files', () {
    const String board = '${businessesDir}presentation/board.dart';
    const String item = '${listingsDir}data/item.dart';

    // (A) The corkboard opens a listing's page. It needs only route_paths.dart, which imports nothing.
    expect(businessesNamingListingPages(<String, String>{board: "context.push(RoutePaths.listing('t1'));"}),
        hasLength(1));
    expect(businessesNamingListingPages(<String, String>{board: "context.go('/listing/t1');"}), hasLength(1));

    // (B) A listings file reads the businesses' pins straight out of phone storage, and the reverse.
    expect(othersReadingBusinessesKeys(<String, String>{item: "prefs.getStringList('lcm.businesses.pinned_ids');"}),
        hasLength(1));
    expect(businessesReadingListingsKeys(<String, String>{board: "prefs.getStringList('lcm.listings.saved_ids');"}),
        hasLength(1));

    // (C) A conditional import: the file after `if (...)` counts as much as the first one.
    final Map<String, Set<String>> conditional = importGraph(<String, String>{
      item: "import 'item_base.dart' if (dart.library.io) '../../businesses/data/business.dart';",
    });
    expect(findCrossing(conditional, listingsDir, businessesDir), isNotNull);

    // (D) A core file that imports both kinds of data is caught; the router, which may, is not; nor is main.dart,
    // which reaches both only through the router.
    const String bothImports = "import '../../features/listings/data/item.dart';\n"
        "import '../../features/businesses/data/business.dart';";
    final Map<String, Set<String>> both = importGraph(<String, String>{
      'lib/core/storage/cache.dart': bothImports,
      routerFile: bothImports,
      'lib/main.dart': "import 'core/router/app_router.dart';",
    });
    expect(filesReachingBoth(both), hasLength(1));
    expect(filesReachingBoth(both).single, startsWith('lib/core/storage/cache.dart'));

    // And a comment line that only NAMES a rule is not a crossing.
    expect(businessesNamingListingPages(<String, String>{board: withoutCommentLines('// never RoutePaths.listing')}),
        isEmpty);
  });

  test('nothing under lib/features/listings imports lib/features/businesses', () {
    final List<String>? chain = findCrossing(graph, listingsDir, businessesDir);
    expect(chain, isNull, reason: 'listings reach businesses via: ${chain?.join(' -> ')}');
  });

  test('nothing under lib/features/businesses imports lib/features/listings', () {
    final List<String>? chain = findCrossing(graph, businessesDir, listingsDir);
    expect(chain, isNull, reason: 'businesses reach listings via: ${chain?.join(' -> ')}');
  });

  test('nothing under lib/features/saved imports lib/features/businesses (Saved holds listings only)', () {
    final List<String>? chain = findCrossing(graph, savedDir, businessesDir);
    expect(chain, isNull, reason: 'saved reaches businesses via: ${chain?.join(' -> ')}');
  });

  test('only $routerFile reaches both listings and businesses', () {
    final List<String> found = filesReachingBoth(graph);
    expect(found, isEmpty, reason: 'these files reach both kinds of data:\n${found.join('\n')}');
  });

  test("nothing under lib/features/businesses names a listing's page (the board never links to a listing)", () {
    final List<String> found = businessesNamingListingPages(sources);
    expect(found, isEmpty, reason: 'the corkboard names a listing page at:\n${found.join('\n')}');
  });

  test('nothing under lib/features/businesses uses a listings storage key (one starting "$listingsKeyPrefix")', () {
    final List<String> found = businessesReadingListingsKeys(sources);
    expect(found, isEmpty, reason: "businesses touch the listings' stored data at:\n${found.join('\n')}");
  });

  test('nothing outside lib/features/businesses uses a businesses storage key (one starting "$businessesKeyPrefix")',
      () {
    final List<String> found = othersReadingBusinessesKeys(sources);
    expect(found, isEmpty, reason: "the businesses' stored data is touched at:\n${found.join('\n')}");
  });
}
