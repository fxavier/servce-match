import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/problem_mapping.dart';
import 'package:mobile/l10n/generated/app_localizations.dart';
import 'package:mobile/shared/errors/problem_message.dart';
import 'package:mobile/shared/widgets/error_state.dart';

import '../../widget_helpers/pump_app.dart';

ServerProblemException _problem(
  int status, {
  String? type,
  String? detail,
  String? correlationId,
  Duration? retryAfter,
}) => ServerProblemException(
  ProblemDetails(
    type: type,
    title: 'Título $status',
    status: status,
    detail: detail,
    errors: const [ProblemFieldError(field: 'price', message: 'inválido')],
  ),
  correlationId: correlationId,
  retryAfter: retryAfter,
);

void main() {
  group('mapProblem', () {
    const cases = {
      400: ProblemKind.badRequest,
      401: ProblemKind.unauthorized,
      403: ProblemKind.forbidden,
      404: ProblemKind.notFound,
      409: ProblemKind.conflict,
      422: ProblemKind.unprocessable,
      429: ProblemKind.rateLimited,
      500: ProblemKind.server,
      503: ProblemKind.server,
    };
    for (final entry in cases.entries) {
      test('${entry.key} -> ${entry.value.name}', () {
        final mapped = mapProblem(_problem(entry.key));
        expect(mapped.kind, entry.value);
        expect(mapped.statusCode, entry.key);
        expect(mapped.title, 'Título ${entry.key}');
      });
    }

    test('offline', () {
      expect(mapProblem(const OfflineException()).kind, ProblemKind.offline);
    });

    test('server leva o correlationId para o suporte', () {
      final mapped = mapProblem(_problem(500, correlationId: 'abc-123'));
      expect(mapped.kind, ProblemKind.server);
      expect(mapped.correlationId, 'abc-123');
    });

    test('403 de subscrição é distinguível do 403 normal', () {
      final gating = mapProblem(
        _problem(
          403,
          type: 'https://errors.servimatch.pt/subscription-required',
        ),
      );
      expect(gating.kind, ProblemKind.forbidden);
      expect(gating.isSubscriptionRequired, isTrue);
      expect(mapProblem(_problem(403)).isSubscriptionRequired, isFalse);
    });

    test('409 mantém Retry-After e 422 mantém os erros por campo', () {
      expect(
        mapProblem(
          _problem(409, retryAfter: const Duration(seconds: 90)),
        ).retryAfter,
        const Duration(seconds: 90),
      );
      expect(mapProblem(_problem(422)).fieldErrors.single.field, 'price');
    });

    test('desembrulha DioException e tolera erros desconhecidos', () {
      final dio = DioException(
        requestOptions: RequestOptions(),
        error: const OfflineException(),
      );
      expect(mapProblem(dio).kind, ProblemKind.offline);
      expect(
        mapProblem(const UnexpectedApiException('x', statusCode: 404)).kind,
        ProblemKind.notFound,
      );
      expect(mapProblem(StateError('parse')).kind, ProblemKind.server);
    });
  });

  group('problemMessage', () {
    Future<AppLocalizations> l10nOf(WidgetTester tester) async {
      late AppLocalizations l10n;
      await pumpApp(
        tester,
        Builder(
          builder: (context) {
            l10n = AppLocalizations.of(context);
            return const SizedBox();
          },
        ),
      );
      return l10n;
    }

    testWidgets('403 / 403 de subscrição / 404 / 429 / 500', (tester) async {
      final l10n = await l10nOf(tester);
      String msg(Object e) => problemMessage(l10n, mapProblem(e));

      expect(msg(_problem(403)), 'Não tens permissão para fazer isto.');
      expect(
        msg(
          _problem(
            403,
            type: 'https://errors.servimatch.pt/subscription-required',
          ),
        ),
        'Precisas de uma subscrição ativa para fazer isto.',
      );
      expect(msg(_problem(404)), contains('Não encontrámos'));
      expect(msg(_problem(429)), contains('Demasiados pedidos'));
      expect(msg(_problem(500)), contains('do nosso lado'));
      expect(msg(const OfflineException()), contains('ligação'));
    });

    testWidgets('upload demasiado grande: mensagem partilhada, com limite', (
      tester,
    ) async {
      final l10n = await l10nOf(tester);
      String msg(Object e) => problemMessage(l10n, mapProblem(e));

      expect(
        mapProblem(const UploadRejectedException()).kind,
        ProblemKind.uploadTooLarge,
      );
      expect(
        msg(const UploadRejectedException(maxSizeBytes: 5 * 1024 * 1024)),
        'O ficheiro é demasiado grande (máximo 5 MB). Escolhe um mais pequeno.',
      );
      expect(
        msg(const UploadRejectedException()),
        'O ficheiro é demasiado grande. Escolhe um mais pequeno.',
      );
    });

    testWidgets('5xx nunca mostra o detalhe do servidor; 4xx sim', (
      tester,
    ) async {
      final l10n = await l10nOf(tester);
      String msg(Object e) => problemMessage(l10n, mapProblem(e));

      final server = msg(_problem(500));
      expect(
        msg(_problem(500, detail: 'NullPointerException at X.java:42')),
        server,
      );
      expect(msg(_problem(503, detail: 'upstream connect error')), server);
      // 4xx fora das categorias dedicadas mantém o texto do servidor.
      expect(
        msg(_problem(418, detail: 'Não podes fazer isto agora.')),
        'Não podes fazer isto agora.',
      );
    });

    testWidgets('422 e 409 preferem o detalhe do servidor', (tester) async {
      final l10n = await l10nOf(tester);
      String msg(Object e) => problemMessage(l10n, mapProblem(e));

      expect(
        msg(_problem(422, detail: 'O plano permite 3 categorias.')),
        'O plano permite 3 categorias.',
      );
      expect(msg(_problem(422)), contains('Verifica'));
      expect(msg(_problem(409, detail: '  ')), contains('estado atual'));
    });
  });

  group('ErrorState continua a funcionar', () {
    testWidgets('DioException offline mostra o estado de offline', (
      tester,
    ) async {
      await pumpApp(
        tester,
        Scaffold(
          body: ErrorState(
            error: DioException(
              requestOptions: RequestOptions(),
              error: const OfflineException(),
            ),
          ),
        ),
      );
      expect(find.text('Sem ligação à internet'), findsOneWidget);
    });

    testWidgets('problem+json mostra título, detalhe e referência', (
      tester,
    ) async {
      await pumpApp(
        tester,
        Scaffold(
          body: ErrorState(
            error: _problem(
              422,
              detail: 'Limite do plano.',
              correlationId: 'c1',
            ),
          ),
        ),
      );
      expect(find.text('Título 422'), findsOneWidget);
      expect(find.text('Limite do plano.'), findsOneWidget);
      expect(find.textContaining('c1'), findsOneWidget);
    });

    testWidgets('403 sem corpo problem+json mostra a mensagem de permissão', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const Scaffold(
          body: ErrorState(error: UnexpectedApiException('x', statusCode: 403)),
        ),
      );
      expect(find.text('Não tens permissão para fazer isto.'), findsOneWidget);
      expect(find.byType(Icon), findsWidgets);
    });
  });
}
