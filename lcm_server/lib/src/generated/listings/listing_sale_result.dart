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
import 'package:lcm_server/src/generated/protocol.dart' as _iayh4srm;
import 'package:serverpod/serverpod.dart' as _is;
import '../listings/listing_sale.dart' as _ivrvkc0o;
import '../shared/outcome.dart' as _iwtswu9h;

abstract class ListingSaleResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  ListingSaleResult._({
    required this.outcome,
    this.sale,
  });

  factory ListingSaleResult({
    required _iwtswu9h.Outcome outcome,
    _ivrvkc0o.ListingSale? sale,
  }) = _ListingSaleResultImpl;

  factory ListingSaleResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return ListingSaleResult(
      outcome: _iayh4srm.Protocol().deserialize<_iwtswu9h.Outcome>(
        jsonSerialization['outcome'],
      ),
      sale: jsonSerialization['sale'] == null
          ? null
          : _iayh4srm.Protocol().deserialize<_ivrvkc0o.ListingSale>(
              jsonSerialization['sale'],
            ),
    );
  }

  _iwtswu9h.Outcome outcome;

  _ivrvkc0o.ListingSale? sale;

  /// Returns a shallow copy of this [ListingSaleResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ListingSaleResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ivrvkc0o.ListingSale? sale = const _UndefinedListingSaleResult$sale(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ListingSaleResult',
      'outcome': outcome.toJson(),
      if (sale != null) 'sale': sale?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ListingSaleResult',
      'outcome': outcome.toJsonForProtocol(),
      if (sale != null) 'sale': sale?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _UndefinedListingSaleResult$sale extends _is.UndefinedSentinel
    implements _ivrvkc0o.ListingSale {
  const _UndefinedListingSaleResult$sale();
}

class _ListingSaleResultImpl extends ListingSaleResult {
  _ListingSaleResultImpl({
    required _iwtswu9h.Outcome outcome,
    _ivrvkc0o.ListingSale? sale,
  }) : super._(
         outcome: outcome,
         sale: sale,
       );

  /// Returns a shallow copy of this [ListingSaleResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ListingSaleResult copyWith({
    _iwtswu9h.Outcome? outcome,
    _ivrvkc0o.ListingSale? sale = const _UndefinedListingSaleResult$sale(),
  }) {
    return ListingSaleResult(
      outcome: outcome ?? this.outcome.copyWith(),
      sale: sale is _is.UndefinedSentinel ? this.sale?.copyWith() : sale,
    );
  }
}
