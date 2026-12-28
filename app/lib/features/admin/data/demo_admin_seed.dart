// The made-up records the DEMO build's dashboard starts with, besides its people and listings (those are in
// demo_admin_api.dart): the student services, the Looking For posts, and the marketplace rules with their defaults.
//
// Nothing here names a real person or a real business. The services and posts are invented for the practice
// dashboard, enough of them that the Services list is cut at 50 and says how many more match. The rules are the
// real server's (lcm_server/lib/src/settings/settings_registry.dart) without its Matching and Meals groups, with the
// same words, defaults and ranges, so the practice Rules page behaves like the real one.
import 'admin_models.dart';

/// One made-up service: its name, and the name of its category on the Services board.
typedef SeedService = (String name, String category);

/// The made-up Lander services, in no particular order. demo_admin_api.dart gives each an owner, an age and a state.
const List<SeedService> seedServices = <SeedService>[
  ('Calculus Tutoring by the Hour', 'Tutoring & lessons'),
  ('Phone Screen Repair', 'Tech repair'),
  ('Shabbos Kugel Orders', 'Food & catering'),
  ('Dorm Room Haircuts', 'Barber & grooming'),
  ('Suit Alterations', 'Tailoring & alterations'),
  ('Move-In Help', 'Moving & hauling'),
  ('Airport Rides', 'Car rental & errands'),
  ('Sefer Rebinding', 'Design, printing & book binding'),
  ('Sukkah Building Crew', 'Sukkah building & holiday help'),
  ('Notary Appointments', 'Other service'),
  ('Organic Chemistry Review Sessions', 'Tutoring & lessons'),
  ('Laptop Tune-Up', 'Tech repair'),
  ('Late-Night Sandwiches', 'Food & catering'),
  ('Beard Trims', 'Barber & grooming'),
  ('Pants Hemming', 'Tailoring & alterations'),
  ('Storage Runs', 'Moving & hauling'),
  ('Grocery Runs', 'Car rental & errands'),
  ('Poster Printing', 'Design, printing & book binding'),
  ('Lulav and Esrog Sets', 'Sukkah building & holiday help'),
  ('Bike Tune-Ups', 'Other service'),
  ('Accounting Homework Help', 'Tutoring & lessons'),
  ('Printer Setup and Fixes', 'Tech repair'),
  ('Cholent to Go', 'Food & catering'),
  ('Pre-Shabbos Haircuts', 'Barber & grooming'),
  ('Button and Zipper Repair', 'Tailoring & alterations'),
  ('Furniture Assembly', 'Moving & hauling'),
  ('Sunday Car Share', 'Car rental & errands'),
  ('Logo Design', 'Design, printing & book binding'),
  ('Pesach Cleaning Help', 'Sukkah building & holiday help'),
  ('Headshot Photos', 'Other service'),
  ('Hebrew Reading Practice', 'Tutoring & lessons'),
  ('Wi-Fi and Router Help', 'Tech repair'),
  ('Birthday Cake Orders', 'Food & catering'),
  ('Upsherin Haircuts', 'Barber & grooming'),
  ('Tzitzis Tying', 'Tailoring & alterations'),
  ('Fridge Hauling', 'Moving & hauling'),
  ('Package Pickup', 'Car rental & errands'),
  ('Resume Design', 'Design, printing & book binding'),
  ('Menorah Setup', 'Sukkah building & holiday help'),
  ('Event Setup Crew', 'Other service'),
  ('Python for Beginners', 'Tutoring & lessons'),
  ('Data Recovery', 'Tech repair'),
  ('Fresh Challah Fridays', 'Food & catering'),
  ('End-of-Year Move-Out', 'Moving & hauling'),
  ('Laundry Drop-Off', 'Car rental & errands'),
  ('Photo Editing', 'Design, printing & book binding'),
  ('Purim Basket Delivery', 'Sukkah building & holiday help'),
  ('Essay Editing in a Day', 'Tutoring & lessons'),
  ('PC Building', 'Tech repair'),
  ('Dorm Coffee Cart', 'Food & catering'),
  ('Simcha Invitations', 'Design, printing & book binding'),
  ('Statistics Exam Prep', 'Tutoring & lessons'),
  ('Tablet Battery Swaps', 'Tech repair'),
  ('Kiddush Platters', 'Food & catering'),
  ('Custom Benchers', 'Design, printing & book binding'),
  ('Guitar Lessons', 'Tutoring & lessons'),
  ('Iced Coffee Delivery', 'Food & catering'),
  ('MCAT Study Partner', 'Tutoring & lessons'),
  ('Public Speaking Coaching', 'Tutoring & lessons'),
  ('Excel for Finance Majors', 'Tutoring & lessons'),
  ('Chavrusa Matching', 'Tutoring & lessons'),
];

/// The two made-up services at the made-up Sample College.
const List<SeedService> seedSampleServices = <SeedService>[
  ('Sample Tutoring Desk', 'Tutoring & lessons'),
  ('Sample Print Shop', 'Design, printing & book binding'),
];

/// One made-up Looking For post: its title, its category, what the student offers in cents (null = no amount
/// named), and where it stands.
typedef SeedRequest = (String title, String category, int? budgetCents, RequestState state);

/// The made-up Lander posts, newest first.
const List<SeedRequest> seedRequests = <SeedRequest>[
  ('Ride to Monsey this Thursday night', 'Rides', 1500, RequestState.open),
  ('Looking for a used TI-84', 'Textbooks & course materials', 3000, RequestState.open),
  ('Someone to assemble a bookshelf', 'Gigs & jobs', 2000, RequestState.open),
  ('Ride to JFK on Sunday morning', 'Rides', 4000, RequestState.open),
  ('Looking for Organic Chemistry, 3rd edition', 'Textbooks & course materials', null, RequestState.open),
  ('Help moving a couch to the third floor', 'Gigs & jobs', 2500, RequestState.settled),
  ('Need a suit pressed before Shabbos', 'Gigs & jobs', 1000, RequestState.open),
  ('Looking for a mini fridge', 'Home, furniture & kitchen', 5000, RequestState.open),
  ('Photographer for a siyum', 'Gigs & jobs', null, RequestState.settled),
  ('Ride to Lakewood for Shabbos', 'Rides', 2000, RequestState.expired),
  ('Tutor for the Statistics midterm', 'Gigs & jobs', 3000, RequestState.open),
  ('Looking for a desk chair', 'Home, furniture & kitchen', 1500, RequestState.expired),
  ('Someone to fix a cracked phone screen', 'Gigs & jobs', 4000, RequestState.settled),
  ('Need a USB-C laptop charger', 'Electronics', 1500, RequestState.open),
  ('Ride back from Newark airport', 'Rides', 3500, RequestState.expired),
  ('Help setting up a printer', 'Gigs & jobs', null, RequestState.open),
  ('Looking for a bike', 'Sports, hobbies & personal care', 6000, RequestState.open),
  ('Looking for an Accounting textbook', 'Textbooks & course materials', 2500, RequestState.settled),
  ('Proofreader for a term paper', 'Gigs & jobs', 2000, RequestState.open),
  ('Looking for a graphing calculator case', 'Electronics', null, RequestState.expired),
];

/// The two made-up posts at the made-up Sample College.
const List<SeedRequest> seedSampleRequests = <SeedRequest>[
  ('Sample ride share to the train', 'Rides', 500, RequestState.open),
  ('Sample lab partner wanted', 'Gigs & jobs', null, RequestState.open),
];

/// One rule as the server's own list defines it.
class SeedRule {
  const SeedRule({
    required this.key,
    required this.group,
    required this.label,
    required this.help,
    required this.kind,
    required this.unit,
    required this.defaultValue,
    required this.min,
    required this.max,
  });

  final String key;
  final String group;
  final String label;
  final String help;
  final RuleKind kind;
  final String unit;
  final num defaultValue;
  final num min;
  final num max;

  /// [value] written the one way the server stores it: "30", not "30.0"; "2.5", not "2.50".
  String format(num value) {
    if (kind != RuleKind.decimal) return value.toInt().toString();
    final String text = value.toDouble().toString();
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }
}

const String _interest = 'Interest scoring';
const String _keeping = 'Keeping posts';
const String _ratings = 'Ratings';
const String _staff = 'Staff';

/// The rules, in the order the Rules page shows them.
const List<SeedRule> seedRules = <SeedRule>[
  SeedRule(
    key: 'interest.view_points',
    group: _interest,
    label: 'Opening a listing',
    help:
        "Points a student's interest in a category gains when they open a listing in it, at most once per listing "
        'a day.',
    kind: RuleKind.decimal,
    unit: 'points',
    defaultValue: 1,
    min: 0,
    max: 20,
  ),
  SeedRule(
    key: 'interest.bookmark_points',
    group: _interest,
    label: 'Bookmarking',
    help: 'Points gained when a student bookmarks a listing or a service in the category.',
    kind: RuleKind.decimal,
    unit: 'points',
    defaultValue: 3,
    min: 0,
    max: 20,
  ),
  SeedRule(
    key: 'interest.conversation_points',
    group: _interest,
    label: 'Starting a chat',
    help:
        'Points gained when a student starts a chat about a listing, a service or a Looking For post in the '
        'category.',
    kind: RuleKind.decimal,
    unit: 'points',
    defaultValue: 4,
    min: 0,
    max: 20,
  ),
  SeedRule(
    key: 'interest.bid_points',
    group: _interest,
    label: 'Placing a bid',
    help: 'Points gained for each accepted bid on an auction in the category.',
    kind: RuleKind.decimal,
    unit: 'points',
    defaultValue: 5,
    min: 0,
    max: 20,
  ),
  SeedRule(
    key: 'interest.request_post_points',
    group: _interest,
    label: 'Posting a Looking For request',
    help: 'Points gained when a student posts a Looking For request in the category.',
    kind: RuleKind.decimal,
    unit: 'points',
    defaultValue: 5,
    min: 0,
    max: 20,
  ),
  SeedRule(
    key: 'interest.half_life_days',
    group: _interest,
    label: 'How fast interest fades',
    help: "After this many days without new points, a student's interest in a category counts half as much.",
    kind: RuleKind.days,
    unit: 'days',
    defaultValue: 30,
    min: 1,
    max: 365,
  ),
  SeedRule(
    key: 'retention.unlisted_days',
    group: _keeping,
    label: 'Keeping an unlisted post',
    help: 'Days an unlisted listing or service is kept, so it can be put back, before it is deleted for good.',
    kind: RuleKind.days,
    unit: 'days',
    defaultValue: 30,
    min: 1,
    max: 365,
  ),
  // Export F (2026-12-27): the notice before a Looking For post ends, and the server's hourly clean-up. On the practice
  // dashboard the first sets when a student who can sign in to the practice copy is warned
  // (data/student_posts_port.dart); there is no clean-up to switch off.
  SeedRule(
    key: expiryWarningRuleKey,
    group: _keeping,
    label: 'Days before a Looking For post ends that its owner is warned',
    help:
        'An open Looking For post ends by itself 30 days after it was posted or renewed. Its owner is sent one notice '
        'this many days before, in time to renew it.',
    kind: RuleKind.days,
    unit: 'days',
    defaultValue: 3,
    min: 1,
    max: 14,
  ),
  SeedRule(
    key: 'cleanup.deletes_on',
    group: _keeping,
    label: 'The hourly clean-up deletes what is past its date (1), or only counts it (0)',
    help:
        '1: every hour LCM deletes for good what is past its date, such as a listing or a service taken down longer '
        'ago than the rule above allows. 0: it deletes nothing, warns nobody, and only writes its counts in the '
        "server's log. The first run after the server starts only counts, whatever is set here.",
    kind: RuleKind.wholeNumber,
    unit: '(1 on, 0 off)',
    defaultValue: 1,
    min: 0,
    max: 1,
  ),
  // Rules approved 2026-12-14, rule 8; renamed in export F, when the spotlight card it was named after was gone. On
  // the practice dashboard it sets when the practice copy shows a service's average (data/ratings_port.dart). The key
  // keeps its old name: a saved value is found by it.
  SeedRule(
    key: spotlightRuleKey,
    group: _ratings,
    label: 'Ratings before an average shows',
    help:
        'The fewest ratings a service needs before students see its average. Below that they see only how many '
        'ratings it has.',
    kind: RuleKind.wholeNumber,
    unit: 'ratings',
    defaultValue: 3,
    min: 1,
    max: 20,
  ),
  // College staff join by a developer's invitation (the owner's decision of 2026-12-20). On the practice dashboard
  // it sets how long a new or re-sent practice invitation lasts.
  SeedRule(
    key: staffInviteDaysKey,
    group: _staff,
    label: 'How long a staff invitation lasts',
    help:
        'Days the link in a staff invitation email keeps working. After that the invitation shows as expired, and a '
        'developer can send it again, which starts the days over.',
    kind: RuleKind.days,
    unit: 'days',
    defaultValue: 7,
    min: 1,
    max: 30,
  ),
];

/// The staff invitation rule's key, the same as the server's.
const String staffInviteDaysKey = 'staff.invite_days';

/// The key of "Days before a Looking For post ends that its owner is warned", the same as the server's.
const String expiryWarningRuleKey = 'looking_for.expiry_warning_days';

/// The key of "Ratings before an average shows", the same as the server's (its name is from the spotlight card the
/// Service Hub had until 2026-12-23).
const String spotlightRuleKey = 'ratings.spotlight_min_ratings';
