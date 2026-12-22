import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/shared/polling/app_poller.dart';

void setLifecycle(WidgetTester tester, AppLifecycleState state) =>
    tester.binding.handleAppLifecycleStateChanged(state);

void main() {
  const every = Duration(seconds: 10);

  testWidgets('chama o callback a cada intervalo, não ao arrancar', (
    tester,
  ) async {
    var calls = 0;
    final poller = AppPoller(interval: every, callback: () => calls++)
      ..start();

    expect(calls, 0);
    await tester.pump(every);
    expect(calls, 1);
    await tester.pump(every * 2);
    expect(calls, 3);
    poller.dispose(); // antes do fim: o teste não aceita timers pendentes
  });

  testWidgets('pára em paused/hidden e retoma em resumed', (tester) async {
    var calls = 0;
    final poller = AppPoller(interval: every, callback: () => calls++)
      ..start();

    setLifecycle(tester, AppLifecycleState.inactive);
    await tester.pump(every);
    expect(calls, 1, reason: 'inactive é transitório: continua');

    setLifecycle(tester, AppLifecycleState.paused);
    expect(poller.isActive, isFalse);
    await tester.pump(every * 5);
    expect(calls, 1, reason: 'em segundo plano não corre');

    setLifecycle(tester, AppLifecycleState.hidden);
    await tester.pump(every);
    expect(calls, 1);

    setLifecycle(tester, AppLifecycleState.resumed);
    expect(poller.isActive, isTrue);
    await tester.pump(every);
    expect(calls, 2);
    poller.dispose(); // antes do fim: o teste não aceita timers pendentes
  });

  testWidgets('runOnResume chama uma vez ao voltar ao primeiro plano', (
    tester,
  ) async {
    var calls = 0;
    final poller = AppPoller(
      interval: every,
      callback: () => calls++,
      runOnResume: true,
    )..start();

    setLifecycle(tester, AppLifecycleState.paused);
    setLifecycle(tester, AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, 1);
    poller.dispose(); // antes do fim: o teste não aceita timers pendentes
  });

  testWidgets('Duration.zero desativa', (tester) async {
    var calls = 0;
    final poller = AppPoller(interval: Duration.zero, callback: () => calls++)
      ..start();

    expect(poller.isActive, isFalse);
    await tester.pump(const Duration(minutes: 5));
    expect(calls, 0);
    poller.dispose(); // antes do fim: o teste não aceita timers pendentes
  });

  testWidgets('não empilha chamadas e um erro não pára o polling', (
    tester,
  ) async {
    var started = 0;
    final gate = Completer<void>();
    final poller = AppPoller(
      interval: every,
      callback: () async {
        started++;
        await gate.future;
        throw StateError('falha de rede');
      },
    )..start();

    await tester.pump(every * 3);
    expect(started, 1, reason: 'o 1.º ainda não terminou: saltam-se os ticks');

    gate.complete();
    await tester.pump();
    await tester.pump(every);
    expect(started, 2, reason: 'o erro foi engolido e o polling continua');
    poller.dispose(); // antes do fim: o teste não aceita timers pendentes
  });

  testWidgets('dispose pára tudo', (tester) async {
    var calls = 0;
    final poller = AppPoller(interval: every, callback: () => calls++)
      ..start();
    poller.dispose();

    await tester.pump(every * 3);
    expect(calls, 0);
    setLifecycle(tester, AppLifecycleState.resumed);
    await tester.pump(every);
    expect(calls, 0);
  });

  testWidgets('Polling widget: corre enquanto montado e pára ao sair', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Polling(
          interval: every,
          onTick: () => calls++,
          child: const Text('x'),
        ),
      ),
    );
    await tester.pump(every);
    expect(calls, 1);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(every * 3);
    expect(calls, 1);
  });

  testWidgets('pollWhileAlive pára quando o provider é destruído', (
    tester,
  ) async {
    var calls = 0;
    final provider = Provider.autoDispose<int>((ref) {
      pollWhileAlive(ref, interval: every, callback: () => calls++);
      return 0;
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final sub = container.listen(provider, (_, _) {});
    await tester.pump(every);
    expect(calls, 1);

    sub.close();
    await tester.pump(); // autoDispose
    await tester.pump(every * 3);
    expect(calls, 1);
  });
}
