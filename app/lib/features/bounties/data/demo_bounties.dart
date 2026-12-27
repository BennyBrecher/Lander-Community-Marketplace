// The Looking For posts already on the Bounty Board when the demo opens: a few per college, asked by the simulated
// students of features/auth/data/people.dart (so a claim on one gets an answer). Every post is invented, like the
// listings and the businesses. None has a claim yet, but one: Avi Lerner's white bookshelf, which the demo student
// answered from the request (features/auth/data/demo_sales.dart). Their times are counted back from when the app
// opened.
import 'package:flutter/foundation.dart';

import '../../auth/data/demo_sales.dart';
import '../../auth/data/people.dart';
import '../../auth/data/tenants.dart';
import 'bounties_repository.dart';
import 'bounty.dart';
import 'bounty_category.dart';

/// The demo posts, newest first, with [launchedAt] as "now". Each is filed under a category of the shared list, by its
/// short name.
List<Bounty> demoBounties(DateTime launchedAt) {
  Bounty post(
    String id,
    String ownerId,
    String ownerName,
    BountyKind kind,
    String title,
    String details,
    int budget,
    Duration ago, {
    required String category,
    String tenantId = landerCollegeId,
  }) => Bounty(
    id: id,
    ownerId: ownerId,
    ownerName: ownerName,
    tenantId: tenantId,
    kind: kind,
    title: title,
    details: details,
    budget: budget,
    postedAt: launchedAt.subtract(ago),
    categoryId: category,
  );

  return List<Bounty>.unmodifiable(<Bounty>[
    post(
      'lf-1',
      's12',
      'Gavriel Mandel',
      BountyKind.service,
      'Laptop hinge fixed',
      'The left hinge on my Dell laptop is loose and the screen wobbles. Looking for someone who has done it before.',
      50,
      const Duration(minutes: 40),
      category: BountySlug.techRepair,
    ),
    post(
      'lf-2',
      's3',
      'Shmuel Tessler',
      BountyKind.item,
      'Hat box for a black hat',
      'A hard case for a fedora, any brand. Mine cracked on the way back from yeshiva.',
      25,
      const Duration(hours: 3),
      category: BountySlug.hats,
    ),
    post(
      'lf-3',
      's6',
      'Naftali Stern',
      BountyKind.service,
      'Hem two pairs of pants',
      'Navy dress pants, about an inch shorter each, before Shabbos this week.',
      20,
      const Duration(hours: 6),
      category: BountySlug.tailoring,
    ),
    post(
      'lf-4',
      's10',
      'Zev Kramer',
      BountyKind.item,
      'Graphing calculator to borrow for finals',
      'Any TI-84 for the last two weeks of the semester. I will give it back with fresh batteries.',
      15,
      const Duration(hours: 20),
      category: BountySlug.calculators,
    ),
    post(
      'lf-5',
      's1',
      'Moshe Kaplowitz',
      BountyKind.service,
      'Help moving boxes to the new dorm',
      'About ten boxes on Sunday afternoon, from 150th St to the main dorm. Pizza on me as well.',
      30,
      const Duration(days: 1, hours: 4),
      category: BountySlug.moving,
    ),
    post(
      'lf-6',
      's8',
      'Meir Danziger',
      BountyKind.item,
      'Shtender for my room',
      'A wooden lectern to learn at, the kind that sits on a desk. Used is fine.',
      0,
      const Duration(days: 2),
      category: BountySlug.furniture,
    ),
    post(
      demoShelfRequestId,
      demoShelfRequesterId,
      demoPersonById(demoShelfRequesterId)!.displayName,
      BountyKind.item,
      demoShelfRequestTitle,
      'Anything up to about three feet tall, for books and a few seforim in my dorm room.',
      20,
      demoShelfRequestPostedAgo,
      category: BountySlug.furniture,
    ).copyWith(
      claims: <BountyClaim>[
        BountyClaim(
          claimantId: demoStudentId,
          claimantName: demoStudent.displayName,
          at: launchedAt.subtract(demoShelfRequestAnsweredAgo),
        ),
      ],
    ),
    // The made-up Sample College's own board.
    post(
      'lf-x1',
      'x1',
      'Rivka Sample',
      BountyKind.item,
      'Lab goggles',
      'One pair for BIO 101 lab, any size.',
      10,
      const Duration(hours: 5),
      category: BountySlug.calculators,
      tenantId: sampleCollegeId,
    ),
    post(
      'lf-x2',
      'x2',
      'Ari Example',
      BountyKind.service,
      'Someone to proofread an essay',
      'Five pages for English composition, due Thursday.',
      20,
      const Duration(days: 1),
      category: BountySlug.tutoring,
      tenantId: sampleCollegeId,
    ),
  ]);
}

/// The demo posts as the bounties' "repository": where the posts come from today. The AWS version replaces it.
@immutable
class DemoBountiesRepository implements BountiesRepository {
  const DemoBountiesRepository({required this.launchedAt});

  final DateTime launchedAt;

  @override
  List<Bounty> all() => demoBounties(launchedAt);
}
