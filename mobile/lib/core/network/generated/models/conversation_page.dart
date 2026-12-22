import 'package:freezed_annotation/freezed_annotation.dart';

import 'conversation_summary.dart';
import 'page_meta.dart';

part 'conversation_page.freezed.dart';
part 'conversation_page.g.dart';

/// Espelha o schema `ConversationPage` (envelope de cursor `{ items, page }`).
@freezed
class ConversationPage with _$ConversationPage {
  const factory ConversationPage({
    required List<ConversationSummary> items,
    required PageMeta page,
  }) = _ConversationPage;

  factory ConversationPage.fromJson(Map<String, dynamic> json) =>
      _$ConversationPageFromJson(json);
}
