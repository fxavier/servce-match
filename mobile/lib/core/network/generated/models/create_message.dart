import 'package:freezed_annotation/freezed_annotation.dart';

part 'create_message.freezed.dart';
part 'create_message.g.dart';

/// Espelha o schema `CreateMessage` (body de `POST .../messages`).
@freezed
class CreateMessage with _$CreateMessage {
  @JsonSerializable(includeIfNull: false)
  const factory CreateMessage({
    required String body,
    @Default(<String>[]) List<String> attachmentIds,
  }) = _CreateMessage;

  factory CreateMessage.fromJson(Map<String, dynamic> json) =>
      _$CreateMessageFromJson(json);
}
