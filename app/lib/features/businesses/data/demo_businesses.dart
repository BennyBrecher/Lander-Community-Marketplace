// The demo corkboard: 24 invented student-run businesses around Lander College. Businesses only: no item listings,
// no "looking for" requests. Every business name and owner name is made up, and there are no phone numbers.
//
// Community words used in the text (defined once, here): sefarim = Jewish religious books; siddur (plural
// siddurim) = a prayer book; haggadah (plural haggados) = the book read at the Passover meal; tallis = a prayer
// shawl, and its atara is the embroidered neckband; cholent = a slow-cooked stew eaten on Shabbos (the Sabbath);
// kugel = a baked casserole; Sukkot = the autumn holiday when families eat in a sukkah, a temporary hut;
// schach = the branches or mats that form a sukkah's roof; Yom Tov = a Jewish holiday.
import 'business.dart';

const List<Business> demoBusinesses = <Business>[
  // ─── Barbers ──────────────────────────────────────────────────────────────
  Business(id: 'b01', name: 'Fade Street', category: BusinessCategory.barbers, ownerName: 'Ari Tennenbaum', classYear: 2027, description: 'Skin fades, tapers and beard line-ups in the dorm basement.', priceNote: '\$15 a cut, \$5 beard line-up', hours: 'Sun–Thu 8–11 pm', area: 'Dorm basement, 150th St', vouchCount: 31),
  Business(id: 'b02', name: 'The Thursday Chair', category: BusinessCategory.barbers, ownerName: 'Shaya Blumenkranz', classYear: 2026, description: 'Trims before Shabbos. Walk-ins welcome Thursday night.', priceNote: '\$12 a trim', hours: 'Thu 6 pm–1 am', area: 'Dorm lobby, 150th St', vouchCount: 22),
  Business(id: 'b03', name: 'Lineup Lab', category: BusinessCategory.barbers, ownerName: 'Dovi Rechtschaffen', classYear: 2028, description: 'Hot-towel line-ups, and cuts for your younger brothers when they visit.', priceNote: '\$18 a cut', hours: 'Mon & Wed 7–10 pm', area: 'Off Main St near 72nd Dr', vouchCount: 14),
  Business(id: 'b04', name: 'Sharp Before Class', category: BusinessCategory.barbers, ownerName: 'Moti Lefkowitz', classYear: 2027, description: 'Twenty-minute clipper trims between classes.', priceNote: '\$10 quick trim', hours: 'Mon–Thu 12–2 pm', area: 'Near the Lander lobby', vouchCount: 9),

  // ─── Tailoring & sewing ───────────────────────────────────────────────────
  Business(id: 'b05', name: 'Hem & Haw Alterations', category: BusinessCategory.tailoring, ownerName: 'Yitzy Gruenbaum', classYear: 2026, description: 'Suit hems, shortened sleeves, and taking in a jacket that is too big.', priceNote: '\$10 a hem, \$25 to take in a jacket', hours: 'Drop off Sun–Wed, back in 2 days', area: 'Dorm lobby drop box', vouchCount: 18),
  Business(id: 'b06', name: 'Button Up', category: BusinessCategory.tailoring, ownerName: 'Rafi Schachter', classYear: 2028, description: 'Buttons, split seams and zipper swaps while you wait.', priceNote: '\$5 buttons, \$15 zipper', hours: 'Tue & Thu 8–10 pm', area: 'Dorm, 3rd floor lounge', vouchCount: 7),
  Business(id: 'b07', name: 'Tallis & Thread', category: BusinessCategory.tailoring, ownerName: 'Eli Birnbaum', classYear: 2027, description: 'Re-stitching a tallis atara, repairing velvet bags, and embroidering names.', priceNote: 'From \$20', hours: 'By appointment', area: 'Near Jewel Ave & 150th St', vouchCount: 11),
  Business(id: 'b08', name: 'Second Stitch', category: BusinessCategory.tailoring, ownerName: 'Nachum Pollak', classYear: 2029, description: 'Patches, tapered pants, and fixing the torn lining in your coat.', priceNote: '\$12 and up', hours: 'Sun 1–6 pm', area: 'Off Main St', vouchCount: 4),

  // ─── Sandwiches & food ────────────────────────────────────────────────────
  Business(id: 'b09', name: 'Late Night Deli Run', category: BusinessCategory.food, ownerName: 'Shmuli Horowitz', classYear: 2027, description: 'Deli sandwiches made to order and brought to the dorm door.', priceNote: '\$12 a sandwich, \$3 a drink', hours: 'Sun–Thu 10 pm–1 am', area: 'Delivers to the dorms', vouchCount: 44),
  Business(id: 'b10', name: 'Cholent Co-op', category: BusinessCategory.food, ownerName: 'Avrumi Kessler', classYear: 2026, description: 'Thursday-night cholent and kugel by the container. Order by Wednesday.', priceNote: '\$8 a pint', hours: 'Thu 9 pm pickup', area: 'Dorm kitchen', vouchCount: 27),
  Business(id: 'b11', name: 'Schnitzel Stop', category: BusinessCategory.food, ownerName: 'Yossi Wachsman', classYear: 2028, description: 'Schnitzel wraps and rice bowls for lunch, picked up near campus.', priceNote: '\$11 a wrap', hours: 'Mon–Thu 12–2 pm', area: 'Main St & 73rd Ave pickup', vouchCount: 16),
  Business(id: 'b12', name: 'Finals Fuel', category: BusinessCategory.food, ownerName: 'Hillel Teitelbaum', classYear: 2027, description: 'Iced coffee, energy bites and bagels during exam weeks.', priceNote: '\$4 coffee, \$6 bagel', hours: 'Exam weeks, 7–11 am', area: 'Outside the library', vouchCount: 12),

  // ─── Tech repair ──────────────────────────────────────────────────────────
  Business(id: 'b13', name: 'Screen Doctor', category: BusinessCategory.techRepair, ownerName: 'Benzion Farkas', classYear: 2026, description: 'Cracked iPhone and iPad screens replaced the same day. Parts are quoted before any work starts.', priceNote: 'From \$60 plus parts', hours: 'Sun–Thu 4–9 pm', area: 'Dorm, by appointment', vouchCount: 25),
  Business(id: 'b14', name: 'Byte Fix', category: BusinessCategory.techRepair, ownerName: 'Akiva Rothstein', classYear: 2027, description: 'Laptop tune-ups, virus clean-ups, and memory or storage upgrades.', priceNote: '\$30 tune-up', hours: 'Mon–Thu evenings', area: 'Meets at the Lander lobby', vouchCount: 19),
  Business(id: 'b15', name: 'Battery Swap Shop', category: BusinessCategory.techRepair, ownerName: 'Pinchas Goldring', classYear: 2028, description: 'New batteries for phones and earbuds; cleaning out charging ports.', priceNote: '\$25 port cleaning, batteries from \$40', hours: 'Tue & Thu 7–10 pm', area: 'Dorm lobby, 150th St', vouchCount: 8),
  Business(id: 'b16', name: 'Console Clinic', category: BusinessCategory.techRepair, ownerName: 'Yehoshua Brandwein', classYear: 2027, description: 'Fixes drifting controller sticks, loose HDMI ports, and dusty game consoles.', priceNote: '\$20 a controller', hours: 'Saturday night and Sunday', area: 'Off Main St', vouchCount: 6),

  // ─── Book binding ─────────────────────────────────────────────────────────
  Business(id: 'b17', name: 'Bound to Last', category: BusinessCategory.bookBinding, ownerName: 'Mordy Eisenstat', classYear: 2026, description: 'Rebinds worn sefarim in cloth or leather, with the title stamped in gold on the spine.', priceNote: '\$25 a volume', hours: 'Drop off Sunday, ready in a week', area: 'Dorm lobby drop box', vouchCount: 21),
  Business(id: 'b18', name: 'Spine & Cover', category: BusinessCategory.bookBinding, ownerName: 'Tuvia Lichtman', classYear: 2028, description: 'Spiral-binds notes and course packs; new covers for books that are falling apart.', priceNote: '\$4 spiral binding, \$15 new cover', hours: 'Mon–Wed 6–9 pm', area: 'Near the Lander lobby', vouchCount: 10),
  Business(id: 'b19', name: 'Heirloom Bindery', category: BusinessCategory.bookBinding, ownerName: 'Elazar Morgenstern', classYear: 2027, description: 'Restores old family siddurim and haggados to look like the original.', priceNote: 'Quoted per book', hours: 'By appointment', area: 'Near Jewel Ave & 150th St', vouchCount: 5),

  // ─── Tutoring ─────────────────────────────────────────────────────────────
  Business(id: 'b20', name: 'Calc Clinic', category: BusinessCategory.tutoring, ownerName: 'Gedalya Hoffer', classYear: 2026, description: 'One-on-one and small-group help for Calculus I and II.', priceNote: '\$30 an hour, or \$15 each in a group of 3', hours: 'Sun–Thu 8–11 pm', area: 'Library study rooms', vouchCount: 17),
  Business(id: 'b21', name: 'Code Buddy', category: BusinessCategory.tutoring, ownerName: 'Ephraim Zucker', classYear: 2027, description: 'Help understanding intro Java and data-structures homework. Explaining it, not doing it for you.', priceNote: '\$25 an hour', hours: 'Mon & Wed 7–10 pm', area: 'Lander lobby or a video call', vouchCount: 13),
  Business(id: 'b22', name: 'Accounting Office Hours', category: BusinessCategory.tutoring, ownerName: 'Simcha Brodsky', classYear: 2026, description: 'Walks through ACC 101 and ACC 201 problem sets before exams.', priceNote: '\$25 an hour', hours: 'Tue & Thu 6–9 pm', area: 'Library study rooms', vouchCount: 9),

  // ─── Sukkah building ──────────────────────────────────────────────────────
  Business(id: 'b23', name: 'Sukkah Squad', category: BusinessCategory.sukkahBuilding, ownerName: 'Zalman Pearlstein', classYear: 2027, description: 'Builds panel and wood sukkahs around Kew Gardens Hills, and takes them down after Yom Tov.', priceNote: 'From \$150 a build', hours: 'The two weeks before Sukkot', area: 'Kew Gardens Hills', vouchCount: 24),
  Business(id: 'b24', name: 'Schach & Frame', category: BusinessCategory.sukkahBuilding, ownerName: 'Leibel Rosenwasser', classYear: 2028, description: 'Repairs sukkah frames, and delivers and lays fresh schach.', priceNote: '\$60 schach delivery; repairs quoted', hours: 'Late September to early October', area: 'Kew Gardens Hills', vouchCount: 8),
];
