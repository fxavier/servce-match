import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/features/chat/data/chat_repository.dart';
import 'package:mobile/features/chat/presentation/chat_providers.dart';
import 'package:mobile/features/chat/presentation/conversations_screen.dart';
import 'package:mobile/features/chat/presentation/thread_controller.dart';
import 'package:mobile/features/chat/presentation/thread_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../test/features/chat/chat_fixtures.dart';
import '../golden_harness.dart';

class _MockChatRepository extends Mock implements ChatRepository {}

/// Goldens do chat: lista de conversas e conversa (com uma mensagem a
/// enviar e outra falhada), na matriz completa.
void main() {
  setUpAll(() => initializeDateFormatting(kMarketLocale));

  final listApi = MockServiMatchApi();
  when(
    () => listApi.listConversations(cursor: any(named: 'cursor')),
  ).thenAnswer(
    (_) async => conversationPage([
      conversation(
        'c1',
        unread: 3,
        at: DateTime.utc(2026, 1, 2, 8, 5),
        preview: 'Posso passar amanhã às 9h para ver a torneira.',
      ),
      conversation(
        'c2',
        name: 'Carlos Mondlane',
        title: 'Pintura da sala de estar com duas demãos',
        preview: 'Obrigado, fica combinado.',
        at: DateTime.utc(2026, 1, 1, 15, 30),
      ),
      conversation(
        'c3',
        name: 'Ana Machava',
        title: 'Montagem de roupeiro',
        preview: null,
      ),
    ]),
  );
  goldenMatrix(
    'conversations',
    () => const ConversationsScreen(),
    scrollable: false,
    overrides: chatOverrides(listApi),
  );

  final repo = _MockChatRepository();
  when(() => repo.listMessages('c1', cursor: any(named: 'cursor'))).thenAnswer(
    (_) async => messagePage([
      message(
        'm3',
        'Combinado, até amanhã.',
        sender: meId,
        at: DateTime.utc(2026, 1, 2, 9, 2),
        readAt: DateTime.utc(2026, 1, 2, 9, 5),
      ),
      message(
        'm2',
        'Posso passar amanhã às 9h para ver a torneira e trazer o material.',
        at: DateTime.utc(2026, 1, 2, 9),
      ),
      message(
        'm1',
        'Bom dia! Vi o seu pedido.',
        at: DateTime.utc(2026, 1, 2, 8, 55),
      ),
    ]),
  );
  when(
    () => repo.sendMessage(
      any(),
      any(),
      idempotencyKey: any(named: 'idempotencyKey'),
    ),
  ).thenAnswer((_) async => throw offlineError());
  goldenMatrix(
    'thread',
    () => const ThreadScreen(
      conversationId: 'c1',
      counterpartName: 'Joana Sitoe',
      requestTitle: 'Fuga de água na cozinha',
    ),
    scrollable: false,
    overrides: [
      ...chatOverrides(listApi),
      chatKnownSenderIdProvider.overrideWith((ref) => meId),
      threadProvider('c1').overrideWith(
        (ref) =>
            ThreadController(repository: repo, conversationId: 'c1')
              ..send('Vou a caminho, chego em 10 minutos.'),
      ),
    ],
  );
}
