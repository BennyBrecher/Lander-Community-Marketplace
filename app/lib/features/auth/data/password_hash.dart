// Turning a password into something safe to keep: a slow, salted hash. The password itself is never stored.
//
// Words used here:
// - hash: a one-way scramble. The same input always gives the same output, but the output cannot be turned back
//   into the input. To check a password later, scramble what was typed and compare the two scrambles.
// - salt: 16 random bytes made fresh for each account and kept next to its hash. Two students with the same
//   password get different hashes, so a list of hashes gives nothing away about who shares a password.
// - PBKDF2-HMAC-SHA256: the standard recipe (RFC 8018) that runs the scramble thousands of times in a row. That
//   makes each guess slow for anyone trying millions of passwords against a stolen copy, but costs one student
//   signing in only a moment. HMAC-SHA256 (from the `crypto` package) is the scramble each round uses.
// - iterations: how many rounds. Kept in each record, so the number can be raised later without locking anyone
//   out: an old record still says how many rounds made it.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// How many rounds a new password gets. Measured on the iPhone 17 Pro Max simulator in a debug build on
/// 2026-10-25: one password check took 67 to 77 ms (docs/build-log.md, "SRS build slice 1"), short enough that
/// a student does not notice, and a release build runs faster still. Real sign-in moves to AWS Cognito, which
/// does this work on Amazon's side.
const int passwordHashRounds = 10000;

/// How many random bytes of salt each account gets.
const int saltLength = 16;

/// How many bytes the finished hash is (32 bytes = 256 bits, one SHA-256 output).
const int hashLength = 32;

/// What is kept for one account's password: the salt, the finished hash, and how many rounds made it.
@immutable
class PasswordRecord {
  const PasswordRecord({required this.salt, required this.hash, required this.rounds});

  /// Rebuilds a record from what [toJson] wrote.
  factory PasswordRecord.fromJson(Map<String, Object?> json) => PasswordRecord(
        salt: base64Decode(json['salt']! as String),
        hash: base64Decode(json['hash']! as String),
        rounds: json['rounds']! as int,
      );

  final Uint8List salt;
  final Uint8List hash;
  final int rounds;

  /// The record as plain values for storage. Bytes are written as base64 (letters and digits that stand for
  /// bytes), because the phone's storage keeps text, not raw bytes.
  Map<String, Object?> toJson() => <String, Object?>{
        'salt': base64Encode(salt),
        'hash': base64Encode(hash),
        'rounds': rounds,
      };

  @override
  bool operator ==(Object other) =>
      other is PasswordRecord && other.rounds == rounds && _sameBytes(other.salt, salt) && _sameBytes(other.hash, hash);

  @override
  int get hashCode => Object.hash(rounds, Object.hashAll(salt), Object.hashAll(hash));
}

/// PBKDF2 with HMAC-SHA256: [password] and [salt] scrambled for [rounds] rounds into [length] bytes.
///
/// The recipe, for one 32-byte block: the first round scrambles the salt with the block's number (1, 2, ...)
/// on the end; every later round scrambles the round before it; the block is all the rounds' outputs combined
/// with XOR ("exclusive or": bit by bit, 1 where the two bits differ). Longer outputs join several blocks.
Uint8List pbkdf2HmacSha256(List<int> password, List<int> salt, {required int rounds, int length = hashLength}) {
  if (rounds < 1) throw ArgumentError.value(rounds, 'rounds', 'must be at least 1');
  final Hmac hmac = Hmac(sha256, password);
  final BytesBuilder out = BytesBuilder(copy: false);
  for (int block = 1; out.length < length; block++) {
    // The block number as four bytes, biggest first.
    final List<int> numbered = <int>[
      ...salt,
      (block >> 24) & 0xff,
      (block >> 16) & 0xff,
      (block >> 8) & 0xff,
      block & 0xff,
    ];
    List<int> round = hmac.convert(numbered).bytes;
    final Uint8List combined = Uint8List.fromList(round);
    for (int i = 1; i < rounds; i++) {
      round = hmac.convert(round).bytes;
      for (int b = 0; b < combined.length; b++) {
        combined[b] ^= round[b];
      }
    }
    out.add(combined);
  }
  return Uint8List.sublistView(out.takeBytes(), 0, length);
}

/// A fresh record for [password]: new random salt, then the hash. [random] is for tests; the real one is
/// `Random.secure()`, the phone's own source of unpredictable numbers.
PasswordRecord hashPassword(String password, {Random? random, int rounds = passwordHashRounds}) {
  final Random source = random ?? Random.secure();
  final Uint8List salt = Uint8List.fromList(List<int>.generate(saltLength, (_) => source.nextInt(256)));
  return PasswordRecord(
    salt: salt,
    hash: pbkdf2HmacSha256(utf8.encode(password), salt, rounds: rounds),
    rounds: rounds,
  );
}

/// True when [password] is the one [record] was made from.
bool passwordMatches(String password, PasswordRecord record) {
  final Uint8List again = pbkdf2HmacSha256(utf8.encode(password), record.salt, rounds: record.rounds);
  return _sameBytes(again, record.hash);
}

/// Compares every byte even after a difference is found, so the time taken says nothing about how many leading
/// bytes were right (a "constant-time" comparison).
bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  int difference = 0;
  for (int i = 0; i < a.length; i++) {
    difference |= a[i] ^ b[i];
  }
  return difference == 0;
}
