// The demo catalogue: 45 invented listings around Lander College (Kew Gardens Hills, Queens). There is no backend
// yet, so this file IS the database for the demo. Every name here is made up.
//
// Ported from the frozen React prototype (prototypes/react-web/src/data/listings.ts) and re-filed into the
// placeholder categories in listing_categories.dart; four listings are new, shaped like kinds of post the WhatsApp
// research found (an air fryer new in box, dress shoes, lab safety glasses, movie tickets).
//
// Community words used in the text (defined once, here): sefarim = Jewish religious books (one is a sefer);
// Shas = the full set of the Talmud; Gemara = one part of the Talmud; Yom Tov = a Jewish holiday;
// shalom zachor = a Friday-night gathering celebrating a newborn boy; simcha = a celebration such as a wedding;
// tefillin / tallis = prayer items kept in bags.
//
// Times are RELATIVE to when the app launched, not fixed dates. A fixed "ends at 3 pm" would show "ended" the next
// day; "ends 2.4 hours after launch" always looks live, whenever the demo runs.
//
// Every listing here belongs to Lander College, except the three at the end, which belong to the made-up "Sample
// College (demo)": they exist only to show that one college never sees another's listings (SRS 1.2, tenants).
// Every auction takes bids in steps of at least $5 (Auction's default minimum increase).
import '../../auth/data/people.dart';
import '../../auth/data/tenants.dart';
import 'listing.dart';
import 'listing_categories.dart';

/// The seller id of the demo student Yoni Adler (features/auth/data/people.dart), whose three listings below
/// show up under "My listings" when the demo account is signed in.
const String currentStudentSellerId = demoStudentId;

/// The demo student as a seller, built from his account so the two never disagree.
final Seller currentStudent = Seller(
  id: demoStudent.id,
  name: demoStudent.displayName,
  major: demoStudent.major,
  classYear: demoStudent.classYear,
  verified: true,
);

/// Twelve invented sellers. One is not yet verified so the badge logic has something to show.
const Seller _moshe = Seller(id: 's1', name: 'Moshe Kaplowitz', major: 'Accounting', classYear: 2027, verified: true);
const Seller _dov = Seller(id: 's2', name: 'Dov Brenner', major: 'Computer Science', classYear: 2026, verified: true);
const Seller _shmuel = Seller(id: 's3', name: 'Shmuel Tessler', major: 'Biology', classYear: 2028, verified: true);
const Seller _yaakov =
    Seller(id: 's4', name: 'Yaakov Hersh', major: 'Business Management', classYear: 2027, verified: true);
const Seller _avi = Seller(id: 's5', name: 'Avi Lerner', major: 'Finance', classYear: 2026, verified: true);
const Seller _naftali = Seller(id: 's6', name: 'Naftali Stern', major: 'Psychology', classYear: 2028, verified: true);
const Seller _eitan = Seller(id: 's7', name: 'Eitan Roth', major: 'Mathematics', classYear: 2027, verified: true);
const Seller _meir =
    Seller(id: 's8', name: 'Meir Danziger', major: 'Political Science', classYear: 2029, verified: true);
const Seller _chaim =
    Seller(id: 's9', name: 'Chaim Weinberg', major: 'Computer Science', classYear: 2027, verified: true);
const Seller _zev = Seller(id: 's10', name: 'Zev Kramer', major: 'Marketing', classYear: 2026, verified: true);
const Seller _binyomin = Seller(id: 's11', name: 'Binyomin Feuer', major: 'Education', classYear: 2028, verified: false);
const Seller _gavriel =
    Seller(id: 's12', name: 'Gavriel Mandel', major: 'Speech Pathology', classYear: 2029, verified: true);

/// Builds the 45 demo listings with times measured from [launchedAt] (the moment the app started).
List<Listing> buildDemoListings(DateTime launchedAt) {
  // Minutes, not hours, so fractions like 2.4 hours stay exact.
  DateTime ago(double hours) => launchedAt.subtract(Duration(minutes: (hours * 60).round()));
  DateTime ahead(double hours) => launchedAt.add(Duration(minutes: (hours * 60).round()));

  return <Listing>[
    // ─── Textbooks (including sefarim) ────────────────────────────────────────
    Listing(id: 't1', title: 'Data Structures & Algorithms in Java — MCON 251', price: 45, category: ListingCategory.textbooks, condition: ListingCondition.likeNew, course: 'MCON 251', majors: const <String>['Computer Science'], seller: _dov, pickupSpot: 'Lander lobby', postedAt: ago(5), photoCount: 2, description: 'Barely opened — I used the PDF all semester. Fourth edition, no highlighting. Comes with my printed lecture notes if you want them.'),
    Listing(id: 't2', title: 'Financial Accounting, 6th ed — ACC 101', price: 35, category: ListingCategory.textbooks, condition: ListingCondition.good, course: 'ACC 101', majors: const <String>['Accounting', 'Finance', 'Business Management'], seller: _moshe, pickupSpot: 'Lander lobby', postedAt: ago(20), photoCount: 1, description: 'Some pencil notes in the margins of chapters 1–6, otherwise clean. Same edition the course still uses.'),
    Listing(id: 't3', title: 'Campbell Biology, 12th ed — BIO 101', price: 60, category: ListingCategory.textbooks, condition: ListingCondition.good, course: 'BIO 101', majors: const <String>['Biology'], seller: _shmuel, pickupSpot: 'Dorm lobby, 150th St', postedAt: ago(31), photoCount: 2, description: 'Hardcover, spine intact. Retail is \$180 new. Happy to bring it to the dorm lobby any evening.'),
    Listing(id: 't4', title: 'Calculus: Early Transcendentals — MAT 201', price: 40, category: ListingCategory.textbooks, condition: ListingCondition.fair, course: 'MAT 201', majors: const <String>['Mathematics', 'Computer Science'], seller: _eitan, pickupSpot: 'Main St & 73rd Ave', postedAt: ago(48), photoCount: 1, description: 'Cover is bent and there is highlighting in the integration chapters, but every page is there. Price reflects it.'),
    Listing(id: 't5', title: 'Principles of Microeconomics — ECO 101', price: 25, category: ListingCategory.textbooks, condition: ListingCondition.good, course: 'ECO 101', majors: const <String>['Finance', 'Business Management', 'Accounting', 'Marketing'], seller: _avi, pickupSpot: 'Lander lobby', postedAt: ago(9), photoCount: 1, description: 'Loose-leaf in a binder. Access code already used, so this is just the book.'),
    Listing(id: 't6', title: 'Intro to Psychology — PSY 101 (code unused)', price: 30, category: ListingCategory.textbooks, condition: ListingCondition.newItem, course: 'PSY 101', majors: const <String>['Psychology', 'Speech Pathology', 'Education'], seller: _naftali, pickupSpot: 'Jewel Ave & 150th St', postedAt: ago(3), photoCount: 2, description: 'Still shrink-wrapped — I dropped the class in week one. The online access code inside has never been scratched.'),
    Listing(id: 't7', title: 'Operating System Concepts — MCON 351', price: 50, category: ListingCategory.textbooks, condition: ListingCondition.likeNew, course: 'MCON 351', majors: const <String>['Computer Science'], seller: _chaim, pickupSpot: 'Lander lobby', postedAt: ago(14), photoCount: 1, description: 'The dinosaur book, 10th edition. Clean. I can also send you my process-scheduling cheat sheet.'),
    Listing(id: 't8', title: 'Discrete Math bundle (textbook + solutions) — MAT 220', price: 38, category: ListingCategory.textbooks, condition: ListingCondition.good, course: 'MAT 220', majors: const <String>['Computer Science', 'Mathematics'], seller: _eitan, pickupSpot: 'Main St & 73rd Ave', postedAt: ago(70), photoCount: 2, description: 'Rosen 8th edition plus the student solutions manual. Sold as a pair only.'),
    Listing(id: 't9', title: 'Constitutional Law casebook — POL 230', price: 55, category: ListingCategory.textbooks, condition: ListingCondition.good, course: 'POL 230', majors: const <String>['Political Science'], seller: _meir, pickupSpot: 'Kissena Blvd bus stop', postedAt: ago(26), photoCount: 1, description: 'Heavy book, light use. Tabs still in place for the big cases.'),
    Listing(id: 't10', title: 'Free: General Chemistry textbook, older edition', price: 0, category: ListingCategory.textbooks, condition: ListingCondition.fair, course: 'CHM 101', majors: const <String>['Biology'], seller: _shmuel, pickupSpot: 'Dorm lobby, 150th St', postedAt: ago(12), photoCount: 1, description: 'Two editions behind, which is why it is free. The chapter problems are the same. First to message takes it.'),
    Listing(id: 't11', title: 'Artscroll Gemara set — Brachos, Shabbos, Eruvin', price: 120, category: ListingCategory.textbooks, condition: ListingCondition.good, seller: _binyomin, pickupSpot: '77th Rd & Main St', postedAt: ago(44), photoCount: 2, description: 'Full-size Schottenstein volumes, bindings tight. Priced well under the store.'),
    Listing(id: 't12', title: 'Travel-size Shas, complete set', price: 180, category: ListingCategory.textbooks, condition: ListingCondition.good, seller: _yaakov, pickupSpot: 'Lander lobby', postedAt: ago(21), photoCount: 3, auction: Auction(currentBid: 210, bidCount: 7, endsAt: ahead(6.8)), description: 'Compact edition that fits a backpack. All volumes present. Bidding closes tonight.'),

    // ─── Housing (price is per month) ─────────────────────────────────────────
    Listing(id: 'h1', title: 'Sublet: room on 77th Rd, Jan–Jun', price: 850, category: ListingCategory.housing, condition: ListingCondition.good, seller: _avi, pickupSpot: '77th Rd & Main St', postedAt: ago(27), photoCount: 3, description: 'Private room in a 3-bedroom, 6-minute walk to campus. Two chill roommates, both Lander. Utilities split.'),
    Listing(id: 'h2', title: 'Roommate wanted: 2BR on Main St near Jewel', price: 900, category: ListingCategory.housing, condition: ListingCondition.good, seller: _zev, pickupSpot: 'Main St & 73rd Ave', postedAt: ago(45), photoCount: 2, description: 'Renovated kitchen, laundry in the building. Looking for someone quiet-ish from January.'),
    Listing(id: 'h3', title: 'Summer sublet: basement apartment on 150th St', price: 1100, category: ListingCategory.housing, condition: ListingCondition.good, seller: _yaakov, pickupSpot: 'Dorm lobby, 150th St', postedAt: ago(100), photoCount: 3, description: 'Whole basement apartment, separate entrance, June through August. Furnished.'),
    Listing(id: 'h4', title: 'Roommate spot — 3BR on 73rd Ave', price: 750, category: ListingCategory.housing, condition: ListingCondition.fair, seller: _meir, pickupSpot: 'Main St & 73rd Ave', postedAt: ago(35), photoCount: 2, description: 'Smallest bedroom in the apartment, hence the price. Walking distance to everything.'),

    // ─── Clothing & shoes ─────────────────────────────────────────────────────
    Listing(id: 'c1', title: 'Navy suit, 40R — worn twice', price: 90, category: ListingCategory.clothing, condition: ListingCondition.likeNew, seller: _avi, pickupSpot: 'Main St & 73rd Ave', postedAt: ago(24), photoCount: 2, description: 'Slim-fit, jacket and pants, dry-cleaned. Worn to two weddings.'),
    Listing(id: 'c2', title: 'Black suit, 38S', price: 60, category: ListingCategory.clothing, condition: ListingCondition.good, seller: _moshe, pickupSpot: 'Lander lobby', postedAt: ago(72), photoCount: 2, description: 'Classic fit. Small hem repair on one pant leg, invisible when worn.'),
    Listing(id: 'c3', title: 'White dress shirts × 4, 16.5/34', price: 25, category: ListingCategory.clothing, condition: ListingCondition.good, seller: _meir, pickupSpot: 'Kissena Blvd bus stop', postedAt: ago(38), photoCount: 1, description: 'Four non-iron shirts, all the same size. Sold as a set.'),
    Listing(id: 'c4', title: 'Wool winter coat, size M', price: 20, category: ListingCategory.clothing, condition: ListingCondition.good, seller: _zev, pickupSpot: '77th Rd & Main St', postedAt: ago(13), photoCount: 2, auction: Auction(currentBid: 28, bidCount: 4, endsAt: ahead(4.2)), description: 'Charcoal, knee length, warm. Moving somewhere without a winter.'),
    Listing(id: 'c5', title: 'Leather dress shoes, men\'s 9.5', price: 40, category: ListingCategory.clothing, condition: ListingCondition.likeNew, seller: _gavriel, pickupSpot: 'Jewel Ave & 150th St', postedAt: ago(30), photoCount: 2, description: 'Black oxfords, worn a few times to simchas. Wrong size for me. Open to offers.'),

    // ─── Appliances ───────────────────────────────────────────────────────────
    Listing(id: 'p1', title: 'Mini fridge, 3.2 cu ft — works great', price: 40, category: ListingCategory.appliances, condition: ListingCondition.good, seller: _yaakov, pickupSpot: 'Dorm lobby, 150th St', postedAt: ago(6), photoCount: 3, auction: Auction(currentBid: 55, bidCount: 6, endsAt: ahead(2.4)), description: 'Graduating and clearing the room. Small freezer section, quiet, one shelf. Bidding since the WhatsApp group had five people asking.'),
    Listing(id: 'p2', title: 'Desk lamp with USB charging port', price: 12, category: ListingCategory.appliances, condition: ListingCondition.good, seller: _moshe, pickupSpot: 'Lander lobby', postedAt: ago(2), photoCount: 1, description: 'LED, three brightness levels, USB-A port in the base. Bulb is built in.'),
    Listing(id: 'p3', title: 'Standing fan, 16 inch, oscillating', price: 8, category: ListingCategory.appliances, condition: ListingCondition.good, seller: _gavriel, pickupSpot: 'Jewel Ave & 150th St', postedAt: ago(4), photoCount: 1, auction: Auction(currentBid: 12, bidCount: 3, endsAt: ahead(1.2)), description: 'Three speeds, remote included. Summer is over, so it goes to the highest bid today.'),
    Listing(id: 'p4', title: 'Keurig K-Mini coffee maker', price: 25, category: ListingCategory.appliances, condition: ListingCondition.good, seller: _shmuel, pickupSpot: 'Dorm lobby, 150th St', postedAt: ago(16), photoCount: 2, description: 'Single-serve, descaled last month. Comes with a reusable pod so you are not buying K-cups.'),
    Listing(id: 'p5', title: 'Air fryer, 4 qt — new in box', price: 60, category: ListingCategory.appliances, condition: ListingCondition.newItem, seller: _naftali, pickupSpot: 'Dorm lobby, 150th St', postedAt: ago(8), photoCount: 1, description: 'Got two as gifts. Still sealed. I can bring it to the dorm lobby tonight.'),

    // ─── Electronics ──────────────────────────────────────────────────────────
    Listing(id: 'e1', title: 'Sony WH-1000XM4 noise-cancelling headphones', price: 80, category: ListingCategory.electronics, condition: ListingCondition.good, majors: const <String>['Computer Science'], seller: _chaim, pickupSpot: 'Lander lobby', postedAt: ago(8), photoCount: 3, auction: Auction(currentBid: 95, bidCount: 9, endsAt: ahead(3.1)), description: 'Battery still lasts a full day. Ear pads replaced in the spring. Case and cable included.'),
    Listing(id: 'e2', title: 'TI-84 Plus CE graphing calculator', price: 60, category: ListingCategory.electronics, condition: ListingCondition.likeNew, majors: const <String>['Mathematics', 'Finance', 'Accounting', 'Computer Science'], seller: _eitan, pickupSpot: 'Main St & 73rd Ave', postedAt: ago(28), photoCount: 1, description: 'Rechargeable model, charging cable included. Required for MAT 201 and allowed on the exams.'),
    Listing(id: 'e3', title: '24-inch Dell monitor, 1080p', price: 75, category: ListingCategory.electronics, condition: ListingCondition.good, majors: const <String>['Computer Science'], seller: _dov, pickupSpot: 'Dorm lobby, 150th St', postedAt: ago(15), photoCount: 2, description: 'HDMI and DisplayPort. No dead pixels. Stand tilts. Great second screen for coding.'),
    Listing(id: 'e4', title: 'Keychron K2 mechanical keyboard', price: 45, category: ListingCategory.electronics, condition: ListingCondition.likeNew, majors: const <String>['Computer Science'], seller: _chaim, pickupSpot: 'Lander lobby', postedAt: ago(50), photoCount: 2, description: 'Brown switches, Bluetooth and wired, Mac and Windows keycaps included.'),
    Listing(id: 'e5', title: 'iPad 9th gen, 64GB + case', price: 160, category: ListingCategory.electronics, condition: ListingCondition.good, seller: _zev, pickupSpot: '77th Rd & Main St', postedAt: ago(10), photoCount: 3, auction: Auction(currentBid: 180, bidCount: 12, endsAt: ahead(5.5)), description: 'Wi-Fi model, no scratches on the screen (always had a protector). Reset to factory before handoff.'),
    Listing(id: 'e6', title: 'HP DeskJet printer + half-full ink', price: 30, category: ListingCategory.electronics, condition: ListingCondition.good, seller: _naftali, pickupSpot: 'Jewel Ave & 150th St', postedAt: ago(64), photoCount: 1, description: 'Prints and scans over Wi-Fi. Black and color cartridges about half full.'),
    Listing(id: 'e7', title: 'USB-C hub with HDMI + SD reader', price: 15, category: ListingCategory.electronics, condition: ListingCondition.likeNew, majors: const <String>['Computer Science'], seller: _dov, pickupSpot: 'Lander lobby', postedAt: ago(1), photoCount: 1, description: 'Seven ports. Bought a laptop that does not need it.'),
    Listing(id: 'e8', title: 'Logitech MX Master 2S mouse', price: 30, category: ListingCategory.electronics, condition: ListingCondition.likeNew, majors: const <String>['Computer Science'], seller: currentStudent, pickupSpot: 'Lander lobby', postedAt: ago(19), photoCount: 1, description: 'Upgraded to the newer model. Scroll wheel still silky. USB receiver included.'),
    Listing(id: 'e9', title: 'Ethernet cable, 25 ft + 5-port switch', price: 10, category: ListingCategory.electronics, condition: ListingCondition.good, majors: const <String>['Computer Science'], seller: currentStudent, pickupSpot: 'Lander lobby', postedAt: ago(66), photoCount: 1, description: 'For when the dorm Wi-Fi gives up. Cat6 cable and a small unmanaged switch.'),

    // ─── Other (furniture, bikes, supplies... until Benny picks the real categories) ──
    Listing(id: 'o1', title: 'IKEA desk + chair set (white)', price: 60, category: ListingCategory.other, condition: ListingCondition.good, seller: _zev, pickupSpot: '77th Rd & Main St', postedAt: ago(18), photoCount: 3, description: 'LINNMON top with ADILS legs and the matching swivel chair. Comes apart in ten minutes; I can help carry.'),
    Listing(id: 'o2', title: 'Twin XL memory-foam mattress topper', price: 25, category: ListingCategory.other, condition: ListingCondition.likeNew, seller: _naftali, pickupSpot: 'Dorm lobby, 150th St', postedAt: ago(40), photoCount: 1, description: 'Two-inch topper, used one semester with a cover on. Fits the dorm beds exactly.'),
    Listing(id: 'o3', title: 'Sefarim shelf — 5 shelves, solid wood', price: 80, category: ListingCategory.other, condition: ListingCondition.good, seller: _binyomin, pickupSpot: '77th Rd & Main St', postedAt: ago(55), photoCount: 2, description: 'Sturdy oak-stain bookcase, 72 inches tall, holds a full Shas with room to spare. You will need a car or a friend.'),
    Listing(id: 'o4', title: 'Free: two folding chairs', price: 0, category: ListingCategory.other, condition: ListingCondition.good, seller: _avi, pickupSpot: 'Main St & 73rd Ave', postedAt: ago(7), photoCount: 1, description: 'Metal folding chairs left over from a shalom zachor. Take both.'),
    Listing(id: 'o5', title: 'Trek FX1 hybrid bike — needs a new tube', price: 110, category: ListingCategory.other, condition: ListingCondition.fair, seller: _dov, pickupSpot: 'Main St & 73rd Ave', postedAt: ago(60), photoCount: 3, description: 'Medium frame. Front tire has a slow leak (a \$10 tube fixes it). Gears and brakes are solid.'),
    Listing(id: 'o6', title: 'Segway Ninebot E22 electric scooter', price: 120, category: ListingCategory.other, condition: ListingCondition.good, seller: _chaim, pickupSpot: 'Lander lobby', postedAt: ago(17), photoCount: 2, auction: Auction(currentBid: 150, bidCount: 11, endsAt: ahead(2.9)), description: 'About 12 miles per charge, folds for the dorm. Charger included.'),
    Listing(id: 'o7', title: 'Free: assorted notebooks + binders', price: 0, category: ListingCategory.other, condition: ListingCondition.fair, seller: _eitan, pickupSpot: 'Main St & 73rd Ave', postedAt: ago(29), photoCount: 1, description: 'Half-used notebooks (clean pages only) and three binders. Take the box.'),
    Listing(id: 'o8', title: 'Bookshelf, 3-tier, white', price: 22, category: ListingCategory.other, condition: ListingCondition.good, seller: currentStudent, pickupSpot: 'Dorm lobby, 150th St', postedAt: ago(41), photoCount: 2, description: 'Small laminate bookcase, 36 inches tall. Held up fine for two years.'),
    Listing(id: 'o9', title: 'Chem lab safety glasses, 2 pairs', price: 8, category: ListingCategory.other, condition: ListingCondition.good, majors: const <String>['Biology'], seller: _gavriel, pickupSpot: 'Lander lobby', postedAt: ago(22), photoCount: 1, description: 'One pair used for a semester, one still in the bag. Both meet the lab\'s eye-protection rule.'),
    Listing(id: 'o10', title: 'Movie tickets × 2, any showing', price: 15, category: ListingCategory.other, condition: ListingCondition.newItem, seller: _meir, pickupSpot: 'Kissena Blvd bus stop', postedAt: ago(11), photoCount: 1, description: 'Two e-tickets good for any regular showing in New York or New Jersey. Price is per ticket.'),
  ];
}

/// Two made-up students at the made-up Sample College.
const Seller _sampleRivka = Seller(id: 'x1', name: 'Rivka Sample', major: 'Biology', classYear: 2027, verified: true);
const Seller _sampleAri = Seller(id: 'x2', name: 'Ari Example', major: 'Accounting', classYear: 2028, verified: true);

/// Three listings at Sample College (demo). A Lander student never sees them; a student who chose Sample College in
/// the create-an-account wizard sees only these. Each is filed in the same category as a similar Lander listing in
/// [lander] (the coat, the desk lamp, the lab glasses), so this code never names a category itself.
List<Listing> buildSampleCollegeListings(DateTime launchedAt, List<Listing> lander) {
  DateTime ago(int hours) => launchedAt.subtract(Duration(hours: hours));
  ListingCategory filedLike(String landerId) => lander.firstWhere((Listing l) => l.id == landerId).category;
  return <Listing>[
    Listing(id: 'x-1', title: 'Sample College hoodie, size L', price: 18, category: filedLike('c4'), condition: ListingCondition.likeNew, seller: _sampleRivka, pickupSpot: 'Sample College library', postedAt: ago(3), photoCount: 1, tenantId: sampleCollege.id, description: 'A made-up listing at a made-up college, here to show that colleges never see each other\'s listings.'),
    Listing(id: 'x-2', title: 'Desk lamp, warm light', price: 9, category: filedLike('p2'), condition: ListingCondition.good, seller: _sampleAri, pickupSpot: 'Sample College library', postedAt: ago(7), photoCount: 1, tenantId: sampleCollege.id, description: 'Made-up demo data. A Lander student searching "desk lamp" never finds this one.'),
    Listing(id: 'x-3', title: 'Lab coat, barely worn', price: 0, category: filedLike('o9'), condition: ListingCondition.good, seller: _sampleRivka, pickupSpot: 'Sample College library', postedAt: ago(20), photoCount: 1, tenantId: sampleCollege.id, description: 'Made-up demo data for the multi-college demo.'),
  ];
}
