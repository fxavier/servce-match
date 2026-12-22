import 'package:json_annotation/json_annotation.dart';

/// Espelha o enum inline `Booking.status` de docs/api/openapi.yaml.
/// Ver nota sobre [unknown] em `request_status.dart`.
enum BookingStatus {
  @JsonValue('CONFIRMED')
  confirmed,
  @JsonValue('IN_PROGRESS')
  inProgress,
  @JsonValue('COMPLETED')
  completed,
  @JsonValue('CANCELLED')
  cancelled,
  @JsonValue('NO_SHOW')
  noShow,
  @JsonValue('__unknown__')
  unknown,
}
