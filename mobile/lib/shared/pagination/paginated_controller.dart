import 'package:flutter/foundation.dart';

import '../../core/network/app_exception.dart';

/// Uma página de resultados com cursor (`{ items, page: { nextCursor } }`).
@immutable
class PageResult<T> {
  const PageResult({required this.items, this.nextCursor});

  final List<T> items;

  /// `null` quando não há mais páginas.
  final String? nextCursor;
}

/// Estado da primeira página (as seguintes não mudam este estado).
enum PaginatedStatus { loading, data, error }

/// Pede a página que começa em [cursor] (`null` = primeira).
typedef PageFetcher<T> = Future<PageResult<T>> Function(String? cursor);

/// Estado e lógica da paginação por cursor, independentes de widgets.
///
/// Dois usos:
///  * passar [fetchPage] a `PaginatedListView` (o widget cria e destrói o
///    controlador);
///  * criar um controlador num provider (`ChangeNotifierProvider.autoDispose
///    .family`) quando o estado tem de sobreviver ao ecrã, ser lido por mais
///    alguém (ex. recarregar depois de aceitar uma proposta) ou depender de
///    filtros (a família é a chave do filtro).
///
/// Erros chegam já normalizados por `unwrapAppException`: a UI ramifica por
/// [AppException], nunca por `DioException`.
class PaginatedController<T> extends ChangeNotifier {
  PaginatedController({required this.fetchPage, bool autoLoad = true}) {
    initialLoad = autoLoad ? load() : Future.value();
  }

  final PageFetcher<T> fetchPage;

  /// Termina quando a primeira carga automática acaba (útil em testes).
  late final Future<void> initialLoad;

  List<T> _items = const [];
  String? _nextCursor;
  Object? _error;
  PaginatedStatus _status = PaginatedStatus.loading;
  bool _loadingMore = false;
  bool _loadMoreFailed = false;
  bool _disposed = false;

  /// Invalida respostas de pedidos antigos quando se recomeça.
  int _generation = 0;

  List<T> get items => _items;
  PaginatedStatus get status => _status;

  /// Erro da primeira página (só com [status] `error`).
  Object? get error => _error;

  bool get hasMore => _nextCursor != null;
  bool get isLoadingMore => _loadingMore;

  /// A página seguinte falhou: a UI oferece "Tentar novamente" no rodapé.
  bool get loadMoreFailed => _loadMoreFailed;

  /// Carrega a primeira página do zero, mostrando o esqueleto.
  Future<void> load() => _loadFirst(showLoading: true);

  /// Recomeça mantendo à vista o que já existe (pull-to-refresh). Se falhar
  /// com dados no ecrã, os dados ficam (não se apaga uma lista por estar
  /// offline); sem dados, passa a [PaginatedStatus.error].
  Future<void> refresh() => _loadFirst(showLoading: _items.isEmpty);

  Future<void> _loadFirst({required bool showLoading}) async {
    final generation = ++_generation;
    _loadingMore = false;
    _loadMoreFailed = false;
    if (showLoading) {
      _status = PaginatedStatus.loading;
      _error = null;
      _notify();
    }
    try {
      final page = await fetchPage(null);
      if (_stale(generation)) return;
      _items = List.unmodifiable(page.items);
      _nextCursor = page.nextCursor;
      _error = null;
      _status = PaginatedStatus.data;
    } catch (e) {
      if (_stale(generation)) return;
      if (_items.isEmpty) {
        _error = unwrapAppException(e);
        _status = PaginatedStatus.error;
      }
    }
    _notify();
  }

  /// Junta a página seguinte. Idempotente enquanto um pedido está em curso.
  /// Falhar não apaga o que já se vê: marca [loadMoreFailed].
  Future<void> loadMore() async {
    final cursor = _nextCursor;
    if (cursor == null || _loadingMore || _status != PaginatedStatus.data) {
      return;
    }
    final generation = _generation;
    _loadingMore = true;
    _loadMoreFailed = false;
    _notify();
    try {
      final page = await fetchPage(cursor);
      if (_stale(generation)) return;
      _items = List.unmodifiable([..._items, ...page.items]);
      _nextCursor = page.nextCursor;
    } catch (_) {
      if (_stale(generation)) return;
      _loadMoreFailed = true;
    }
    _loadingMore = false;
    _notify();
  }

  bool _stale(int generation) => _disposed || generation != _generation;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
