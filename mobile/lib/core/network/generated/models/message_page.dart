import 'package:freezed_annotation/freezed_annotation.dart';

import 'message.dart';
import 'page_meta.dart';

part 'message_page.freezed.dart';
part 'message_page.g.dart';

/// Espelha o schema `MessagePage` (envelope de cursor `{ items, page }`).
@freezed
class MessagePage with _$MessagePage {
  const factory MessagePage({
    required List<Message> items,
    required PageMeta page,
  }) = _MessagePage;

  factory MessagePage.fromJson(Map<String, dynamic> json) =>
      _$MessagePageFromJson(json);
}
