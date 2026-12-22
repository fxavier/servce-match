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

  /// Cursor da página seguinte (`null` = fim). Identifica a "posição" da
  /// lista junto com `items.length`.
  String? get nextCursor => _nextCursor;
  bool get isLoadingMore => _loadingMore;

  /// A página seguinte falhou: a UI oferece "Tentar novamente" no rodapé.
  bool get loadMoreFailed => _loadMoreFailed;

  /// Carrega a primeira página do zero, mostrando o esqueleto.
  Future<void> load() => _loadFirst(showLoading: true);

  /// Recomeça mantendo à vista o que já existe (pull-to-refresh, polling).
  /// Com dados já mostrados — mesmo uma lista **vazia** — não passa por
  /// esqueleto e, se falhar, os dados ficam (não se apaga uma lista por estar
  /// offline, nem se pisca o estado vazio a cada tique do polling); sem dados,
  /// mostra o esqueleto e, falhando, passa a [PaginatedStatus.error].
  Future<void> refresh() =>
      _loadFirst(showLoading: _status != PaginatedStatus.data);

  bool _merging = false;

  /// Busca a primeira página e **junta-a** ao que já está carregado, sem
  /// descartar páginas mais antigas nem o cursor: os itens com o mesmo
  /// [idOf] são substituídos no sítio, os novos entram à frente (pela ordem
  /// da página). É o refresco do polling (chat, caixa de entrada): quem já
  /// carregou páginas antigas não perde a posição nem as páginas.
  ///
  /// **Só para listas ordenadas por criação** (mensagens de chat). Listas
  /// reordenadas por atividade (conversas, caixa de entrada) refrescam com
  /// [refresh]. Sem sobreposição com o carregado, recomeça (adota a página e o
  /// seu cursor). Sem nada carregado equivale a [load]. Falhar, ou ser ultrapassado por um
  /// [load]/[refresh], não altera nada. Idempotente enquanto corre. Só notifica
  /// se algo mudou, comparando itens por `==` (modelos freezed: igualdade por
  /// valor).
  Future<void> mergeFirstPage(Object Function(T item) idOf) async {
    if (_status != PaginatedStatus.data) return load();
    // Um load/refresh em curso já traz a primeira página: não competir.
    if (_merging || _loadingFirst) return;
    _merging = true;
    final generation = _generation;
    try {
      final page = await fetchPage(null);
      if (_stale(generation)) return;
      final fresh = {for (final item in page.items) idOf(item): item};
      final existing = {for (final item in _items) idOf(item)};
      // Só se junta quando a página nova se sobrepõe ao que já está carregado.
      // Em qualquer outro caso (lista vazia, sem sobreposição) recomeça, como
      // refresh(), reutilizando a página já pedida: juntar deixaria um buraco.
      if (!page.items.any((i) => existing.contains(idOf(i)))) {
        _generation++;
        _loadingMore = false;
        _loadMoreFailed = false;
        _items = List.unmodifiable(page.items);
        _nextCursor = page.nextCursor;
        _notify();
        return;
      }
      final merged = [
        for (final item in page.items)
          if (!existing.contains(idOf(item))) item,
        for (final item in _items) fresh[idOf(item)] ?? item,
      ];
      if (!listEquals(merged, _items)) {
        _items = List.unmodifiable(merged);
        _notify();
      }
    } catch (_) {
      // Refresco em segundo plano: falhar não incomoda nem apaga nada.
    } finally {
      _merging = false;
    }
  }

  /// Uma primeira página está a ser pedida: o cursor atual pertence à lista
  /// que vai ser substituída, por isso [loadMore] espera.
  bool _loadingFirst = false;

  Future<void> _loadFirst({required bool showLoading}) async {
    final generation = ++_generation;
    final hadLoadMoreState = _loadingMore || _loadMoreFailed;
    _loadingMore = false;
    _loadMoreFailed = false;
    _loadingFirst = true;
    if (showLoading) {
      _status = PaginatedStatus.loading;
      _error = null;
      _notify();
    } else if (hadLoadMoreState) {
      _notify(); // tira o "Tentar novamente" do rodapé enquanto recomeça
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
      if (_status != PaginatedStatus.data) {
        _error = unwrapAppException(e);
        _status = PaginatedStatus.error;
      }
    }
    _loadingFirst = false;
    _notify();
  }

  /// Junta a página seguinte. Idempotente enquanto um pedido está em curso.
  /// Falhar não apaga o que já se vê: marca [loadMoreFailed].
  Future<void> loadMore() async {
    final cursor = _nextCursor;
    if (cursor == null ||
        _loadingMore ||
        _loadingFirst ||
        _status != PaginatedStatus.data) {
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
