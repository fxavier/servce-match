import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/network/generated/models/models.dart';

/// Operações do prestador sobre pedidos e propostas, todas do cliente gerado.
/// A elegibilidade (subscrição, aprovação) decide-se no servidor: o `403`
/// sobe tal como chega e a UI espelha-o.
class ProviderWorkRepository {
  ProviderWorkRepository(this._ref);

  final Ref _ref;

  /// `listProviderInbox`: pedidos elegíveis, ordenados por atividade.
  Future<ServiceRequestPage> listInbox({String? cursor}) =>
      _ref.read(serviMatchApiProvider).listProviderInbox(cursor: cursor);

  /// `getRequest`.
  Future<ServiceRequest> getRequest(String requestId) =>
      _ref.read(serviMatchApiProvider).getRequest(requestId);

  /// `createProposal`. [idempotencyKey] identifica a intenção de enviar este
  /// orçamento e mantém-se em cada retry.
  Future<Proposal> createProposal(
    String requestId,
    CreateProposal body, {
    required String idempotencyKey,
  }) => _ref
      .read(serviMatchApiProvider)
      .createProposal(requestId, body, idempotencyKey: idempotencyKey);

  /// `listMyProposals`.
  Future<ProposalPage> listMine({String? cursor}) =>
      _ref.read(serviMatchApiProvider).listMyProposals(cursor: cursor);

  /// `getMyProviderProfile`: nome e avaliação reais para a pré-visualização.
  Future<ProviderProfile> getMyProfile() =>
      _ref.read(serviMatchApiProvider).getMyProviderProfile();
}

final providerWorkRepositoryProvider = Provider<ProviderWorkRepository>(
  (ref) => ProviderWorkRepository(ref),
);
