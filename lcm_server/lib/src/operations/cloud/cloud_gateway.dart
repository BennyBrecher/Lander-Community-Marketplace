// The Operations module's one door to AWS (SDD 6.5, External interfaces).
//
// CloudGateway is an interface: the list of things LCM asks AWS, with nothing about how. AwsCloudGateway is
// the real one, built on the aws_client package. The tests hand in a fake, so every rule around these calls
// (who may stop the database, what a stopped database answers) is tested without an AWS account.
//
// What each call needs in the machine role's permission policy is written beside it; the full policy is in
// docs/ops/aws-setup.md.
import 'package:aws_client/cloud_watch_2010_08_01.dart' as cw;
import 'package:aws_client/cost_explorer_2017_10_25.dart' as ce;
import 'package:aws_client/rds_2014_10_31.dart' as rds;
import 'package:aws_client/s3_2006_03_01.dart' as s3;
import 'package:aws_client/ses_v2_2019_09_27.dart' as ses;
import 'package:aws_client/sqs_2012_11_05.dart' as sqs;

import '../../generated/protocol.dart';
import '../../shared/lcm_env.dart';
import 'instance_role_credentials.dart';
import 'rds_request.dart';

/// One queue as [CloudGateway.queueReading] reads it.
typedef QueueReading = ({
  int waiting,
  int inFlight,
  int delayed,
  int? oldestAgeSeconds,
});

abstract interface class CloudGateway {
  /// Sends one built request to the RDS management API and answers with the database server as AWS
  /// describes it afterwards. Permissions: rds:DescribeDBInstances, rds:StartDBInstance, rds:StopDBInstance,
  /// rds:CreateDBSnapshot, each on the one database server (and its snapshots).
  Future<DatabasePower> sendToRds(RdsRequest request);

  /// Free disk space and open connections of the database server, from CloudWatch. Either may be null when
  /// CloudWatch has no recent reading (a stopped server reports nothing). Permission:
  /// cloudwatch:GetMetricStatistics.
  Future<({int? freeStorageBytes, int? connections})> databaseReadings(
    String instanceId,
  );

  /// SES for this region: sandbox or production, the quota, the reputation rates, the known addresses.
  /// Permissions: ses:GetAccount, ses:ListEmailIdentities, cloudwatch:GetMetricStatistics.
  Future<EmailServiceStatus> emailStatus();

  /// Asks SES to email [address] a confirmation link. Once its owner clicks it, sandbox mail can reach that
  /// address. Permission: ses:CreateEmailIdentity.
  Future<void> addEmailIdentity(String address);

  /// The EC2 machine's status check, CPU credits and CPU use. Permission: cloudwatch:GetMetricStatistics.
  Future<MachineHealth> machineHealth();

  /// Every CloudWatch alarm of the account in this region. Permission: cloudwatch:DescribeAlarms.
  Future<List<CloudAlarm>> alarms();

  /// How many objects the photo bucket holds and their total size. Permission: s3:ListBucket (the machine
  /// role has had it since the bucket was made).
  Future<PhotoStorage> photoStorage(String bucket);

  /// One SQS queue at [queueUrl]: jobs waiting, jobs being worked on, delayed jobs, and the age in seconds of
  /// the oldest waiting job from CloudWatch (null when CloudWatch has no recent reading: an idle queue reports
  /// nothing). Permissions: sqs:GetQueueAttributes on the queue, cloudwatch:GetMetricStatistics.
  Future<QueueReading> queueReading(String queueUrl);

  /// This calendar month's charges so far, in US dollars, as a decimal number in text. AWS bills one cent
  /// for every call of this one. Permission: ce:GetCostAndUsage.
  Future<String> monthToDateCost();
}

/// The real gateway. One instance lives as long as the server; its AWS clients are made on first use.
class AwsCloudGateway implements CloudGateway {
  AwsCloudGateway(this.settings, {InstanceRoleCredentials? credentials})
    : _credentials = credentials ?? InstanceRoleCredentials();

  final CloudSettings settings;
  final InstanceRoleCredentials _credentials;

  late final rds.Rds _rds = rds.Rds(
    region: settings.region,
    credentialsProvider: _credentials.provide,
  );
  late final cw.CloudWatch _cloudWatch = cw.CloudWatch(
    region: settings.region,
    credentialsProvider: _credentials.provide,
  );
  late final ses.SesV2 _ses = ses.SesV2(
    region: settings.region,
    credentialsProvider: _credentials.provide,
  );
  late final s3.S3 _s3 = s3.S3(
    region: settings.region,
    credentialsProvider: _credentials.provide,
  );
  late final sqs.Sqs _sqs = sqs.Sqs(
    region: settings.region,
    credentialsProvider: _credentials.provide,
  );
  // Cost Explorer is one of AWS's few services with a single address for the whole world, in us-east-1.
  late final ce.CostExplorer _costs = ce.CostExplorer(
    region: 'us-east-1',
    credentialsProvider: _credentials.provide,
  );

  @override
  Future<DatabasePower> sendToRds(RdsRequest request) async {
    final rds.DBInstance? instance;
    switch (request.action) {
      case RdsAction.describe:
        final reply = await _rds.describeDBInstances(
          dBInstanceIdentifier: request.instanceId,
        );
        instance = reply.dBInstances?.firstOrNull;
      case RdsAction.start:
        final reply = await _rds.startDBInstance(
          dBInstanceIdentifier: request.instanceId,
        );
        instance = reply.dBInstance;
      case RdsAction.stop:
        final reply = await _rds.stopDBInstance(
          dBInstanceIdentifier: request.instanceId,
          dBSnapshotIdentifier: request.snapshotId,
        );
        instance = reply.dBInstance;
      case RdsAction.snapshot:
        await _rds.createDBSnapshot(
          dBInstanceIdentifier: request.instanceId,
          dBSnapshotIdentifier: request.snapshotId!,
        );
        final reply = await _rds.describeDBInstances(
          dBInstanceIdentifier: request.instanceId,
        );
        instance = reply.dBInstances?.firstOrNull;
    }
    if (instance == null) {
      throw StateError('AWS answered without the database server.');
    }
    return DatabasePower(
      instanceId: instance.dBInstanceIdentifier ?? request.instanceId,
      status: instance.dBInstanceStatus ?? 'unknown',
      engineVersion: instance.engineVersion,
      instanceClass: instance.dBInstanceClass,
      allocatedGb: instance.allocatedStorage,
      latestRestorableTime: instance.latestRestorableTime,
      backupRetentionDays: instance.backupRetentionPeriod,
      deletionProtection: instance.deletionProtection,
    );
  }

  @override
  Future<({int? freeStorageBytes, int? connections})> databaseReadings(
    String instanceId,
  ) async {
    final dimension = cw.Dimension(
      name: 'DBInstanceIdentifier',
      value: instanceId,
    );
    final (free, connections) = await (
      _latest('AWS/RDS', 'FreeStorageSpace', [dimension]),
      _latest('AWS/RDS', 'DatabaseConnections', [dimension]),
    ).wait;
    return (
      freeStorageBytes: free?.round(),
      connections: connections?.round(),
    );
  }

  @override
  Future<EmailServiceStatus> emailStatus() async {
    final (account, identities, bounce, complaint) = await (
      _ses.getAccount(),
      _ses.listEmailIdentities(pageSize: 100),
      // SES publishes its two reputation rates as account-wide CloudWatch figures with no dimension.
      _latest('AWS/SES', 'Reputation.BounceRate', const [], hours: 24),
      _latest('AWS/SES', 'Reputation.ComplaintRate', const [], hours: 24),
    ).wait;
    final quota = account.sendQuota;
    return EmailServiceStatus(
      productionAccess: account.productionAccessEnabled ?? false,
      sendingEnabled: account.sendingEnabled ?? false,
      max24HourSend: quota?.max24HourSend ?? 0,
      sentLast24Hours: quota?.sentLast24Hours ?? 0,
      maxSendRate: quota?.maxSendRate ?? 0,
      bounceRate: bounce,
      complaintRate: complaint,
      identities: [
        for (final identity in identities.emailIdentities ?? const [])
          if (identity.identityName != null)
            EmailIdentityRow(
              name: identity.identityName!,
              kind: identity.identityType == ses.IdentityType.domain
                  ? 'domain'
                  : 'email',
              verified:
                  identity.verificationStatus == ses.VerificationStatus.success,
            ),
      ],
    );
  }

  @override
  Future<void> addEmailIdentity(String address) =>
      _ses.createEmailIdentity(emailIdentity: address);

  @override
  Future<MachineHealth> machineHealth() async {
    final instanceId = await _credentials.instanceId();
    if (instanceId == null) {
      // Not running on EC2: there is no machine to describe.
      return MachineHealth();
    }
    final dimension = [cw.Dimension(name: 'InstanceId', value: instanceId)];
    final (failed, credits, cpu) = await (
      _latest('AWS/EC2', 'StatusCheckFailed', dimension, maximum: true),
      _latest('AWS/EC2', 'CPUCreditBalance', dimension),
      _latest('AWS/EC2', 'CPUUtilization', dimension),
    ).wait;
    return MachineHealth(
      instanceId: instanceId,
      statusCheckFailed: failed == null ? null : failed > 0,
      cpuCreditBalance: credits,
      cpuPercent: cpu,
    );
  }

  @override
  Future<List<CloudAlarm>> alarms() async {
    final reply = await _cloudWatch.describeAlarms(maxRecords: 100);
    return [
      for (final alarm in reply.metricAlarms ?? const <cw.MetricAlarm>[])
        if (alarm.alarmName != null)
          CloudAlarm(
            name: alarm.alarmName!,
            state: alarm.stateValue?.value ?? 'UNKNOWN',
            reason: alarm.stateReason,
          ),
    ];
  }

  @override
  Future<PhotoStorage> photoStorage(String bucket) async {
    // Three pages of a thousand: enough to show growth, and never a long wait on a full bucket.
    const pages = 3;
    var objects = 0;
    var bytes = 0;
    String? next;
    var truncated = false;
    for (var page = 0; page < pages; page++) {
      final reply = await _s3.listObjectsV2(
        bucket: bucket,
        continuationToken: next,
      );
      for (final object in reply.contents ?? const <s3.Object>[]) {
        objects++;
        bytes += object.size ?? 0;
      }
      next = reply.nextContinuationToken;
      truncated = reply.isTruncated ?? false;
      if (!truncated || next == null) break;
    }
    return PhotoStorage(
      bucket: bucket,
      objects: objects,
      bytes: bytes,
      truncated: truncated,
    );
  }

  @override
  Future<QueueReading> queueReading(String queueUrl) async {
    // CloudWatch names a queue by its name, the last part of its address.
    final name = Uri.parse(queueUrl).pathSegments.lastWhere(
      (part) => part.isNotEmpty,
      orElse: () => queueUrl,
    );
    final (reply, oldest) = await (
      _sqs.getQueueAttributes(
        queueUrl: queueUrl,
        attributeNames: const [
          sqs.QueueAttributeName.approximateNumberOfMessages,
          sqs.QueueAttributeName.approximateNumberOfMessagesNotVisible,
          sqs.QueueAttributeName.approximateNumberOfMessagesDelayed,
        ],
      ),
      _latest(
        'AWS/SQS',
        'ApproximateAgeOfOldestMessage',
        [cw.Dimension(name: 'QueueName', value: name)],
        maximum: true,
      ),
    ).wait;
    final attributes = reply.attributes ?? const {};
    int count(sqs.QueueAttributeName attribute) =>
        int.tryParse(attributes[attribute] ?? '') ?? 0;
    return (
      waiting: count(sqs.QueueAttributeName.approximateNumberOfMessages),
      inFlight: count(
        sqs.QueueAttributeName.approximateNumberOfMessagesNotVisible,
      ),
      delayed: count(sqs.QueueAttributeName.approximateNumberOfMessagesDelayed),
      oldestAgeSeconds: oldest?.round(),
    );
  }

  @override
  Future<String> monthToDateCost() async {
    final now = DateTime.now().toUtc();
    final first = DateTime.utc(now.year, now.month, 1);
    // The end day is not included, so "tomorrow" covers today. On the 1st the window is that one day.
    final end = DateTime.utc(now.year, now.month, now.day + 1);
    final reply = await _costs.getCostAndUsage(
      granularity: ce.Granularity.monthly,
      metrics: const ['UnblendedCost'],
      timePeriod: ce.DateInterval(start: _day(first), end: _day(end)),
    );
    var total = 0.0;
    for (final period in reply.resultsByTime ?? const <ce.ResultByTime>[]) {
      total +=
          double.tryParse(period.total?['UnblendedCost']?.amount ?? '') ?? 0;
    }
    return total.toStringAsFixed(2);
  }

  static String _day(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  /// The newest value of one CloudWatch figure over the last [hours], or null when there is none.
  /// GetMetricStatistics is used, not GetMetricData, because only the former is inside CloudWatch's free
  /// allowance of a million requests a month.
  Future<double?> _latest(
    String namespace,
    String metric,
    List<cw.Dimension> dimensions, {
    int hours = 1,
    bool maximum = false,
  }) async {
    final end = DateTime.now().toUtc();
    final reply = await _cloudWatch.getMetricStatistics(
      namespace: namespace,
      metricName: metric,
      dimensions: dimensions,
      startTime: end.subtract(Duration(hours: hours)),
      endTime: end,
      period: 300,
      statistics: [maximum ? cw.Statistic.maximum : cw.Statistic.average],
    );
    final points = [...?reply.datapoints]
      ..removeWhere((point) => point.timestamp == null)
      ..sort((a, b) => a.timestamp!.compareTo(b.timestamp!));
    if (points.isEmpty) return null;
    return maximum ? points.last.maximum : points.last.average;
  }
}
