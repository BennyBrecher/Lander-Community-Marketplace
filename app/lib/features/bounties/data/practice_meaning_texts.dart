// What the PRACTICE copy's meaning engine is given to read: the exact text of a listing, a service and a Looking For
// request, and the ordinary posts a request is measured against. A copy, word for word, of the server's
// lcm_server/lib/src/matching/embedding_texts.dart and yardstick.dart: keep them the same. The bars were measured on
// exactly these words (practice_meaning_test.dart checks the posts and the bars against the server's files).

/// The model's own instruction for a search request. Listings and services are sent as they are.
const String requestPrefix = 'Represent this sentence for searching relevant passages: ';

/// A listing (its title and description) or a service (its name, its category's name and its description).
String thingText(List<String> parts) => parts.join('. ');

/// A request with its details: the instruction, then the title, then the details when there are any.
String requestText(String title, String details) {
  final String t = title.trim();
  final String d = details.trim();
  return d.isEmpty ? '$requestPrefix$t' : '$requestPrefix$t. $d';
}

/// The texts of a request, whose vectors are averaged into its one vector: the title alone, and the title with the
/// details, so the title counts twice.
List<String> requestTexts(String title, String details) {
  final String alone = requestText(title, '');
  final String whole = requestText(title, details);
  return alone == whole ? <String>[alone] : <String>[alone, whole];
}

/// The fixed, made-up posts a request's FLOOR is measured against: how close it is to posts in general. A short product
/// word sits close to every product and a long sentence far from everything, its true answer included, so a closeness
/// means something only against that floor.
const List<String> ordinaryPosts = <String>[
  'Road bike, 21 speed. Rides well, a few scratches on the frame. Pick up near campus.',
  'Calculus textbook, 8th edition. Some highlighting in the first chapters, otherwise clean.',
  'Winter coat, size L. Worn one season, very warm. Selling because it no longer fits.',
  'Microwave. Works perfectly, moving out and cannot take it with me.',
  'Queen bed frame, wood. Easy to take apart, you carry it.',
  'Bluetooth headphones. Battery lasts all day, comes with the case and cable.',
  'Graphing calculator. Used for two semesters, fresh batteries.',
  'Desk lamp with a dimmer. Like new.',
  'Laptop, 14 inch, 16GB memory. Battery still good, charger included.',
  'Bookshelf, five shelves, white. Small chip on one corner.',
  "Men's dress shoes size 10, black leather. Worn twice.",
  'Electric kettle, 1.7 litres. Works great.',
  'Set of Chumashim with commentaries. Good condition, name written inside.',
  'Phone, 128GB, unlocked. Screen has no cracks, comes with a case.',
  'Two tickets to a basketball game this Sunday. Cannot make it, selling at face value.',
  'Acoustic guitar with a soft case. Good for a beginner.',
  'Mini fridge with a small freezer. Clean and cold.',
  'Backpack with a laptop pocket. Barely used.',
  'Standing fan, three speeds. Quiet.',
  'Organic chemistry model kit and study guide. Helped me a lot.',
  'Sofa, three seats, grey fabric. No stains, smoke-free apartment.',
  'Wireless mouse and keyboard set. Works with any computer.',
  'Suit, navy, 40 regular. Tailored once, in great shape.',
  'Rice cooker, 6 cups. Used a handful of times.',
  'Gaming console with two controllers and three games.',
  'Dumbbells, pair of 20 pounds. Rubber coated.',
  'Tablet with a keyboard case. Good for notes and reading.',
  'Area rug, 5 by 7. Just cleaned.',
  'Shabbos hot plate. Works, a little worn on the surface.',
  'Printer, black and white laser. Has toner left.',
  'Leather belt and two ties. Like new.',
  'Car, 2012, 110k miles. Runs well, new tires, clean title.',
  'Gift card for a clothing store, 50 dollars for 40.',
  'Case of water bottles and some snacks, free. Moving out tomorrow.',
  'Dresser with four drawers. Solid wood, heavy.',
  'Monitor, 24 inch, with an HDMI cable. No dead pixels.',
  'Menorah, brass. Used one year.',
  'Smartwatch with two bands and the charger.',
  'Toaster and a set of pots. Free to whoever picks them up first.',
  'Basketball and a hand pump. Good grip left.',
  'Math tutoring. Tutoring & lessons. Algebra through calculus, one on one, in the library or online.',
  'Haircuts in my dorm room. Barber & grooming. Fades and trims by appointment.',
  'Phone and laptop repair. Tech repair. Screens, batteries and slow computers fixed, usually the same day.',
  'Rides to the airport. Car rental & errands. Early mornings are fine, flat price.',
  'Homemade kugel and cholent for Shabbos. Food & catering. Order by Wednesday night.',
  'Moving help with a pickup truck. Moving & hauling. Dorm rooms and small apartments.',
  'Pants hemmed and buttons fixed. Tailoring & alterations. Back to you in two days.',
  'Flyers and logos designed. Design, printing & book binding. Fast turnaround for clubs and events.',
];
