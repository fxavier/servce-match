import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/auth/auth_controller.dart';
import 'package:mobile/core/auth/models/app_user.dart';
import 'package:mobile/core/auth/models/auth_state.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/chat/presentation/chat_providers.dart';
import 'package:mobile/features/chat/presentation/thread_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../widget_helpers/pump_app.dart';
import 'chat_fixtures.dart';

class _FakeCreateMessage extends Fake implements CreateMessage {}

void main() {
  late MockServiMatchApi api;

  setUpAll(() {
    registerFallbackValue(_FakeCreateMessage());
    return initializeDateFormatting(kMarketLocale);
  });
  setUp(() => api = MockServiMatchApi());

  void stubList(Future<MessagePage> Function() answer) => when(
    () => api.listMessages('c1', cursor: any(named: 'cursor')),
  ).thenAnswer((_) => answer());

  Future<ProviderContainer> pump(WidgetTester tester) async {
    final container = ProviderContainer(overrides: chatOverrides(api));
    addTearDown(container.dispose);
    await pumpApp(
      tester,
      const ThreadScreen(
        conversationId: 'c1',
        counterpartName: 'Joana Sitoe',
        requestTitle: 'Fuga de água na cozinha',
      ),
      container: container,
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('chat_composer')), text);
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat_send')));
    await tester.pump();
  }

  testWidgets('mostra a mais recente em baixo e, sem saber quem sou, '
      'renderiza neutro (tudo à esquerda, sem Enviada/Lida)', (tester) async {
    stubList(
      () async => messagePage([
        message('m2', 'Combinado, até amanhã.', sender: meId),
        message('m1', 'Posso passar amanhã às 9h.'),
      ]),
    );
    await pump(tester);

    expect(find.text('Joana Sitoe'), findsOneWidget);
    expect(find.text('Fuga de água na cozinha'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Posso passar amanhã às 9h.')).dy <
          tester.getTopLeft(find.text('Combinado, até amanhã.')).dy,
      isTrue,
    );
    // Hora de Maputo; nenhum lado afirmado.
    expect(find.textContaining('10:00'), findsNWidgets(2));
    expect(find.textContaining('Enviada'), findsNothing);
    expect(find.textContaining('Lida'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Combinado, até amanhã.')).dx,
      tester.getTopLeft(find.text('Posso passar amanhã às 9h.')).dx,
    );
  });

  testWidgets('depois do primeiro envio aprende o users.id (senderId != sub) '
      'e alinha as minhas à direita', (tester) async {
    var serverHasSent = false;
    final sent = message('m3', 'Boa tarde', sender: meId);
    stubList(
      () async => messagePage([
        if (serverHasSent) sent,
        message('m2', 'Combinado, até amanhã.', sender: meId),
        message('m1', 'Posso passar amanhã às 9h.'),
      ]),
    );
    when(
      () => api.sendMessage(
        'c1',
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => sent);
    final container = await pump(tester);
    expect(container.read(chatKnownSenderIdProvider), isNull);

    serverHasSent = true;
    await type(tester, 'Boa tarde');
    await tester.pumpAndSettle();

    expect(container.read(chatKnownSenderIdProvider), meId);
    expect(find.textContaining('Enviada'), findsNWidgets(2));
    expect(
      tester.getTopLeft(find.text('Combinado, até amanhã.')).dx >
          tester.getTopLeft(find.text('Posso passar amanhã às 9h.')).dx,
      isTrue,
    );
  });

  testWidgets('primeira carga em erro: o poll não recarrega', (tester) async {
    var calls = 0;
    stubList(() async {
      calls++;
      throw problemError(403);
    });
    final container = await pump(tester);
    expect(calls, 1);

    await container.read(threadProvider('c1')).poll();
    await tester.pump();
    expect(calls, 1);

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(calls, 2);
  });

  testWidgets('403 subscription-required mostra "Ver subscrição"', (
    tester,
  ) async {
    stubList(() async => messagePage([message('m1', 'Olá!')]));
    when(
      () => api.sendMessage(
        'c1',
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer(
      (_) async =>
          throw problemError(
            403,
            type: 'https://errors.servimatch.pt/subscription-required',
          ),
    );
    await pump(tester);
    await type(tester, 'Olá a todos');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chat_subscribe')), findsOneWidget);
    expect(find.text('Ver subscrição'), findsOneWidget);
  });

  testWidgets('conversa sem mensagens mostra vazio e compositor', (
    tester,
  ) async {
    stubList(() async => messagePage([]));
    await pump(tester);

    expect(find.text('Ainda sem mensagens'), findsOneWidget);
    expect(find.byKey(const Key('chat_composer')), findsOneWidget);
  });

  testWidgets('erro offline ao carregar tem retry', (tester) async {
    var calls = 0;
    stubList(() async {
      if (calls++ == 0) throw offlineError();
      return messagePage([message('m1', 'Olá!')]);
    });
    await pump(tester);

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Olá!'), findsOneWidget);
  });

  testWidgets('enviar mostra pendente e o poll não duplica a enviada', (
    tester,
  ) async {
    final sent = message('m2', 'Boa tarde', sender: meId);
    var serverHasSent = false;
    stubList(
      () async => messagePage([
        if (serverHasSent) sent,
        message('m1', 'Olá, tudo bem?'),
      ]),
    );
    final send = Completer<Message>();
    when(
      () => api.sendMessage(
        'c1',
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) => send.future);
    final container = await pump(tester);

    await type(tester, '  Boa tarde ');
    expect(find.text('Boa tarde'), findsOneWidget);
    expect(find.text('A enviar…'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('chat_composer')))
          .controller!
          .text,
      isEmpty,
    );

    // O servidor aceita; o poll já a devolve — continua a haver uma só.
    serverHasSent = true;
    send.complete(sent);
    await tester.pumpAndSettle();
    expect(find.text('Boa tarde'), findsOneWidget);
    expect(find.text('A enviar…'), findsNothing);

    await container.read(threadProvider('c1')).poll();
    await tester.pumpAndSettle();
    expect(find.text('Boa tarde'), findsOneWidget);
    expect(find.text('Olá, tudo bem?'), findsOneWidget);

    final captured =
        verify(
              () => api.sendMessage(
                'c1',
                captureAny(),
                idempotencyKey: any(named: 'idempotencyKey'),
              ),
            ).captured.single
            as CreateMessage;
    expect(captured.body, 'Boa tarde');
  });

  testWidgets('falha de rede: retry com a MESMA Idempotency-Key', (
    tester,
  ) async {
    stubList(() async => messagePage([message('m1', 'Olá!')]));
    final keys = <String>[];
    var calls = 0;
    when(
      () => api.sendMessage(
        'c1',
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((invocation) async {
      keys.add(invocation.namedArguments[#idempotencyKey] as String);
      if (calls++ == 0) throw offlineError();
      return message('m2', 'Vou a caminho', sender: meId);
    });
    await pump(tester);

    await type(tester, 'Vou a caminho');
    await tester.pumpAndSettle();
    expect(find.textContaining('Não enviada'), findsOneWidget);
    expect(find.text('Vou a caminho'), findsOneWidget);

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(keys, hasLength(2));
    expect(keys[0], keys[1]);
    expect(find.textContaining('Não enviada'), findsNothing);
    expect(find.text('Vou a caminho'), findsOneWidget);
  });

  testWidgets('403 de subscrição: mostra a mensagem do servidor e a chave '
      'muda no retry (resposta definitiva)', (tester) async {
    stubList(() async => messagePage([message('m1', 'Olá!')]));
    final keys = <String>[];
    when(
      () => api.sendMessage(
        'c1',
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((invocation) async {
      keys.add(invocation.namedArguments[#idempotencyKey] as String);
      throw problemError(
        403,
        type: 'https://errors.servimatch.pt/subscription-required',
      );
    });
    await pump(tester);

    await type(tester, 'Olá a todos');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Precisas de uma subscrição ativa'),
      findsOneWidget,
    );

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(keys, hasLength(2));
    expect(keys[0], isNot(keys[1]));
  });

  testWidgets('o botão enviar fica desativado sem texto', (tester) async {
    stubList(() async => messagePage([]));
    await pump(tester);

    expect(
      tester.widget<IconButton>(find.byKey(const Key('chat_send'))).onPressed,
      isNull,
    );
    verifyNever(
      () => api.sendMessage(
        any(),
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );
  });

  testWidgets('o poll junta mensagens novas sem perder as páginas antigas', (
    tester,
  ) async {
    var newest = <Message>[message('m3', 'terceira'), message('m2', 'segunda')];
    when(() => api.listMessages('c1', cursor: any(named: 'cursor'))).thenAnswer(
      (invocation) async {
        final cursor = invocation.namedArguments[#cursor] as String?;
        return cursor == null
            ? messagePage(newest, next: 'older')
            : messagePage([message('m1', 'primeira')]);
      },
    );
    final container = await pump(tester);
    final thread = container.read(threadProvider('c1'));
    await thread.messages.loadMore();
    await tester.pumpAndSettle();
    expect(thread.messages.items.map((m) => m.id), ['m3', 'm2', 'm1']);

    newest = [message('m4', 'quarta'), ...newest];
    await thread.poll();
    await tester.pumpAndSettle();

    expect(thread.messages.items.map((m) => m.id), ['m4', 'm3', 'm2', 'm1']);
  });

  testWidgets('primeira carga falha, envio aceite: erro inline e o histórico '
      'carrega ao recuperar a rede', (tester) async {
    var online = false;
    stubList(() async {
      if (!online) throw offlineError();
      return messagePage([
        message('m2', 'Boa tarde', sender: meId),
        message('m1', 'Olá, tudo bem?'),
      ]);
    });
    when(
      () => api.sendMessage(
        'c1',
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async {
      online = true;
      return message('m2', 'Boa tarde', sender: meId);
    });
    await pump(tester);
    expect(find.text('Tentar novamente'), findsOneWidget);

    await type(tester, 'Boa tarde');
    await tester.pumpAndSettle();

    expect(find.text('Olá, tudo bem?'), findsOneWidget);
    expect(find.text('Boa tarde'), findsOneWidget);
  });

  testWidgets('com mensagem local e carga em erro, o retry fica visível', (
    tester,
  ) async {
    stubList(() async => throw offlineError());
    when(
      () => api.sendMessage(
        'c1',
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => throw offlineError());
    await pump(tester);
    await type(tester, 'Olá');
    await tester.pumpAndSettle();

    expect(find.text('Olá'), findsOneWidget);
    // Retry da carga e retry do envio.
    expect(find.text('Tentar novamente'), findsNWidgets(2));
  });

  testWidgets('403 simples não mostra "Ver subscrição"', (tester) async {
    stubList(() async => messagePage([message('m1', 'Olá!')]));
    when(
      () => api.sendMessage(
        'c1',
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => throw problemError(403));
    await pump(tester);
    await type(tester, 'Olá a todos');
    await tester.pumpAndSettle();

    expect(find.textContaining('Não enviada'), findsOneWidget);
    expect(find.byKey(const Key('chat_subscribe')), findsNothing);
  });

  test('o id aprendido limpa-se quando o utilizador muda', () {
    final subject = StateProvider<String?>((ref) => 'kc-1');
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(() => _FakeAuth(subject)),
      ],
    );
    addTearDown(container.dispose);
    container.read(chatKnownSenderIdProvider.notifier).state = meId;
    expect(container.read(chatKnownSenderIdProvider), meId);

    container.read(subject.notifier).state = null; // logout
    expect(container.read(chatKnownSenderIdProvider), isNull);
  });
}

class _FakeAuth extends AuthController {
  _FakeAuth(this._subject);

  final StateProvider<String?> _subject;

  @override
  AuthState build() {
    final sub = ref.watch(_subject);
    return sub == null
        ? const AuthState.unauthenticated()
        : AuthState.authenticated(
          user: AppUser(subject: sub),
          accessToken: 't',
          accessTokenExpiry: DateTime.utc(2100),
        );
  }
}
