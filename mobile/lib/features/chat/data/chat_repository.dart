import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/network/generated/models/models.dart';

/// Chamadas do chat sobre o cliente gerado. Sem estado: a chave de
/// idempotência vive com a intenção de envio (`ThreadController`).
class ChatRepository {
  ChatRepository(this._ref);

  final Ref _ref;

  Future<ConversationPage> listConversations({String? cursor}) =>
      _ref.read(serviMatchApiProvider).listConversations(cursor: cursor);

  Future<MessagePage> listMessages(String conversationId, {String? cursor}) =>
      _ref
          .read(serviMatchApiProvider)
          .listMessages(conversationId, cursor: cursor);

  Future<Message> sendMessage(
    String conversationId,
    String body, {
    required String idempotencyKey,
  }) => _ref
      .read(serviMatchApiProvider)
      .sendMessage(
        conversationId,
        CreateMessage(body: body),
        idempotencyKey: idempotencyKey,
      );
}

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(ref),
);
