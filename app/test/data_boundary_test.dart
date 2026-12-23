// Keeps LCM's two kinds of data apart (AGENTS.md rule 7): `flutter test` FAILS if listings and businesses reach each
// other, if a FRAME (Bookmarks, Account, the admin dashboard), the Chats and Bounty Board tabs or the notifications
// reach either, if
// anything but the router reaches both, if the people data (accounts, colleges), the demo stand-ins, the shared
// corkboard or the dashboards' shared kit reach any feature, if a businesses file reaches the staff dashboards, if
// the corkboard names a listing's page, or if either side's stored data is touched from outside it.
// It reads the source files as text; it does not run the app.
//
// Why: items for sale (listings) and student-run services (businesses) are different things. Benny's rule is that
// they are two separate data worlds that never import each other. The SRS still wants pages that show both:
// Bookmarks with an Items tab and a Services tab (SRS 3.6), the Account page with the student's items and services
// (SRS 4.1.4), the admin dashboard (SRS 2.3 C), Home's search results. Those pages are FRAMES: they import neither
// world, and the router (core/router/app_router.dart), the one file allowed to reach both, hands each frame its two
// halves (docs/srs-conformance-plan.md, section 2.3). If a listings file imported a businesses file (or the
// reverse), or a frame imported either, the two could start sharing data: the "muddled borders" this test stops.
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

/// The ONE file allowed to reach both kinds of data: the route table has to know every screen to show it, and it
/// builds every frame and hands it its two halves.
const String routerFile = 'lib/core/router/app_router.dart';

/// The FRAMES: pages that show both kinds of data side by side. They import neither kind, and the router hands them
/// their halves (docs/srs-conformance-plan.md, section 2.3): Bookmarks (an Items tab and a Services tab, SRS 3.6),
/// Account (my items, my services), the admin dashboard (services and listings for a role and a college).
const List<String> frameDirs = <String>[
  'lib/features/bookmarks/',
  'lib/features/account/',
  'lib/features/admin/',
];

/// Everything that must reach neither world: the frames, and the Chats and Bounty Board tabs and the notifications,
/// which live outside both worlds because a conversation, a notification or a Looking For post can be about either
/// kind of thing. Since slice 4 BOTH worlds import messages and notifications (to send a message about an item or a
/// service, to tell an owner about a bookmark), so these two must never import either world back: if they did,
/// listings would reach businesses through them.
const List<String> neitherWorldDirs = <String>[
  ...frameDirs,
  'lib/features/messages/',
  'lib/features/notifications/',
  'lib/features/bounties/',
];

/// Accounts, colleges and majors belong to people, not to either kind of data, and both kinds read them. So this
/// folder imports no feature at all; otherwise a listings file reading the signed-in student could reach
/// businesses (or the reverse) through it.
const String peopleDataDir = 'lib/features/auth/data/';

/// The stand-ins for a backend (the request outcomes, the pretend connection, the demo clock). Every feature's writes
/// use them, so they import no feature at all (SRS slice 2).
const String demoDir = 'lib/core/demo/';

/// The corkboard drawing both boards share: the Service Hub (businesses) and the Bounty Board (bounties). It was moved
/// out of the businesses world in slice 5 so the Bounty Board could use it, so it imports no feature at all.
const String corkboardDir = 'lib/core/widgets/corkboard/';

/// The dashboards' shared pieces: the staff and developer dashboards (features/admin) and a student's business
/// dashboard (features/businesses) both draw with them. They were moved out of features/admin so the businesses
/// world could use them without importing a frame, so this folder imports no feature at all.
const String dashboardKitDir = 'lib/core/widgets/dashboard/';

/// The staff and developer dashboards. A frame: it imports neither world, and neither world's dashboard imports it.
const String adminDir = 'lib/features/admin/';

/// The Bounty Board (Looking For requests). It imports neither world ([neitherWorldDirs]), and neither world imports
/// it: what crosses between a request and a listing or a service is handed over by the router, as plain values.
const String bountiesDir = 'lib/features/bounties/';

/// The start of every key each side stores on the phone ("lcm.listings.saved_ids", "lcm.businesses.bookmarked_ids").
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

/// Every chain from a file in [fromDir] into a feature folder other than [fromDir]'s own feature, one per feature
/// reached (for example "lib/features/auth/data/a.dart -> lib/features/listings/data/b.dart").
List<String> featuresReachedFrom(Map<String, Set<String>> graph, String fromDir) {
  final String ownFeature = fromDir.split('/').take(3).join('/'); // "lib/features/auth"
  final List<String> found = <String>[];
  for (final String start in graph.keys.where((String f) => f.startsWith(fromDir))) {
    for (final String target in graph.keys.followedBy(graph.values.expand((Set<String> v) => v)).toSet()) {
      if (!target.startsWith('lib/features/') || target.startsWith('$ownFeature/')) continue;
      final List<String>? chain = chainFrom(graph, start, target);
      if (chain != null) found.add(chain.join(' -> '));
    }
  }
  return found;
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

List<String> othersReadingListingsKeys(Map<String, String> s) =>
    findText(s, listingsKeyPrefix, where: (String p) => !p.startsWith(listingsDir));

List<String> othersReadingBusinessesKeys(Map<String, String> s) =>
    findText(s, businessesKeyPrefix, where: (String p) => !p.startsWith(businessesDir));

void main() {
  final Map<String, String> sources = readSources();
  final Map<String, Set<String>> graph = importGraph(sources);

  test('the reader finds the feature folders, their imports and their keys (so no rule can pass by reading nothing)',
      () {
    for (final String dir in <String>[listingsDir, businessesDir, ...neitherWorldDirs]) {
      expect(graph.keys.where((String f) => f.startsWith(dir)), isNotEmpty, reason: 'no .dart files found in $dir');
    }
    // Known, allowed arrows: the Items tab's data reads the listings providers, and the router hands each frame
    // its halves from both worlds.
    expect(
      graph['lib/features/listings/data/bookmarked_listings.dart'],
      contains('lib/features/listings/data/listings_providers.dart'),
    );
    expect(graph[routerFile], contains('lib/features/bookmarks/presentation/bookmarks_screen.dart'));
    expect(graph[routerFile], contains('lib/features/listings/presentation/bookmarked_items_tab.dart'));
    expect(graph[routerFile], contains('lib/features/businesses/presentation/bookmarked_services_tab.dart'));
    // Slice 4: both worlds really do import the messages and notifications features (so the checks below on those
    // two folders guard a live route between the worlds, not an empty one).
    expect(
      findCrossing(graph, listingsDir, 'lib/features/messages/'),
      isNotNull,
      reason: 'listings should reach the messages feature (Message seller)',
    );
    expect(
      findCrossing(graph, businessesDir, 'lib/features/notifications/'),
      isNotNull,
      reason: 'businesses should reach the notifications feature (bookmarks, approvals)',
    );
    // Slice 5: both boards really draw with the shared cork, and the router hands the Looking For form a finder from
    // each world (so the checks on the bounties folder guard a live frame, not an empty one).
    expect(findCrossing(graph, businessesDir, corkboardDir), isNotNull, reason: 'the Service Hub uses the shared cork');
    expect(
      findCrossing(graph, 'lib/features/bounties/', corkboardDir),
      isNotNull,
      reason: 'the Bounty Board uses the shared cork',
    );
    expect(graph[routerFile], contains('lib/features/listings/data/listing_suggestions.dart'));
    expect(graph[routerFile], contains('lib/features/businesses/data/service_suggestions.dart'));
    expect(graph[routerFile], contains('lib/features/bounties/presentation/post_bounty_screen.dart'));
    // 2026-12-17: the router also hands a listing's page the Bounty Board's line ("2 students may be looking for
    // this"), so the check below that neither world imports the Bounty Board guards a live hand-over.
    expect(graph[routerFile], contains('lib/features/bounties/presentation/looking_for_this.dart'));
    expect(graph[routerFile], contains('lib/features/listings/presentation/listing_detail_screen.dart'));
    // Both kinds of dashboard really draw with the shared kit (so the checks on that folder guard a live route).
    expect(findCrossing(graph, businessesDir, dashboardKitDir), isNotNull, reason: 'the business dashboard uses the kit');
    expect(findCrossing(graph, adminDir, dashboardKitDir), isNotNull, reason: 'the staff dashboards use the kit');
    expect(graph[routerFile], contains('lib/features/businesses/presentation/business_dashboard_screen.dart'));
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
    expect(othersReadingBusinessesKeys(<String, String>{item: "prefs.getStringList('lcm.businesses.bookmarked_ids');"}),
        hasLength(1));
    expect(othersReadingListingsKeys(<String, String>{board: "prefs.getStringList('lcm.listings.saved_ids');"}),
        hasLength(1));
    // A frame reading either side's stored data straight out of phone storage is caught too.
    const String frame = '${'lib/features/bookmarks/'}presentation/bookmarks_screen.dart';
    expect(othersReadingListingsKeys(<String, String>{frame: "prefs.getStringList('lcm.listings.saved_ids');"}),
        hasLength(1));
    expect(othersReadingBusinessesKeys(<String, String>{frame: "prefs.getStringList('lcm.businesses.bookmarked_ids');"}),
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

    // (E) Every frame (Bookmarks, Account, Admin) that imports a listings file or a businesses file is caught, even
    // when it never names a listing page; and so is one that reaches a world through a helper of its own.
    for (final String dir in frameDirs) {
      for (final (String world, String import) in <(String, String)>[
        (listingsDir, "import '../../listings/presentation/bookmarked_items_tab.dart';"),
        (businessesDir, "import '../../businesses/presentation/bookmarked_services_tab.dart';"),
      ]) {
        final Map<String, Set<String>> direct = importGraph(<String, String>{'${dir}presentation/frame.dart': import});
        expect(findCrossing(direct, dir, world), isNotNull, reason: '$dir importing $world');
        final Map<String, Set<String>> twoSteps = importGraph(<String, String>{
          '${dir}presentation/frame.dart': "import 'helper.dart';",
          '${dir}presentation/helper.dart': import,
        });
        expect(findCrossing(twoSteps, dir, world), isNotNull, reason: '$dir reaching $world through a helper');
      }
    }

    // (F) A people-data file that imports any feature, even through one step, is caught.
    final Map<String, Set<String>> people = importGraph(<String, String>{
      '${peopleDataDir}session.dart': "import 'helper.dart';",
      '${peopleDataDir}helper.dart': "import '../../saved/data/saved_listings.dart';",
    });
    expect(featuresReachedFrom(people, peopleDataDir), isNotEmpty);

    // (G) Slice 4: a messages or notifications file that imports a world, directly or through a helper, is caught,
    // and so is a listings file reaching businesses THROUGH such a file (the shared feature as a bridge). Slice 5 adds
    // the bounties, which the router hands a finder from each world.
    for (final String dir in <String>[
      'lib/features/messages/',
      'lib/features/notifications/',
      'lib/features/bounties/',
    ]) {
      final Map<String, Set<String>> bridge = importGraph(<String, String>{
        '${dir}data/store.dart': "import 'helper.dart';",
        '${dir}data/helper.dart': "import '../../businesses/data/business.dart';",
        '${listingsDir}data/item.dart': "import '../../${dir.split('/')[2]}/data/store.dart';",
      });
      expect(findCrossing(bridge, dir, businessesDir), isNotNull, reason: '$dir importing businesses');
      expect(findCrossing(bridge, listingsDir, businessesDir), isNotNull, reason: 'listings reaching via $dir');
    }

    // (H) Slice 5: a shared corkboard file that imports either world, even through a helper, is caught.
    final Map<String, Set<String>> cork = importGraph(<String, String>{
      '${corkboardDir}cork_painters.dart': "import 'helper.dart';",
      '${corkboardDir}helper.dart': "import '../../../features/businesses/presentation/board_layout.dart';",
    });
    expect(featuresReachedFrom(cork, corkboardDir), isNotEmpty);

    // (I) The dashboards' shared kit importing a feature, even through a helper, is caught; and so is a businesses
    // file importing one of the staff dashboards' own files.
    final Map<String, Set<String>> kit = importGraph(<String, String>{
      '${dashboardKitDir}dashboard_parts.dart': "import 'helper.dart';",
      '${dashboardKitDir}helper.dart': "import '../../../features/admin/data/admin_models.dart';",
      '${businessesDir}presentation/business_dashboard_screen.dart':
          "import '../../admin/presentation/dashboard_parts.dart';",
    });
    expect(featuresReachedFrom(kit, dashboardKitDir), isNotEmpty);
    expect(findCrossing(kit, businessesDir, adminDir), isNotNull);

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

  test('nothing under lib/features/listings or lib/features/businesses imports lib/features/bounties (a listing\'s '
      'page shows the Bounty Board\'s line, and the request form uses each world\'s finder, only because the router '
      'hands them over)', () {
    for (final String world in <String>[listingsDir, businessesDir]) {
      final List<String>? chain = findCrossing(graph, world, bountiesDir);
      expect(chain, isNull, reason: '$world reaches the Bounty Board via: ${chain?.join(' -> ')}');
    }
    // The check catches a crossing planted in made-up files, direct or through a helper.
    final Map<String, Set<String>> planted = importGraph(<String, String>{
      '${listingsDir}presentation/listing_detail_screen.dart': "import 'helper.dart';",
      '${listingsDir}presentation/helper.dart': "import '../../bounties/presentation/looking_for_this.dart';",
    });
    expect(findCrossing(planted, listingsDir, bountiesDir), isNotNull);
  });

  test('only $routerFile reaches both listings and businesses', () {
    final List<String> found = filesReachingBoth(graph);
    expect(found, isEmpty, reason: 'these files reach both kinds of data:\n${found.join('\n')}');
  });

  test("nothing under lib/features/businesses names a listing's page (the board never links to a listing)", () {
    final List<String> found = businessesNamingListingPages(sources);
    expect(found, isEmpty, reason: 'the corkboard names a listing page at:\n${found.join('\n')}');
  });

  test('nothing outside lib/features/listings uses a listings storage key (one starting "$listingsKeyPrefix")', () {
    final List<String> found = othersReadingListingsKeys(sources);
    expect(found, isEmpty, reason: "the listings' stored data is touched at:\n${found.join('\n')}");
  });

  for (final String dir in neitherWorldDirs) {
    test('nothing under $dir imports lib/features/listings or lib/features/businesses (${frameDirs.contains(dir) ? 'it is a frame: the router hands it its halves' : 'it is neither kind\'s'})', () {
      expect(graph.keys.where((String f) => f.startsWith(dir)), isNotEmpty, reason: 'no .dart files found in $dir');
      for (final String world in <String>[listingsDir, businessesDir]) {
        final List<String>? chain = findCrossing(graph, dir, world);
        expect(chain, isNull, reason: '$dir reaches $world via: ${chain?.join(' -> ')}');
      }
    });
  }

  test('nothing under $peopleDataDir imports any feature (accounts, colleges and majors are shared by both worlds)',
      () {
    expect(graph.keys.where((String f) => f.startsWith(peopleDataDir)), isNotEmpty);
    final List<String> found = featuresReachedFrom(graph, peopleDataDir);
    expect(found, isEmpty, reason: 'people data reaches a feature via:\n${found.join('\n')}');
  });

  test('nothing under $corkboardDir imports any feature (both boards draw with it; slice 5)', () {
    expect(graph.keys.where((String f) => f.startsWith(corkboardDir)), isNotEmpty);
    final List<String> found = featuresReachedFrom(graph, corkboardDir);
    expect(found, isEmpty, reason: 'the shared corkboard reaches a feature via:\n${found.join('\n')}');
  });

  test('nothing under $dashboardKitDir imports any feature (every dashboard draws with it)', () {
    expect(graph.keys.where((String f) => f.startsWith(dashboardKitDir)), isNotEmpty);
    final List<String> found = featuresReachedFrom(graph, dashboardKitDir);
    expect(found, isEmpty, reason: 'the dashboards\' shared kit reaches a feature via:\n${found.join('\n')}');
  });

  test('nothing under $businessesDir imports $adminDir (the business dashboard uses the shared kit, never the staff '
      "dashboards' own files or data)", () {
    final List<String>? chain = findCrossing(graph, businessesDir, adminDir);
    expect(chain, isNull, reason: 'businesses reach the staff dashboards via: ${chain?.join(' -> ')}');
  });

  test('nothing under $demoDir imports any feature (the demo stand-ins serve listings and businesses alike)', () {
    expect(graph.keys.where((String f) => f.startsWith(demoDir)), isNotEmpty);
    final List<String> found = featuresReachedFrom(graph, demoDir);
    expect(found, isEmpty, reason: 'the demo stand-ins reach a feature via:\n${found.join('\n')}');
  });

  test('nothing outside lib/features/businesses uses a businesses storage key (one starting "$businessesKeyPrefix")',
      () {
    final List<String> found = othersReadingBusinessesKeys(sources);
    expect(found, isEmpty, reason: "the businesses' stored data is touched at:\n${found.join('\n')}");
  });
}
