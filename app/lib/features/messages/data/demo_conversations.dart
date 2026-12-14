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
