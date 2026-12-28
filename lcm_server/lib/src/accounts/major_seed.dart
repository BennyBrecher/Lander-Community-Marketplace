// The majors LCM starts with. They are written once, into an empty table (shared/schema_extras.dart); from then on
// the list belongs to the developer dashboard's Majors page. The app keeps a copy of these rows for the moments
// before the server's list arrives, and one of its tests reads this file.

/// One major of the starting list, with the names saved students and listings may still have for it.
typedef MajorSeed = ({String name, List<String> formerNames});

/// In the order they are offered.
const List<MajorSeed> majorSeed = [
  (name: 'Accounting', formerNames: []),
  (name: 'Biology', formerNames: []),
  (name: 'Computer Science', formerNames: []),
  (name: 'Education', formerNames: []),
  (name: 'Finance', formerNames: []),
  (
    name: 'Management/Marketing',
    formerNames: ['Business Management', 'Marketing'],
  ),
  (name: 'Mathematics', formerNames: []),
  (name: 'Political Science', formerNames: []),
  (name: 'Psychology', formerNames: []),
];
