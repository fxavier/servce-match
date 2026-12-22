import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/models/auth_state.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../shared/pagination/paginated_controller.dart';
import '../data/chat_repository.dart';
import 'thread_controller.dart';

/// Intervalo do polling da conversa aberta. Sobrepõe-se com `Duration.zero`
/// nos testes (desativa).
final threadPollIntervalProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 5),
);

/// Intervalo do polling da lista de conversas (menos urgente).
final conversationsPollIntervalProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 15),
);

/// `users.id` do utilizador autenticado, **aprendido** do `senderId` devolvido
/// por um `sendMessage` bem-sucedido (201). Só em memória, vida da sessão:
/// reinicia quando o `sub` muda ou a sessão termina.
///
/// ponytail: lacuna de contrato. `Message.senderId` é o `users.id` interno e
/// o contrato não o expõe ao próprio (sem `/me`, sem `Message.mine`). O `sub`
/// do JWT NÃO é esse id e nunca se compara com `senderId`. Pedido ao
/// `api-contract`: `Message.mine: boolean` (aditivo) ou um id do chamador.
/// Quando existir, apagar este provider.
final chatKnownSenderIdProvider = StateProvider<String?>((ref) {
  ref.watch(
    authControllerProvider.select(
      (s) => s is AuthStateAuthenticated ? s.user.subject : null,
    ),
  );
  return null;
});

/// Conversas do utilizador, por cursor. Ordenadas por atividade pelo
/// servidor: o polling usa `refresh()`, nunca `mergeFirstPage`.
final conversationsProvider = ChangeNotifierProvider.autoDispose<
  PaginatedController<ConversationSummary>
>((ref) {
  final repository = ref.watch(chatRepositoryProvider);
  return PaginatedController<ConversationSummary>(
    fetchPage: (cursor) async {
      final page = await repository.listConversations(cursor: cursor);
      return PageResult(items: page.items, nextCursor: page.page.nextCursor);
    },
  );
});

/// Uma conversa aberta (mensagens + envio). Vive enquanto o ecrã existir.
final threadProvider = ChangeNotifierProvider.autoDispose
    .family<ThreadController, String>(
      (ref, conversationId) => ThreadController(
        repository: ref.watch(chatRepositoryProvider),
        conversationId: conversationId,
        onSenderLearned: (id) {
          if (ref.exists(chatKnownSenderIdProvider)) {
            ref.read(chatKnownSenderIdProvider.notifier).state = id;
          }
        },
      ),
    );
