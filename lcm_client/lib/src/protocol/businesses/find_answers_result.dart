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
import '../businesses/answer_entry.dart' as _ifxiqzu0;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class FindAnswersResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FindAnswersResult._({
    required this.outcome,
    required this.answers,
    this.checkId,
  });

  factory FindAnswersResult({
    required _iwtswu9h.Outcome outcome,
    required List<_ifxiqzu0.AnswerEntry> answers,
    int? checkId,
  }) = _FindAnswersResultImpl;

  factory FindAnswersResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return FindAnswersResult(
      outcome: _iuvmid2z.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      answers: _iuvmid2z.Protocol().deserialize<List<_ifxiqzu0.AnswerEntry>>(
        jsonSerialization['answers'],
      ),
      checkId: jsonSerialization['checkId'] as int?,
    );
  }

  _iwtswu9h.Outcome outcome;

  List<_ifxiqzu0.AnswerEntry> answers;

  int? checkId;

  /// Returns a shallow copy of this [FindAnswersResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FindAnswersResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ifxiqzu0.AnswerEntry>? answers,
    int? checkId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FindAnswersResult',
      'outcome': outcome.toJson(),
      'answers': answers.toJson(valueToJson: (v) => v.toJson()),
      if (checkId != null) 'checkId': checkId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FindAnswersResult',
      'outcome': outcome.toJsonForProtocol(),
      'answers': answers.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (checkId != null) 'checkId': checkId,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FindAnswersResultImpl extends FindAnswersResult {
  _FindAnswersResultImpl({
    required _iwtswu9h.Outcome outcome,
    required List<_ifxiqzu0.AnswerEntry> answers,
    int? checkId,
  }) : super._(
         outcome: outcome,
         answers: answers,
         checkId: checkId,
       );

  /// Returns a shallow copy of this [FindAnswersResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FindAnswersResult copyWith({
    _iwtswu9h.Outcome? outcome,
    List<_ifxiqzu0.AnswerEntry>? answers,
    Object? checkId = _Undefined,
  }) {
    return FindAnswersResult(
      outcome: outcome ?? this.outcome.copyWith(),
      answers: answers ?? this.answers.map((e0) => e0.copyWith()).toList(),
      checkId: checkId is int? ? checkId : this.checkId,
    );
  }
}
