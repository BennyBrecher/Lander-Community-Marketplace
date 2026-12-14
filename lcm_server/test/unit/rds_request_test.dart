// The RDS request builder (course constraint C2): a request is assembled step by step, checked as a whole
// when it is built, and cannot be made any other way.
import 'package:lcm_server/src/operations/cloud/rds_request.dart';
import 'package:test/test.dart';

void main() {
  group('Given the builder and a database server name', () {
    test('when describe is built then the request names AWS\'s action', () {
      final request = RdsRequestBuilder()
          .onInstance('lcm-prod')
          .describe()
          .build();
      expect(request.action, RdsAction.describe);
      expect(request.instanceId, 'lcm-prod');
      expect(request.snapshotId, isNull);
      expect(request.awsActionName, 'DescribeDBInstances');
    });

    test('when the steps come in another order then the request is the '
        'same', () {
      final request = RdsRequestBuilder().stop().onInstance('lcm-prod').build();
      expect(request.action, RdsAction.stop);
      expect(request.awsActionName, 'StopDBInstance');
    });

    test('when a stop saves a snapshot first then the name travels with '
        'it', () {
      final request = RdsRequestBuilder()
          .onInstance('lcm-prod')
          .stop()
          .savingSnapshot('lcm-prod-before-stop-20261202')
          .build();
      expect(request.snapshotId, 'lcm-prod-before-stop-20261202');
    });

    test('when start and snapshot are built then each names its own '
        'action', () {
      expect(
        RdsRequestBuilder()
            .onInstance('lcm-prod')
            .start()
            .build()
            .awsActionName,
        'StartDBInstance',
      );
      expect(
        RdsRequestBuilder()
            .onInstance('lcm-prod')
            .snapshot()
            .savingSnapshot('lcm-prod-manual-1')
            .build()
            .awsActionName,
        'CreateDBSnapshot',
      );
    });
  });

  group('Given parts that do not fit together', () {
    Matcher refusedWith(String words) => throwsA(
      isA<RdsRequestError>().having(
        (e) => e.message,
        'message',
        contains(words),
      ),
    );

    test('when no action was chosen then build refuses', () {
      expect(
        () => RdsRequestBuilder().onInstance('lcm-prod').build(),
        refusedWith('No action'),
      );
    });

    test('when no server was named then build refuses', () {
      expect(
        () => RdsRequestBuilder().stop().build(),
        refusedWith('No database server'),
      );
    });

    test('when two different actions are chosen then the second is '
        'refused at once', () {
      expect(
        () => RdsRequestBuilder().onInstance('lcm-prod').stop().start(),
        refusedWith('one request does one thing'),
      );
    });

    test('when a snapshot request has no snapshot name then build '
        'refuses', () {
      expect(
        () => RdsRequestBuilder().onInstance('lcm-prod').snapshot().build(),
        refusedWith('needs a snapshot name'),
      );
    });

    test('when a describe or start request carries a snapshot name then '
        'build refuses', () {
      for (final builder in [
        RdsRequestBuilder().onInstance('lcm-prod').describe(),
        RdsRequestBuilder().onInstance('lcm-prod').start(),
      ]) {
        expect(
          () => builder.savingSnapshot('copy-1').build(),
          refusedWith('makes no snapshot'),
        );
      }
    });

    test('when a name breaks AWS\'s naming rule then build says which '
        'rule', () {
      for (final bad in [
        '1prod',
        'lcm_prod',
        'lcm prod',
        'lcm-',
        'lcm--prod',
      ]) {
        expect(
          () => RdsRequestBuilder().onInstance(bad).describe().build(),
          throwsA(isA<RdsRequestError>()),
          reason: bad,
        );
      }
      expect(
        () => RdsRequestBuilder().onInstance('a' * 64).describe().build(),
        refusedWith('longer than 63'),
      );
    });

    test('when a snapshot name begins with rds: then build refuses, '
        'because AWS keeps that for its automatic snapshots', () {
      expect(
        () => RdsRequestBuilder()
            .onInstance('lcm-prod')
            .snapshot()
            .savingSnapshot('rds:lcm-prod-2026')
            .build(),
        throwsA(isA<RdsRequestError>()),
      );
    });
  });
}
