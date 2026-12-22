import 'package:freezed_annotation/freezed_annotation.dart';

import 'booking_status.dart';

part 'booking_detail.freezed.dart';
part 'booking_detail.g.dart';

/// Espelha o schema `BookingDetail` (`allOf` `Booking` + extras), achatado.
/// `counterpartUserId` e um `users.id` - e o `targetId` de `POST /v1/reviews`.
@freezed
class BookingDetail with _$BookingDetail {
  const factory BookingDetail({
    required String id,
    required String proposalId,
    DateTime? scheduledStart,
    DateTime? scheduledEnd,
    @JsonKey(unknownEnumValue: BookingStatus.unknown)
    required BookingStatus status,
    DateTime? completedAt,
    required String requestTitle,
    required String counterpartUserId,
    required String counterpartName,
    required bool canReview,
  }) = _BookingDetail;

  factory BookingDetail.fromJson(Map<String, dynamic> json) =>
      _$BookingDetailFromJson(json);
}
