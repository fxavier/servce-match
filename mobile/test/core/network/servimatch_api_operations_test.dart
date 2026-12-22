import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';

import 'operations_table.dart';

/// Regista o pedido HTTP e responde `{}`: aqui só interessa o *formato do
/// pedido* de cada operação da tabela (`operations_table.dart`, que
/// `contract_operations_test` prende ao contrato); o parse das respostas
/// está em `models_serialization_test.dart`.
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

Future<RequestOptions> _run(
  Future<Object?> Function(ServiMatchApi api) call,
) async {
  final adapter = _Capture();
  final dio = Dio(
    BaseOptions(
      baseUrl: 'http://api.test',
      contentType: Headers.jsonContentType,
    ),
  )..httpClientAdapter = adapter;
  try {
    await call(ServiMatchApi(dio));
  } catch (_) {
    // A resposta `{}` não é um modelo válido; o pedido já foi registado.
  }
  return adapter.seen!;
}

/// O Dio serializa o corpo ao enviar: um `unknown` rebenta aí, com o
/// [ArgumentError] (dentro de um `JsonUnsupportedObjectError`) em
/// `DioException.error`, e nada chega à rede.
Future<void> _expectOutboundRejected(
  Future<Object?> Function(ServiMatchApi api) call,
) async {
  final adapter = _Capture();
  final dio = Dio(
    BaseOptions(
      baseUrl: 'http://api.test',
      contentType: Headers.jsonContentType,
    ),
  )..httpClientAdapter = adapter;
  await expectLater(
    call(ServiMatchApi(dio)),
    throwsA(
      isA<DioException>().having(
        (e) => e.error,
        'error',
        // jsonEncode embrulha o ArgumentError do toJson.
        isA<JsonUnsupportedObjectError>().having(
          (j) => j.cause,
          'cause',
          isA<ArgumentError>(),
        ),
      ),
    ),
  );
  expect(adapter.seen, isNull);
}

void main() {
  for (final op in operationsTable) {
    test('${op.id}: ${op.method} ${op.path}', () async {
      final request = await _run(op.call);
      expect(request.method, op.method);
      expect(request.path, op.concretePath);
      expect(request.queryParameters.keys.toSet(), op.query);
      expect(
        request.headers['Idempotency-Key'],
        op.idempotent ? sampleKey : isNull,
      );
      if (op.body == null) {
        expect(request.data, isNull);
      } else {
        expect(jsonDecode(jsonEncode(request.data)), op.body);
      }
    });
  }

  test(
    'um enum `unknown` nunca sai: corpo e query lançam ArgumentError',
    () async {
      await _expectOutboundRejected(
        (a) => a.createUpload(
          const CreateUpload(
            purpose: UploadPurpose.unknown,
            contentType: 'image/png',
            contentLength: 1,
          ),
          idempotencyKey: sampleKey,
        ),
      );
      await _expectOutboundRejected(
        (a) => a.changeMyPayer(
          const PayerAccount(
            payerMsisdn: '+258840000012',
            wallet: PaymentWallet.unknown,
          ),
        ),
      );
      // Query: o valor de fio só se obtém por `outboundValue`.
      expect(
        () => RequestStatus.unknown.outboundValue,
        throwsA(isA<ArgumentError>()),
      );
    },
  );

  test('uma única fonte: o JSON e a query usam o mesmo wireValue', () {
    expect(RequestStatus.inNegotiation.wireValue, 'IN_NEGOTIATION');
    expect(
      ServiceRequest.fromJson({
        'id': 'a',
        'customerId': 'b',
        'title': 't',
        'status': RequestStatus.inNegotiation.wireValue,
        'createdAt': '2026-03-01T10:00:00Z',
      }).status,
      RequestStatus.inNegotiation,
    );
  });

  test('campos opcionais ausentes são omitidos do corpo (sem null)', () async {
    final request = await _run(
      (a) => a.createReview(
        const CreateReview(bookingId: sampleId, targetId: sampleId, rating: 3),
        idempotencyKey: sampleKey,
      ),
    );
    expect(
      (jsonDecode(jsonEncode(request.data)) as Map).containsKey('comment'),
      isFalse,
    );
  });
}
