import 'package:freezed_annotation/freezed_annotation.dart';

import 'image_ref.dart';

part 'message.freezed.dart';
part 'message.g.dart';

/// Espelha o schema `Message`.
@freezed
class Message with _$Message {
  const factory Message({
    required String id,
    required String conversationId,
    required String senderId,
    required String body,
    @Default(<ImageRef>[]) List<ImageRef> attachments,
    required DateTime sentAt,
    DateTime? readAt,
  }) = _Message;

  factory Message.fromJson(Map<String, dynamic> json) =>
      _$MessageFromJson(json);
}
