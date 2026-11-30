// Which school an email address belongs to (SDD constraint C5 and decision D18). Benny's rule of 2026-11-30: a
// college is known by its school domain, not by one spelling such as student.touro.edu; an address from a school
// LCM has no college row for is told LCM is not at that college yet; an address that is no school's is refused.

/// The school an email's domain belongs to, or null when the domain is not a school's.
///
/// A school is recognised by the ending .edu, which is given only to accredited colleges. The school itself is
/// the last two parts of the domain, so every way one school writes its addresses lands in the same place:
///   student.touro.edu  ->  touro.edu
///   touro.edu          ->  touro.edu
///   mail.yu.edu        ->  yu.edu
/// Anything else is refused: gmail.com has the wrong ending, and touro.edu.evil.example only contains the
/// letters "edu" somewhere in the middle, which is the trick a look-alike address plays.
String? schoolDomainOf(String emailDomain) {
  final parts = emailDomain.trim().toLowerCase().split('.');
  if (parts.length < 2 || parts.last != 'edu') return null;
  // Every part is letters, digits or hyphens, and none is empty ("touro..edu" and ".edu" are not domains).
  final label = RegExp(r'^[a-z0-9]([a-z0-9-]*[a-z0-9])?$');
  if (!parts.every(label.hasMatch)) return null;
  return '${parts[parts.length - 2]}.edu';
}

/// The part of an email address after the @, lower-cased, or null if the address has no usable one.
String? domainOfEmail(String email) {
  final at = email.lastIndexOf('@');
  if (at <= 0 || at == email.length - 1) return null;
  return email.substring(at + 1).toLowerCase();
}
