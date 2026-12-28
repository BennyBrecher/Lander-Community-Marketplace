// The accounts made on this phone, kept in the phone's small key/value storage, and the check that a username and
// password belong together.
//
// THIS IS A MOCK OF REAL SIGN-IN. There is no server yet, so an account lives only on the phone it was made on.
// What is stored per account: its profile (account.dart) and its password RECORD (salt + hash + rounds, see
// password_hash.dart). The password itself is never written anywhere. Real accounts move to AWS Cognito later;
// this file is the one that changes then.
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_info.dart';
import '../../../core/storage/preferences.dart';
import 'account.dart';
import 'demo_major_store.dart';
import 'password_hash.dart';
import 'people.dart';

/// The storage key the accounts are saved under, as one piece of JSON text. Only this file reads or writes it.
const String accountsKey = 'lcm.auth.accounts';

/// One account saved on this phone, with its password record.
@immutable
class StoredAccount {
  const StoredAccount({required this.account, required this.password});

  factory StoredAccount.fromJson(Map<String, Object?> json) => StoredAccount(
        account: Account.fromJson(json['account']! as Map<String, Object?>),
        password: PasswordRecord.fromJson(json['password']! as Map<String, Object?>),
      );

  final Account account;
  final PasswordRecord password;

  Map<String, Object?> toJson() => <String, Object?>{'account': account.toJson(), 'password': password.toJson()};

  @override
  bool operator ==(Object other) => other is StoredAccount && other.account == account && other.password == password;

  @override
  int get hashCode => Object.hash(account, password);
}

/// What the wizard collected, ready to become an account.
@immutable
class NewAccount {
  const NewAccount({
    required this.tenantId,
    required this.email,
    required this.username,
    required this.major,
    this.photo,
  });

  final String tenantId;
  final String email;
  final String username;
  final String major;
  final Uint8List? photo;
}

/// The accounts made on this phone, oldest first. A Notifier, so screens that list or look up accounts update
/// when one is added.
class AccountsNotifier extends Notifier<List<StoredAccount>> {
  @override
  List<StoredAccount> build() {
    final String? saved = ref.watch(sharedPreferencesProvider).getString(accountsKey);
    if (saved == null) return const <StoredAccount>[];
    try {
      final List<Object?> list = jsonDecode(saved) as List<Object?>;
      return List<StoredAccount>.unmodifiable(
        list.map((Object? item) => StoredAccount.fromJson(item! as Map<String, Object?>)),
      );
    } on Object {
      // Storage that cannot be read (written by a different build, or damaged) counts as no accounts, rather than
      // stopping the app from opening. The bad text is left where it is for a developer to look at.
      return const <StoredAccount>[];
    }
  }

  /// Everyone a username or email is checked against: the accounts on this phone and, in the demo build, the
  /// demo people (so nobody can make a second "yoni.adler").
  Iterable<Account> get _everyone sync* {
    for (final StoredAccount stored in state) {
      yield stored.account;
    }
    if (appIsDemo) yield* demoPeople;
  }

  /// True when [username] is already used at the college [tenantId]. Capitals and outer spaces are ignored, so
  /// "Yoni.Adler" counts as "yoni.adler".
  bool isUsernameTaken(String username, String tenantId) {
    final String wanted = username.trim().toLowerCase();
    return _everyone.any((Account a) => a.tenantId == tenantId && a.username.toLowerCase() == wanted);
  }

  /// True when an account at [tenantId] already has [email].
  bool isEmailTaken(String email, String tenantId) {
    final String wanted = email.trim().toLowerCase();
    return _everyone.any((Account a) => a.tenantId == tenantId && a.email == wanted);
  }

  /// Makes and saves the account, with [password] kept only as a salted hash, and returns it. [random] is for
  /// tests (it makes the id and salt predictable). Throws a StateError if the username or email was taken in the
  /// meantime; the wizard checks both before it gets here, so a student never sees that.
  Account create(NewAccount details, String password, {Random? random}) {
    if (isUsernameTaken(details.username, details.tenantId)) {
      throw StateError('username "${details.username}" is already taken');
    }
    if (isEmailTaken(details.email, details.tenantId)) throw StateError('email is already used');
    final Random source = random ?? Random.secure();
    final Account account = Account(
      id: _newId(source),
      username: details.username.trim(),
      tenantId: details.tenantId,
      email: details.email.trim().toLowerCase(),
      major: ref.read(demoMajorStoreProvider.notifier).nameToKeep(details.major),
      photo: details.photo,
    );
    final StoredAccount stored = StoredAccount(account: account, password: hashPassword(password, random: source));
    _save(<StoredAccount>[...state, stored]);
    return account;
  }

  /// Saves [major] as the major of the account [id], when that is one made on this phone. What is written is the name
  /// the major has when the app opens: a rename on the practice dashboard is gone then (demo_major_store.dart).
  void changeMajor(String id, String major) {
    if (!state.any((StoredAccount s) => s.account.id == id)) return;
    final String kept = ref.read(demoMajorStoreProvider.notifier).nameToKeep(major);
    _save(<StoredAccount>[
      for (final StoredAccount s in state)
        if (s.account.id == id) StoredAccount(account: s.account.withMajor(kept), password: s.password) else s,
    ]);
  }

  /// The account whose username (at any college) and password match, or null. Every account with that username
  /// is tried, because the same username may exist at two colleges; only the right password lets one in.
  Account? check(String username, String password) {
    final String wanted = username.trim().toLowerCase();
    if (wanted.isEmpty || password.isEmpty) return null;
    for (final StoredAccount stored in state) {
      if (stored.account.username.toLowerCase() != wanted) continue;
      if (passwordMatches(password, stored.password)) return stored.account;
    }
    return null;
  }

  void _save(List<StoredAccount> next) {
    state = List<StoredAccount>.unmodifiable(next);
    final String text = jsonEncode(<Map<String, Object?>>[for (final StoredAccount s in next) s.toJson()]);
    // setString updates the in-memory copy at once and writes the file in the background; `unawaited` says we are
    // choosing not to wait for the file write.
    unawaited(ref.read(sharedPreferencesProvider).setString(accountsKey, text));
  }

  /// "acct-" and twelve random hex digits, not used by anyone yet.
  String _newId(Random source) {
    while (true) {
      final String hex = List<String>.generate(12, (_) => source.nextInt(16).toRadixString(16)).join();
      final String id = 'acct-$hex';
      if (!_everyone.any((Account a) => a.id == id)) return id;
    }
  }
}

final NotifierProvider<AccountsNotifier, List<StoredAccount>> accountsProvider =
    NotifierProvider<AccountsNotifier, List<StoredAccount>>(AccountsNotifier.new);
