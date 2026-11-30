// Tests for the password hash: the recipe gives the published answers, the same password and salt always give the
// same hash, a different salt gives a different one, and only the right password matches.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/auth/data/password_hash.dart';

/// Bytes written as hex digits ("55ac04..."), the way the published answers are printed.
String hex(List<int> bytes) => bytes.map((int b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  test('PBKDF2-HMAC-SHA256 gives the published answers (RFC 7914, section 11)', () {
    // Two blocks of one round each: checks the block numbering and joining.
    expect(
      hex(pbkdf2HmacSha256(utf8.encode('passwd'), utf8.encode('salt'), rounds: 1, length: 64)),
      '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc'
      '49ca9cccf179b645991664b39d77ef317c71b845b1e30bd509112041d3a19783',
    );
    // 80,000 rounds: checks that every round is folded in.
    expect(
      hex(pbkdf2HmacSha256(utf8.encode('Password'), utf8.encode('NaCl'), rounds: 80000, length: 64)),
      '4ddcd8f60b98be21830cee5ef22701f9641a4418d04c0414aeff08876b34ab56'
      'a1d425a1225833549adb841b51c9b3176a272bdebba1d078478f62b397f33c8d',
    );
  });

  test('the same password and salt always give the same hash, at the app\'s own number of rounds', () {
    final Uint8List salt = Uint8List.fromList(List<int>.generate(saltLength, (int i) => i));
    final Uint8List first = pbkdf2HmacSha256(utf8.encode('correct horse'), salt, rounds: passwordHashRounds);
    final Uint8List second = pbkdf2HmacSha256(utf8.encode('correct horse'), salt, rounds: passwordHashRounds);
    expect(first, second);
    expect(first, hasLength(hashLength));
    // Worked out separately with Python's hashlib.pbkdf2_hmac('sha256', ...), as an outside check.
    expect(hex(first), 'e515070e0353a7db013961984b87babb9edccff4aadff4d081a0cfffc316e8bf');
  });

  test('a different salt gives a different hash for the same password', () {
    final PasswordRecord a = hashPassword('correct horse', random: Random(1), rounds: 1000);
    final PasswordRecord b = hashPassword('correct horse', random: Random(2), rounds: 1000);
    expect(a.salt, isNot(b.salt));
    expect(a.hash, isNot(b.hash));
    expect(a.salt, hasLength(saltLength));
  });

  test('only the right password matches its record; a near miss, a different case or an empty one does not', () {
    final PasswordRecord record = hashPassword('correct horse', rounds: 1000);
    expect(passwordMatches('correct horse', record), isTrue);
    expect(passwordMatches('correct hors', record), isFalse);
    expect(passwordMatches('Correct horse', record), isFalse);
    expect(passwordMatches('correct horse ', record), isFalse);
    expect(passwordMatches('', record), isFalse);
  });

  test('a record survives being written to storage and read back, and still checks the password', () {
    final PasswordRecord record = hashPassword('correct horse', rounds: 1000);
    final PasswordRecord back = PasswordRecord.fromJson(
      jsonDecode(jsonEncode(record.toJson())) as Map<String, Object?>,
    );
    expect(back, record);
    expect(back.rounds, 1000);
    expect(passwordMatches('correct horse', back), isTrue);
    // What is written holds no trace of the password.
    expect(jsonEncode(record.toJson()), isNot(contains('correct horse')));
  });

  test('a new password gets the app\'s number of rounds and fresh random salt from the phone', () {
    final PasswordRecord one = hashPassword('correct horse');
    final PasswordRecord two = hashPassword('correct horse');
    expect(one.rounds, passwordHashRounds);
    expect(one.salt, isNot(two.salt));
  });
}
