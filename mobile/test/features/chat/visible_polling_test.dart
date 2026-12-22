import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/chat/presentation/visible_polling.dart';

void main() {
  testWidgets('só faz poll com o ecrã à vista (outra rota por cima pausa)', (
    tester,
  ) async {
    var ticks = 0;
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: VisiblePolling(
          interval: const Duration(seconds: 1),
          onTick: () => ticks++,
          child: const Scaffold(),
        ),
      ),
    );

    await tester.pump(const Duration(seconds: 1));
    expect(ticks, 1);

    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold()),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    expect(ticks, 1);

    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(ticks, greaterThan(1));
  });

  testWidgets('Duration.zero desativa o polling', (tester) async {
    var ticks = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: VisiblePolling(
          interval: Duration.zero,
          onTick: () => ticks++,
          child: const Scaffold(),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 30));
    expect(ticks, 0);
  });
}
