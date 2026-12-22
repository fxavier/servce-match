import 'package:flutter/foundation.dart';

import '../../../core/network/app_exception.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../shared/idempotency/intent_key.dart';
import '../../../shared/pagination/paginated_controller.dart';
import '../data/chat_repository.dart';

enum PendingState { sending, failed }

/// Uma mensagem a caminho do servidor: a **intenção** de enviar. A
/// `Idempotency-Key` (um `IntentKey` por mensagem, no controlador) nasce com
/// ela e reutiliza-se em cada retry (rede, timeout, 5xx, toque repetido); só
/// se descarta com resposta definitiva do servidor (4xx), caso em que o retry
/// é uma nova tentativa com chave nova.
@immutable
class PendingMessage {
  const PendingMessage({
    required this.localId,
    required this.body,
    required this.state,
    required this.createdAt,
    this.error,
  });

  final int localId;
  final String body;

  final PendingState state;
  final DateTime createdAt;
  final Object? error;

  PendingMessage copyWith({
    PendingState? state,
    Object? error,
    bool clearError = false,
  }) => PendingMessage(
    localId: localId,
    body: body,
    state: state ?? this.state,
    createdAt: createdAt,
    error: clearError ? null : (error ?? this.error),
  );
}

/// Estado de uma conversa aberta: mensagens do servidor (cursor, mais
/// recentes primeiro), mensagens por enviar e mensagens já aceites pelo
/// servidor que a lista ainda não traz.
///
/// A lista mostrada é `pendentes → aceites ainda não listadas → servidor`,
/// da mais recente para a mais antiga. Uma mensagem aceite desaparece de
/// [_accepted] assim que o poll a devolve (comparada por id): nunca duplica.
class ThreadController extends ChangeNotifier {
  ThreadController({
    required this.repository,
    required this.conversationId,
    this.onSenderLearned,
  }) {
    messages = PaginatedController<Message>(
      fetchPage: (cursor) async {
        final page = await repository.listMessages(
          conversationId,
          cursor: cursor,
        );
        return PageResult(items: page.items, nextCursor: page.page.nextCursor);
      },
    )..addListener(_onMessagesChanged);
  }

  final ChatRepository repository;
  final String conversationId;

  /// Chamado com o `senderId` de uma mensagem aceite: é o `users.id` do
  /// próprio (única forma de o aprender; ver `chatKnownSenderIdProvider`).
  final void Function(String senderId)? onSenderLearned;

  late final PaginatedController<Message> messages;

  final List<PendingMessage> _pending = [];

  /// Uma chave por mensagem em voo (cada mensagem é uma intenção).
  final Map<int, IntentKey> _keys = {};
  final List<Message> _accepted = [];
  int _nextLocalId = 0;
  bool _disposed = false;

  /// Pendentes da mais recente para a mais antiga.
  List<PendingMessage> get pending => _pending.reversed.toList();

  /// Aceites pelo servidor e ainda ausentes da lista paginada (mais recentes
  /// primeiro).
  List<Message> get accepted {
    final known = {for (final m in messages.items) m.id};
    return _accepted.where((m) => !known.contains(m.id)).toList()
      ..sort((a, b) => b.sentAt.compareTo(a.sentAt));
  }

  /// Junta ao que está carregado as mensagens novas (refresco do polling).
  /// Listas ordenadas por criação: `mergeFirstPage`, nunca `refresh`.
  ///
  /// Com a primeira carga em erro (ex. 403) não faz poll: evita recarregar
  /// (e piscar esqueleto/erro) a cada tick; o retry do utilizador continua.
  ///
  /// Também não interfere com uma primeira carga em curso (`mergeFirstPage`
  /// recomeçaria o `load()`).
  Future<void> poll() {
    if (messages.status != PaginatedStatus.data) return Future.value();
    return messages.mergeFirstPage((m) => m.id);
  }

  /// Depois de um envio aceite: se a primeira carga tinha falhado, tenta-a de
  /// novo (a rede pode ter voltado); senão junta as novas. Não reinicia uma
  /// carga em curso.
  Future<void> _refreshAfterSend() => switch (messages.status) {
    PaginatedStatus.error => messages.load(),
    PaginatedStatus.data => messages.mergeFirstPage((m) => m.id),
    PaginatedStatus.loading => Future.value(),
  };

  /// Começa uma intenção de envio (uma chave por mensagem).
  void send(String text) {
    final body = text.trim();
    if (body.isEmpty) return;
    final pending = PendingMessage(
      localId: _nextLocalId++,
      body: body,
      state: PendingState.sending,
      createdAt: DateTime.now().toUtc(),
    );
    _pending.add(pending);
    _notify();
    _dispatch(pending.localId);
  }

  /// Repete o envio de uma mensagem falhada, com a **mesma** chave (salvo
  /// resposta definitiva anterior).
  void retry(int localId) {
    final index = _indexOf(localId);
    if (index < 0 || _pending[index].state != PendingState.failed) return;
    _pending[index] = _pending[index].copyWith(
      state: PendingState.sending,
      clearError: true,
    );
    _notify();
    _dispatch(localId);
  }

  int _indexOf(int localId) => _pending.indexWhere((p) => p.localId == localId);

  Future<void> _dispatch(int localId) async {
    final index = _indexOf(localId);
    if (index < 0) return;
    final pending = _pending[index];
    final key = _keys.putIfAbsent(localId, IntentKey.new);
    try {
      final sent = await repository.sendMessage(
        conversationId,
        pending.body,
        idempotencyKey: key.take(pending.body),
      );
      _keys.remove(localId);
      _pending.removeWhere((p) => p.localId == localId);
      _accepted.add(sent);
      if (!_disposed) onSenderLearned?.call(sent.senderId);
      _notify();
      // O poll traz-a depressa; pedir já poupa esperar pelo próximo tick.
      await _refreshAfterSend();
    } catch (e) {
      final i = _indexOf(localId);
      if (i < 0) return;
      // 4xx = resposta definitiva: a chave cai e o retry é uma nova
      // tentativa; offline/timeout/5xx mantêm-na.
      key.settle(e);
      _pending[i] = _pending[i].copyWith(
        state: PendingState.failed,
        error: unwrapAppException(e),
      );
      _notify();
    }
  }

  void _onMessagesChanged() {
    final known = {for (final m in messages.items) m.id};
    _accepted.removeWhere((m) => known.contains(m.id));
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    messages
      ..removeListener(_onMessagesChanged)
      ..dispose();
    super.dispose();
  }
}
