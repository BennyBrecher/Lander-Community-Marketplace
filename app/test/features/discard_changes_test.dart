// "Discard changes?" (core/widgets/discard_changes.dart): an edited form asks before it is left, by every way out, on
// the three forms (a listing's, a service's, a Looking For request's), new and edit, on a 390-wide phone and in a
// 1280-wide laptop window.
//
// For each: changed, then each way of leaving asks; "Keep editing" keeps every field (a box and a chip); "Discard"
// leaves; unchanged leaves at once; changed and put back leaves at once; saving never asks. The ways out: the form's
// own Cancel, the browser's Back, the phone's back swipe (phone), a tab of the rail and a line at its foot (laptop).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/confirm_sheet.dart';
import 'package:lcm/core/widgets/inset_chip.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/data/bounty_writes.dart';
import 'package:lcm/features/listings/data/listing_photo.dart';
import 'package:lcm/features/listings/data/photo_picker.dart';

import '../support/dashboard_driver.dart' show testOnDesktop, useWindow;
import '../support/pump_app.dart';
import '../support/real_font.dart';
import 'listings/listing_photo_test.dart' show FakePhotoPicker, testPhotoBytes;

GoRouter _router(WidgetTester tester) => containerOf(tester).read(appRouterProvider);

/// The address of the page in front.
String _where(WidgetTester tester) => addressInFront(_router(tester).routerDelegate.currentConfiguration).path;

Finder _keyed(String key) => find.byKey(Key(key));

/// The question, on screen.
Finder _question() => find.text('Discard changes?');

/// Scrolls the thing with [key] (built, but perhaps off the screen) to the middle of its page.
Future<void> _show(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(find.byKey(Key(key), skipOffstage: false).last), alignment: 0.5);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await _show(tester, key);
  await tester.tap(_keyed(key).last);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String key, String text) async {
  await _show(tester, key);
  await tester.enterText(find.descendant(of: _keyed(key).last, matching: find.byType(EditableText)), text);
  await tester.pumpAndSettle();
}

String _typed(WidgetTester tester, String key) =>
    tester.widget<EditableText>(find.descendant(of: _keyed(key).last, matching: find.byType(EditableText))).controller
        .text;

bool _chipOn(WidgetTester tester, String key) => tester.widget<InsetChip>(_keyed(key).last).selected;

/// The key of the chip chosen in the row whose keys start with [prefix], or null when none is.
String? _chosenChip(WidgetTester tester, String prefix) {
  for (final InsetChip c in tester.widgetList<InsetChip>(find.byType(InsetChip))) {
    final Key? key = c.key;
    if (c.selected && key is ValueKey<String> && key.value.startsWith(prefix)) return key.value;
  }
  return null;
}

/// Taps the first chip whose key starts with [prefix] that is not chosen, and hands back its key.
Future<String> _chooseOtherChip(WidgetTester tester, String prefix) async {
  final InsetChip chip = tester.widgetList<InsetChip>(find.byType(InsetChip)).firstWhere(
        (InsetChip c) =>
            !c.selected && c.key is ValueKey<String> && (c.key! as ValueKey<String>).value.startsWith(prefix),
      );
  final String key = (chip.key! as ValueKey<String>).value;
  await _tap(tester, key);
  return key;
}

/// What the browser was told about its history, so a test can press its Back.
class _Browser {
  _Browser(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.navigation, (MethodCall call) async {
      if (call.method != 'routeInformationUpdated') return null;
      final Map<Object?, Object?> said = call.arguments as Map<Object?, Object?>;
      final RouteInformation entry =
          RouteInformation(uri: Uri.parse((said['uri'] ?? said['location'])! as String), state: said['state']);
      if (said['replace'] == true && entries.isNotEmpty) {
        entries[at] = entry;
      } else {
        entries.removeRange(at + 1, entries.length);
        entries.add(entry);
        at = entries.length - 1;
      }
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.navigation, null),
    );
  }

  final List<RouteInformation> entries = <RouteInformation>[];
  int at = -1;

  String get address => entries[at].uri.path;

  /// The browser's Back: it hands the app the entry before.
  Future<void> back(WidgetTester tester) async {
    at -= 1;
    await _router(tester).routeInformationProvider.didPushRouteInformation(entries[at]);
    await tester.pumpAndSettle();
  }
}

/// One of the three forms, new or edit.
class _Form {
  const _Form({
    required this.name,
    required this.box,
    required this.chips,
    required this.cancel,
    required this.submit,
    required this.address,
    required this.fill,
    this.owner = demoStudentId,
    this.prepare,
    this.savedAt,
  });

  final String name;

  /// A box to type in, and the start of the keys of a row of chips to choose from.
  final String box;
  final String chips;
  final String cancel;
  final String submit;

  /// The form's address; [prepare] makes what it edits first and hands back the address.
  final String address;
  final Future<String> Function(WidgetTester tester)? prepare;

  /// Fills the form in enough to be saved (an edit: one change).
  final Future<void> Function(WidgetTester tester) fill;
  final String owner;

  /// Where a save lands, when not on the page under the form (Account): a listing opens its own page.
  final String? savedAt;
}

/// A request of the demo student's own, for the edit form to open.
Future<String> _myRequest(WidgetTester tester) async {
  containerOf(tester).read(bountyWritesProvider).post(
        const BountyDraft(title: 'Shofar for Elul', kind: BountyKind.item, categoryId: 'other', details: "A ram's horn.", budget: '40'),
      );
  final Bounty mine = containerOf(tester)
      .read(openBountiesProvider)
      .firstWhere((Bounty b) => b.ownerId == containerOf(tester).read(currentAccountProvider)!.id);
  return RoutePaths.editBounty(mine.id);
}

final List<_Form> _forms = <_Form>[
  _Form(
    name: 'New listing',
    box: 'post-title',
    chips: 'post-condition-',
    cancel: 'post-cancel',
    submit: 'post-submit',
    address: RoutePaths.postListing,
    savedAt: '/listing/',
    fill: (WidgetTester tester) async {
      await _type(tester, 'post-title', 'Desk lamp');
      await _tap(tester, 'post-category-home-furniture-kitchen');
      await _type(tester, 'post-price', '14');
    },
  ),
  _Form(
    name: 'Edit listing',
    box: 'post-title',
    chips: 'post-condition-',
    cancel: 'post-cancel',
    submit: 'post-submit',
    address: RoutePaths.editListing('e8'),
    savedAt: '/listing/',
    fill: (WidgetTester tester) => _type(tester, 'post-title', 'A new title'),
  ),
  _Form(
    name: 'New service',
    box: 'service-name',
    chips: 'service-category-',
    cancel: 'service-cancel',
    submit: 'service-submit',
    address: RoutePaths.newService,
    fill: (WidgetTester tester) async {
      await _type(tester, 'service-name', 'Fade Avenue');
      await _tap(tester, 'service-category-tailoring');
      await _type(tester, 'service-description', 'Hems, zips and buttons, done by the next day.');
      await _type(tester, 'service-price', r'$10 a hem');
      await _type(tester, 'service-hours', 'Evenings, Sunday to Thursday');
      await _type(tester, 'service-area', 'Lander dorms');
    },
  ),
  _Form(
    name: 'Edit service',
    box: 'service-name',
    chips: 'service-category-',
    cancel: 'service-cancel',
    submit: 'service-submit',
    address: RoutePaths.editService('p01'),
    owner: demoOwnerId,
    fill: (WidgetTester tester) => _type(tester, 'service-name', 'A new name'),
  ),
  _Form(
    name: 'New request',
    box: 'bounty-title',
    chips: 'bounty-kind-',
    cancel: 'bounty-cancel',
    submit: 'bounty-submit',
    address: RoutePaths.newBounty,
    fill: (WidgetTester tester) async {
      await _type(tester, 'bounty-title', 'Shofar for Elul');
      await _tap(tester, 'bounty-kind-item');
      await pickBountyCategory(tester, 'judaica');
      await _type(tester, 'bounty-details', "A ram's horn that is kosher.");
      await _type(tester, 'bounty-budget', '40');
    },
  ),
  _Form(
    name: 'Edit request',
    box: 'bounty-title',
    chips: 'bounty-kind-',
    cancel: 'bounty-cancel',
    submit: 'bounty-submit',
    address: '',
    prepare: _myRequest,
    fill: (WidgetTester tester) => _type(tester, 'bounty-title', 'A new title'),
  ),
];

/// A way out of a form, and where it lands.
class _Way {
  const _Way(this.name, this.landsOn, this.leave);

  final String name;
  final String landsOn;
  final Future<void> Function(WidgetTester tester, _Form form, _Browser browser) leave;
}

final _Way _cancel = _Way('Cancel', RoutePaths.account, (WidgetTester t, _Form f, _Browser _) => _tap(t, f.cancel));
final _Way _browserBack =
    _Way('the browser\'s Back', RoutePaths.account, (WidgetTester t, _Form _, _Browser b) => b.back(t));
final _Way _swipe = _Way('the back swipe', RoutePaths.account, (WidgetTester t, _Form _, _Browser _) async {
  // From the left edge, past half the screen, and let go.
  final TestGesture finger = await t.startGesture(const Offset(4, 400));
  for (int i = 0; i < 10; i++) {
    await finger.moveBy(const Offset(30, 0));
    await t.pump(const Duration(milliseconds: 16));
  }
  await finger.up();
  await t.pumpAndSettle();
});
final _Way _railTab = _Way('the rail\'s Home', RoutePaths.home, (WidgetTester t, _Form _, _Browser _) async {
  await t.tap(_keyed('tab-home').last);
  await t.pumpAndSettle();
});
final _Way _railFoot = _Way('the rail\'s Settings', RoutePaths.settings, (WidgetTester t, _Form _, _Browser _) async {
  await t.tap(_keyed('shell-settings').last);
  await t.pumpAndSettle();
});

/// A phone 390 points wide (the common iPhone), with its notch and home bar.
void _use390(WidgetTester tester) {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.padding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
  tester.view.viewPadding = tester.view.padding;
}

/// Signs in, opens Account, then the form over it; hands back the browser and the form's address.
Future<(_Browser, String)> _open(WidgetTester tester, _Form form, {required bool laptop, PhotoPicker? photos}) async {
  await pumpApp(
    tester,
    sessionId: form.owner,
    overrides: <Override>[if (photos != null) photoPickerProvider.overrideWithValue(photos)],
  );
  if (laptop) {
    await useWindow(tester, const Size(1280, 900));
  } else {
    _use390(tester);
    await tester.pumpAndSettle();
  }
  final _Browser browser = _Browser(tester);
  final String address = form.prepare == null ? form.address : await form.prepare!(tester);
  _router(tester).go(RoutePaths.account);
  await tester.pumpAndSettle();
  _router(tester).push(address);
  await tester.pumpAndSettle();
  expect(_keyed(form.cancel), findsWidgets, reason: '${form.name} is open');
  return (browser, address);
}

/// The form's page is all on screen: nothing left half swiped away.
void _expectInPlace(WidgetTester tester, _Form form) {
  final Animation<double> arrived = ModalRoute.of(tester.element(_keyed(form.cancel).last))!.animation!;
  expect(arrived.value, 1, reason: 'the form sits where it was, not part way off the screen');
}

void _waysOut(String size, bool laptop, List<_Way> ways) {
  final void Function(String, Future<void> Function(WidgetTester)) test = laptop ? testOnDesktop : testOnPhone;
  for (final _Form form in _forms) {
    for (final _Way way in ways) {
      test('$size, ${form.name}: changed, ${way.name} asks; Keep editing keeps every field; Discard leaves', (
        WidgetTester tester,
      ) async {
        final (_Browser browser, String address) = await _open(tester, form, laptop: laptop);
        await _type(tester, form.box, 'Something else');
        final String chip = await _chooseOtherChip(tester, form.chips);

        await way.leave(tester, form, browser);
        expect(_question(), findsOneWidget, reason: '${way.name} asks');
        expect(find.text('The changes you made on this form will be lost.'), findsOneWidget);
        expect(find.text('Keep editing'), findsOneWidget);
        expect(find.text('Discard'), findsOneWidget);
        await _tap(tester, 'discard-keep');
        expect(_question(), findsNothing);
        expect(_where(tester), address.split('?').first, reason: 'still on the form');
        _expectInPlace(tester, form);
        expect(_typed(tester, form.box), 'Something else');
        expect(_chipOn(tester, chip), isTrue);
        expect(browser.address, address.split('?').first, reason: 'the address bar still shows the form');

        await way.leave(tester, form, browser);
        expect(_question(), findsOneWidget, reason: '${way.name} asks again');
        await _tap(tester, 'discard-confirm');
        expect(_question(), findsNothing);
        expect(_where(tester), way.landsOn);
        expect(_keyed(form.cancel), findsNothing, reason: 'the form is gone');
      });

      test('$size, ${form.name}: unchanged, ${way.name} leaves at once', (WidgetTester tester) async {
        final (_Browser browser, String _) = await _open(tester, form, laptop: laptop);
        await way.leave(tester, form, browser);
        expect(_question(), findsNothing);
        expect(_where(tester), way.landsOn);
      });
    }

    test('$size, ${form.name}: changed and put back exactly leaves at once', (WidgetTester tester) async {
      await _open(tester, form, laptop: laptop);
      final String before = _typed(tester, form.box);
      final String? chosen = _chosenChip(tester, form.chips);
      await _type(tester, form.box, 'Something else');
      // A chip changed and chosen back, where one was chosen to start with.
      if (chosen != null) {
        await _chooseOtherChip(tester, form.chips);
        await _tap(tester, chosen);
        // A request's category goes with its kind, so it is picked again.
        if (form.chips == 'bounty-kind-') await pickBountyCategory(tester, 'other');
      }
      await _type(tester, form.box, before);
      await _tap(tester, form.cancel);
      expect(_question(), findsNothing);
      expect(_where(tester), RoutePaths.account);
    });

    test('$size, ${form.name}: saving never asks', (WidgetTester tester) async {
      await _open(tester, form, laptop: laptop);
      await form.fill(tester);
      await _tap(tester, form.submit);
      // The new request's "Is it already on LCM?" may come first; posting anyway goes on.
      if (_keyed('suggestions-post-anyway').evaluate().isNotEmpty) await _tap(tester, 'suggestions-post-anyway');
      expect(_question(), findsNothing);
      final String? savedAt = form.savedAt;
      if (savedAt == null) {
        expect(_where(tester), RoutePaths.account);
      } else {
        expect(_where(tester), startsWith(savedAt));
      }
      expect(_keyed(form.cancel), findsNothing, reason: 'the form is gone');
    });
  }
}

/// The rest, for each size: the question's own keys and clicks, a photo, the sign-in ending, a delete and a take-down,
/// Android's back button, and Escape on the form itself.
void _theRest(String size, bool laptop) {
  final void Function(String, Future<void> Function(WidgetTester)) test = laptop ? testOnDesktop : testOnPhone;
  final _Form newListing = _forms[0];
  final _Form editListing = _forms[1];
  final _Form editService = _forms[3];

  test('$size: a click outside the question keeps editing${laptop ? ', so do Escape and Enter (the keyboard starts '
      'just before Keep editing, so the first Tab is on it)' : ''}', (WidgetTester tester) async {
    await _open(tester, newListing, laptop: laptop);
    await _type(tester, 'post-title', 'Desk lamp');
    Future<void> ask() async {
      await _tap(tester, 'post-cancel');
      expect(_question(), findsOneWidget);
    }

    void stillEditing() {
      expect(_question(), findsNothing);
      expect(_where(tester), RoutePaths.postListing);
      expect(_typed(tester, 'post-title'), 'Desk lamp');
    }

    await ask();
    // Above the sheet, or beside the dialog.
    await tester.tapAt(const Offset(8, 120));
    await tester.pumpAndSettle();
    stillEditing();
    if (laptop) {
      await ask();
      // Until 2026-12-17 the keyboard started ON Keep editing, so the first Tab went past it to the red Discard. It
      // starts just before it now, in the dialog: Enter there keeps editing, and the first Tab lands on it.
      BuildContext? focused = FocusManager.instance.primaryFocus?.context;
      expect(focused, isNotNull);
      expect(find.ancestor(of: find.byWidget(focused!.widget), matching: find.byType(ConfirmSheet)), findsWidgets);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      stillEditing();
      await ask();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      focused = FocusManager.instance.primaryFocus?.context;
      expect(
        find.ancestor(of: find.byWidget(focused!.widget), matching: _keyed('discard-keep')),
        findsWidgets,
        reason: 'the first Tab is on Keep editing',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      stillEditing();
      await ask();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      stillEditing();
    }
    await ask();
    await _tap(tester, 'discard-confirm');
    expect(_where(tester), RoutePaths.account);
  });

  test('$size: a photo picked counts as a change; taken off again, it does not', (WidgetTester tester) async {
    final ListingPhoto photo = ListingPhoto(testPhotoBytes, name: 'IMG_0007.png');
    await _open(tester, newListing, laptop: laptop, photos: FakePhotoPicker(photo));
    await _tap(tester, 'post-photo-add');
    await _tap(tester, 'post-cancel');
    expect(_question(), findsOneWidget);
    await _tap(tester, 'discard-keep');
    await _tap(tester, 'post-photo-remove');
    await _tap(tester, 'post-cancel');
    expect(_question(), findsNothing);
    expect(_where(tester), RoutePaths.account);
  });

  test('$size: the sign-in ending never asks', (WidgetTester tester) async {
    await _open(tester, newListing, laptop: laptop);
    await _type(tester, 'post-title', 'Desk lamp');
    containerOf(tester).read(sessionProvider.notifier).signOut();
    await tester.pumpAndSettle();
    expect(_question(), findsNothing);
    expect(_where(tester), RoutePaths.login);
  });

  test('$size: deleting an edited listing never asks', (WidgetTester tester) async {
    await _open(tester, editListing, laptop: laptop);
    await _type(tester, 'post-title', 'A new title');
    await _tap(tester, 'post-delete');
    await _tap(tester, 'delete-confirm');
    expect(_question(), findsNothing);
    // "Did it sell?" may follow a delete (when someone asked about it); the form has gone from under it.
    if (find.byKey(const Key('sale-not-now')).evaluate().isNotEmpty) await _tap(tester, 'sale-not-now');
    expect(_question(), findsNothing);
    expect(_where(tester), RoutePaths.account);
  });

  test('$size: unlisting an edited service never asks', (WidgetTester tester) async {
    await _open(tester, editService, laptop: laptop);
    await _type(tester, 'service-name', 'A new name');
    await _tap(tester, 'service-delete');
    await _tap(tester, 'service-delete-confirm');
    expect(_question(), findsNothing);
    expect(_where(tester), RoutePaths.account);
  });

  if (!laptop) {
    test('$size: Android\'s back button asks too', (WidgetTester tester) async {
      await _open(tester, newListing, laptop: laptop);
      await _type(tester, 'post-title', 'Desk lamp');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_question(), findsOneWidget);
      await _tap(tester, 'discard-confirm');
      expect(_where(tester), RoutePaths.account);
    });
  } else {
    test('$size: Escape on the form itself does nothing (it never closed a form), and asks nothing', (
      WidgetTester tester,
    ) async {
      await _open(tester, newListing, laptop: laptop);
      await _type(tester, 'post-title', 'Desk lamp');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_question(), findsNothing);
      expect(_where(tester), RoutePaths.postListing);
    });
  }
}

/// Found in the laptop review of 2026-12-17: a rail click kept ("Keep editing"), then the browser's Back, then
/// "Discard" left the student on the form, its address unchanged, and the next Cancel or Back went without asking. The
/// kept click had left a second history entry for the form. Each way out is tried after each kept one.
void _keptThenAnother() {
  final List<(_Way, _Way)> orders = <(_Way, _Way)>[
    (_railTab, _browserBack),
    (_railFoot, _browserBack),
    (_railTab, _cancel),
    (_cancel, _browserBack),
    (_browserBack, _railTab),
  ];
  for (final _Form form in _forms) {
    for (final (_Way first, _Way then) in orders) {
      testOnDesktop('1280 wide, ${form.name}: ${first.name} kept, then ${then.name} asks, and Discard leaves', (
        WidgetTester tester,
      ) async {
        final (_Browser browser, String address) = await _open(tester, form, laptop: true);
        final int entries = browser.at;
        await _type(tester, form.box, 'Something else');
        await first.leave(tester, form, browser);
        expect(_question(), findsOneWidget, reason: '${first.name} asks');
        await _tap(tester, 'discard-keep');
        expect(_where(tester), address.split('?').first);
        expect(browser.address, address.split('?').first, reason: 'the address bar still shows the form');
        expect(browser.at, entries, reason: 'keeping editing added no history entry');

        await then.leave(tester, form, browser);
        expect(_question(), findsOneWidget, reason: '${then.name} asks');
        await _tap(tester, 'discard-confirm');
        expect(_question(), findsNothing);
        expect(_keyed(form.cancel), findsNothing, reason: 'the form is gone');
        expect(_where(tester), then.landsOn);
      });
    }
  }
}

void main() {
  // The laptop's words in the browser's font (a test's stand-in letters are twice as wide, and overflow rows that fit).
  setUpAll(loadRealFont);
  _waysOut('390 wide', false, <_Way>[_cancel, _swipe, _browserBack]);
  _waysOut('1280 wide', true, <_Way>[_cancel, _browserBack, _railTab, _railFoot]);
  _theRest('390 wide', false);
  _theRest('1280 wide', true);
  _keptThenAnother();
}
