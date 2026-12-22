import 'package:json_annotation/json_annotation.dart';

/// Espelha o enum inline `SubscriptionPlan.interval` de docs/api/openapi.yaml.
/// Ver nota sobre [unknown] em `request_status.dart`.
enum PlanInterval {
  @JsonValue('MONTHLY')
  monthly,
  @JsonValue('__unknown__')
  unknown,
}
