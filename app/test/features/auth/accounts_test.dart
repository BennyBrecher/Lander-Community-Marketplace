// Tests for accounts and the session, without any screen: the wizard's rules in words, a username that is taken
// (capitals ignored, per college), signing in wrong and then right, and that the phone's storage never holds a
// typed password.
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/account_rules.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/listings/data/home_feed.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/test_container.dart';

/// What the wizard would hand over for a Lander student called [username].
NewAccount lander(String username, {String email = 'sara@student.touro.edu'}) =>
    NewAccount(tenantId: landerCollegeId, email: email, username: username, major: 'Biology');

/// Every value in the pretend phone storage, as text.
Future<List<String>> everythingStored() async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  return <String>[for (final String key in prefs.getKeys()) '$key=${prefs.get(key)}'];
}

void main() {
  group('the wizard\'s rules, in plain words', () {
    test('a username is 3 to 20 letters, digits, dots or underscores', () {
      expect(usernameProblem('sara_k'), isNull);
      expect(usernameProblem('Yoni.Adler'), isNull);
      expect(usernameProblem('  abc  '), isNull, reason: 'spaces around it are ignored');
      expect(usernameProblem(''), 'Choose a username.');
      expect(usernameProblem('ab'), contains('3 to 20 letters'));
      expect(usernameProblem('a' * 21), contains('3 to 20 letters'));
      expect(usernameProblem('sara k'), contains('no spaces'));
      expect(usernameProblem('sara!'), contains('letters, numbers, dots or underscores'));
    });

    test('a password is at least 8 characters, and the second copy must match it exactly', () {
      expect(passwordProblem('12345678'), isNull);
      expect(passwordProblem(''), 'Choose a password.');
      expect(passwordProblem('1234567'), 'Use at least 8 characters.');
      expect(passwordRepeatProblem('correct horse', 'correct horse'), isNull);
      expect(passwordRepeatProblem('correct horse', ''), 'Type the password a second time.');
      expect(passwordRepeatProblem('correct horse', 'Correct horse'), 'The two passwords do not match.');
    });
  });

  test('a new account is saved on the phone, and its username is then taken at its college (capitals ignored) '
      'but not at another college', () async {
    final ProviderContainer c = await makeContainer();
    final AccountsNotifier accounts = c.read(accountsProvider.notifier);
    expect(accounts.isUsernameTaken('sara_k', landerCollegeId), isFalse);
    final Account sara = accounts.create(lander('sara_k'), 'correct horse', random: Random(7));
    expect(sara.id, startsWith('acct-'));
    expect(sara.displayName, 'sara_k', reason: 'no real name is asked, so the username shows');
    expect(c.read(accountsProvider).single.account, sara);
    expect(accounts.isUsernameTaken('SARA_K', landerCollegeId), isTrue);
    expect(accounts.isUsernameTaken(' sara_k ', landerCollegeId), isTrue);
    expect(accounts.isUsernameTaken('sara_k', sampleCollege.id), isFalse);
    expect(accounts.isEmailTaken('Sara@Student.Touro.edu', landerCollegeId), isTrue);
    // A second "sara_k" at Lander is refused even if a screen forgot to ask first.
    expect(() => accounts.create(lander('Sara_K', email: 'other@touro.edu'), 'another password'), throwsStateError);
  });

  test('the demo student\'s username is taken too, so nobody can make a second yoni.adler', () async {
    final ProviderContainer c = await makeContainer();
    expect(c.read(accountsProvider.notifier).isUsernameTaken('Yoni.Adler', landerCollegeId), isTrue);
    expect(c.read(accountsProvider.notifier).isEmailTaken(demoStudent.email, landerCollegeId), isTrue);
  });

  test('the phone\'s storage never holds the typed password: only a salt, a hash and the number of rounds', () async {
    final ProviderContainer c = await makeContainer();
    c.read(accountsProvider.notifier).create(lander('sara_k'), 'correct horse battery');
    c.read(sessionProvider.notifier).signIn('sara_k', 'correct horse battery');
    final List<String> stored = await everythingStored();
    expect(stored, isNotEmpty);
    for (final String value in stored) {
      expect(value, isNot(contains('correct horse')), reason: value);
    }
    // What IS stored for the password: the record, readable back.
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<Object?> saved = jsonDecode(prefs.getString(accountsKey)!) as List<Object?>;
    final Map<String, Object?> password = (saved.single! as Map<String, Object?>)['password']! as Map<String, Object?>;
    expect(password.keys, unorderedEquals(<String>['salt', 'hash', 'rounds']));
  });

  test('login: a wrong password is refused, as often as it is tried, and then the right one signs in', () async {
    final ProviderContainer c = await makeContainer();
    final Account sara = c.read(accountsProvider.notifier).create(lander('sara_k'), 'correct horse');
    final SessionNotifier session = c.read(sessionProvider.notifier);
    for (int attempt = 0; attempt < 5; attempt++) {
      expect(session.signIn('sara_k', 'wrong horse'), isFalse);
      expect(c.read(currentAccountProvider), isNull);
    }
    expect(session.signIn('nobody', 'correct horse'), isFalse);
    expect(session.signIn('', ''), isFalse);
    // Capitals in the username do not matter; in the password they do.
    expect(session.signIn('SARA_K', 'Correct horse'), isFalse);
    expect(session.signIn('SARA_K', 'correct horse'), isTrue);
    expect(c.read(currentAccountProvider), sara);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(sessionKey), sara.id);
  });

  test('the same username at two colleges: each password opens its own account', () async {
    final ProviderContainer c = await makeContainer();
    final AccountsNotifier accounts = c.read(accountsProvider.notifier);
    final Account atLander = accounts.create(lander('sam'), 'lander password');
    final Account atSample = accounts.create(
      NewAccount(tenantId: sampleCollege.id, email: 'sam@student.sample.test', username: 'sam', major: 'Finance'),
      'sample password',
    );
    expect(accounts.check('sam', 'lander password'), atLander);
    expect(accounts.check('sam', 'sample password'), atSample);
  });

  test('signing out forgets who was signed in but keeps the accounts; a restarted app finds them again', () async {
    final ProviderContainer c = await makeContainer();
    c.read(accountsProvider.notifier).create(lander('sara_k'), 'correct horse');
    c.read(sessionProvider.notifier).signIn('sara_k', 'correct horse');
    c.read(sessionProvider.notifier).signOut();
    expect(c.read(currentAccountProvider), isNull);

    // A second container over the same storage is the app opened again.
    final ProviderContainer again = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance())],
    );
    addTearDown(again.dispose);
    expect(again.read(accountsProvider).single.account.username, 'sara_k');
    expect(again.read(sessionProvider.notifier).signIn('sara_k', 'correct horse'), isTrue);
  });

  test('damaged account storage counts as no accounts instead of stopping the app', () async {
    final ProviderContainer c = await makeContainer(stored: <String, Object>{accountsKey: 'not json ['});
    expect(c.read(accountsProvider), isEmpty);
  });

  test('a demo person can be signed in with one tap (no password); a made-up id cannot', () async {
    final ProviderContainer c = await makeContainer();
    expect(c.read(sessionProvider.notifier).signInAs('acct-000000000000'), isFalse);
    expect(c.read(sessionProvider.notifier).signInAs(demoStudentId), isTrue);
    expect(c.read(currentAccountProvider), demoStudent);
  });

  test('the signed-in account becomes the current student for listings: its id, name and major', () async {
    final ProviderContainer c = await makeContainer();
    final Account sara = c.read(accountsProvider.notifier).create(lander('sara_k'), 'correct horse');
    c.read(sessionProvider.notifier).signInAs(sara.id);
    final Seller me = c.read(currentStudentProvider);
    expect(me.id, sara.id);
    expect(me.name, 'sara_k');
    expect(me.major, 'Biology');
    expect(me.classYear, isNull);
    // Home's "for your major" row follows the account's major: every listing in it is tagged Biology.
    final HomeRow majorRow = c.read(homeRowsProvider).firstWhere((HomeRow r) => r.kind == HomeRowKind.major);
    expect(majorRow.listings, isNotEmpty);
    expect(majorRow.listings.every((Listing l) => l.majors.contains('Biology')), isTrue);
  });
}
