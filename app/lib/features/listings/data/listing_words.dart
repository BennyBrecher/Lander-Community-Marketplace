// The words LCM uses for time and money on a listing: "2h 14m", "Posted 5h ago", "$850/mo". Plain functions, no UI.
//
// They live in one file so a countdown reads the same on a card, on the listing's page and in a test.
import 'category_catalog.dart';
import 'listing.dart';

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

/// True for a listing filed under [slug] whose price is per month: anything in the Housing family (a room, not an
/// object), even after Housing was retired.
bool pricedPerMonth(CategoryCatalog catalog, String slug) => catalog.familyOf(slug) == housingCategorySlug;

/// The step an OFFER moves by on the offer sheet, in dollars. (A bid moves by its auction's own minimum increase.)
const int bidStep = 5;

/// The lowest bid LCM will take on [listing]: the starting bid while nobody has bid yet, then the top bid plus the
/// auction's own minimum increase (SRS 3.2, "configurable minimum-bid-increase").
int nextBidFloor(Listing listing) {
  final Auction? auction = listing.auction;
  if (auction == null) return listing.currentPrice + bidStep;
  // The server build: the server's own lowest bid, when the app was told it.
  if (auction.floor case final int floor) return floor;
  return auction.bidCount == 0 ? auction.currentBid : auction.currentBid + auction.minIncrease;
}

/// A day, in words: "Thu 31 Dec". Written by hand (no date package): the names below are the whole of it.
String dayWords(DateTime day) {
  const List<String> days = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const List<String> months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
  ];
  return '${days[day.weekday - 1]} ${day.day} ${months[day.month - 1]}';
}

/// When an auction ends, in words a student reads at a glance: "today at 6:30 PM", "tomorrow at 9:00 AM", or
/// "Fri 30 Oct at 6:00 PM" further out.
String endTimeWords(DateTime end, DateTime now) {
  final int hour12 = end.hour % 12 == 0 ? 12 : end.hour % 12;
  final String time = '$hour12:${end.minute.toString().padLeft(2, '0')} ${end.hour < 12 ? 'AM' : 'PM'}';
  final DateTime today = DateTime(now.year, now.month, now.day);
  // Rounded, so a day that is 23 or 25 hours long (the clocks changing) still counts as one day.
  final int dayGap = (DateTime(end.year, end.month, end.day).difference(today).inHours / 24).round();
  if (dayGap == 0) return 'today at $time';
  if (dayGap == 1) return 'tomorrow at $time';
  return '${dayWords(end)} at $time';
}

/// The rules line of an auction's page: "Bids go up by at least $5 · ends today at 6:30 PM".
///
/// The words after the dot are tied with no-break spaces (they look exactly like ordinary ones), so on a narrow phone
/// the line breaks after the dot and "ends today at 6:30 PM" goes down whole. With ordinary spaces a small iPhone
/// left "PM" alone on a second line.
///
/// [step] is the least a bid adds, as the page writes money ("$5"). Null leaves it out and the line says only
/// "Ends today at 6:30 PM": the server build while it holds only a card's short row, which does not carry the step.
/// Once the auction is [over] the step matters to nobody, so the line is only "Ended Sun 27 Dec at 7:41 PM". In both
/// short lines the time keeps its "AM" or "PM" beside it.
String auctionRulesWords({required String? step, required bool over, required DateTime end, required DateTime now}) {
  const String tie = '\u00A0';
  final String when = endTimeWords(end, now);
  if (!over && step != null) return 'Bids go up by at least $step · ${'ends $when'.replaceAll(' ', tie)}';
  final int beforeHalf = when.lastIndexOf(' ');
  return '${over ? 'Ended' : 'Ends'} ${when.replaceRange(beforeHalf, beforeHalf + 1, tie)}';
}

/// The tag on an auction card's picture: "Auction · 2h 14m", or "Auction · Ended" (SRS 4.1.2: a result shows its
/// sale format).
String auctionTagWords(Duration left) => 'Auction · ${countdownWords(left)}';

/// How long a deleted listing stays in bookmarks: "Gone from bookmarks in 23 days", "... in 1 day".
String bookmarkDaysLeftWords(int days) => 'Gone from bookmarks in $days ${days == 1 ? 'day' : 'days'}';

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
