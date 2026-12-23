// Every page's address (its "route path") written once, so no screen types a path string by hand.
//
// This file imports nothing on purpose: any feature may use it without being tied to another feature.

/// The addresses go_router matches. `abstract final` means nobody can create or extend this class; it is only a
/// named box for the constants.
abstract final class RoutePaths {
  /// The bare address: no page of its own; it sends the student on to [home] (or the sign-in rules send them on).
  static const String root = '/';

  /// The login screen: shown to anyone who is not signed in (SRS 3.1, Login).
  static const String login = '/login';

  /// One step of the create-an-account wizard (SRS 3.1, Account Creation). `:step` is the step's name.
  static const String onboardingPattern = '/onboarding/:step';

  /// The address of the wizard step [step] ("college", "email", "account", "major" or "photo").
  static String onboarding(String step) => '/onboarding/$step';

  /// The start of every wizard address, so the router can let a signed-out student through to all of them.
  static const String onboardingPrefix = '/onboarding/';

  /// The five tabs, in the order the tab bar shows them (SRS conformance plan, section 2.2).
  static const String services = '/services';
  static const String bounties = '/bounties';
  static const String home = '/home';
  static const String chats = '/chats';
  static const String bookmarks = '/bookmarks';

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

  /// The admin dashboard (SRS 2.3 C; 4.1.4, administrative views). The only page an admin account sees, besides
  /// Settings and a service's flyer; a student who asks for it is sent Home.
  static const String admin = '/admin';

  /// The developer dashboard (SDD, table of routes: "database status, start and stop, record tools, all colleges").
  /// Any signed-in student may ask for the page; the page itself asks the server what they may open, and the server
  /// checks again on every call.
  static const String dev = '/dev';

  /// The staff dashboard (SDD, table of routes: "review queue, read-only college figures").
  static const String staff = '/staff';

  /// The public status page: "Is LCM up?". Open to everyone in every sign-in state, signed out included, because
  /// it is where a stopped database is started again and nobody can sign in while the database is stopped.
  static const String status = '/status';

  /// A student's business dashboard: everything about the services they run (SRS 2.3 B, the "Entrepreneurial
  /// Student"). Any signed-in student may open it; one with no service is told how to make one.
  static const String business = '/business';

  /// The service form, empty: "Create Service" on the Account page (SRS 3.4).
  static const String newService = '/service/new';

  /// One service's flyer. The `:id` part is a placeholder go_router fills in ("/service/b01").
  static const String servicePattern = '/service/:id';

  /// The address of the flyer of the service [id].
  static String service(String id) => '/service/$id';

  /// The flyer of the service [id] with its rating sheet open: where the ask to rate a service leads.
  static String rateService(String id) => '/service/$id?rate=1';

  /// The flyer of the service [id] with its ratings open: where the other notifications about its ratings lead (a
  /// student rated your service; staff removed your rating).
  static String serviceRatings(String id) => '/service/$id?ratings=1';

  /// The list of the ratings about the signed-in student, opened from their rating on the Account page.
  static const String myRatings = '/account/ratings';

  /// The service form, filled in, to edit the service `:id` (SRS 3.4, Editing A Service).
  static const String editServicePattern = '/service/:id/edit';

  /// The address of the form that edits the service [id].
  static String editService(String id) => '/service/$id/edit';

  /// One conversation, full screen over the tabs (SRS 3.5, Continuing A conversation). `:id` is the conversation's id.
  static const String chatPattern = '/chats/:id';

  /// The address of the conversation [id] ("/chats/chat-1").
  static String chat(String id) => '/chats/$id';

  /// The name of the part of a chat's address that opens it with the rating sheet for the seller of the listing it
  /// names: where the ask to rate a seller leads.
  static const String rateSellerParam = 'rateSeller';

  /// The conversation [id] with the rating sheet open for the seller of the listing [listingId] it is about
  /// ("/chats/chat-3?rateSeller=u1").
  static String chatRateSeller(String id, String listingId) =>
      Uri(path: '/chats/$id', queryParameters: <String, String>{rateSellerParam: listingId}).toString();

  /// The bell's list of notifications (SRS slice 4).
  static const String notifications = '/notifications';

  /// The Looking For form, empty: the Bounty Board's "Post what you're looking for" (SRS 3.7, Post A Bounty).
  static const String newBounty = '/bounty/new';

  /// The same form started with Meal chosen (2026-12-20): Home's meals line "Post a request" and "Ask for a meal"
  /// start on "Ask for a meal", "Trade my meal" on the trade. The query word is read by the form's route, not a page of
  /// its own.
  static const String mealRequestParam = 'for';
  static const String newMealRequest = '/bounty/new?$mealRequestParam=meal';
  static const String newMealAsk = newMealRequest;
  static const String newMealTrade = '/bounty/new?$mealRequestParam=trade';

  /// One Looking For post, full screen (SRS 3.7, Claiming A Bounty: the post "expands to takeover the screen").
  static const String bountyPattern = '/bounty/:id';

  /// The address of the Looking For post [id] ("/bounty/lf-1").
  static String bounty(String id) => '/bounty/$id';

  /// The Looking For form, filled in, to edit the post `:id` (SRS 4.1.4, owner management).
  static const String editBountyPattern = '/bounty/:id/edit';

  /// The address of the form that edits the Looking For post [id].
  static String editBounty(String id) => '/bounty/$id/edit';

  /// Settling the Looking For post `:id`: pick who helped, then rate them (SRS 3.7, Settle A Bounty).
  static const String settleBountyPattern = '/bounty/:id/settle';

  /// The address of the page that settles the Looking For post [id].
  static String settleBounty(String id) => '/bounty/$id/settle';

  /// The meal pass of one claimed hefker meal: what the student who claimed it shows at the cafeteria counter. Only
  /// the two students on it can open it. `:id` is the meal's id.
  static const String mealPassPattern = '/meal/:id';

  /// The address of the pass of the meal [id] ("/meal/meal-3").
  static String mealPass(String id) => '/meal/$id';

  /// The glass lab: a page for measuring glass. It exists only in debug builds (the ones made while developing).
  static const String debugGlass = '/debug/glass';
}

/// A map with nothing in it becomes null, so an address with no extras has no "?" on the end.
extension on Map<String, String> {
  Map<String, String>? get nonEmptyOrNull => isEmpty ? null : this;
}
