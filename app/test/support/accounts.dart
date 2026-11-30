// Test helper: accounts "already made" on the pretend phone, so a test can start signed in as a new-style account
// (no real name, maybe a picture) without walking the wizard first.
import 'dart:convert';
import 'dart:typed_data';

import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/password_hash.dart';
import 'package:lcm/features/auth/data/tenants.dart';

/// The password every [testAccount] has unless a test gives another. Made up for the tests.
const String testPassword = 'correct horse';

/// One account as the wizard would have saved it. Its password is hashed with fewer rounds than the app uses, so
/// tests stay quick; the record says how many, so checking it works the same way.
StoredAccount testAccount({
  String id = 'acct-0123456789ab',
  String username = 'sara_k',
  String tenantId = landerCollegeId,
  String email = 'sara@student.touro.edu',
  String major = 'Biology',
  String password = testPassword,
  Uint8List? photo,
}) =>
    StoredAccount(
      account: Account(id: id, username: username, tenantId: tenantId, email: email, major: major, photo: photo),
      password: hashPassword(password, rounds: 1000),
    );

/// What to hand pumpApp's `stored:` so the phone holds [accounts].
Map<String, Object> storedAccounts(List<StoredAccount> accounts) => <String, Object>{
      accountsKey: jsonEncode(<Map<String, Object?>>[for (final StoredAccount a in accounts) a.toJson()]),
    };
