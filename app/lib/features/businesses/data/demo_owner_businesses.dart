// The demo business owner's four services (features/auth/data/people.dart, demoOwner), one in each state a service
// can be in, so the business dashboard shows every state when someone signs in as him from "Try the demo":
//
//   p01  Dorm Room Haircuts            Available: on the Service Hub, with chats and bookmarks
//   p02  Haircuts at Your Door         Not approved, with the reason college staff gave
//   p03  Suit Pressing Before Shabbos  Waiting for review
//   p04  Finals Week Coffee Runs       Unlisted twelve days ago: eighteen of its thirty days are left. The oldest,
//                                      sent about five months ago, so its all-time chart is drawn a week to a bar
//
// Unlike the board's 28 (demo_businesses.dart) these carry dates, measured back from when the app was opened, so
// "unlisted 12 days ago" is true on any day the demo is shown. Everything about them is made up. The chats and the
// notifications about them are made up to match, in features/messages/data/demo_conversations.dart and
// features/notifications/data/demo_notifications.dart; a test checks the three files agree.
import '../../auth/data/people.dart';
import 'business.dart';

/// The four, newest first. [launchedAt] is when the app was opened.
List<Business> demoOwnerBusinesses(DateTime launchedAt) => <Business>[
      Business(
        id: 'p03',
        ownerId: demoOwnerId,
        ownerName: demoOwner.displayName,
        classYear: demoOwner.classYear,
        tenantId: demoOwner.tenantId,
        name: 'Suit Pressing Before Shabbos',
        category: BusinessCategory.tailoring,
        description: 'Drop your suit off on Thursday and pick it up pressed on Friday morning.',
        priceNote: r'$8 a suit, $3 a shirt',
        hours: 'Drop off Thu 7–10 pm',
        area: 'Dorm, 4th floor lounge',
        vouchCount: 0,
        status: BusinessStatus.waiting,
        createdAt: launchedAt.subtract(const Duration(hours: 26)),
      ),
      Business(
        id: 'p02',
        ownerId: demoOwnerId,
        ownerName: demoOwner.displayName,
        classYear: demoOwner.classYear,
        tenantId: demoOwner.tenantId,
        name: 'Haircuts at Your Door',
        category: BusinessCategory.barbers,
        description: 'The same cuts, brought to your dorm room.',
        priceNote: r'$18 a cut',
        hours: 'Sun–Thu 7–10 pm',
        area: 'Any dorm on 150th St',
        vouchCount: 0,
        status: BusinessStatus.notApproved,
        reviewNote: 'You already have a service like this one.',
        createdAt: launchedAt.subtract(const Duration(days: 6)),
      ),
      Business(
        id: 'p01',
        ownerId: demoOwnerId,
        ownerName: demoOwner.displayName,
        classYear: demoOwner.classYear,
        tenantId: demoOwner.tenantId,
        name: 'Dorm Room Haircuts',
        category: BusinessCategory.barbers,
        description: 'Fades, trims and beard line-ups in my dorm room. Message me to pick a time.',
        priceNote: r'$14 a cut, $5 beard line-up',
        hours: 'Sun–Thu 7–10 pm',
        area: 'Dorm, 4th floor',
        vouchCount: 12,
        createdAt: launchedAt.subtract(const Duration(days: 40)),
      ),
      Business(
        id: 'p04',
        ownerId: demoOwnerId,
        ownerName: demoOwner.displayName,
        classYear: demoOwner.classYear,
        tenantId: demoOwner.tenantId,
        name: 'Finals Week Coffee Runs',
        category: BusinessCategory.food,
        description: 'Iced coffee and bagels brought to the library during finals.',
        priceNote: r'$5 a coffee, $7 with a bagel',
        hours: 'Finals week, 8 pm–midnight',
        area: 'Delivers to the library',
        vouchCount: 3,
        status: BusinessStatus.unlisted,
        createdAt: launchedAt.subtract(const Duration(days: 150)),
        unlistedAt: launchedAt.subtract(const Duration(days: 12)),
      ),
    ];
