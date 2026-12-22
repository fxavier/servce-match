import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../shared/polling/app_poller.dart';

/// [Polling] que só dispara quando o ecrã **está à vista**: não corre num
/// separador fora de cena (`TickerMode` desligado) nem com outro ecrã por
/// cima (a rota deixa de ser a atual). A pausa em segundo plano é do
/// `AppPoller`. [interval] `Duration.zero` desativa (testes).
class VisiblePolling extends StatefulWidget {
  const VisiblePolling({
    required this.interval,
    required this.onTick,
    required this.child,
    super.key,
  });

  final Duration interval;
  final FutureOr<void> Function() onTick;
  final Widget child;

  @override
  State<VisiblePolling> createState() => _VisiblePollingState();
}

class _VisiblePollingState extends State<VisiblePolling> {
  bool get _visible {
    if (!mounted) return false;
    if (!TickerMode.of(context)) return false;
    return ModalRoute.of(context)?.isCurrent ?? true;
  }

  @override
  Widget build(BuildContext context) => Polling(
    interval: widget.interval,
    onTick: () {
      if (_visible) return widget.onTick();
    },
    child: widget.child,
  );
}
