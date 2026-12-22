import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/config/version_gate.dart';
import 'package:mobile/core/network/generated/models/models.dart';

import '../../widget_helpers/pump_app.dart';

void main() {
  Future<void> pumpGate(WidgetTester tester, VersionStatus status) async {
    await pumpApp(
      tester,
      const VersionGate(child: Scaffold(body: Text('conteúdo da app'))),
      overrides: [versionStatusProvider.overrideWith((ref) async => status)],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('OK deixa passar sem aviso (caminho principal)', (tester) async {
    await pumpGate(tester, const VersionStatus(status: AppUpdateState.ok));
    expect(find.text('conteúdo da app'), findsOneWidget);
    expect(find.byKey(const Key('updateRecommendedBanner')), findsNothing);
  });

  testWidgets('UPDATE_REQUIRED bloqueia e só oferece a loja', (tester) async {
    await pumpGate(
      tester,
      const VersionStatus(
        status: AppUpdateState.updateRequired,
        storeUrl: 'https://play.google.com/store/apps/details?id=pt.servimatch',
      ),
    );
    expect(find.text('conteúdo da app'), findsNothing);
    expect(find.text('Atualização necessária'), findsOneWidget);
    expect(find.byKey(const Key('updateNowButton')), findsOneWidget);
  });

  testWidgets('UPDATE_RECOMMENDED mostra aviso dispensável', (tester) async {
    await pumpGate(
      tester,
      const VersionStatus(status: AppUpdateState.updateRecommended),
    );
    expect(find.text('conteúdo da app'), findsOneWidget);
    expect(find.byKey(const Key('updateRecommendedBanner')), findsOneWidget);

    await tester.tap(find.byKey(const Key('updateLaterButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('updateRecommendedBanner')), findsNothing);
    expect(find.text('conteúdo da app'), findsOneWidget);
  });

  testWidgets('falha ao verificar falha aberto (caso de erro)', (tester) async {
    await pumpApp(
      tester,
      const VersionGate(child: Scaffold(body: Text('conteúdo da app'))),
      overrides: [
        versionStatusProvider.overrideWith((ref) => throw Exception('rede')),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text('conteúdo da app'), findsOneWidget);
  });
}
