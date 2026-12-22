import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/l10n/generated/app_localizations.dart';
import 'package:mobile/shared/widgets/status_badge.dart';

import '../../widget_helpers/pump_app.dart';

/// Rótulo pt de cada valor de enum "de estado": nunca o valor cru, e
/// `unknown` -> "Estado desconhecido".
void main() {
  Future<AppLocalizations> pumpBadges(
    WidgetTester tester,
    StatusBadge Function(AppLocalizations l10n) build,
  ) async {
    late AppLocalizations l10n;
    await pumpApp(
      tester,
      Builder(
        builder: (context) {
          l10n = AppLocalizations.of(context);
          return Scaffold(body: Center(child: build(l10n)));
        },
      ),
    );
    return l10n;
  }

  const bookingLabels = {
    BookingStatus.confirmed: 'Confirmada',
    BookingStatus.inProgress: 'Em curso',
    BookingStatus.completed: 'Concluída',
    BookingStatus.cancelled: 'Cancelada',
    BookingStatus.noShow: 'Não compareceu',
    BookingStatus.unknown: 'Estado desconhecido',
  };
  for (final entry in bookingLabels.entries) {
    testWidgets('StatusBadge.booking(${entry.key.name}) -> ${entry.value}', (
      tester,
    ) async {
      await pumpBadges(tester, (l10n) => StatusBadge.booking(l10n, entry.key));
      expect(find.text(entry.value), findsOneWidget);
      expect(find.textContaining('NO_SHOW'), findsNothing);
    });
  }

  const chargeLabels = {
    ChargeAttemptStatus.pushSent: 'Pedido enviado',
    ChargeAttemptStatus.alreadyPending: 'Pedido em curso',
    ChargeAttemptStatus.payerRejected: 'Pagamento recusado',
    ChargeAttemptStatus.outcomeUnknown: 'Por confirmar',
    ChargeAttemptStatus.unknown: 'Estado desconhecido',
  };
  for (final entry in chargeLabels.entries) {
    testWidgets(
      'StatusBadge.chargeAttempt(${entry.key.name}) -> ${entry.value}',
      (tester) async {
        await pumpBadges(
          tester,
          (l10n) => StatusBadge.chargeAttempt(l10n, entry.key),
        );
        expect(find.text(entry.value), findsOneWidget);
      },
    );
  }

  test('há rótulo para todos os valores dos enums de estado', () {
    expect(bookingLabels.keys, containsAll(BookingStatus.values));
    expect(chargeLabels.keys, containsAll(ChargeAttemptStatus.values));
  });
}
