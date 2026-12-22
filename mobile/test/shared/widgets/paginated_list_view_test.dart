import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/shared/pagination/paginated_controller.dart';
import 'package:mobile/shared/widgets/empty_state.dart';
import 'package:mobile/shared/widgets/paginated_list_view.dart';
import 'package:mobile/shared/widgets/skeleton_list.dart';

import '../../widget_helpers/pump_app.dart';

PageResult<String> _page(int from, int count, {String? next}) => PageResult(
  items: [for (var i = from; i < from + count; i++) 'Item $i'],
  nextCursor: next,
);

Widget _list(
  PageFetcher<String> fetch, {
  PaginatedController<String>? controller,
  List<Widget> headers = const [],
  Future<void> Function()? onRefresh,
}) => Scaffold(
  body: PaginatedListView<String>(
    controller: controller,
    fetchPage: controller == null ? fetch : null,
    headers: headers,
    onRefresh: onRefresh,
    itemBuilder: (context, item, _) => SizedBox(height: 80, child: Text(item)),
    empty: const EmptyState(title: 'Sem resultados'),
  ),
);

void main() {
  testWidgets('esqueleto na 1.ª página, depois os itens', (tester) async {
    final first = Completer<PageResult<String>>();
    await pumpApp(tester, _list((_) => first.future));
    await tester.pump();
    expect(find.byType(SkeletonList), findsOneWidget);

    first.complete(_page(1, 3));
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonList), findsNothing);
    expect(find.text('Item 1'), findsOneWidget);
    expect(find.text('Item 3'), findsOneWidget);
  });

  testWidgets('chegar perto do fim pede a página seguinte com o cursor', (
    tester,
  ) async {
    final cursors = <String?>[];
    await pumpApp(
      tester,
      _list((cursor) async {
        cursors.add(cursor);
        return cursor == null ? _page(1, 12, next: 'c2') : _page(13, 3);
      }),
    );
    await tester.pumpAndSettle();
    expect(cursors, [null]);

    await tester.scrollUntilVisible(find.text('Item 15'), 200);
    await tester.pumpAndSettle();
    expect(cursors, [null, 'c2']);
    expect(find.text('Item 15'), findsOneWidget);
  });

  testWidgets('página vazia com cursor seguinte volta a pedir a seguinte', (
    tester,
  ) async {
    final cursors = <String?>[];
    await pumpApp(
      tester,
      _list((cursor) async {
        cursors.add(cursor);
        return switch (cursor) {
          null => _page(1, 12, next: 'c2'),
          'c2' => _page(13, 0, next: 'c3'), // vazia, mas há mais
          _ => _page(13, 2),
        };
      }),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Item 14'), 200);
    await tester.pumpAndSettle();

    expect(cursors, [null, 'c2', 'c3']);
    expect(find.text('Item 14'), findsOneWidget);
  });

  testWidgets('primeira página vazia mostra o slot de vazio', (tester) async {
    await pumpApp(tester, _list((_) async => _page(1, 0)));
    await tester.pumpAndSettle();
    expect(find.text('Sem resultados'), findsOneWidget);
  });

  testWidgets('erro offline mostra o estado e Tentar novamente recarrega', (
    tester,
  ) async {
    var online = false;
    await pumpApp(
      tester,
      _list((_) async {
        if (!online) throw const OfflineException();
        return _page(1, 2);
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sem ligação à internet'), findsOneWidget);

    online = true;
    await tester.tap(find.byKey(const Key('errorRetryButton')));
    await tester.pumpAndSettle();
    expect(find.text('Item 1'), findsOneWidget);
    expect(find.text('Sem ligação à internet'), findsNothing);
  });

  testWidgets('falhar a página seguinte mantém os itens e oferece repetir', (
    tester,
  ) async {
    var failNext = true;
    await pumpApp(
      tester,
      _list((cursor) async {
        if (cursor == null) return _page(1, 12, next: 'c2');
        if (failNext) throw const OfflineException();
        return _page(13, 2);
      }),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('paginatedRetryButton')),
      200,
    );
    await tester.pumpAndSettle();
    expect(find.text('Item 12'), findsOneWidget);
    expect(find.byKey(const Key('paginatedRetryButton')), findsOneWidget);

    failNext = false;
    await tester.tap(find.byKey(const Key('paginatedRetryButton')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Item 14'), 200);
    expect(find.text('Item 14'), findsOneWidget);
    expect(find.byKey(const Key('paginatedRetryButton')), findsNothing);
  });

  testWidgets('pull-to-refresh recarrega e corre o onRefresh extra', (
    tester,
  ) async {
    var generation = 0;
    var extra = 0;
    await pumpApp(
      tester,
      _list(
        (_) async => PageResult(items: ['Geração ${++generation}']),
        onRefresh: () async => extra++,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Geração 1'), findsOneWidget);

    await tester.fling(find.text('Geração 1'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Geração 2'), findsOneWidget);
    expect(extra, 1);
  });

  testWidgets('refresh falhado com dados no ecrã não apaga a lista', (
    tester,
  ) async {
    var calls = 0;
    await pumpApp(
      tester,
      _list((_) async {
        if (++calls > 1) throw const OfflineException();
        return _page(1, 2);
      }),
    );
    await tester.pumpAndSettle();

    await tester.fling(find.text('Item 1'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Item 1'), findsOneWidget);
    expect(find.text('Sem ligação à internet'), findsNothing);
  });

  testWidgets('os cabeçalhos aparecem em todos os estados', (tester) async {
    final first = Completer<PageResult<String>>();
    await pumpApp(
      tester,
      _list((_) => first.future, headers: const [Text('Cabeçalho')]),
    );
    await tester.pump();
    expect(find.text('Cabeçalho'), findsOneWidget); // a carregar

    first.complete(_page(1, 0));
    await tester.pumpAndSettle();
    expect(find.text('Cabeçalho'), findsOneWidget); // vazio
  });

  testWidgets('com controlador externo, recarregar de fora atualiza a lista', (
    tester,
  ) async {
    var n = 0;
    final controller = PaginatedController<String>(
      fetchPage: (_) async => PageResult(items: ['Versão ${++n}']),
    );
    addTearDown(controller.dispose);
    await pumpApp(tester, _list((_) async => _page(0, 0), controller: controller));
    await tester.pumpAndSettle();
    expect(find.text('Versão 1'), findsOneWidget);

    await controller.refresh();
    await tester.pumpAndSettle();
    expect(find.text('Versão 2'), findsOneWidget);
  });

  group('mergeFirstPage', () {
    PageResult<(String, String)> page(
      List<List<String>> items, {
      String? next,
    }) => PageResult(
      items: [
        for (final i in items) (i[0], i[1]),
      ],
      nextCursor: next,
    );

    test(
      'substitui por id, põe os novos à frente e mantém as páginas antigas',
      () async {
        var head = page([
          ['m3', 'c'],
          ['m2', 'b'],
        ], next: 'older');
        final c = PaginatedController<(String, String)>(
          fetchPage: (cursor) async => cursor == null
              ? head
              : page([
                  ['m1', 'a'],
                ]),
        );
        await c.initialLoad;
        await c.loadMore(); // página antiga carregada: m3 m2 m1
        expect(c.items.map((m) => m.$1), ['m3', 'm2', 'm1']);

        head = page([
          ['m5', 'e'],
          ['m4', 'd'],
          ['m3', 'c!'], // editado
        ], next: 'older');
        var notified = 0;
        c.addListener(() => notified++);
        await c.mergeFirstPage((m) => m.$1);

        expect(c.items.map((m) => '${m.$1}${m.$2}'), [
          'm5e',
          'm4d',
          'm3c!',
          'm2b',
          'm1a',
        ]);
        expect(c.hasMore, isFalse, reason: 'o cursor da última página mantém-se');
        expect(notified, 1);
        c.dispose();
      },
    );

    test('página cheia sem sobreposição: recomeça, sem buraco', () async {
      var head = page([
        ['m2', 'b'],
        ['m1', 'a'],
      ], next: 'older');
      final c = PaginatedController<(String, String)>(
        fetchPage: (cursor) async => cursor == null
            ? head
            : page([
                ['m0', 'z'],
              ]),
      );
      await c.initialLoad;

      // Chegou mais do que uma página: nenhum id da nova página é conhecido.
      head = page([
        ['m9', 'i'],
        ['m8', 'h'],
      ], next: 'between');
      await c.mergeFirstPage((m) => m.$1);

      expect(c.items.map((m) => m.$1), ['m9', 'm8']);
      expect(c.nextCursor, 'between', reason: 'o buraco carrega-se a seguir');
      c.dispose();
    });

    test('lista inicial vazia: adota a página e o seu cursor', () async {
      var head = page([]);
      final c = PaginatedController<(String, String)>(
        fetchPage: (_) async => head,
      );
      await c.initialLoad;
      expect(c.items, isEmpty);

      head = page([
        ['m2', 'b'],
        ['m1', 'a'],
      ], next: 'older');
      await c.mergeFirstPage((m) => m.$1);

      expect(c.items.map((m) => m.$1), ['m2', 'm1']);
      expect(c.nextCursor, 'older');
      c.dispose();
    });

    test('sem sobreposição mesmo sem mais páginas: substitui', () async {
      var head = page([
        ['m1', 'a'],
      ]);
      final c = PaginatedController<(String, String)>(
        fetchPage: (_) async => head,
      );
      await c.initialLoad;
      head = page([
        ['m2', 'b'],
      ]);
      await c.mergeFirstPage((m) => m.$1);
      expect(c.items.map((m) => m.$1), ['m2']);
      c.dispose();
    });

    test('sem alterações não notifica; falha não apaga nada', () async {
      var fail = false;
      final c = PaginatedController<(String, String)>(
        fetchPage: (_) async {
          if (fail) throw const OfflineException();
          return page([
            ['m1', 'a'],
          ], next: 'x');
        },
      );
      await c.initialLoad;
      var notified = 0;
      c.addListener(() => notified++);

      await c.mergeFirstPage((m) => m.$1);
      expect(notified, 0);

      fail = true;
      await c.mergeFirstPage((m) => m.$1);
      expect(c.items, hasLength(1));
      expect(c.status, PaginatedStatus.data);
      expect(c.hasMore, isTrue);
      c.dispose();
    });

    testWidgets('na lista, as páginas antigas e a posição sobrevivem', (
      tester,
    ) async {
      var head = 0;
      final c = PaginatedController<String>(
        fetchPage: (cursor) async => cursor == null
            ? PageResult(
                items: [for (var i = 12; i > 0; i--) 'Item ${i + head}'],
                nextCursor: 'old',
              )
            : const PageResult(items: ['Antigo 1', 'Antigo 2']),
      );
      addTearDown(c.dispose);
      await pumpApp(tester, _list((_) async => _page(0, 0), controller: c));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Antigo 2'), 200);
      await tester.pumpAndSettle();

      head = 1; // chega uma mensagem nova
      await c.mergeFirstPage((s) => s);
      await tester.pumpAndSettle();

      expect(c.items, contains('Antigo 2'));
      expect(c.items.first, 'Item 13');
      expect(find.text('Antigo 2'), findsOneWidget, reason: 'continua à vista');
    });
  });

  group('PaginatedController', () {
    test('loadMore é idempotente enquanto há um pedido em curso', () async {
      final gate = Completer<PageResult<int>>();
      var calls = 0;
      final c = PaginatedController<int>(
        fetchPage: (cursor) {
          calls++;
          return cursor == null
              ? Future.value(const PageResult(items: [1], nextCursor: 'n'))
              : gate.future;
        },
      );
      await c.initialLoad;
      final a = c.loadMore();
      final b = c.loadMore();
      gate.complete(const PageResult(items: [2]));
      await Future.wait([a, b]);

      expect(calls, 2);
      expect(c.items, [1, 2]);
      expect(c.hasMore, isFalse);
      c.dispose();
    });

    test('loadMore durante um refresh não junta a página antiga à nova', () async {
      final firstAgain = Completer<PageResult<int>>();
      var firstCalls = 0;
      final cursors = <String?>[];
      final c = PaginatedController<int>(
        fetchPage: (cursor) {
          cursors.add(cursor);
          if (cursor != null) {
            return Future.value(const PageResult(items: [99]));
          }
          firstCalls++;
          return firstCalls == 1
              ? Future.value(const PageResult(items: [1], nextCursor: 'old'))
              : firstAgain.future;
        },
      );
      await c.initialLoad;
      final refreshing = c.refresh();
      await c.loadMore(); // cursor 'old' pertence à lista que vai sair
      firstAgain.complete(const PageResult(items: [10], nextCursor: 'new'));
      await refreshing;
      expect(c.items, [10]);
      expect(cursors, [null, null]);
      // Terminado o refresh, o loadMore volta a funcionar com o cursor novo.
      await c.loadMore();
      expect(cursors, [null, null, 'new']);
      expect(c.items, [10, 99]);
      c.dispose();
    });

    test('refresh de uma lista vazia já mostrada não volta a loading', () async {
      final gate = Completer<PageResult<int>>();
      var call = 0;
      final c = PaginatedController<int>(
        fetchPage: (_) {
          call++;
          return call == 1
              ? Future.value(const PageResult(items: <int>[]))
              : gate.future;
        },
      );
      await c.initialLoad;
      expect(c.status, PaginatedStatus.data);
      final statuses = <PaginatedStatus>[];
      c.addListener(() => statuses.add(c.status));
      final pending = c.refresh();
      expect(c.status, PaginatedStatus.data); // sem esqueleto a meio
      gate.completeError(const OfflineException());
      await pending;
      // Falhar não troca o vazio por erro: o polling continua a funcionar.
      expect(c.status, PaginatedStatus.data);
      expect(statuses, isNot(contains(PaginatedStatus.loading)));
      expect(statuses, isNot(contains(PaginatedStatus.error)));
      c.dispose();
    });

    test('refresh a partir de error mostra o esqueleto e volta a error', () async {
      final c = PaginatedController<int>(
        fetchPage: (_) async => throw const OfflineException(),
      );
      await c.initialLoad;
      expect(c.status, PaginatedStatus.error);
      final statuses = <PaginatedStatus>[];
      c.addListener(() => statuses.add(c.status));
      await c.refresh();
      expect(statuses, [PaginatedStatus.loading, PaginatedStatus.error]);
      c.dispose();
    });

    test('uma resposta antiga depois de refresh é ignorada', () async {
      final slow = Completer<PageResult<int>>();
      var call = 0;
      final c = PaginatedController<int>(
        fetchPage: (_) {
          call++;
          return call == 1
              ? slow.future
              : Future.value(const PageResult(items: [2]));
        },
      );
      await c.refresh();
      expect(c.items, [2]);
      slow.complete(const PageResult(items: [1]));
      await c.initialLoad;
      expect(c.items, [2]);
      c.dispose();
    });

    test('erro da 1.ª página sem dados fica em error com AppException', () async {
      final c = PaginatedController<int>(
        fetchPage: (_) async => throw const OfflineException(),
      );
      await c.initialLoad;
      expect(c.status, PaginatedStatus.error);
      expect(c.error, isA<OfflineException>());
      c.dispose();
    });
  });
}
