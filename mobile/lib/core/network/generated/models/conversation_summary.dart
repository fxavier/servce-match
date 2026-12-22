import 'package:freezed_annotation/freezed_annotation.dart';

part 'conversation_summary.freezed.dart';
part 'conversation_summary.g.dart';

/// Espelha o schema `ConversationSummary` (item de `GET /v1/conversations`).
/// `lastMessagePreview`/`lastMessageAt` sao `null` antes da primeira mensagem.
@freezed
class ConversationSummary with _$ConversationSummary {
  const factory ConversationSummary({
    required String id,
    required String counterpartName,
    required String counterpartAvatarSeed,
    required String? lastMessagePreview,
    required DateTime? lastMessageAt,
    required int unreadCount,
    required String requestTitle,
  }) = _ConversationSummary;

  factory ConversationSummary.fromJson(Map<String, dynamic> json) =>
      _$ConversationSummaryFromJson(json);
}
