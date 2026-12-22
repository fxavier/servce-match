import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/shared/widgets/async_value_view.dart';
import 'package:mobile/shared/widgets/skeleton_list.dart';

import '../../widget_helpers/pump_app.dart';

void main() {
  testWidgets('carregamento mostra o esqueleto, não um spinner', (tester) async {
    await pumpApp(
      tester,
      AsyncValueView<int>(
        value: const AsyncLoading<int>(),
        dataBuilder: (context, data) => Text('$data'),
      ),
    );

    expect(find.byType(SkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.bySemanticsLabel('A carregar...'), findsOneWidget);
  });

  testWidgets('dados mostram o conteúdo (caminho principal)', (tester) async {
    await pumpApp(
      tester,
      AsyncValueView<int>(
        value: const AsyncData<int>(42),
        dataBuilder: (context, data) => Text('valor: $data'),
      ),
    );

    expect(find.text('valor: 42'), findsOneWidget);
  });

  testWidgets('lista vazia usa o emptyBuilder em vez do dataBuilder',
      (tester) async {
    await pumpApp(
      tester,
      AsyncValueView<List<int>>(
        value: const AsyncData<List<int>>([]),
        isEmpty: (data) => data.isEmpty,
        emptyBuilder: (context) => const Text('sem itens'),
        dataBuilder: (context, data) => Text('${data.length} itens'),
      ),
    );

    expect(find.text('sem itens'), findsOneWidget);
    expect(find.text('0 itens'), findsNothing);
  });

  testWidgets(
    'offline mostra o estado dedicado e chama onRetry (caso de erro)',
    (tester) async {
      var retried = false;
      await pumpApp(
        tester,
        AsyncValueView<int>(
          value: AsyncError<int>(const OfflineException(), StackTrace.empty),
          onRetry: () => retried = true,
          dataBuilder: (context, data) => Text('$data'),
        ),
      );

      expect(find.text('Sem ligação à internet'), findsOneWidget);
      await tester.tap(find.byKey(const Key('errorRetryButton')));
      expect(retried, isTrue);
    },
  );

  testWidgets(
    'erro do servidor mostra o title do servidor e a mensagem única (problemMessage)',
    (tester) async {
      final problem = ServerProblemException(
        const ProblemDetails(
          title: 'Subscrição necessária',
          status: 403,
          detail: 'É preciso ativar a subscrição.',
          type: 'https://errors.servimatch.pt/subscription-required',
        ),
      );

      await pumpApp(
        tester,
        AsyncValueView<int>(
          value: AsyncError<int>(problem, StackTrace.empty),
          dataBuilder: (context, data) => Text('$data'),
        ),
      );

      expect(find.text('Subscrição necessária'), findsOneWidget);
      // A mensagem decide-se num só sítio (problemMessage), não pelo detail.
      expect(
        find.text('Precisas de uma subscrição ativa para fazer isto.'),
        findsOneWidget,
      );
      // Sem correlationId não há linha de referência.
      expect(find.textContaining('REF '), findsNothing);
    },
  );

  testWidgets('erro do servidor mostra o correlationId como referência',
      (tester) async {
    await pumpApp(
      tester,
      AsyncValueView<int>(
        value: AsyncError<int>(
          const ServerProblemException(
            ProblemDetails(title: 'Erro', status: 500),
            correlationId: 'c0ffee-42',
          ),
          StackTrace.empty,
        ),
        dataBuilder: (context, data) => Text('$data'),
      ),
    );

    expect(find.text('REF c0ffee-42'), findsOneWidget);
  });
}
