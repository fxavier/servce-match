import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';

/// Regista o pedido HTTP e responde `{}`: aqui só interessa o *formato do
/// pedido* (método, caminho, query, cabeçalho de idempotência e corpo) de
/// cada operação do contrato; o parse das respostas está em
/// `models_serialization_test.dart`.
class _Capture implements HttpClientAdapter {
  RequestOptions? seen;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    seen = options;
    return ResponseBody.fromString(
      '{}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _id = '3f1c2d4e-0000-4000-8000-000000000001';
const _key = '9f1c2d4e-0000-4000-8000-0000000000aa';

Future<RequestOptions> _run(
  Future<Object?> Function(ServiMatchApi api) call,
) async {
  final adapter = _Capture();
  final dio = Dio(
    BaseOptions(baseUrl: 'http://api.test', contentType: Headers.jsonContentType),
  )..httpClientAdapter = adapter;
  try {
    await call(ServiMatchApi(dio));
  } catch (_) {
    // A resposta `{}` não é um modelo válido; o pedido já foi registado.
  }
  return adapter.seen!;
}

void main() {
  final cases = <String, (Future<Object?> Function(ServiMatchApi), String, String, Map<String, dynamic>)>{
    'searchProviders': (
      (a) => a.searchProviders(
        categoryId: _id,
        lat: -25.9,
        lon: 32.5,
        regionCode: 'MOZ.011.001',
        q: 'cano',
        limit: 10,
        cursor: 'c',
      ),
      'GET',
      '/v1/search/providers',
      {
        'categoryId': _id,
        'lat': -25.9,
        'lon': 32.5,
        'regionCode': 'MOZ.011.001',
        'q': 'cano',
        'limit': 10,
        'cursor': 'c',
      },
    ),
    'getProvider': ((a) => a.getProvider(_id), 'GET', '/v1/providers/$_id', {}),
    'listProviderReviews': (
      (a) => a.listProviderReviews(_id, limit: 5, cursor: 'c'),
      'GET',
      '/v1/providers/$_id/reviews',
      {'limit': 5, 'cursor': 'c'},
    ),
    'listCategories': (
      (a) => a.listCategories(parentId: _id),
      'GET',
      '/v1/categories',
      {'parentId': _id},
    ),
    'listRegions': ((a) => a.listRegions(), 'GET', '/v1/regions', {}),
    'listConversations': (
      (a) => a.listConversations(limit: 20),
      'GET',
      '/v1/conversations',
      {'limit': 20},
    ),
    'listMessages': (
      (a) => a.listMessages(_id, cursor: 'c'),
      'GET',
      '/v1/conversations/$_id/messages',
      {'cursor': 'c'},
    ),
    'getMyProviderProfile': (
      (a) => a.getMyProviderProfile(),
      'GET',
      '/v1/providers/me',
      {},
    ),
    'listProviderInbox': (
      (a) => a.listProviderInbox(
        limit: 20,
        cursor: 'c',
        status: RequestStatus.published.wireValue,
      ),
      'GET',
      '/v1/providers/me/requests',
      {'limit': 20, 'cursor': 'c', 'status': 'PUBLISHED'},
    ),
    'getRequest': ((a) => a.getRequest(_id), 'GET', '/v1/requests/$_id', {}),
    'listMyProposals': (
      (a) => a.listMyProposals(limit: 20),
      'GET',
      '/v1/proposals/me',
      {'limit': 20},
    ),
    'listMyRequests': (
      (a) => a.listMyRequests(
        status: RequestStatus.inNegotiation.wireValue,
        limit: 20,
      ),
      'GET',
      '/v1/requests',
      {'status': 'IN_NEGOTIATION', 'limit': 20},
    ),
    'getBooking': ((a) => a.getBooking(_id), 'GET', '/v1/bookings/$_id', {}),
    'listSubscriptionPlans': (
      (a) => a.listSubscriptionPlans(),
      'GET',
      '/v1/subscription-plans',
      {},
    ),
    'getMySubscription': (
      (a) => a.getMySubscription(),
      'GET',
      '/v1/subscriptions/me',
      {},
    ),
  };

  for (final entry in cases.entries) {
    final (call, method, path, query) = entry.value;
    test('${entry.key}: $method $path', () async {
      final request = await _run(call);
      expect(request.method, method);
      expect(request.path, path);
      expect(request.queryParameters, query);
    });
  }

  group('operações com Idempotency-Key e corpo', () {
    final bodies =
        <String, (Future<Object?> Function(ServiMatchApi), String, String, Object?)>{
      'sendMessage': (
        (a) => a.sendMessage(
          _id,
          const CreateMessage(body: 'Olá'),
          idempotencyKey: _key,
        ),
        'POST',
        '/v1/conversations/$_id/messages',
        {'body': 'Olá', 'attachmentIds': <String>[]},
      ),
      'updateMyProviderProfile': (
        (a) => a.updateMyProviderProfile(
          const UpdateProviderProfile(
            headline: 'H',
            categoryIds: [],
            regionCodes: [],
            portfolioImageIds: [],
          ),
          idempotencyKey: _key,
        ),
        'PUT',
        '/v1/providers/me',
        {
          'headline': 'H',
          'bio': null,
          'categoryIds': <String>[],
          'regionCodes': <String>[],
          'portfolioImageIds': <String>[],
        },
      ),
      'createUpload': (
        (a) => a.createUpload(
          const CreateUpload(
            purpose: UploadPurpose.avatar,
            contentType: 'image/png',
            contentLength: 9,
          ),
          idempotencyKey: _key,
        ),
        'POST',
        '/v1/uploads',
        {
          'purpose': 'AVATAR',
          'fileName': null,
          'contentType': 'image/png',
          'contentLength': 9,
        },
      ),
      'createProposal': (
        (a) => a.createProposal(
          _id,
          const CreateProposal(
            price: Money(amountCents: 1000, currency: 'MZN'),
            description: 'd',
          ),
          idempotencyKey: _key,
        ),
        'POST',
        '/v1/requests/$_id/proposals',
        {
          'price': {'amountCents': 1000, 'currency': 'MZN'},
          'description': 'd',
          'leadTimeDays': null,
          'validUntil': null,
        },
      ),
      'acceptProposal': (
        (a) => a.acceptProposal(_id, idempotencyKey: _key),
        'POST',
        '/v1/proposals/$_id/accept',
        null,
      ),
      'completeBooking': (
        (a) => a.completeBooking(_id, idempotencyKey: _key),
        'POST',
        '/v1/bookings/$_id/complete',
        null,
      ),
      'createReview': (
        (a) => a.createReview(
          const CreateReview(bookingId: _id, targetId: _id, rating: 4),
          idempotencyKey: _key,
        ),
        'POST',
        '/v1/reviews',
        {'bookingId': _id, 'targetId': _id, 'rating': 4, 'comment': null},
      ),
      'createSubscription': (
        (a) => a.createSubscription(
          const CreateSubscription(
            payerMsisdn: '+258840000012',
            wallet: PaymentWallet.mpesa,
            planId: _id,
          ),
          idempotencyKey: _key,
        ),
        'POST',
        '/v1/subscriptions',
        {'payerMsisdn': '+258840000012', 'wallet': 'MPESA', 'planId': _id},
      ),
    };

    for (final entry in bodies.entries) {
      final (call, method, path, body) = entry.value;
      test('${entry.key}: $method $path com Idempotency-Key', () async {
        final request = await _run(call);
        expect(request.method, method);
        expect(request.path, path);
        expect(request.headers['Idempotency-Key'], _key);
        final sent = request.data;
        if (body == null) {
          expect(sent, isNull);
        } else {
          expect(jsonDecode(jsonEncode(sent)), body);
        }
      });
    }
  });

  group('operações sem corpo nem Idempotency-Key', () {
    test('declareNonRenewal: POST /v1/subscriptions/me/non-renewal', () async {
      final r = await _run((a) => a.declareNonRenewal());
      expect((r.method, r.path), ('POST', '/v1/subscriptions/me/non-renewal'));
    });
    test('withdrawNonRenewal: DELETE /v1/subscriptions/me/non-renewal', () async {
      final r = await _run((a) => a.withdrawNonRenewal());
      expect((r.method, r.path), ('DELETE', '/v1/subscriptions/me/non-renewal'));
    });
    test('changeMyPayer: PUT /v1/subscriptions/me/payer', () async {
      final r = await _run(
        (a) => a.changeMyPayer(
          const PayerAccount(
            payerMsisdn: '+258840000012',
            wallet: PaymentWallet.emola,
          ),
        ),
      );
      expect((r.method, r.path), ('PUT', '/v1/subscriptions/me/payer'));
    });
    test('payMySubscriptionNow: POST /v1/subscriptions/me/payments', () async {
      final r = await _run((a) => a.payMySubscriptionNow(idempotencyKey: _key));
      expect((r.method, r.path), ('POST', '/v1/subscriptions/me/payments'));
      expect(r.headers['Idempotency-Key'], _key);
    });
  });
}
