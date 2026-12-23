// The one-tap demo sign-ins on the login screen's "Try the demo" sheet.
//
// A demo account has NO password at all: it cannot be reached through the username form, so no password for it
// is written anywhere (not in the code, not on the phone). The entries exist only while appIsDemo is true.
// Since slice 3 the sheet also offers the two demo admins (SRS 2.3 C): "Lander College staff" and "Developer (all
// colleges)". College staff open the admin dashboard instead of the student app; the developer is a student with the
// developer dashboard added on Account (the owner's decision of 2026-12-17). Between the student and the admins
// sits a student who runs services, so the business dashboard can be seen with something on it.
import 'package:flutter/foundation.dart';

import '../../../core/app_info.dart';
import 'people.dart';

/// One entry on the sheet: who you become, and one line saying why you would pick them.
@immutable
class DemoSignIn {
  const DemoSignIn({required this.accountId, required this.title, required this.detail});

  final String accountId;
  final String title;
  final String detail;
}

/// The entries, in the sheet's order. Empty in a real release.
const List<DemoSignIn> demoSignIns = <DemoSignIn>[
  if (appIsDemo)
    DemoSignIn(
      accountId: demoStudentId,
      title: 'Yoni Adler',
      detail: 'A Lander student in Computer Science, selling three things.',
    ),
  if (appIsDemo)
    DemoSignIn(
      accountId: demoOwnerId,
      title: 'Business owner',
      detail: 'A Lander student who runs services: sees the business dashboard.',
    ),
  if (appIsDemo)
    DemoSignIn(
      accountId: demoStaffId,
      title: 'Lander College staff',
      detail: "An admin for Lander only: reviews new services and sees Lander's data.",
    ),
  if (appIsDemo)
    DemoSignIn(
      accountId: demoDeveloperId,
      title: 'Developer (all colleges)',
      detail: "A student who also has the developer dashboard on Account: every college's data.",
    ),
];
