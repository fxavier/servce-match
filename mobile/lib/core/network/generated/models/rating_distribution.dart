import 'package:freezed_annotation/freezed_annotation.dart';

part 'rating_distribution.freezed.dart';
part 'rating_distribution.g.dart';

/// Espelha o schema `RatingDistribution`: contagem de avaliacoes por numero
/// de estrelas (as chaves JSON sao "5" ... "1").
@freezed
class RatingDistribution with _$RatingDistribution {
  const factory RatingDistribution({
    @JsonKey(name: '5') required int fiveStars,
    @JsonKey(name: '4') required int fourStars,
    @JsonKey(name: '3') required int threeStars,
    @JsonKey(name: '2') required int twoStars,
    @JsonKey(name: '1') required int oneStar,
  }) = _RatingDistribution;

  factory RatingDistribution.fromJson(Map<String, dynamic> json) =>
      _$RatingDistributionFromJson(json);
}
