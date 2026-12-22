import 'package:freezed_annotation/freezed_annotation.dart';

import 'booking_status.dart';

part 'booking.freezed.dart';
part 'booking.g.dart';

/// Espelha o schema `Booking`.
@freezed
class Booking with _$Booking {
  const factory Booking({
    required String id,
    required String proposalId,
    DateTime? scheduledStart,
    DateTime? scheduledEnd,
    @JsonKey(unknownEnumValue: BookingStatus.unknown)
    required BookingStatus status,
    DateTime? completedAt,
  }) = _Booking;

  factory Booking.fromJson(Map<String, dynamic> json) =>
      _$BookingFromJson(json);
}
