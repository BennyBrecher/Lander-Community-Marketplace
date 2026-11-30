// The school-email rule from the proposal: only a school account gets into LCM.

/// The email domains a Lander account can have (the part after the @). Students get the first; staff and alumni
/// addresses use the second. Nothing else is accepted, not even a sub-domain such as "x@mail.touro.edu".
const List<String> landerEmailDomains = <String>['student.touro.edu', 'touro.edu'];

/// True when [email] ends in exactly one of [domains] ("someone@student.touro.edu" for 'student.touro.edu').
/// Capital letters and spaces around the address do not matter; a space inside it, nobody before the @, or a
/// second @ make it false.
///
/// DEMO ONLY: this checks the SHAPE of the address, not that the account is real. Real proof arrives with AWS
/// Cognito (Amazon's sign-in service, which emails the address a code the student must type back).
bool isSchoolEmail(String email, List<String> domains) {
  final String trimmed = email.trim().toLowerCase();
  final List<String> parts = trimmed.split('@');
  if (parts.length != 2) return false; // no @, or more than one
  final String name = parts[0];
  final String domain = parts[1];
  if (name.isEmpty) return false; // "@touro.edu" has nobody in front of the @
  if (trimmed.contains(RegExp(r'\s'))) return false; // a space inside the address
  return domains.contains(domain);
}

/// True for "someone@student.touro.edu" or "someone@touro.edu"; false for everything else.
bool isLanderEmail(String email) => isSchoolEmail(email, landerEmailDomains);
