import 'package:freezed_annotation/freezed_annotation.dart';

import 'page_meta.dart';
import 'review_with_author.dart';

part 'review_with_author_page.freezed.dart';
part 'review_with_author_page.g.dart';

/// Espelha o schema `ReviewWithAuthorPage` (envelope de cursor `{ items, page }`).
@freezed
class ReviewWithAuthorPage with _$ReviewWithAuthorPage {
  const factory ReviewWithAuthorPage({
    required List<ReviewWithAuthor> items,
    required PageMeta page,
  }) = _ReviewWithAuthorPage;

  factory ReviewWithAuthorPage.fromJson(Map<String, dynamic> json) =>
      _$ReviewWithAuthorPageFromJson(json);
}
