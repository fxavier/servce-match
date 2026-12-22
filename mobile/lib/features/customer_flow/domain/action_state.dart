import 'package:flutter/foundation.dart';

/// Estado de uma escrita disparada pelo utilizador: em curso, falhou (o erro
/// fica para o ecrã mostrar com `problemMessage`) ou concluída. [target]
/// identifica o item a que a escrita se refere quando há vários (ex. a
/// proposta que se está a aceitar).
@immutable
class ActionState {
  const ActionState({
    this.busy = false,
    this.error,
    this.done = false,
    this.target,
  });

  final bool busy;
  final Object? error;
  final bool done;
  final String? target;
}
