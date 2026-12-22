import 'package:freezed_annotation/freezed_annotation.dart';

part 'create_review.freezed.dart';
part 'create_review.g.dart';

/// Espelha o schema `CreateReview` (body de `POST /v1/reviews`).
@freezed
class CreateReview with _$CreateReview {
  @JsonSerializable(includeIfNull: false)
  const factory CreateReview({
    required String bookingId,
    required String targetId,
    required int rating,
    String? comment,
  }) = _CreateReview;

  factory CreateReview.fromJson(Map<String, dynamic> json) =>
      _$CreateReviewFromJson(json);
}
