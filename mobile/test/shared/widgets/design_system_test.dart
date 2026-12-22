import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/l10n/generated/app_localizations_pt.dart';
import 'package:mobile/shared/widgets/app_button.dart';
import 'package:mobile/shared/widgets/app_text_field.dart';
import 'package:mobile/shared/widgets/confirm_sheet.dart';
import 'package:mobile/shared/widgets/money_text.dart';
import 'package:mobile/shared/widgets/request_status_stepper.dart';
import 'package:mobile/shared/widgets/searchable_picker_sheet.dart';
import 'package:mobile/shared/widgets/segmented_choice.dart';
import 'package:mobile/shared/widgets/status_badge.dart';

import '../../widget_helpers/pump_app.dart';

/// `intl` formata com espaços insecáveis; os testes comparam com espaços.
String _plain(String s) => s.replaceAll(' ', ' ').replaceAll(' ', ' ');

void main() {
  final l10n = AppLocalizationsPt();

  group('StatusBadge', () {
    final rawEnum = RegExp(r'^[A-Z_]+$');

    test('nenhum estado de pedido mostra o valor cru do enum', () {
      for (final status in RequestStatus.values) {
        final label = StatusBadge.request(l10n, status).label;
        expect(label, isNot(matches(rawEnum)), reason: '$status');
        expect(label, isNotEmpty);
      }
      expect(
        StatusBadge.request(l10n, RequestStatus.inNegotiation).label,
        'Em negociação',
      );
    });

    test('estados de proposta e de subscrição têm rótulo pt', () {
      for (final status in ProposalStatus.values) {
        expect(StatusBadge.proposal(l10n, status).label, isNot(matches(rawEnum)));
      }
      for (final status in SubscriptionStatus.values) {
        expect(
          StatusBadge.subscription(l10n, status).label,
          isNot(matches(rawEnum)),
        );
      }
      expect(
        StatusBadge.proposal(l10n, ProposalStatus.superseded).label,
        'Substituída',
      );
      expect(
        StatusBadge.subscription(l10n, SubscriptionStatus.pastDue).label,
        'Pagamento em atraso',
      );
      expect(
        StatusBadge.request(l10n, RequestStatus.unknown).label,
        'Estado desconhecido',
      );
    });
  });

  group('MoneyText', () {
    testWidgets('formata pt-MZ como o ADR-0017 (1200,00 MTn)', (tester) async {
      await pumpApp(
        tester,
        const MoneyText(Money(amountCents: 120000, currency: 'MZN')),
      );
      final text = tester.widget<Text>(find.byType(Text)).data!;
      expect(_plain(text), '1200,00 MTn');
    });

    testWidgets('não transborda em 360 dp com texto a 200% (caso de erro)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpApp(
        tester,
        const Scaffold(
          body: SizedBox(
            width: 160,
            child: MoneyText(
              Money(amountCents: 123456789900, currency: 'MZN'),
              large: true,
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('SearchablePickerSheet', () {
    test('pesquisa ignora maiúsculas e acentos', () {
      expect(SearchablePickerSheet.fold('Zambézia'), 'zambezia');
      expect(SearchablePickerSheet.fold('Inhambane, Maxixe'), 'inhambane, maxixe');
      expect(SearchablePickerSheet.fold('Canalização'), 'canalizacao');
    });

    testWidgets('filtra e devolve o item escolhido', (tester) async {
      String? picked;
      await pumpApp(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => picked = await SearchablePickerSheet.show(
                context,
                title: 'Província',
                items: const ['Maputo', 'Zambézia', 'Nampula'],
                labelOf: (s) => s,
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('pickerSearchField')), 'zambe');
      await tester.pumpAndSettle();
      expect(find.text('Maputo'), findsNothing);

      await tester.tap(find.text('Zambézia'));
      await tester.pumpAndSettle();
      expect(picked, 'Zambézia');
    });

    testWidgets('pesquisa sem resultados mostra a mensagem', (tester) async {
      await pumpApp(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => SearchablePickerSheet.show(
                context,
                title: 'Distrito',
                items: const ['KaMpfumo'],
                labelOf: (s) => s,
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('pickerSearchField')), 'xyz');
      await tester.pumpAndSettle();
      expect(find.text(l10n.pickerNoResults), findsOneWidget);
    });
  });

  group('ConfirmSheet', () {
    Future<bool?> open(WidgetTester tester, String buttonKey) async {
      bool? result;
      await pumpApp(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => result = await ConfirmSheet.show(
                context,
                title: 'Aceitar este orçamento?',
                message: 'Esta ação não pode ser desfeita.',
                confirmLabel: 'Aceitar',
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(buttonKey)));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('confirmar devolve true', (tester) async {
      expect(await open(tester, 'confirmSheetConfirm'), isTrue);
    });

    testWidgets('cancelar devolve false (caso de erro)', (tester) async {
      expect(await open(tester, 'confirmSheetCancel'), isFalse);
    });
  });

  group('AppTextField', () {
    testWidgets('o rótulo é o nome acessível e o erro aparece por baixo', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final formKey = GlobalKey<FormState>();
      await pumpApp(
        tester,
        Scaffold(
          body: Form(
            key: formKey,
            child: AppTextField(
              label: 'Título',
              required: true,
              validator: (v) => (v ?? '').isEmpty ? 'Campo obrigatório.' : null,
            ),
          ),
        ),
      );

      expect(find.bySemanticsLabel(RegExp('Título')), findsWidgets);
      expect(find.text('Campo obrigatório.'), findsNothing);
      formKey.currentState!.validate();
      await tester.pump();
      expect(find.text('Campo obrigatório.'), findsOneWidget);
      handle.dispose();
    });
  });

  group('AppButton', () {
    testWidgets('loading desativa o botão e mantém o alvo de toque ≥ 48', (
      tester,
    ) async {
      var taps = 0;
      await pumpApp(
        tester,
        Scaffold(
          body: Center(
            child: AppButton(label: 'Publicar', loading: true, onPressed: () => taps++),
          ),
        ),
      );
      await tester.tap(find.text('Publicar'), warnIfMissed: false);
      expect(taps, 0);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(tester.getSize(find.byType(FilledButton)).height, greaterThanOrEqualTo(48));
    });

    testWidgets('caminho principal: toque chama onPressed', (tester) async {
      var taps = 0;
      await pumpApp(
        tester,
        Scaffold(
          body: Center(
            child: AppButton(
              label: 'Seguinte',
              variant: AppButtonVariant.secondary,
              onPressed: () => taps++,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Seguinte'));
      expect(taps, 1);
    });
  });

  testWidgets('SegmentedChoice seleciona a opção tocada', (tester) async {
    UrgencyLevel? chosen;
    await pumpApp(
      tester,
      Scaffold(
        body: SegmentedChoice<UrgencyLevel>(
          options: const [UrgencyLevel.low, UrgencyLevel.urgent],
          selected: UrgencyLevel.low,
          labelOf: (u) => u == UrgencyLevel.low ? l10n.urgencyLow : l10n.urgencyUrgent,
          onChanged: (u) => chosen = u,
        ),
      ),
    );
    await tester.tap(find.text('Urgente'));
    expect(chosen, UrgencyLevel.urgent);
  });

  group('RequestStatusStepper', () {
    testWidgets('anuncia o passo atual', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        const Scaffold(
          body: RequestStatusStepper(status: RequestStatus.inNegotiation),
        ),
      );
      expect(
        find.bySemanticsLabel('Estado do pedido: Em negociação, passo 3 de 6'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('cancelado mostra só o badge (fora da sequência)', (tester) async {
      await pumpApp(
        tester,
        const Scaffold(body: RequestStatusStepper(status: RequestStatus.cancelled)),
      );
      expect(find.text('Pedido cancelado'), findsOneWidget);
      expect(find.textContaining('de 6'), findsNothing);
    });
  });
}
