import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/l10n/generated/app_localizations.dart';
import 'package:mobile/shared/widgets/urgency_label.dart';

import '../../widget_helpers/pump_app.dart';

void main() {
  testWidgets('cada urgência tem rótulo; unknown não passa por "Urgente"', (
    tester,
  ) async {
    late AppLocalizations l10n;
    await pumpApp(
      tester,
      Builder(
        builder: (context) {
          l10n = AppLocalizations.of(context);
          return const SizedBox();
        },
      ),
    );

    expect(urgencyLabel(l10n, UrgencyLevel.urgent), 'Urgente');
    expect(urgencyLabel(l10n, UrgencyLevel.low), l10n.urgencyLow);
    expect(urgencyLabel(l10n, UrgencyLevel.unknown), 'Estado desconhecido');
  });
}
