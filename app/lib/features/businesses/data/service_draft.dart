// What a student has typed into the service form so far, and the rules it must pass before it can be sent (SRS 3.4,
// Creating / Editing A Service; SRS 4.1.1, form feedback). The form checks these rules as the student types, and
// the pretend server (ServiceWrites in service_writes.dart) checks the very same rules again, so the two can never
// disagree.
import 'package:flutter/foundation.dart';

import 'business.dart';

/// The fields of the service form that can be wrong. Each wrong field gets one plain sentence under it.
enum ServiceField { name, category, description, price, hours, area }

/// The most characters each box takes. The form's boxes stop at these, and the rules say so in words too.
const int serviceNameMaxLength = 40;
const int serviceDescriptionMaxLength = 240;
const int serviceShortFieldMaxLength = 60;

/// Seven or more digits in a row, allowing spaces, dots, dashes or brackets between them: what a phone number looks
/// like. Services carry no phone numbers; students reach the owner through LCM's messages.
final RegExp _phoneNumber = RegExp(r'(\d[\s.\-()]*){7,}');

@immutable
class ServiceDraft {
  const ServiceDraft({
    this.name = '',
    this.category,
    this.description = '',
    this.priceNote = '',
    this.hours = '',
    this.area = '',
  });

  /// The draft for editing [b]: every field filled in from it.
  factory ServiceDraft.fromBusiness(Business b) => ServiceDraft(
        name: b.name,
        category: b.category,
        description: b.description,
        priceNote: b.priceNote,
        hours: b.hours,
        area: b.area,
      );

  final String name;
  final BusinessCategory? category;
  final String description;
  final String priceNote;
  final String hours;
  final String area;

  ServiceDraft copyWith({
    String? name,
    BusinessCategory? category,
    String? description,
    String? priceNote,
    String? hours,
    String? area,
  }) =>
      ServiceDraft(
        name: name ?? this.name,
        category: category ?? this.category,
        description: description ?? this.description,
        priceNote: priceNote ?? this.priceNote,
        hours: hours ?? this.hours,
        area: area ?? this.area,
      );

  /// Every field that is wrong, with one plain sentence for each, in the form's order. Empty = ready to send.
  Map<ServiceField, String> problems() {
    final Map<ServiceField, String> found = <ServiceField, String>{};
    void text(ServiceField field, String value, {required String missing, required int max}) {
      final String typed = value.trim();
      if (typed.isEmpty) {
        found[field] = missing;
      } else if (typed.length > max) {
        found[field] = 'Keep it to $max characters.';
      } else if (_phoneNumber.hasMatch(typed)) {
        found[field] = 'Leave phone numbers out: students reach you through LCM messages.';
      }
    }

    text(ServiceField.name, name, missing: 'Give the service a name.', max: serviceNameMaxLength);
    if (category == null) found[ServiceField.category] = 'Choose what kind of service it is.';
    text(
      ServiceField.description,
      description,
      missing: 'Say in a sentence or two what you do.',
      max: serviceDescriptionMaxLength,
    );
    text(
      ServiceField.price,
      priceNote,
      missing: 'Say what it costs, even "Free" or "Ask me".',
      max: serviceShortFieldMaxLength,
    );
    text(ServiceField.hours, hours, missing: 'Say when you work, like "Sun–Thu 8–11 pm".', max: serviceShortFieldMaxLength);
    text(
      ServiceField.area,
      area,
      missing: 'Say roughly where: a campus spot, never a home address.',
      max: serviceShortFieldMaxLength,
    );
    return found;
  }

  /// The line above the button while something is still empty: "Still needed: name, hours and where."
  String missingSentence() {
    const Map<ServiceField, String> words = <ServiceField, String>{
      ServiceField.name: 'name',
      ServiceField.category: 'kind of service',
      ServiceField.description: 'what you do',
      ServiceField.price: 'price',
      ServiceField.hours: 'hours',
      ServiceField.area: 'where',
    };
    final List<String> parts = <String>[for (final ServiceField f in problems().keys) words[f]!];
    if (parts.isEmpty) return '';
    if (parts.length == 1) return 'Still needed: ${parts.single}.';
    return 'Still needed: ${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}.';
  }

  @override
  bool operator ==(Object other) =>
      other is ServiceDraft &&
      other.name == name &&
      other.category == category &&
      other.description == description &&
      other.priceNote == priceNote &&
      other.hours == hours &&
      other.area == area;

  @override
  int get hashCode => Object.hash(name, category, description, priceNote, hours, area);
}
