import 'package:freezed_annotation/freezed_annotation.dart';

part 'review_with_author.freezed.dart';
part 'review_with_author.g.dart';

/// Espelha o schema `ReviewWithAuthor`: autor PII-reduzido ("Mariana C.").
/// `providerResponse` e `null` por desenho ate a coluna existir.
@freezed
class ReviewWithAuthor with _$ReviewWithAuthor {
  const factory ReviewWithAuthor({
    required String id,
    required String authorName,
    required String authorAvatarSeed,
    required String targetId,
    required int rating,
    String? comment,
    required DateTime createdAt,
    String? providerResponse,
  }) = _ReviewWithAuthor;

  factory ReviewWithAuthor.fromJson(Map<String, dynamic> json) =>
      _$ReviewWithAuthorFromJson(json);
}
