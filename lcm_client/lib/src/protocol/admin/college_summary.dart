/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:lcm_client/src/protocol/protocol.dart' as _iuvmid2z;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../admin/daily_count.dart' as _ixa3brl2;

abstract class CollegeSummary
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  CollegeSummary._({
    required this.collegeId,
    required this.collegeName,
    required this.students,
    required this.onboarded,
    required this.closedAccounts,
    required this.listingsAvailable,
    required this.listingsUnlisted,
    required this.auctionsOpen,
    required this.conversations,
    required this.messages,
    required this.servicesPending,
    required this.servicesAvailable,
    required this.requestsOpen,
    required this.daily,
  });

  factory CollegeSummary({
    required int collegeId,
    required String collegeName,
    required int students,
    required int onboarded,
    required int closedAccounts,
    required int listingsAvailable,
    required int listingsUnlisted,
    required int auctionsOpen,
    required int conversations,
    required int messages,
    required int servicesPending,
    required int servicesAvailable,
    required int requestsOpen,
    required List<_ixa3brl2.DailyCount> daily,
  }) = _CollegeSummaryImpl;

  factory CollegeSummary.fromJson(Map<String, dynamic> jsonSerialization) {
    return CollegeSummary(
      collegeId: jsonSerialization['collegeId'] as int,
      collegeName: jsonSerialization['collegeName'] as String,
      students: jsonSerialization['students'] as int,
      onboarded: jsonSerialization['onboarded'] as int,
      closedAccounts: jsonSerialization['closedAccounts'] as int,
      listingsAvailable: jsonSerialization['listingsAvailable'] as int,
      listingsUnlisted: jsonSerialization['listingsUnlisted'] as int,
      auctionsOpen: jsonSerialization['auctionsOpen'] as int,
      conversations: jsonSerialization['conversations'] as int,
      messages: jsonSerialization['messages'] as int,
      servicesPending: jsonSerialization['servicesPending'] as int,
      servicesAvailable: jsonSerialization['servicesAvailable'] as int,
      requestsOpen: jsonSerialization['requestsOpen'] as int,
      daily: _iuvmid2z.Protocol().deserialize<List<_ixa3brl2.DailyCount>>(
        jsonSerialization['daily'],
      ),
    );
  }

  int collegeId;

  String collegeName;

  int students;

  int onboarded;

  int closedAccounts;

  int listingsAvailable;

  int listingsUnlisted;

  int auctionsOpen;

  int conversations;

  int messages;

  int servicesPending;

  int servicesAvailable;

  int requestsOpen;

  List<_ixa3brl2.DailyCount> daily;

  /// Returns a shallow copy of this [CollegeSummary]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CollegeSummary copyWith({
    int? collegeId,
    String? collegeName,
    int? students,
    int? onboarded,
    int? closedAccounts,
    int? listingsAvailable,
    int? listingsUnlisted,
    int? auctionsOpen,
    int? conversations,
    int? messages,
    int? servicesPending,
    int? servicesAvailable,
    int? requestsOpen,
    List<_ixa3brl2.DailyCount>? daily,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CollegeSummary',
      'collegeId': collegeId,
      'collegeName': collegeName,
      'students': students,
      'onboarded': onboarded,
      'closedAccounts': closedAccounts,
      'listingsAvailable': listingsAvailable,
      'listingsUnlisted': listingsUnlisted,
      'auctionsOpen': auctionsOpen,
      'conversations': conversations,
      'messages': messages,
      'servicesPending': servicesPending,
      'servicesAvailable': servicesAvailable,
      'requestsOpen': requestsOpen,
      'daily': daily.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CollegeSummary',
      'collegeId': collegeId,
      'collegeName': collegeName,
      'students': students,
      'onboarded': onboarded,
      'closedAccounts': closedAccounts,
      'listingsAvailable': listingsAvailable,
      'listingsUnlisted': listingsUnlisted,
      'auctionsOpen': auctionsOpen,
      'conversations': conversations,
      'messages': messages,
      'servicesPending': servicesPending,
      'servicesAvailable': servicesAvailable,
      'requestsOpen': requestsOpen,
      'daily': daily.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _CollegeSummaryImpl extends CollegeSummary {
  _CollegeSummaryImpl({
    required int collegeId,
    required String collegeName,
    required int students,
    required int onboarded,
    required int closedAccounts,
    required int listingsAvailable,
    required int listingsUnlisted,
    required int auctionsOpen,
    required int conversations,
    required int messages,
    required int servicesPending,
    required int servicesAvailable,
    required int requestsOpen,
    required List<_ixa3brl2.DailyCount> daily,
  }) : super._(
         collegeId: collegeId,
         collegeName: collegeName,
         students: students,
         onboarded: onboarded,
         closedAccounts: closedAccounts,
         listingsAvailable: listingsAvailable,
         listingsUnlisted: listingsUnlisted,
         auctionsOpen: auctionsOpen,
         conversations: conversations,
         messages: messages,
         servicesPending: servicesPending,
         servicesAvailable: servicesAvailable,
         requestsOpen: requestsOpen,
         daily: daily,
       );

  /// Returns a shallow copy of this [CollegeSummary]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CollegeSummary copyWith({
    int? collegeId,
    String? collegeName,
    int? students,
    int? onboarded,
    int? closedAccounts,
    int? listingsAvailable,
    int? listingsUnlisted,
    int? auctionsOpen,
    int? conversations,
    int? messages,
    int? servicesPending,
    int? servicesAvailable,
    int? requestsOpen,
    List<_ixa3brl2.DailyCount>? daily,
  }) {
    return CollegeSummary(
      collegeId: collegeId ?? this.collegeId,
      collegeName: collegeName ?? this.collegeName,
      students: students ?? this.students,
      onboarded: onboarded ?? this.onboarded,
      closedAccounts: closedAccounts ?? this.closedAccounts,
      listingsAvailable: listingsAvailable ?? this.listingsAvailable,
      listingsUnlisted: listingsUnlisted ?? this.listingsUnlisted,
      auctionsOpen: auctionsOpen ?? this.auctionsOpen,
      conversations: conversations ?? this.conversations,
      messages: messages ?? this.messages,
      servicesPending: servicesPending ?? this.servicesPending,
      servicesAvailable: servicesAvailable ?? this.servicesAvailable,
      requestsOpen: requestsOpen ?? this.requestsOpen,
      daily: daily ?? this.daily.map((e0) => e0.copyWith()).toList(),
    );
  }
}
