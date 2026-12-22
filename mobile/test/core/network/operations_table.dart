import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';

const sampleId = '3f1c2d4e-0000-4000-8000-000000000001';
const sampleKey = '9f1c2d4e-0000-4000-8000-0000000000aa';

/// Uma operação do contrato e o que o cliente tem de enviar para ela.
///
/// A tabela é a ponte entre o cliente e o contrato: `servimatch_api_operations_test`
/// prova que o **cliente** envia isto; `contract_operations_test` prova que
/// isto **é o contrato** (`docs/api/openapi.yaml`). Juntos prendem o cliente
/// ao contrato.
class OpEntry {
  const OpEntry({
    required this.id,
    required this.method,
    required this.path,
    required this.call,
    this.query = const {},
    this.idempotent = false,
    this.body,
  });

  /// `operationId` do contrato.
  final String id;
  final String method;

  /// Caminho do contrato, com `{param}`; `{x}` é substituído por [sampleId].
  final String path;

  /// Nomes dos parâmetros de query (a chamada preenche-os todos).
  final Set<String> query;

  /// O contrato declara o cabeçalho `Idempotency-Key` nesta operação.
  final bool idempotent;

  /// Corpo JSON esperado (`null` = sem corpo).
  final Object? body;

  final Future<Object?> Function(ServiMatchApi api) call;

  String get concretePath => path.replaceAll(RegExp(r'\{[^}]+\}'), sampleId);
}

const _address = Address(regionCode: 'MOZ.011.001');

final operationsTable = <OpEntry>[
  OpEntry(
    id: 'getAppVersionStatus',
    method: 'GET',
    path: '/v1/app/version-status',
    query: {'platform', 'appVersion'},
    call: (a) => a.getAppVersionStatus(ApiPlatform.ios.wireValue, '1.0.0'),
  ),
  OpEntry(
    id: 'registerDeviceToken',
    method: 'POST',
    path: '/v1/device-tokens',
    idempotent: true,
    body: {'token': 't', 'platform': 'ANDROID'},
    call:
        (a) => a.registerDeviceToken(
          const RegisterDeviceToken(token: 't', platform: ApiPlatform.android),
          idempotencyKey: sampleKey,
        ),
  ),
  OpEntry(
    id: 'deleteDeviceToken',
    method: 'DELETE',
    path: '/v1/device-tokens/{token}',
    call: (a) => a.deleteDeviceToken(sampleId),
  ),
  OpEntry(
    id: 'listCategories',
    method: 'GET',
    path: '/v1/categories',
    query: {'parentId'},
    call: (a) => a.listCategories(parentId: sampleId),
  ),
  OpEntry(
    id: 'listRegions',
    method: 'GET',
    path: '/v1/regions',
    call: (a) => a.listRegions(),
  ),
  OpEntry(
    id: 'createUpload',
    method: 'POST',
    path: '/v1/uploads',
    idempotent: true,
    body: {'purpose': 'AVATAR', 'contentType': 'image/png', 'contentLength': 9},
    call:
        (a) => a.createUpload(
          const CreateUpload(
            purpose: UploadPurpose.avatar,
            contentType: 'image/png',
            contentLength: 9,
          ),
          idempotencyKey: sampleKey,
        ),
  ),
  OpEntry(
    id: 'listMyRequests',
    method: 'GET',
    path: '/v1/requests',
    query: {'status', 'limit', 'cursor'},
    call:
        (a) => a.listMyRequests(
          status: RequestStatus.inNegotiation.outboundValue,
          limit: 20,
          cursor: 'c',
        ),
  ),
  OpEntry(
    id: 'createRequest',
    method: 'POST',
    path: '/v1/requests',
    idempotent: true,
    body: {
      'categoryId': sampleId,
      'title': 'Fuga',
      'address': {'regionCode': 'MOZ.011.001'},
      'imageIds': <String>[],
    },
    call:
        (a) => a.createRequest(
          const CreateServiceRequest(
            categoryId: sampleId,
            title: 'Fuga',
            address: _address,
          ),
          idempotencyKey: sampleKey,
        ),
  ),
  OpEntry(
    id: 'getRequest',
    method: 'GET',
    path: '/v1/requests/{requestId}',
    call: (a) => a.getRequest(sampleId),
  ),
  OpEntry(
    id: 'publishRequest',
    method: 'POST',
    path: '/v1/requests/{requestId}/publish',
    call: (a) => a.publishRequest(sampleId),
  ),
  OpEntry(
    id: 'listRequestProposals',
    method: 'GET',
    path: '/v1/requests/{requestId}/proposals',
    query: {'limit', 'cursor'},
    call: (a) => a.listRequestProposals(sampleId, limit: 5, cursor: 'c'),
  ),
  OpEntry(
    id: 'createProposal',
    method: 'POST',
    path: '/v1/requests/{requestId}/proposals',
    idempotent: true,
    body: {
      'price': {'amountCents': 1000, 'currency': 'MZN'},
      'description': 'd',
    },
    call:
        (a) => a.createProposal(
          sampleId,
          const CreateProposal(
            price: Money(amountCents: 1000, currency: 'MZN'),
            description: 'd',
          ),
          idempotencyKey: sampleKey,
        ),
  ),
  OpEntry(
    id: 'acceptProposal',
    method: 'POST',
    path: '/v1/proposals/{proposalId}/accept',
    idempotent: true,
    call: (a) => a.acceptProposal(sampleId, idempotencyKey: sampleKey),
  ),
  OpEntry(
    id: 'listMyProposals',
    method: 'GET',
    path: '/v1/proposals/me',
    query: {'limit', 'cursor'},
    call: (a) => a.listMyProposals(limit: 20, cursor: 'c'),
  ),
  OpEntry(
    id: 'getMyProviderProfile',
    method: 'GET',
    path: '/v1/providers/me',
    call: (a) => a.getMyProviderProfile(),
  ),
  OpEntry(
    id: 'updateMyProviderProfile',
    method: 'PUT',
    path: '/v1/providers/me',
    idempotent: true,
    body: {
      'headline': 'H',
      'categoryIds': <String>[],
      'regionCodes': <String>[],
      'portfolioImageIds': <String>[],
    },
    call:
        (a) => a.updateMyProviderProfile(
          const UpdateProviderProfile(
            headline: 'H',
            categoryIds: [],
            regionCodes: [],
            portfolioImageIds: [],
          ),
          idempotencyKey: sampleKey,
        ),
  ),
  OpEntry(
    id: 'getProvider',
    method: 'GET',
    path: '/v1/providers/{providerId}',
    call: (a) => a.getProvider(sampleId),
  ),
  OpEntry(
    id: 'listProviderReviews',
    method: 'GET',
    path: '/v1/providers/{providerId}/reviews',
    query: {'limit', 'cursor'},
    call: (a) => a.listProviderReviews(sampleId, limit: 5, cursor: 'c'),
  ),
  OpEntry(
    id: 'listProviderInbox',
    method: 'GET',
    path: '/v1/providers/me/requests',
    query: {'limit', 'cursor', 'status'},
    call:
        (a) => a.listProviderInbox(
          limit: 20,
          cursor: 'c',
          status: RequestStatus.published.outboundValue,
        ),
  ),
  OpEntry(
    id: 'searchProviders',
    method: 'GET',
    path: '/v1/search/providers',
    query: {'categoryId', 'lat', 'lon', 'regionCode', 'q', 'limit', 'cursor'},
    call:
        (a) => a.searchProviders(
          categoryId: sampleId,
          lat: -25.9,
          lon: 32.5,
          regionCode: 'MOZ.011.001',
          q: 'cano',
          limit: 10,
          cursor: 'c',
        ),
  ),
  OpEntry(
    id: 'listConversations',
    method: 'GET',
    path: '/v1/conversations',
    query: {'limit', 'cursor'},
    call: (a) => a.listConversations(limit: 20, cursor: 'c'),
  ),
  OpEntry(
    id: 'listMessages',
    method: 'GET',
    path: '/v1/conversations/{conversationId}/messages',
    query: {'limit', 'cursor'},
    call: (a) => a.listMessages(sampleId, limit: 20, cursor: 'c'),
  ),
  OpEntry(
    id: 'sendMessage',
    method: 'POST',
    path: '/v1/conversations/{conversationId}/messages',
    idempotent: true,
    body: {'body': 'Olá', 'attachmentIds': <String>[]},
    call:
        (a) => a.sendMessage(
          sampleId,
          const CreateMessage(body: 'Olá'),
          idempotencyKey: sampleKey,
        ),
  ),
  OpEntry(
    id: 'getBooking',
    method: 'GET',
    path: '/v1/bookings/{bookingId}',
    call: (a) => a.getBooking(sampleId),
  ),
  OpEntry(
    id: 'completeBooking',
    method: 'POST',
    path: '/v1/bookings/{bookingId}/complete',
    idempotent: true,
    call: (a) => a.completeBooking(sampleId, idempotencyKey: sampleKey),
  ),
  OpEntry(
    id: 'createReview',
    method: 'POST',
    path: '/v1/reviews',
    idempotent: true,
    body: {'bookingId': sampleId, 'targetId': sampleId, 'rating': 4},
    call:
        (a) => a.createReview(
          const CreateReview(
            bookingId: sampleId,
            targetId: sampleId,
            rating: 4,
          ),
          idempotencyKey: sampleKey,
        ),
  ),
  OpEntry(
    id: 'listSubscriptionPlans',
    method: 'GET',
    path: '/v1/subscription-plans',
    call: (a) => a.listSubscriptionPlans(),
  ),
  OpEntry(
    id: 'createSubscription',
    method: 'POST',
    path: '/v1/subscriptions',
    idempotent: true,
    body: {
      'payerMsisdn': '+258840000012',
      'wallet': 'MPESA',
      'planId': sampleId,
    },
    call:
        (a) => a.createSubscription(
          const CreateSubscription(
            payerMsisdn: '+258840000012',
            wallet: PaymentWallet.mpesa,
            planId: sampleId,
          ),
          idempotencyKey: sampleKey,
        ),
  ),
  OpEntry(
    id: 'getMySubscription',
    method: 'GET',
    path: '/v1/subscriptions/me',
    call: (a) => a.getMySubscription(),
  ),
  OpEntry(
    id: 'payMySubscriptionNow',
    method: 'POST',
    path: '/v1/subscriptions/me/payments',
    idempotent: true,
    call: (a) => a.payMySubscriptionNow(idempotencyKey: sampleKey),
  ),
  OpEntry(
    id: 'changeMyPayer',
    method: 'PUT',
    path: '/v1/subscriptions/me/payer',
    body: {'payerMsisdn': '+258840000012', 'wallet': 'EMOLA'},
    call:
        (a) => a.changeMyPayer(
          const PayerAccount(
            payerMsisdn: '+258840000012',
            wallet: PaymentWallet.emola,
          ),
        ),
  ),
  OpEntry(
    id: 'declareNonRenewal',
    method: 'POST',
    path: '/v1/subscriptions/me/non-renewal',
    call: (a) => a.declareNonRenewal(),
  ),
  OpEntry(
    id: 'withdrawNonRenewal',
    method: 'DELETE',
    path: '/v1/subscriptions/me/non-renewal',
    call: (a) => a.withdrawNonRenewal(),
  ),
];
