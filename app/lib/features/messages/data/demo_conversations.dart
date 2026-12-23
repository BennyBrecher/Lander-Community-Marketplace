// The made-up conversations the DEMO build starts with: students writing to the demo business owner
// (features/auth/data/people.dart, demoOwner) about his services, so his Chat Archives and his business dashboard
// have something in them the moment someone signs in as him from "Try the demo".
//
// Only HIS copies are made. The students who wrote are simulated (nobody signs in as them); if he answers one, their
// copy is made then, exactly as for any other message.
//
// The messages feature imports neither listings nor businesses (AGENTS.md rule 7), so each conversation names its
// service with plain values: the service's id, its name and its page's address, typed here to match
// features/businesses/data/demo_owner_businesses.dart. A test checks the two files agree.
import '../../../core/router/route_paths.dart';
import '../../auth/data/demo_sales.dart';
import '../../auth/data/people.dart';
import 'chat_message.dart';
import 'conversation.dart';

/// One made-up message: who wrote it ("them" is the other student, "me" the owner), how long before the app was
/// opened, and its words.
typedef _Line = ({bool fromThem, Duration ago, String text});

/// One made-up conversation about the demo owner's service [serviceId].
typedef _Seed = ({String id, String peerId, String serviceId, String serviceName, List<_Line> lines});

const List<_Seed> _seeds = <_Seed>[
  (
    id: 'chat-demo-1',
    peerId: 's2',
    serviceId: 'p01',
    serviceName: 'Dorm Room Haircuts',
    lines: <_Line>[
      (fromThem: true, ago: Duration(days: 9, hours: 2), text: 'Do you have a slot on Thursday night?'),
      (fromThem: false, ago: Duration(days: 9, hours: 1), text: 'Yes, 8:30 works. 4th floor.'),
    ],
  ),
  (
    id: 'chat-demo-2',
    peerId: 's4',
    serviceId: 'p01',
    serviceName: 'Dorm Room Haircuts',
    lines: <_Line>[
      (fromThem: true, ago: Duration(days: 5, hours: 3), text: 'How long does a fade take?'),
      (fromThem: false, ago: Duration(days: 5, hours: 2), text: 'About 25 minutes.'),
    ],
  ),
  (
    id: 'chat-demo-3',
    peerId: 's9',
    serviceId: 'p01',
    serviceName: 'Dorm Room Haircuts',
    lines: <_Line>[
      (
        fromThem: true,
        ago: Duration(days: 2, hours: 4),
        text: 'Do you cut for younger brothers too? Mine is visiting.',
      ),
      (fromThem: false, ago: Duration(days: 2, hours: 3), text: 'Sure, same price.'),
      (fromThem: true, ago: Duration(hours: 26), text: 'Thanks. Is Wednesday at 8 open?'),
    ],
  ),
  (
    id: 'chat-demo-4',
    peerId: 's7',
    serviceId: 'p01',
    serviceName: 'Dorm Room Haircuts',
    lines: <_Line>[
      (fromThem: true, ago: Duration(hours: 3), text: 'Can you fit in a beard line-up tonight?'),
    ],
  ),
  (
    id: 'chat-demo-5',
    peerId: 's11',
    serviceId: 'p04',
    serviceName: 'Finals Week Coffee Runs',
    lines: <_Line>[
      (fromThem: true, ago: Duration(days: 20, hours: 5), text: 'Two iced coffees to the library, second floor?'),
      (fromThem: false, ago: Duration(days: 20, hours: 4, minutes: 56), text: 'On my way.'),
    ],
  ),
];

/// One made-up conversation in which the demo owner is the CUSTOMER: he wrote to another student about their service,
/// and they answered, two days before the app was opened. So he may rate that service, and he was asked to a day
/// after the chat began (features/businesses/data/demo_service_ratings.dart; rules approved 2026-12-14).
const String demoCustomerChatId = 'chat-demo-6';
const String demoCustomerServiceId = 'b01';
const String demoCustomerServiceName = 'Fade Street';
const String demoCustomerServiceOwnerId = 'owner-b01';

const List<_Line> _customerLines = <_Line>[
  (fromThem: false, ago: Duration(days: 2, hours: 6), text: 'Hi, any room for a fade tomorrow night?'),
  (fromThem: true, ago: Duration(days: 2, hours: 5), text: 'Yes, 9 pm in the dorm basement.'),
  (fromThem: false, ago: Duration(days: 2, hours: 5, minutes: -10), text: 'Great, see you then.'),
];

/// The demo owner's copy of the conversation in which he is the customer, dated back from [launchedAt]. Its newest
/// message is his own, so nothing in it is unread.
List<Conversation> demoCustomerConversations(DateTime launchedAt) => <Conversation>[
      Conversation(
        id: demoCustomerChatId,
        ownerId: demoOwnerId,
        peerId: demoCustomerServiceOwnerId,
        peerName: demoPersonById(demoCustomerServiceOwnerId)!.displayName,
        subject: ChatSubject(
          kind: ChatSubjectKind.service,
          id: demoCustomerServiceId,
          title: demoCustomerServiceName,
          route: RoutePaths.service(demoCustomerServiceId),
          ownerId: demoCustomerServiceOwnerId,
        ),
        startedAt: launchedAt.subtract(_customerLines.first.ago),
        messages: <ChatMessage>[
          for (int i = 0; i < _customerLines.length; i++)
            ChatMessage(
              id: '$demoCustomerChatId-m${i + 1}',
              senderId: _customerLines[i].fromThem ? demoCustomerServiceOwnerId : demoOwnerId,
              text: _customerLines[i].text,
              at: launchedAt.subtract(_customerLines[i].ago),
            ),
        ],
      ),
    ];

/// The demo owner's copies of the made-up conversations, dated back from [launchedAt] (when the app was opened). A
/// conversation whose newest message is the other student's counts that message as unread.
List<Conversation> demoConversations(DateTime launchedAt) => <Conversation>[
      for (final _Seed seed in _seeds)
        Conversation(
          id: seed.id,
          ownerId: demoOwnerId,
          peerId: seed.peerId,
          peerName: demoPersonById(seed.peerId)!.displayName,
          subject: ChatSubject(
            kind: ChatSubjectKind.service,
            id: seed.serviceId,
            title: seed.serviceName,
            route: RoutePaths.service(seed.serviceId),
            // Says whose service it is, so a simulated student answers as the customer (demo_peers.dart).
            ownerId: demoOwnerId,
          ),
          startedAt: launchedAt.subtract(seed.lines.first.ago),
          messages: <ChatMessage>[
            for (int i = 0; i < seed.lines.length; i++)
              ChatMessage(
                id: '${seed.id}-m${i + 1}',
                senderId: seed.lines[i].fromThem ? seed.peerId : demoOwnerId,
                text: seed.lines[i].text,
                at: launchedAt.subtract(seed.lines[i].ago),
              ),
          ],
          unread: seed.lines.last.fromThem ? 1 : 0,
        ),
    ];

/// One made-up chat of the demo student's about a listing, for the practice sales (features/auth/data/demo_sales.dart):
/// its id, the other student, the listing's id and title, and its lines ("them" is the other student).
typedef _SaleSeed = ({String id, String peerId, String listingId, String title, List<_Line> lines});

final List<_SaleSeed> _saleSeeds = <_SaleSeed>[
  // He asked Chaim about the fridge and bought it; Chaim then took it down and named him as the buyer.
  (
    id: demoBoughtChatId,
    peerId: demoBoughtSellerId,
    listingId: demoBoughtListingId,
    title: demoBoughtListingTitle,
    lines: <_Line>[
      (
        fromThem: false,
        ago: Duration(days: 3, hours: 4),
        text: 'Is the fridge still available? I can pick it up today.',
      ),
      (fromThem: true, ago: Duration(days: 3, hours: 3), text: 'Yes. Come by the dorm lobby at 6.'),
      (fromThem: false, ago: Duration(days: 3, hours: 2), text: 'Great, see you there.'),
    ],
  ),
  // Shmuel asked about his jacket and bought it; he took it down and named Shmuel, who rated him.
  (
    id: demoRatedSaleChatId,
    peerId: demoRatedSaleBuyerId,
    listingId: demoRatedSaleListingId,
    title: demoRatedSaleListingTitle,
    lines: <_Line>[
      (fromThem: true, ago: Duration(days: 21, hours: 5), text: 'Would the rain jacket fit someone six foot?'),
      (fromThem: false, ago: Duration(days: 21, hours: 4), text: 'It runs a little long, so probably yes.'),
      (fromThem: true, ago: Duration(days: 21, hours: 3), text: 'I will take it. Lobby after Maariv?'),
    ],
  ),
  // Two students asked about his bookshelf, and he answered both.
  (
    id: demoShelfChatIds[0],
    peerId: demoShelfAskerIds[0],
    listingId: demoShelfListingId,
    title: demoShelfListingTitle,
    lines: <_Line>[
      (fromThem: true, ago: Duration(days: 4, hours: 6), text: 'How wide is the bookshelf?'),
      (fromThem: false, ago: Duration(days: 4, hours: 5), text: 'About 24 inches.'),
    ],
  ),
  (
    id: demoShelfChatIds[1],
    peerId: demoShelfAskerIds[1],
    listingId: demoShelfListingId,
    title: demoShelfListingTitle,
    lines: <_Line>[
      (fromThem: true, ago: Duration(days: 1, hours: 8), text: 'Could you hold the bookshelf until Sunday?'),
      (fromThem: false, ago: Duration(days: 1, hours: 7), text: 'Sure, until Sunday evening.'),
    ],
  ),
];

/// The demo student's copies of his practice chats about listings, dated back from [launchedAt]. Each subject names
/// its listing with plain values (the messages feature imports no listing), and its newest line is read.
List<Conversation> demoSaleConversations(DateTime launchedAt) => <Conversation>[
      _shelfRequestChat(launchedAt),
      _lampRequestChat(launchedAt),
      for (final _SaleSeed seed in _saleSeeds)
        Conversation(
          id: seed.id,
          ownerId: demoStudentId,
          peerId: seed.peerId,
          peerName: demoPersonById(seed.peerId)!.displayName,
          subject: ChatSubject(
            kind: ChatSubjectKind.item,
            id: seed.listingId,
            title: seed.title,
            route: RoutePaths.listing(seed.listingId),
          ),
          startedAt: launchedAt.subtract(seed.lines.first.ago),
          messages: <ChatMessage>[
            for (int i = 0; i < seed.lines.length; i++)
              ChatMessage(
                id: '${seed.id}-m${i + 1}',
                senderId: seed.lines[i].fromThem ? seed.peerId : demoStudentId,
                text: seed.lines[i].text,
                at: launchedAt.subtract(seed.lines[i].ago),
              ),
          ],
        ),
    ];

/// The demo student's chat with Eitan Roth through the demo student's own Looking For request for a desk lamp: Eitan
/// wrote first, from the request, and sold him his lamp. Eitan then named him as the buyer (demo_sales.dart), so this
/// chat offers "rate the seller" although it is about the request, not the listing.
Conversation _lampRequestChat(DateTime launchedAt) {
  const List<_Line> lines = <_Line>[
    (
      fromThem: true,
      ago: Duration(days: 1, hours: 9),
      text: 'I saw your request. I have an LED desk lamp, 12 dollars.',
    ),
    (fromThem: false, ago: Duration(days: 1, hours: 8), text: 'Perfect. Can I get it tonight?'),
    (fromThem: true, ago: Duration(days: 1, hours: 7), text: 'Sure, Lander lobby at 9.'),
  ];
  return Conversation(
    id: demoRequestBuyChatId,
    ownerId: demoStudentId,
    peerId: demoRequestBuySellerId,
    peerName: demoPersonById(demoRequestBuySellerId)!.displayName,
    subject: ChatSubject(
      kind: ChatSubjectKind.lookingFor,
      id: demoRequestBuyRequestId,
      title: demoRequestBuyRequestTitle,
      route: RoutePaths.bounty(demoRequestBuyRequestId),
      ownerId: demoStudentId,
    ),
    startedAt: launchedAt.subtract(lines.first.ago),
    messages: <ChatMessage>[
      for (int i = 0; i < lines.length; i++)
        ChatMessage(
          id: '$demoRequestBuyChatId-m${i + 1}',
          senderId: lines[i].fromThem ? demoRequestBuySellerId : demoStudentId,
          text: lines[i].text,
          at: launchedAt.subtract(lines[i].ago),
        ),
    ],
  );
}

/// The demo student's chat with Avi Lerner through Avi's Looking For request for a white bookshelf: the demo student
/// wrote first, from the request (his bookshelf answers it), and Avi wrote back. The chat belongs to the request, not
/// to the listing, and it still puts Avi among the buyers the demo student may name for the bookshelf.
Conversation _shelfRequestChat(DateTime launchedAt) {
  const List<_Line> lines = <_Line>[
    (
      fromThem: false,
      ago: demoShelfRequestAnsweredAgo,
      text: 'I saw your request. My bookshelf is white, three shelves, 36 inches tall.',
    ),
    (fromThem: true, ago: Duration(days: 2, hours: 1), text: 'That sounds right. Can I see it tomorrow after lunch?'),
    (fromThem: false, ago: Duration(days: 2), text: 'Sure, in the dorm lobby.'),
  ];
  return Conversation(
    id: demoShelfRequestChatId,
    ownerId: demoStudentId,
    peerId: demoShelfRequesterId,
    peerName: demoPersonById(demoShelfRequesterId)!.displayName,
    subject: ChatSubject(
      kind: ChatSubjectKind.lookingFor,
      id: demoShelfRequestId,
      title: demoShelfRequestTitle,
      route: RoutePaths.bounty(demoShelfRequestId),
      ownerId: demoShelfRequesterId,
    ),
    startedAt: launchedAt.subtract(lines.first.ago),
    messages: <ChatMessage>[
      for (int i = 0; i < lines.length; i++)
        ChatMessage(
          id: '$demoShelfRequestChatId-m${i + 1}',
          senderId: lines[i].fromThem ? demoShelfRequesterId : demoStudentId,
          text: lines[i].text,
          at: launchedAt.subtract(lines[i].ago),
        ),
    ],
  );
}
