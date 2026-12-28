// The made-up people who already "use" LCM in the demo, as accounts. There is no backend, so this file is where
// they live. Every name here is invented.
//
// Four people anyone can sign in as, from "Try the demo": Yoni Adler, the demo student, who owns three of the demo
// listings (e8, e9, o8) because his id is the one those listings name as their seller; Noam Sternberg, a student who
// runs services, for the business dashboard; and the two demo admins of SRS 2.3 C (slice 3): a Lander College staff
// member, who sees Lander's data only, and a developer, a student who also sees every college's data.
//
// Since slice 4 the directory also holds the SIMULATED students: the 14 demo sellers and the 28 demo service owners.
// Nobody can sign in as them. They exist so that a message sent to one of them has someone to answer it (SRS 3.5;
// the reply comes by itself a few seconds later, see features/messages/data/demo_peers.dart). Their ids are the ones
// the demo listings and services already name as their seller or owner ("s1", "owner-b01"); a test checks that every
// demo seller and owner is here under the same name.
import '../../../core/app_info.dart';
import 'account.dart';
import 'tenants.dart';

/// Yoni's account id. The demo listings he sells name this id as their seller.
const String demoStudentId = 'me';

/// The demo student.
const Account demoStudent = Account(
  id: demoStudentId,
  username: 'yoni.adler',
  name: 'Yoni Adler',
  tenantId: landerCollegeId,
  email: 'yadler@student.touro.edu',
  major: 'Computer Science',
  classYear: 2027,
);

/// The demo business owner's account id. The demo services he runs name this id as their owner
/// (features/businesses/data/demo_owner_businesses.dart).
const String demoOwnerId = 'demo-owner';

/// A Lander student who runs services, so the business dashboard has someone to show it to: one of his services is
/// on the Service Hub, one waits for review, one was turned down and one is unlisted. His address uses ".test", an
/// ending the internet keeps for testing, so it can never be a real inbox.
const Account demoOwner = Account(
  id: demoOwnerId,
  username: 'noam.sternberg',
  name: 'Noam Sternberg',
  tenantId: landerCollegeId,
  email: 'nsternberg@lander.test',
  major: 'Management/Marketing',
  classYear: 2027,
);

/// The demo college staff member's account id.
const String demoStaffId = 'demo-staff';

/// A Lander College staff member: reviews Lander's new services and sees Lander's data only. Staff have no major,
/// and their address uses ".test", an ending the internet keeps for testing, so it can never be a real inbox.
const Account demoStaff = Account(
  id: demoStaffId,
  username: 'lander.staff',
  name: 'Lander College staff',
  tenantId: landerCollegeId,
  email: 'staff@lander.test',
  major: '',
  role: AccountRole.collegeStaff,
);

/// The demo developer's account id.
const String demoDeveloperId = 'demo-developer';

/// An LCM developer: a Lander student like any other (the owner's decision of 2026-12-17: "full regular student
/// capabilities PLUS dev stuff"), who also opens the developer dashboard from Account. That dashboard sees every
/// college's data, and can narrow itself to one college at a time. The major and year are made up, like every other
/// demo student's.
const Account demoDeveloper = Account(
  id: demoDeveloperId,
  username: 'lcm.developer',
  name: 'LCM developer',
  tenantId: landerCollegeId,
  email: 'developer@lcm.test',
  major: 'Computer Science',
  classYear: 2027,
  role: AccountRole.developer,
);

/// One simulated student. The username is the name in small letters with a dot ("moshe.kaplowitz"), and the address
/// ends in ".test", an ending the internet keeps for testing, so it can never be a real inbox. A service owner's
/// major is not known, so it is left empty (nothing shows it).
Account _simulated(String id, String name, {String tenantId = landerCollegeId, String major = '', int? classYear}) {
  final String username = name.toLowerCase().replaceAll(' ', '.');
  return Account(
    id: id,
    username: username,
    name: name,
    tenantId: tenantId,
    email: '$username@people.demo.test',
    major: major,
    classYear: classYear,
  );
}

/// The demo sellers (features/listings/data/demo_listings.dart), under the ids that file uses: the twelve Lander
/// sellers and the two at the made-up Sample College.
final List<Account> simulatedSellers = <Account>[
  _simulated('s1', 'Moshe Kaplowitz', major: 'Accounting', classYear: 2027),
  _simulated('s2', 'Dov Brenner', major: 'Computer Science', classYear: 2026),
  _simulated('s3', 'Shmuel Tessler', major: 'Biology', classYear: 2028),
  _simulated('s4', 'Yaakov Hersh', major: 'Management/Marketing', classYear: 2027),
  _simulated('s5', 'Avi Lerner', major: 'Finance', classYear: 2026),
  _simulated('s6', 'Naftali Stern', major: 'Psychology', classYear: 2028),
  _simulated('s7', 'Eitan Roth', major: 'Mathematics', classYear: 2027),
  _simulated('s8', 'Meir Danziger', major: 'Political Science', classYear: 2029),
  _simulated('s9', 'Chaim Weinberg', major: 'Computer Science', classYear: 2027),
  _simulated('s10', 'Zev Kramer', major: 'Management/Marketing', classYear: 2026),
  _simulated('s11', 'Binyomin Feuer', major: 'Education', classYear: 2028),
  _simulated('s12', 'Gavriel Mandel', major: 'Psychology', classYear: 2029),
  _simulated('x1', 'Rivka Sample', tenantId: sampleCollegeId, major: 'Biology', classYear: 2027),
  _simulated('x2', 'Ari Example', tenantId: sampleCollegeId, major: 'Accounting', classYear: 2028),
];

/// The demo service owners (features/businesses/data/demo_businesses.dart), under the ids that file uses: the 24 on
/// the Lander board, the one waiting for review, and the three at Sample College. Slice 5's simulated claims pick a
/// seller to answer a request for an item and a service owner to answer a request for a service.
final List<Account> simulatedServiceOwners = <Account>[
  _simulated('owner-b01', 'Ari Tennenbaum', classYear: 2027),
  _simulated('owner-b02', 'Shaya Blumenkranz', classYear: 2026),
  _simulated('owner-b03', 'Dovi Rechtschaffen', classYear: 2028),
  _simulated('owner-b04', 'Moti Lefkowitz', classYear: 2027),
  _simulated('owner-b05', 'Yitzy Gruenbaum', classYear: 2026),
  _simulated('owner-b06', 'Rafi Schachter', classYear: 2028),
  _simulated('owner-b07', 'Eli Birnbaum', classYear: 2027),
  _simulated('owner-b08', 'Nachum Pollak', classYear: 2029),
  _simulated('owner-b09', 'Shmuli Horowitz', classYear: 2027),
  _simulated('owner-b10', 'Avrumi Kessler', classYear: 2026),
  _simulated('owner-b11', 'Yossi Wachsman', classYear: 2028),
  _simulated('owner-b12', 'Hillel Teitelbaum', classYear: 2027),
  _simulated('owner-b13', 'Benzion Farkas', classYear: 2026),
  _simulated('owner-b14', 'Akiva Rothstein', classYear: 2027),
  _simulated('owner-b15', 'Pinchas Goldring', classYear: 2028),
  _simulated('owner-b16', 'Yehoshua Brandwein', classYear: 2027),
  _simulated('owner-b17', 'Mordy Eisenstat', classYear: 2026),
  _simulated('owner-b18', 'Tuvia Lichtman', classYear: 2028),
  _simulated('owner-b19', 'Elazar Morgenstern', classYear: 2027),
  _simulated('owner-b20', 'Gedalya Hoffer', classYear: 2026),
  _simulated('owner-b21', 'Ephraim Zucker', classYear: 2027),
  _simulated('owner-b22', 'Simcha Brodsky', classYear: 2026),
  _simulated('owner-b23', 'Zalman Pearlstein', classYear: 2027),
  _simulated('owner-b24', 'Leibel Rosenwasser', classYear: 2028),
  _simulated('owner-b25', 'Meir Abramowitz', classYear: 2027),
  _simulated('owner-s01', 'Sam Sample', tenantId: sampleCollegeId, classYear: 2027),
  _simulated('owner-s02', 'Riley Example', tenantId: sampleCollegeId, classYear: 2026),
  _simulated('owner-s03', 'Jordan Demo', tenantId: sampleCollegeId, classYear: 2028),
];

/// The simulated students: the demo sellers, then the demo service owners.
final List<Account> simulatedPeople = <Account>[...simulatedSellers, ...simulatedServiceOwners];

/// Everyone in the demo directory: the four demo sign-ins, then the simulated students.
final List<Account> demoPeople = <Account>[demoStudent, demoOwner, demoStaff, demoDeveloper, ...simulatedPeople];

/// The ids of the simulated students, for a quick "is this one simulated?" check.
final Set<String> _simulatedIds = <String>{for (final Account a in simulatedPeople) a.id};

/// True when [accountId] belongs to a simulated student: someone nobody can sign in as, whose replies the demo
/// writes by itself. False for Yoni, the demo business owner, the demo admins, and every account made on this phone. Always false in the
/// server build: appIsDemo is a compile-time constant, so the compiler then drops the simulated students entirely.
bool isSimulatedPerson(String accountId) => appIsDemo && _simulatedIds.contains(accountId);

/// The person in the demo directory with [accountId], or null.
Account? demoPersonById(String accountId) {
  for (final Account person in demoPeople) {
    if (person.id == accountId) return person;
  }
  return null;
}
