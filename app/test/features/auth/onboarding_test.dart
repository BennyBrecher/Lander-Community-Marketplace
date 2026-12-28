// Widget tests for the create-an-account wizard (SRS 3.1, Account Creation): each step's error in plain words under
// the field it is about, entries kept on Back, a taken username refused per college, "Skip" giving initials, and
// the finished account signed in on Home with its password stored only as a hash.
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/account_avatar.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/password_hash.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/auth/presentation/onboarding/onboarding_frame.dart';
import 'package:lcm/features/auth/presentation/onboarding/photo_step.dart';
import 'package:lcm/features/listings/data/listing_photo.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/accounts.dart';
import '../../support/dashboard_driver.dart' show laptopWindow, testOnDesktop, useWindow;
import '../../support/pump_app.dart';
import '../listings/listing_photo_test.dart' show FakePhotoPicker, testPhotoBytes;

/// The text field inside the field with [key].
CupertinoTextField fieldOf(WidgetTester tester, String key) => tester.widget<CupertinoTextField>(
      find.descendant(of: find.byKey(Key(key)), matching: find.byType(CupertinoTextField)),
    );

/// The text typed in the field with [key] right now.
String typedIn(WidgetTester tester, String key) => fieldOf(tester, key).controller!.text;

Future<void> tapKey(WidgetTester tester, String key) async {
  final Finder target = find.byKey(Key(key));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> pressContinue(WidgetTester tester) => tapKey(tester, 'onboarding-continue');

/// From the login screen into the wizard's first step.
Future<void> openWizard(WidgetTester tester, {Map<String, Object> stored = const <String, Object>{}}) async {
  await pumpApp(
    tester,
    stored: stored,
    overrides: [profilePhotoPickerProvider.overrideWithValue(FakePhotoPicker(ListingPhoto(testPhotoBytes)))],
  );
  await tester.tap(find.byKey(const Key('login-create')));
  await tester.pumpAndSettle();
}

/// Steps 1 to 4 with good answers, ending on the photo step.
Future<void> answerUpToPhoto(
  WidgetTester tester, {
  String college = landerCollegeId,
  String email = 'sara@student.touro.edu',
  String username = 'sara_k',
}) async {
  await tapKey(tester, 'college-$college');
  await pressContinue(tester);
  await tester.enterText(find.byKey(const Key('onboarding-email')), email);
  await pressContinue(tester);
  await tester.enterText(find.byKey(const Key('onboarding-username')), username);
  await tester.enterText(find.byKey(const Key('onboarding-password')), testPassword);
  await tester.enterText(find.byKey(const Key('onboarding-repeat')), testPassword);
  await pressContinue(tester);
  await tapKey(tester, 'major-Biology');
  await pressContinue(tester);
  expect(find.text('Add a profile picture'), findsOneWidget);
}

/// What step 4 says the major is for (export F, spec 4.4): it goes by what sellers marked, not by who is selling.
const String _majorLead = 'Home has a row of listings that sellers marked as useful for your major.';

void main() {
  testOnDesktop('FA 4.4: the major step says what the major is for, in a laptop window', (WidgetTester tester) async {
    await openWizard(tester);
    await useWindow(tester, laptopWindow);
    await tapKey(tester, 'college-$landerCollegeId');
    await pressContinue(tester);
    await tester.enterText(find.byKey(const Key('onboarding-email')), 'sara@student.touro.edu');
    await pressContinue(tester);
    await tester.enterText(find.byKey(const Key('onboarding-username')), 'sara_k');
    await tester.enterText(find.byKey(const Key('onboarding-password')), testPassword);
    await tester.enterText(find.byKey(const Key('onboarding-repeat')), testPassword);
    await pressContinue(tester);
    expect(find.text('STEP 4 OF 5'), findsOneWidget);
    // The laptop's page keeps the sentence's last two words together with a no-break space.
    expect(
      find.byWidgetPredicate((Widget w) => w is Text && w.data?.replaceAll('\u00A0', ' ') == _majorLead),
      findsOneWidget,
    );
  });

  testOnPhone('the whole wizard: every step\'s problem is named under its field, then the account is made, signed '
      'in on Home with its picture, and its password kept only as a hash', (WidgetTester tester) async {
    await openWizard(tester);

    // 1. College: Continue with nothing chosen says so.
    expect(find.text('STEP 1 OF 5'), findsOneWidget);
    expect(find.text('College  Required'), findsOneWidget);
    await pressContinue(tester);
    expect(find.text('Choose your college to go on.'), findsOneWidget);
    await tapKey(tester, 'college-$landerCollegeId');
    expect(find.text('Choose your college to go on.'), findsNothing);
    await pressContinue(tester);

    // 2. School email: an address from outside the college is refused in words that name the college.
    expect(find.text('STEP 2 OF 5'), findsOneWidget);
    await pressContinue(tester);
    expect(find.text('Type your school email.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('onboarding-email')), 'sara@gmail.com');
    await pressContinue(tester);
    expect(find.textContaining('That is not a Lander College address.'), findsOneWidget);
    expect(typedIn(tester, 'onboarding-email'), 'sara@gmail.com', reason: 'the entry is kept for fixing');
    await tester.enterText(find.byKey(const Key('onboarding-email')), 'Sara@Student.Touro.edu');
    await pressContinue(tester);

    // 3. Username and password: every problem at once, each under its own field.
    expect(find.text('STEP 3 OF 5'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('onboarding-username')), 'sk');
    await tester.enterText(find.byKey(const Key('onboarding-password')), 'short');
    await tester.enterText(find.byKey(const Key('onboarding-repeat')), 'shorts');
    await pressContinue(tester);
    expect(find.byKey(const Key('onboarding-username-error')), findsOneWidget);
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    expect(find.text('The two passwords do not match.'), findsOneWidget);
    expect(typedIn(tester, 'onboarding-username'), 'sk');
    await tester.enterText(find.byKey(const Key('onboarding-username')), 'sara_k');
    await tester.enterText(find.byKey(const Key('onboarding-password')), testPassword);
    await tester.enterText(find.byKey(const Key('onboarding-repeat')), testPassword);
    await pressContinue(tester);

    // 4. Major.
    expect(find.text('STEP 4 OF 5'), findsOneWidget);
    expect(find.text(_majorLead), findsOneWidget);
    await pressContinue(tester);
    expect(find.text('Choose your major to go on.'), findsOneWidget);
    await tapKey(tester, 'major-Biology');
    await pressContinue(tester);

    // 5. Picture: chosen from the (pretend) library, then the account is made.
    expect(find.text('STEP 5 OF 5'), findsOneWidget);
    await tapKey(tester, 'onboarding-pick-photo');
    expect(
      find.descendant(of: find.byKey(const Key('onboarding-avatar')), matching: find.byKey(const Key('avatar-photo'))),
      findsOneWidget,
    );
    expect(find.byKey(const Key('onboarding-skip')), findsNothing, reason: 'Skip goes once a picture is chosen');
    await pressContinue(tester);

    // Signed in, on Home, with the picture in the header.
    expect(titlePill('Home'), findsOneWidget);
    final Account? me = containerOf(tester).read(currentAccountProvider);
    expect(me, isNotNull);
    expect(me!.username, 'sara_k');
    expect(me.email, 'sara@student.touro.edu');
    expect(me.tenantId, landerCollegeId);
    expect(me.major, 'Biology');
    expect(me.photo, isNotNull);
    expect(
      find.descendant(of: find.byKey(const Key('shell-account')), matching: find.byKey(const Key('avatar-photo'))),
      findsOneWidget,
    );
    // The phone holds the account, and the password only as a salted hash.
    final StoredAccount stored = containerOf(tester).read(accountsProvider).single;
    expect(stored.password.rounds, passwordHashRounds);
    expect(passwordMatches(testPassword, stored.password), isTrue);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    for (final String key in prefs.getKeys()) {
      expect('${prefs.get(key)}', isNot(contains(testPassword)), reason: key);
    }
  });

  testOnPhone('going Back keeps everything typed, and coming forward again shows it', (WidgetTester tester) async {
    await openWizard(tester);
    await tapKey(tester, 'college-$landerCollegeId');
    await pressContinue(tester);
    await tester.enterText(find.byKey(const Key('onboarding-email')), 'sara@student.touro.edu');
    await pressContinue(tester);
    await tester.enterText(find.byKey(const Key('onboarding-username')), 'sara_k');
    await tester.enterText(find.byKey(const Key('onboarding-password')), testPassword);

    // Back to the email step: the address is still there.
    await tapKey(tester, 'onboarding-back');
    expect(find.text('STEP 2 OF 5'), findsOneWidget);
    expect(typedIn(tester, 'onboarding-email'), 'sara@student.touro.edu');
    // Back to the college step: Lander is still chosen.
    await tapKey(tester, 'onboarding-back');
    expect(tester.widget<OnboardingChoice>(find.byKey(Key('college-$landerCollegeId'))).selected, isTrue);
    // Forward again: the username and the password are still typed in.
    await pressContinue(tester);
    await pressContinue(tester);
    expect(find.text('STEP 3 OF 5'), findsOneWidget);
    expect(typedIn(tester, 'onboarding-username'), 'sara_k');
    expect(typedIn(tester, 'onboarding-password'), testPassword);
    // And Back from the first step leaves the wizard for the login screen.
    await tapKey(tester, 'onboarding-back');
    await tapKey(tester, 'onboarding-back');
    await tapKey(tester, 'onboarding-back');
    expect(find.byKey(const Key('sign-in-title')), findsOneWidget);
  });

  testOnPhone('Skip on the picture step makes the account with initials from the username', (
    WidgetTester tester,
  ) async {
    await openWizard(tester);
    await answerUpToPhoto(tester, username: 'sara.klein');
    // Before choosing anything the preview is the initials.
    expect(find.descendant(of: find.byKey(const Key('onboarding-avatar')), matching: find.text('SK')),
        findsOneWidget);
    await tapKey(tester, 'onboarding-skip');
    expect(titlePill('Home'), findsOneWidget);
    expect(containerOf(tester).read(currentAccountProvider)!.photo, isNull);
    final AccountAvatar disc = tester.widget<AccountAvatar>(
      find.descendant(of: find.byKey(const Key('shell-account')), matching: find.byType(AccountAvatar)),
    );
    expect(disc.initials, 'SK');
    expect(disc.photo, isNull);
  });

  testOnPhone('a username already used at the same college is refused, whatever its capitals; at another college '
      'it is free', (WidgetTester tester) async {
    await openWizard(tester, stored: storedAccounts(<StoredAccount>[testAccount(username: 'sara_k')]));
    await tapKey(tester, 'college-$landerCollegeId');
    await pressContinue(tester);
    await tester.enterText(find.byKey(const Key('onboarding-email')), 'other@student.touro.edu');
    await pressContinue(tester);
    await tester.enterText(find.byKey(const Key('onboarding-username')), 'SARA_K');
    await tester.enterText(find.byKey(const Key('onboarding-password')), testPassword);
    await tester.enterText(find.byKey(const Key('onboarding-repeat')), testPassword);
    await pressContinue(tester);
    expect(find.text('That username is taken at Lander College. Try another.'), findsOneWidget);
    expect(find.text('STEP 3 OF 5'), findsOneWidget);

    // Back to the start, choose the sample college, and the same name goes through.
    await tapKey(tester, 'onboarding-back');
    await tapKey(tester, 'onboarding-back');
    await tapKey(tester, 'college-${sampleCollege.id}');
    await pressContinue(tester);
    await tester.enterText(find.byKey(const Key('onboarding-email')), 'sara@student.sample.test');
    await pressContinue(tester);
    await pressContinue(tester);
    expect(find.text('STEP 4 OF 5'), findsOneWidget);
  });

  testOnPhone('an email that already has an account on this phone is refused with the way out', (
    WidgetTester tester,
  ) async {
    await openWizard(tester, stored: storedAccounts(<StoredAccount>[testAccount()]));
    await tapKey(tester, 'college-$landerCollegeId');
    await pressContinue(tester);
    await tester.enterText(find.byKey(const Key('onboarding-email')), 'sara@student.touro.edu');
    await pressContinue(tester);
    expect(find.text('This email already has an account on this phone. Go back and sign in instead.'),
        findsOneWidget);
  });

  testOnPhone('an address that skips ahead in the wizard lands on the first unanswered step', (
    WidgetTester tester,
  ) async {
    await openWizard(tester);
    GoRouter.of(tester.element(find.text('Which college are you from?'))).go(RoutePaths.onboarding('major'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 1 OF 5'), findsOneWidget);
    GoRouter.of(tester.element(find.text('Which college are you from?'))).go(RoutePaths.onboarding('nonsense'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 1 OF 5'), findsOneWidget);
  });

  testOnPhone('a signed-in student never sees the wizard or the login screen', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    final GoRouter router = GoRouter.of(tester.element(find.byKey(const Key('shell-account'))));
    router.go(RoutePaths.onboarding('college'));
    await tester.pumpAndSettle();
    expect(titlePill('Home'), findsOneWidget);
    router.go(RoutePaths.login);
    await tester.pumpAndSettle();
    expect(titlePill('Home'), findsOneWidget);
  });
}
