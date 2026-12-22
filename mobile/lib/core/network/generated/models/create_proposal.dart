import 'package:freezed_annotation/freezed_annotation.dart';

import 'money.dart';

part 'create_proposal.freezed.dart';
part 'create_proposal.g.dart';

/// Espelha o schema `CreateProposal` (body de `POST /v1/requests/{id}/proposals`).
/// O preco so aceita a moeda `MZN`.
@freezed
class CreateProposal with _$CreateProposal {
  const factory CreateProposal({
    required Money price,
    required String description,
    int? leadTimeDays,
    DateTime? validUntil,
  }) = _CreateProposal;

  factory CreateProposal.fromJson(Map<String, dynamic> json) =>
      _$CreateProposalFromJson(json);
}
