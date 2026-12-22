import 'package:json_annotation/json_annotation.dart';

/// Espelha o enum inline `Booking.status` de docs/api/openapi.yaml.
/// Ver nota sobre [unknown] em `request_status.dart`.
@JsonEnum(valueField: 'wireValue')
enum BookingStatus {
  confirmed('CONFIRMED'),
  inProgress('IN_PROGRESS'),
  completed('COMPLETED'),
  cancelled('CANCELLED'),
  noShow('NO_SHOW'),
  unknown('__unknown__');

  const BookingStatus(this.wireValue);

  /// Valor de fio do contrato (fonte única: serialização JSON e `@Query`).
  final String wireValue;

  /// Valor para enviar ao servidor (corpo ou query). Um `unknown` só existe
  /// ao ler respostas: enviá-lo é um erro de programação.
  String get outboundValue => this == BookingStatus.unknown
      ? throw ArgumentError.value(this, 'BookingStatus', 'valor desconhecido não se envia')
      : wireValue;
}
