import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Chama [callback] de [interval] em [interval] **só enquanto a app está em
/// primeiro plano**: pára em `paused`/`hidden`/`detached` (sem consumir
/// bateria nem dados em segundo plano) e retoma em `resumed`.
///
/// * `Duration.zero` desativa (é o que os testes usam).
/// * Não empilha chamadas: se a anterior ainda não terminou, salta o tick.
/// * Erros do [callback] não rebentam a app (o polling é um refresco de
///   conveniência; o ecrã trata os erros da sua própria carga).
/// * Não chama [callback] ao arrancar: a carga inicial é do dono. Com
///   [runOnResume] também chama uma vez ao voltar ao primeiro plano.
///
/// O fim de vida é do dono: chamar [dispose]. Em providers usar
/// [pollWhileAlive]; em widgets, o widget [Polling].
class AppPoller with WidgetsBindingObserver {
  AppPoller({
    required this.interval,
    required this.callback,
    this.runOnResume = false,
    WidgetsBinding? binding,
  }) : _binding = binding ?? WidgetsBinding.instance;

  final Duration interval;
  final FutureOr<void> Function() callback;
  final bool runOnResume;
  final WidgetsBinding _binding;

  Timer? _timer;
  bool _started = false;
  bool _foreground = true;
  bool _running = false;
  bool _disposed = false;

  bool get isActive => _timer?.isActive ?? false;

  /// Começa a observar o ciclo de vida e, se a app está em primeiro plano,
  /// a agendar os ticks.
  void start() {
    if (_started || _disposed) return;
    _started = true;
    final state = _binding.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    _binding.addObserver(this);
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        if (_foreground) return;
        _foreground = true;
        _schedule();
        if (runOnResume) unawaited(_tick());
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _foreground = false;
        _cancel();
      case AppLifecycleState.inactive:
        // Transitório (ex. painel do sistema por cima): não muda nada.
        break;
    }
  }

  void _schedule() {
    _cancel();
    if (_disposed || !_foreground || interval <= Duration.zero) return;
    _timer = Timer.periodic(interval, (_) => unawaited(_tick()));
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _tick() async {
    if (_running || _disposed || !_foreground) return;
    _running = true;
    try {
      await callback();
    } catch (_) {
      // Ver nota da classe.
    } finally {
      _running = false;
    }
  }

  void dispose() {
    _disposed = true;
    _cancel();
    if (_started) _binding.removeObserver(this);
  }
}

/// Polling preso à vida de um provider: arranca já e pára quando o provider
/// é destruído (`autoDispose` ao sair do ecrã).
///
/// ```dart
/// final messagesProvider = ChangeNotifierProvider.autoDispose
///     .family<PaginatedController<Message>, String>((ref, id) {
///   final c = PaginatedController<Message>(fetchPage: ...);
///   // mergeFirstPage (não refresh): junta as mensagens novas sem perder as
///   // páginas antigas já carregadas nem a posição de scroll. Só para listas
///   // ordenadas por criação (chat); listas reordenadas por atividade
///   // (conversas, caixa de entrada) fazem poll com c.refresh().
///   pollWhileAlive(
///     ref,
///     interval: pollInterval,
///     callback: () => c.mergeFirstPage((m) => m.id),
///   );
///   return c;
/// });
/// ```
AppPoller pollWhileAlive(
  Ref<Object?> ref, {
  required Duration interval,
  required FutureOr<void> Function() callback,
  bool runOnResume = false,
}) {
  final poller = AppPoller(
    interval: interval,
    callback: callback,
    runOnResume: runOnResume,
  )..start();
  ref.onDispose(poller.dispose);
  return poller;
}

/// Polling preso à vida de um widget: arranca em `initState` e pára em
/// `dispose`. Mudar [interval] reinicia o temporizador.
class Polling extends StatefulWidget {
  const Polling({
    required this.interval,
    required this.onTick,
    required this.child,
    this.runOnResume = false,
    super.key,
  });

  final Duration interval;
  final FutureOr<void> Function() onTick;
  final bool runOnResume;
  final Widget child;

  @override
  State<Polling> createState() => _PollingState();
}

class _PollingState extends State<Polling> {
  late AppPoller _poller;

  @override
  void initState() {
    super.initState();
    _poller = _create();
  }

  AppPoller _create() => AppPoller(
    interval: widget.interval,
    // Lê sempre o `onTick` atual (o widget pode ser reconstruído).
    callback: () => widget.onTick(),
    runOnResume: widget.runOnResume,
  )..start();

  @override
  void didUpdateWidget(Polling old) {
    super.didUpdateWidget(old);
    if (old.interval != widget.interval ||
        old.runOnResume != widget.runOnResume) {
      _poller.dispose();
      _poller = _create();
    }
  }

  @override
  void dispose() {
    _poller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
