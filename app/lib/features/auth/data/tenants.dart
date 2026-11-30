// The colleges LCM serves. The SRS calls each one a "tenant": one copy of the code, many colleges, and a student
// only ever sees their own college's things.
//
// This file imports no feature, so the listings side, the businesses side and the sign-in screens can all read it
// without being tied to each other (data_boundary_test.dart checks that features/auth/data imports no feature).
import 'package:flutter/foundation.dart';

import '../../../core/app_info.dart';
import 'lander_email.dart';

/// One college.
@immutable
class Tenant {
  const Tenant({
    required this.id,
    required this.name,
    required this.shortName,
    required this.emailDomains,
    this.isSample = false,
  });

  /// The id stored on accounts (and, from slice 2, on listings and services): "lander".
  final String id;

  /// The full name a student picks in the wizard: "Lander College".
  final String name;

  /// The short name used in a sentence: "Verified Lander student".
  final String shortName;

  /// The school email endings this college's students have, without the @ ("student.touro.edu").
  final List<String> emailDomains;

  /// True for the made-up college that only exists to show that LCM can hold more than one.
  final bool isSample;

  /// "@student.touro.edu or @touro.edu": the endings written the way a sentence needs them.
  String get domainsInWords => emailDomains.map((String d) => '@$d').join(' or ');
}

/// The id of Lander College, the college LCM is built for.
const String landerCollegeId = 'lander';

const Tenant landerCollege = Tenant(
  id: landerCollegeId,
  name: 'Lander College',
  shortName: 'Lander',
  emailDomains: landerEmailDomains,
);

/// The id of the made-up second college.
const String sampleCollegeId = 'sample';

/// An obviously made-up second college for the multi-college demo. Its email ending uses ".test", a top-level
/// domain the internet keeps for testing, so no real address can ever match it.
const Tenant sampleCollege = Tenant(
  id: sampleCollegeId,
  name: 'Sample College (demo)',
  shortName: 'Sample College',
  emailDomains: <String>['student.sample.test'],
  isSample: true,
);

/// The colleges the wizard offers, in its order. The sample one is offered only in the demo build.
const List<Tenant> tenants = <Tenant>[landerCollege, if (appIsDemo) sampleCollege];

/// Colleges the SERVER told the app about while it runs (server build only): the signed-in student's own college, as
/// LCM's database names it. Kept apart from [tenants], which is the fixed list the demo build offers in its wizard.
final Map<String, Tenant> _learnedTenants = <String, Tenant>{};

/// Remembers a college the server named, so [tenantById] can answer for it (the Account page shows its full name).
void rememberTenant(Tenant tenant) => _learnedTenants[tenant.id] = tenant;

/// The college with [id], or null if there is none.
Tenant? tenantById(String id) {
  for (final Tenant tenant in tenants) {
    if (tenant.id == id) return tenant;
  }
  return _learnedTenants[id];
}
