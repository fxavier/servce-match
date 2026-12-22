import 'package:uuid/uuid.dart';

import '../../core/network/app_exception.dart';
import '../../core/network/problem_mapping.dart';

/// `Idempotency-Key` de **uma** intenção do utilizador (aceitar esta
/// proposta, enviar este orçamento, guardar este perfil, pagar este
/// pagador...). REGRA ÚNICA, partilhada por todas as funcionalidades
/// (docs/parity-lanes.md, "Idempotência"):
///
/// - **Reutiliza** a chave só para uma intenção **igual** (`==`) à que a
///   criou e, se houver [ttl], enquanto for mais nova que ele. Outra intenção
///   (ou uma chave velha demais para o servidor ainda a lembrar) = chave nova.
/// - **Mantém** a chave quando o resultado é incerto: sem rede, timeout,
///   resposta ilegível ou 5xx (o servidor pode ter gravado).
/// - **Descarta** a chave em qualquer resposta definitiva: sucesso ([clear])
///   ou 4xx ([settle]).
///
/// Só em memória; nunca se regista nem persiste.
class IntentKey {
  /// [now] e [ttl] são opcionais: sem [ttl] a chave só caduca por [clear] ou
  /// por mudança de intenção.
  IntentKey({DateTime Function()? now, this.ttl}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final Duration? ttl;

  String? _value;
  Object? _intent;
  DateTime? _createdAt;

  /// A intenção a que a chave em vigor pertence (`null` se não há chave).
  Object? get intent => _value == null ? null : _intent;

  /// A chave em vigor para [intent]; cria uma nova se não há, se a intenção
  /// mudou ou se a atual passou o [ttl]. Sem [intent], a intenção é "a
  /// mesma" por definição (um único uso possível, p. ex. concluir um serviço).
  String take([Object? intent]) {
    final createdAt = _createdAt;
    final expired =
        ttl != null &&
        createdAt != null &&
        _now().difference(createdAt) >= ttl!;
    if (_value == null || _intent != intent || expired) {
      _value = const Uuid().v4();
      _intent = intent;
      _createdAt = _now();
    }
    return _value!;
  }

  /// Resposta definitiva (sucesso): a próxima tentativa é uma intenção nova.
  void clear() {
    _value = null;
    _intent = null;
    _createdAt = null;
  }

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
