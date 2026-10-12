// Every page's address (its "route path") written once, so no screen types a path string by hand.
//
// This file imports nothing on purpose: any feature may use it without being tied to another feature.

/// The addresses go_router matches. `abstract final` means nobody can create or extend this class; it is only a
/// named box for the constants.
abstract final class RoutePaths {
  /// The gate: shown until a Lander email is accepted.
  static const String signIn = '/sign-in';

  /// The three tabs, in the order the tab bar shows them.
  static const String services = '/services';
  static const String home = '/home';
  static const String saved = '/saved';

  /// Pages that slide in OVER the tabs (the tab bar is hidden while they are open).
  static const String account = '/account';
  static const String settings = '/settings';

  /// One listing's own page. The `:id` part is a placeholder go_router fills in ("/listing/t1").
  static const String listingPattern = '/listing/:id';

  /// The post-a-listing form.
  static const String postListing = '/post';

  /// The same form, opened to edit the listing [id] ("/post?edit=e8").
  static String editListing(String id) =>
      Uri(path: postListing, queryParameters: <String, String>{'edit': id}).toString();

  /// One Home row opened as a full grid ("See all").
  static const String listingRowPattern = '/listings/row/:rowId';

  /// The address of the listing [id].
  ///
  /// [from] says which card was tapped (a listing can sit in two rows at once, so the id alone is not enough).
  /// The page uses it to find the picture that should travel across the screen. [stock] is which of the four
  /// paper colours that card's picture used, so the big picture matches the small one.
  static String listing(String id, {String? from, int? stock}) => Uri(
        path: '/listing/$id',
        queryParameters: <String, String>{
          'from': ?from,
          if (stock != null) 'stock': '$stock',
        }.nonEmptyOrNull,
      ).toString();

  /// The address of the "See all" page for the Home row [rowId].
  static String listingRow(String rowId) => '/listings/row/$rowId';

  /// The glass lab: a page for measuring glass. It exists only in debug builds (the ones made while developing).
  static const String debugGlass = '/debug/glass';
}

/// A map with nothing in it becomes null, so an address with no extras has no "?" on the end.
extension on Map<String, String> {
  Map<String, String>? get nonEmptyOrNull => isEmpty ? null : this;
}
