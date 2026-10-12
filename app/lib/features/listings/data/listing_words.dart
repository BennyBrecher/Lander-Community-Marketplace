// The words LCM uses for time and money on a listing: "2h 14m", "Posted 5h ago", "$850/mo". Plain functions, no UI.
//
// They live in one file so a countdown reads the same on a card, on the listing's page and in a test.
import 'listing.dart';
import 'listing_categories.dart';

/// How much time is left, in whole units (spec 4.3): "2d 5h", "2h 14m", under an hour "47m", and seconds only
/// inside the last minute ("38s"). Nothing left reads "Ended".
String countdownWords(Duration left) {
  if (left <= Duration.zero) return 'Ended';
  if (left.inMinutes < 1) return '${left.inSeconds}s';
  if (left.inHours < 1) return '${left.inMinutes}m';
  if (left.inDays < 1) return '${left.inHours}h ${left.inMinutes % 60}m';
  return '${left.inDays}d ${left.inHours % 24}h';
}

/// The same, said in full for VoiceOver (the iPhone's screen reader): "2 hours 14 minutes left".
String countdownSpoken(Duration left) {
  if (left <= Duration.zero) return 'ended';
  String count(int n, String unit) => '$n $unit${n == 1 ? '' : 's'}';
  if (left.inMinutes < 1) return '${count(left.inSeconds, 'second')} left';
  if (left.inHours < 1) return '${count(left.inMinutes, 'minute')} left';
  if (left.inDays < 1) return '${count(left.inHours, 'hour')} ${count(left.inMinutes % 60, 'minute')} left';
  return '${count(left.inDays, 'day')} ${count(left.inHours % 24, 'hour')} left';
}

/// The share of an auction's time that is still left, from 1 (just posted) down to 0 (ended). It sets the length
/// of the yellow time bar. An auction runs from the moment the listing was posted to the moment bidding closes.
double shareOfTimeLeft(Listing listing, DateTime now) {
  final Auction? auction = listing.auction;
  if (auction == null) return 0;
  final int whole = auction.endsAt.difference(listing.postedAt).inSeconds;
  if (whole <= 0) return 0;
  final int left = auction.endsAt.difference(now).inSeconds;
  return (left / whole).clamp(0.0, 1.0);
}

/// "Posted just now", "Posted 12m ago", "Posted 5h ago", "Posted 3d ago".
String postedAgo(DateTime postedAt, DateTime now) {
  final Duration age = now.difference(postedAt);
  if (age.inMinutes < 1) return 'Posted just now';
  if (age.inHours < 1) return 'Posted ${age.inMinutes}m ago';
  if (age.inDays < 1) return 'Posted ${age.inHours}h ago';
  return 'Posted ${age.inDays}d ago';
}

/// True for a category whose price is per month (a room, not an object).
bool pricedPerMonth(ListingCategory category) => category == ListingCategory.housing;

/// The smallest step a bid or an offer moves by, in dollars.
const int bidStep = 5;

/// The lowest bid the app will take on [listing]: one step above the current bid.
int nextBidFloor(Listing listing) => listing.currentPrice + bidStep;

/// "9 bids", "1 bid", "No bids yet".
String bidCountWords(int count) => switch (count) {
      0 => 'No bids yet',
      1 => '1 bid',
      _ => '$count bids',
    };

/// The part of a title before " — " (a long dash with spaces), which is where the demo titles put the course
/// code: "Campbell Biology, 12th ed — BIO 101" gives "Campbell Biology, 12th ed".
String titleWithoutCourse(String title) {
  final int dash = title.indexOf(' — ');
  return dash < 0 ? title : title.substring(0, dash);
}

/// A listing's title as the cards and sheets show it. A textbook drops the course code from its title (the
/// code is shown on its cover and in its facts); every other title is shown whole, dash and all.
String displayTitle(Listing listing) => listing.course == null ? listing.title : titleWithoutCourse(listing.title);

/// The same title with a very short last word (one or two letters, like the "M" in "Wool winter coat, size M")
/// tied to the word before it, so a line break never leaves it alone on the last line: "size M" moves down
/// together. The tie is a no-break space, which looks exactly like an ordinary space.
String keepLastWordAttached(String title) {
  final String trimmed = title.trimRight();
  final int space = trimmed.lastIndexOf(' ');
  if (space <= 0 || trimmed.length - space - 1 > 2) return trimmed;
  return '${trimmed.substring(0, space)}\u00A0${trimmed.substring(space + 1)}';
}
