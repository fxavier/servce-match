import 'package:freezed_annotation/freezed_annotation.dart';

part 'review.freezed.dart';
part 'review.g.dart';

/// Espelha o schema `Review`.
@freezed
class Review with _$Review {
  const factory Review({
    required String id,
    required String bookingId,
    required String authorId,
    required String targetId,
    required int rating,
    String? comment,
    required DateTime createdAt,
  }) = _Review;

  factory Review.fromJson(Map<String, dynamic> json) =>
      _$ReviewFromJson(json);
}
