// The made-up ratings of PEOPLE the demo build starts with: the demo student, the demo business owner, some demo
// sellers and some demo service owners, each rated by a few simulated students when they settled a Looking For post.
// Every rating, text and post title here is invented, like the people. The server build never reads this file
// (ratings.dart reads it only when `usesServer` is false), so none of it reaches the live site.
//
// One of the demo student's three is for a sale instead: Shmuel Tessler bought his rain jacket and rated him for it
// (demo_sales.dart), so that sale is locked and "Ratings about you" shows a sale.
import 'demo_sales.dart';
import 'ratings.dart';

/// The made-up ratings the demo people start with, by account id, oldest first. Invented, like the people.
const Map<String, List<int>> seededRatings = <String, List<int>>{
  // Yoni Adler, the demo student.
  'me': <int>[5, 4, 5],
  // Noam Sternberg, the demo business owner.
  'demo-owner': <int>[5, 4, 5, 4, 5],
  // Some of the demo sellers.
  's1': <int>[5, 5, 4],
  's2': <int>[4, 5],
  's3': <int>[5],
  's5': <int>[3, 4],
  's9': <int>[5, 4, 4, 5],
  // Some of the demo service owners, rated as people (a service's own rating is separate: demo_service_ratings.dart).
  'owner-b01': <int>[5, 5, 4, 5, 5],
  'owner-b02': <int>[4, 5, 4],
  'owner-b05': <int>[5, 5, 5, 4],
  'owner-b09': <int>[5, 4, 4, 5, 4, 5],
  'owner-b10': <int>[5, 5, 5, 5, 4, 5],
  'owner-b13': <int>[4, 4, 5],
  'owner-b14': <int>[5, 4],
  'owner-b17': <int>[5, 5, 4],
  'owner-b20': <int>[5, 5, 5, 4, 5, 5, 5],
  'owner-s01': <int>[5, 4],
};

/// The simulated students who gave them, in turn (the rated person themselves is skipped). All are demo sellers.
const List<String> _raters = <String>['s1', 's3', 's5', 's7', 's2', 's4', 's6', 's8', 's10', 's11', 's12', 's9'];

/// What the demo student's three raters wrote, and what each was for, oldest first: a Looking For post, or (the
/// second, Shmuel Tessler's) the listing he bought from him.
const List<({String? body, String title, bool sale})> _aboutTheStudent = <({String? body, String title, bool sale})>[
  (
    body: 'Brought the graphing calculator back the next morning, as promised.',
    title: 'Borrow a graphing calculator',
    sale: false,
  ),
  (body: null, title: demoRatedSaleListingTitle, sale: true),
  (body: 'Helped me move two boxes up four flights. Very kind.', title: 'Help carrying boxes to the dorm', sale: false),
];

/// The made-up posts every other made-up rating was given for. A request is settled once, so no writer rated two
/// people for one request, and nobody's list shows two ratings for one request either: each rating takes the first
/// title here that neither its writer nor the rated person has yet.
const List<String> _otherTitles = <String>[
  'Jump-start a car battery',
  'Proofread a cover letter tonight',
  'Lend a hand for an hour',
  'Ride to the train station',
  'Help hanging two shelves',
  "Notes from Tuesday's biology lecture",
  'Carry a mini-fridge up to the fourth floor',
  'Borrow a bike pump',
  'Fix a squeaky dorm door',
  'Walk through a calculus problem set',
  'Pick up a parcel from the mailroom',
  'Set up a new printer',
  'Return two library books before noon',
  'Swap a lab shift on Thursday',
  'Lend a folding table for an evening',
  'Hem a pair of trousers',
];

/// How far apart the made-up ratings were given, oldest first.
const Duration _apart = Duration(days: 9, hours: 5);

/// The made-up ratings as rows, dated back from [launchedAt] (when the app was opened), oldest first. Each person's
/// raters start at a different place in [_raters], so the ratings are spread across the writers.
List<Rating> demoPersonRatings(DateTime launchedAt) {
  final List<Rating> all = <Rating>[];
  // The titles each writer has rated someone for, so far.
  final Map<String, Set<String>> titlesOfWriter = <String, Set<String>>{};
  int place = 0;
  for (final MapEntry<String, List<int>> person in seededRatings.entries) {
    final List<String> raters = <String>[
      for (final String r in _raters)
        if (r != person.key) r,
    ];
    final bool student = person.key == 'me';
    final Set<String> titlesOfPerson = <String>{};
    for (int i = 0; i < person.value.length; i++) {
      final String rater = raters[(place + i) % raters.length];
      final Set<String> writer = titlesOfWriter.putIfAbsent(rater, () => <String>{});
      final String title = student
          ? _aboutTheStudent[i].title
          : _otherTitles.firstWhere((String t) => !writer.contains(t) && !titlesOfPerson.contains(t));
      writer.add(title);
      titlesOfPerson.add(title);
      final bool sale = student && _aboutTheStudent[i].sale;
      assert(!sale || rater == demoRatedSaleBuyerId, 'the sale is rated by the student it was sold to');
      all.add(
        Rating(
          raterId: rater,
          ratedId: person.key,
          stars: person.value[i],
          bountyId: sale ? demoRatedSaleListingId : 'lf-made-up-${person.key}-${i + 1}',
          basis: sale ? RatingBasis.sale : RatingBasis.lookingFor,
          at: launchedAt.subtract(_apart * (person.value.length - i)),
          body: student ? _aboutTheStudent[i].body : null,
          basedOnTitle: title,
        ),
      );
    }
    place += person.value.length;
  }
  return all;
}
