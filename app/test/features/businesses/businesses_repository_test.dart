// Unit tests for the businesses repository and its invented demo businesses: the 28 of the board and the colleges'
// review queues, and the demo business owner's four.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/businesses/data/businesses_repository.dart';

void main() {
  final DateTime launchedAt = DateTime(2026, 9, 29, 12);
  final DemoBusinessesRepository repo = DemoBusinessesRepository(launchedAt: launchedAt);
  final List<Business> all = repo.all();
  final List<Business> owners = all.where((Business b) => b.ownerId == demoOwnerId).toList();
  final List<Business> others = all.where((Business b) => b.ownerId != demoOwnerId).toList();

  test('holds 24 approved Lander businesses, one waiting per college and two at Sample College, and the demo '
      "owner's four; ids and names unique", () {
    final List<Business> landerUp =
        others.where((Business b) => b.tenantId == landerCollegeId && b.isAvailable).toList();
    expect(landerUp.length, 24);
    expect(others.length, 28);
    expect(all.length, 32);
    expect(all.map((Business b) => b.id).toSet().length, all.length);
    expect(all.map((Business b) => b.name).toSet().length, all.length);
    // One service per college waits for review, so the admin demo has something to approve at each.
    for (final String college in <String>[landerCollegeId, sampleCollegeId]) {
      expect(
        others.where((Business b) => b.tenantId == college && b.status == BusinessStatus.waiting),
        hasLength(1),
        reason: college,
      );
    }
    expect(all.where((Business b) => b.tenantId == sampleCollegeId && b.isAvailable), hasLength(2));
    // Every business of the board has an owner account id of its own.
    expect(others.map((Business b) => b.ownerId).toSet().length, others.length);
  });

  test("the demo business owner's four services show every state a service can be in, dated back from the launch",
      () {
    expect(owners, hasLength(4));
    expect(owners.map((Business b) => b.status).toSet(), BusinessStatus.values.toSet());
    for (final Business b in owners) {
      expect(b.tenantId, demoOwner.tenantId, reason: b.id);
      expect(b.ownerName, demoOwner.displayName, reason: b.id);
      expect(b.createdAt, isNotNull, reason: b.id);
      expect(b.createdAt!.isBefore(launchedAt), isTrue, reason: b.id);
    }
    final Business up = owners.singleWhere((Business b) => b.isAvailable);
    expect(up.name, 'Dorm Room Haircuts');
    final Business turnedDown = owners.singleWhere((Business b) => b.status == BusinessStatus.notApproved);
    expect(turnedDown.reviewNote, 'You already have a service like this one.');
    final Business unlisted = owners.singleWhere((Business b) => b.status == BusinessStatus.unlisted);
    expect(unlisted.daysLeftInBookmarks(launchedAt), 18);
    expect(unlisted.isPurgedAt(launchedAt.add(const Duration(days: 31))), isTrue, reason: 'the jump ahead ends it');
    // Only the approved one adds to the Service Hub.
    expect(all.where((Business b) => b.tenantId == landerCollegeId && b.isAvailable), hasLength(25));
  });

  test('covers every category the proposal names, plus at most three more', () {
    const Set<BusinessCategory> proposal = <BusinessCategory>{
      BusinessCategory.barbers,
      BusinessCategory.tailoring,
      BusinessCategory.food,
      BusinessCategory.techRepair,
      BusinessCategory.bookBinding,
    };
    final Set<BusinessCategory> used =
        all.where((Business b) => b.tenantId == landerCollegeId).map((Business b) => b.category).toSet();
    expect(used, containsAll(proposal));
    expect(used.difference(proposal).length, lessThanOrEqualTo(3));
    for (final BusinessCategory c in BusinessCategory.values) {
      expect(used, contains(c), reason: '${c.label} has no business');
    }
  });

  test('no phone numbers anywhere (contact will go through in-app messages)', () {
    // Seven or more digits in a row, allowing spaces, dots, dashes or brackets between them.
    final RegExp phone = RegExp(r'(\d[\s.\-()]*){7,}');
    for (final Business b in all) {
      final String text = <String>[b.name, b.ownerName, b.description, b.priceNote, b.hours, b.area].join(' | ');
      expect(phone.hasMatch(text), isFalse, reason: '${b.id} looks like it holds a phone number: $text');
    }
  });

  test('businesses only: no "looking for" requests and no items for sale', () {
    const List<String> notABusiness = <String>['looking for', 'wanted', 'for sale', 'obo', 'iso '];
    for (final Business b in all) {
      final String text = '${b.name} ${b.description}'.toLowerCase();
      for (final String phrase in notABusiness) {
        expect(text.contains(phrase), isFalse, reason: '${b.id} reads like a request or a listing ("$phrase")');
      }
    }
  });

  test('every business has its details filled in', () {
    for (final Business b in all) {
      for (final String field in <String>[b.name, b.ownerName, b.description, b.priceNote, b.hours, b.area]) {
        expect(field.trim(), isNotEmpty, reason: b.id);
      }
      expect(b.classYear, isNotNull, reason: b.id);
      expect(b.classYear, inInclusiveRange(2026, 2030), reason: b.id);
      expect(b.vouchCount, greaterThanOrEqualTo(0), reason: b.id);
    }
  });

  test('byId finds a business, and returns null for an unknown id', () {
    expect(repo.byId('b01')?.category, BusinessCategory.barbers);
    expect(repo.byId('t1'), isNull); // a listing id is not a business id
  });

  test('value equality: an identical copy is equal', () {
    final Business b = all.first;
    final Business copy = Business(
      id: b.id,
      name: b.name,
      category: b.category,
      ownerId: b.ownerId,
      tenantId: b.tenantId,
      ownerName: b.ownerName,
      classYear: b.classYear,
      description: b.description,
      priceNote: b.priceNote,
      hours: b.hours,
      area: b.area,
      vouchCount: b.vouchCount,
    );
    expect(copy, b);
    expect(copy.hashCode, b.hashCode);
  });
}
