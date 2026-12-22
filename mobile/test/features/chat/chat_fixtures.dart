import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/features/chat/presentation/chat_providers.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';

class MockServiMatchApi extends Mock implements ServiMatchApi {}

const meId = 'user-me';
const otherId = 'user-other';

ConversationSummary conversation(
  String id, {
  String name = 'Joana Sitoe',
  String title = 'Fuga de água na cozinha',
  String? preview = 'Posso passar amanhã às 9h.',
  DateTime? at,
  int unread = 0,
}) => ConversationSummary(
  id: id,
  counterpartName: name,
  counterpartAvatarSeed: 'seed-$id',
  lastMessagePreview: preview,
  lastMessageAt: preview == null ? null : (at ?? DateTime.utc(2026, 1, 2, 8)),
  unreadCount: unread,
  requestTitle: title,
);

Message message(
  String id,
  String body, {
  String sender = otherId,
  DateTime? at,
  DateTime? readAt,
}) => Message(
  id: id,
  conversationId: 'c1',
  senderId: sender,
  body: body,
  sentAt: at ?? DateTime.utc(2026, 1, 2, 8),
  readAt: readAt,
);

MessagePage messagePage(List<Message> items, {String? next}) =>
    MessagePage(items: items, page: PageMeta(nextCursor: next));

ConversationPage conversationPage(
  List<ConversationSummary> items, {
  String? next,
}) => ConversationPage(items: items, page: PageMeta(nextCursor: next));

DioException offlineError() => DioException(
  requestOptions: RequestOptions(),
  type: DioExceptionType.connectionError,
  error: const OfflineException(),
);

DioException problemError(int status, {String? type}) => DioException(
  requestOptions: RequestOptions(),
  type: DioExceptionType.badResponse,
  error: ServerProblemException(
    ProblemDetails(type: type, title: 'Erro', status: status),
    statusCode: status,
  ),
);

/// Overrides herméticos: API falsa, online e polling desligado. [meId] é o
/// `users.id` do utilizador nas mensagens; o `sub` do JWT é outro.
List<Override> chatOverrides(ServiMatchApi api) => [
  serviMatchApiProvider.overrideWithValue(api),
  isOnlineProvider.overrideWithValue(true),
  threadPollIntervalProvider.overrideWithValue(Duration.zero),
  conversationsPollIntervalProvider.overrideWithValue(Duration.zero),
];
