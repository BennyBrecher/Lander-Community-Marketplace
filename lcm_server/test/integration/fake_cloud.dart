// Stand-ins for AWS in the tests. FakeCloud answers the gateway's questions from fields a test sets and keeps a
// note of every RDS request it was sent; FakeMailer keeps every email instead of sending it.
import 'dart:async';

import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/operations/cloud/cloud_gateway.dart';
import 'package:lcm_server/src/operations/cloud/developer_mailer.dart';
import 'package:lcm_server/src/operations/cloud/rds_request.dart';

class FakeCloud implements CloudGateway {
  /// The database server's status word, as AWS would report it.
  String status = 'available';

  /// Every RDS request received, in order.
  final List<RdsRequest> sent = [];
  final List<String> addedAddresses = [];
  int emailReads = 0;
  int costReads = 0;

  /// Set to make one part fail, to check the others still answer.
  Object? emailFailure;
  Object? rdsFailure;

  @override
  Future<DatabasePower> sendToRds(RdsRequest request) async {
    if (rdsFailure != null) throw rdsFailure!;
    sent.add(request);
    switch (request.action) {
      case RdsAction.start:
        status = 'starting';
      case RdsAction.stop:
        status = 'stopping';
      case RdsAction.describe:
      case RdsAction.snapshot:
        break;
    }
    return DatabasePower(
      instanceId: request.instanceId,
      status: status,
      engineVersion: '18.3',
      instanceClass: 'db.t4g.micro',
      allocatedGb: 20,
      backupRetentionDays: 7,
      deletionProtection: true,
    );
  }

  @override
  Future<({int? connections, int? freeStorageBytes})> databaseReadings(
    String instanceId,
  ) async => (connections: 12, freeStorageBytes: 18 * 1024 * 1024 * 1024);

  @override
  Future<EmailServiceStatus> emailStatus() async {
    emailReads++;
    if (emailFailure != null) throw emailFailure!;
    return EmailServiceStatus(
      productionAccess: false,
      sendingEnabled: true,
      max24HourSend: 200,
      sentLast24Hours: 3,
      maxSendRate: 1,
      identities: [
        EmailIdentityRow(
          name: 'lcmarketplace.com',
          kind: 'domain',
          verified: true,
        ),
      ],
    );
  }

  @override
  Future<void> addEmailIdentity(String address) async =>
      addedAddresses.add(address);

  @override
  Future<MachineHealth> machineHealth() async => MachineHealth(
    instanceId: 'i-0123456789abcdef0',
    statusCheckFailed: false,
    cpuCreditBalance: 140,
    cpuPercent: 3.5,
  );

  @override
  Future<List<CloudAlarm>> alarms() async => [
    CloudAlarm(name: 'lcm-rds-storage-low', state: 'OK'),
  ];

  @override
  Future<PhotoStorage> photoStorage(String bucket) async =>
      PhotoStorage(bucket: bucket, objects: 0, bytes: 0, truncated: false);

  /// The queue addresses asked about, in order.
  final List<String> queueReads = [];

  /// What each queue address answers; an address not listed answers zeros and no age.
  final Map<String, QueueReading> queues = {};

  /// Set to make the reading of one queue address fail.
  final Map<String, Object> queueFailures = {};

  @override
  Future<QueueReading> queueReading(String queueUrl) async {
    queueReads.add(queueUrl);
    final failure = queueFailures[queueUrl];
    if (failure != null) throw failure;
    return queues[queueUrl] ??
        (waiting: 0, inFlight: 0, delayed: 0, oldestAgeSeconds: null);
  }

  @override
  Future<String> monthToDateCost() async {
    costReads++;
    return '3.41';
  }
}

/// One email the fake was asked to send.
typedef SentEmail = ({List<String> to, String subject, String body});

class FakeMailer implements DeveloperMailer {
  /// Every email sent, in order.
  final List<SentEmail> sent = [];

  /// Set to make every send fail with this error, as SES would.
  Object? failure;

  /// Set to hold every send until the test completes it, to show the action did not wait.
  Completer<void>? hold;

  @override
  bool get configured => true;

  @override
  Future<void> send({
    required List<String> to,
    required String subject,
    required String body,
  }) async {
    await hold?.future;
    if (failure != null) throw failure!;
    sent.add((to: to, subject: subject, body: body));
  }
}
