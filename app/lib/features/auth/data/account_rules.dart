// The wizard's rules for a username and a password, each answered with a plain sentence saying what is wrong
// (or null when nothing is). The screens show the sentence under the field it is about (SRS 4.1.1, form feedback).
// Plain functions, so a test can check every rule without building a screen.

/// Shortest and longest username.
const int usernameMinLength = 3;
const int usernameMaxLength = 20;

/// Shortest password.
const int passwordMinLength = 8;

/// Letters, digits, dots and underscores only. (`^` and `$` mean the WHOLE username must match, not just part.)
final RegExp _usernameShape = RegExp(r'^[A-Za-z0-9._]+$');

/// What is wrong with [username] as typed, or null. Spaces around it are ignored; capitals are allowed (and
/// ignored when checking whether a name is taken, which accounts_repository.dart does).
String? usernameProblem(String username) {
  final String name = username.trim();
  if (name.isEmpty) return 'Choose a username.';
  if (name.length < usernameMinLength || name.length > usernameMaxLength || !_usernameShape.hasMatch(name)) {
    return 'Use $usernameMinLength to $usernameMaxLength letters, numbers, dots or underscores, with no spaces.';
  }
  return null;
}

/// What is wrong with [password], or null. A password is kept exactly as typed: spaces count.
String? passwordProblem(String password) {
  if (password.isEmpty) return 'Choose a password.';
  if (password.length < passwordMinLength) return 'Use at least $passwordMinLength characters.';
  return null;
}

/// What is wrong with the second copy of the password, or null.
String? passwordRepeatProblem(String password, String repeat) {
  if (repeat.isEmpty) return 'Type the password a second time.';
  if (repeat != password) return 'The two passwords do not match.';
  return null;
}
