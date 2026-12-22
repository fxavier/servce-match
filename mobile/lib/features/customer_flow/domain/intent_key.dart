import 'package:uuid/uuid.dart';

import '../../../core/network/app_exception.dart';
import '../../../core/network/problem_mapping.dart';

/// `Idempotency-Key` de **uma** intenção do utilizador (aceitar esta
/// proposta, concluir este serviço, enviar esta avaliação): gera-se no
/// primeiro uso, reutiliza-se em cada retry e descarta-se quando há resposta
/// definitiva (docs/parity-lanes.md, "Idempotência").
class IntentKey {
  String? _value;

  /// A chave em vigor (cria-a se a intenção ainda não tem uma).
  String take() => _value ??= const Uuid().v4();

  void clear() => _value = null;

  /// Descarta a chave se [error] é uma resposta definitiva do servidor
  /// (4xx). Sem resposta (offline, timeout) ou com 5xx o resultado é
  /// incerto: a chave mantém-se para o retry ser idempotente.
  void settle(Object error) {
    final cause = unwrapAppException(error);
    if (cause is OfflineException) return;
    final status = mapProblem(cause).statusCode;
    if (status != null && status >= 400 && status < 500) clear();
  }
}
