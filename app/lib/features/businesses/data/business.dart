// The shape of a business: a student-run service on the corkboard (a barber, a tailor...). Never an item for sale.
//
// Businesses and listings are two separate worlds: this folder never imports lib/features/listings, and listings
// never import it (test/data_boundary_test.dart fails the test run if either happens).
import 'package:flutter/foundation.dart';

/// The kinds of business the proposal names (barbers, tailoring and sewing, sandwiches and food, tech repair,
/// book binding), plus two more that are clearly businesses: tutoring, and sukkah building (the one service the
/// WhatsApp group actually asked for; a sukkah is the temporary hut built for the Sukkot holiday).
enum BusinessCategory {
  barbers('Barbers'),
  tailoring('Tailoring & sewing'),
  food('Sandwiches & food'),
  techRepair('Tech repair'),
  bookBinding('Book binding'),
  tutoring('Tutoring'),
  sukkahBuilding('Sukkah building');

  const BusinessCategory(this.label);

  final String label;
}

/// One student-run business. Everything about it is invented demo data for now.
@immutable
class Business {
  const Business({
    required this.id,
    required this.name,
    required this.category,
    required this.ownerName,
    required this.classYear,
    required this.description,
    required this.priceNote,
    required this.hours,
    required this.area,
    required this.vouchCount,
  });

  final String id;

  /// The business's own name, e.g. "Fade Street".
  final String name;
  final BusinessCategory category;

  /// The student who runs it.
  final String ownerName;

  /// The year the owner graduates, e.g. 2027.
  final int classYear;

  /// One or two sentences on what they do.
  final String description;

  /// Prices as the owner writes them ("$15 a cut"). Free text, because services price in many different ways.
  final String priceNote;

  /// When they work, as free text ("Sun–Thu 8–11 pm").
  final String hours;

  /// Roughly where: a campus spot or a neighborhood, never a home address. No phone numbers anywhere; contact will
  /// go through in-app messages.
  final String area;

  /// How many students vouched for it (said "they did a good job"): the WhatsApp research found that asking for
  /// a recommendation and vouching is how services are found today.
  final int vouchCount;

  @override
  bool operator ==(Object other) =>
      other is Business &&
      other.id == id &&
      other.name == name &&
      other.category == category &&
      other.ownerName == ownerName &&
      other.classYear == classYear &&
      other.description == description &&
      other.priceNote == priceNote &&
      other.hours == hours &&
      other.area == area &&
      other.vouchCount == vouchCount;

  @override
  int get hashCode =>
      Object.hash(id, name, category, ownerName, classYear, description, priceNote, hours, area, vouchCount);

  @override
  String toString() => 'Business($id, $name)';
}
