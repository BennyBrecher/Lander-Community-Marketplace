// The yardstick: how close a request is to posts IN GENERAL, so closeness to one post can be read against it.
//
// Why. A raw closeness is not on one scale for every request. A short product word ("kindle", "wallet") sits
// close to every product on the board; a long sentence ("my laptop is super slow, can someone fix it") sits far
// from everything, its true answer included. So one bar on the raw number shows junk for the first kind and
// misses answers for the second. The cure is to subtract the request's FLOOR: its average closeness to a fixed
// set of ordinary, unrelated posts. What is left says how much closer a candidate is than posts usually are.
//
// The posts below are made up, of many kinds, in the shape a listing and a service are embedded in
// (matching/embedding_texts.dart). They are embedded once per server process; their average vector is kept in
// memory, and a request's floor is one multiplication with it. THE MEASURED BARS DEPEND ON THIS LIST as they
// depend on the model and the texts: change a post and measure again (test/integration/matching_bench_test.dart).
// On the tuning half of the measurement a random half of the list gave the same result, so no single post
// matters much.
import 'dart:math' as math;

import 'embedder.dart';

/// The fixed, made-up posts a request's floor is measured against.
const List<String> ordinaryPosts = [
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

/// The average vector of [ordinaryPosts], made once for the embedder in use.
abstract final class Yardstick {
  static Embedder? _madeBy;
  static List<double>? _average;
  static Future<List<double>?>? _making;

  /// The average of the ordinary posts' vectors (not of length one), or null when the embedder gives no
  /// vectors now. Made by the first caller, then kept; a test that swaps the embedder gets a new one.
  static Future<List<double>?> average() {
    final embedder = Embedders.current;
    final have = _average;
    if (have != null && identical(_madeBy, embedder)) return Future.value(have);
    final running = _making;
    if (running != null && identical(_madeBy, embedder)) return running;
    _madeBy = embedder;
    _average = null;
    final made = _make(embedder);
    _making = made;
    return made.whenComplete(() {
      if (identical(_making, made)) _making = null;
    });
  }

  static Future<List<double>?> _make(Embedder embedder) async {
    final vectors = await embedder.embed(ordinaryPosts);
    if (vectors == null || vectors.isEmpty) return null;
    final sum = List<double>.filled(vectors.first.length, 0);
    for (final vector in vectors) {
      final length = _length(vector);
      if (length == 0) continue;
      for (var i = 0; i < sum.length; i++) {
        sum[i] += vector[i] / length;
      }
    }
    final average = [for (final x in sum) x / vectors.length];
    if (identical(_madeBy, embedder)) _average = average;
    return average;
  }

  /// Makes the average in the background at the start, so the first check does not wait for it.
  static void warmUp() {
    if (!Embedders.current.configured) return;
    average().ignore();
  }

  /// The floor of a request whose vector is [request] (of length one): its average closeness to the ordinary
  /// posts, which is one multiplication with their [average] vector.
  static double floorOf(List<double> request, List<double> average) =>
      dot(request, average);

  /// The length of [average]; with the cosine distance to it, PostgreSQL can work out a floor by itself.
  static double lengthOf(List<double> average) => _length(average);
}

double _length(List<double> v) => math.sqrt(dot(v, v));

/// The sum of the products of two vectors' numbers.
double dot(List<double> a, List<double> b) {
  var sum = 0.0;
  for (var i = 0; i < a.length; i++) {
    sum += a[i] * b[i];
  }
  return sum;
}

/// The average direction of [vectors] as one vector of length one: each is first brought to length one, so none
/// counts more than another. Null when there is no direction to speak of.
List<double>? averageDirection(List<List<double>> vectors) {
  if (vectors.isEmpty) return null;
  final sum = List<double>.filled(vectors.first.length, 0);
  for (final vector in vectors) {
    final length = _length(vector);
    if (length == 0) continue;
    for (var i = 0; i < sum.length; i++) {
      sum[i] += vector[i] / length;
    }
  }
  final length = _length(sum);
  if (length == 0) return null;
  return [for (final x in sum) x / length];
}
