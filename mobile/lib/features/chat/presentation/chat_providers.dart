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

/// `sub` do utilizador autenticado = `senderId` das suas mensagens (o web
/// compara da mesma forma). Só serve para alinhar balões; não é autoridade.
final chatCurrentUserIdProvider = Provider<String?>(
  (ref) => switch (ref.watch(authControllerProvider)) {
    AuthStateAuthenticated(:final user) => user.subject,
    _ => null,
  },
);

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
      ),
    );
