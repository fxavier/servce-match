import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../pagination/paginated_controller.dart';
import 'app_button.dart';
import 'error_state.dart';
import 'skeleton_list.dart';

/// Lista paginada por cursor com os quatro estados de um ecrã com I/O:
/// esqueleto na primeira página, [empty] (um `EmptyState`), erro com
/// "Tentar novamente" (incluindo offline) e dados com pull-to-refresh e
/// rodapé que pede a página seguinte quando chega perto do fim.
///
/// Passar **ou** [controller] (o dono cria e destrói — providers, filtros,
/// recarregar de fora) **ou** [fetchPage] (o widget cria e destrói o seu).
///
/// ```dart
/// PaginatedListView<Proposal>(
///   fetchPage: (cursor) async {
///     final page = await repo.listProposals(id, cursor: cursor);
///     return PageResult(items: page.items, nextCursor: page.page.nextCursor);
///   },
///   itemBuilder: (context, proposal, index) => ProposalCard(proposal),
///   empty: EmptyState(title: l10n.proposalsEmptyTitle),
/// )
/// ```
class PaginatedListView<T> extends StatefulWidget {
  const PaginatedListView({
    required this.itemBuilder,
    required this.empty,
    this.controller,
    this.fetchPage,
    this.headers = const [],
    this.onRefresh,
    this.errorBuilder,
    this.loadingBuilder,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    super.key,
  }) : assert(
         (controller == null) != (fetchPage == null),
         'Passa controller ou fetchPage, não os dois.',
       );

  final PaginatedController<T>? controller;
  final PageFetcher<T>? fetchPage;

  final Widget Function(BuildContext context, T item, int index) itemBuilder;

  /// Mostrado quando a primeira página vem vazia.
  final Widget empty;

  /// Widgets por cima dos itens, presentes em todos os estados (ex. o
  /// cabeçalho do pedido na lista de propostas).
  final List<Widget> headers;

  /// Trabalho extra no pull-to-refresh (ex. recarregar o cabeçalho); corre
  /// em paralelo com o recarregamento da lista.
  final Future<void> Function()? onRefresh;

  /// Omissão: `ErrorState` com "Tentar novamente".
  final Widget Function(BuildContext context, Object error, VoidCallback retry)?
  errorBuilder;

  /// Omissão: `SkeletonList`.
  final WidgetBuilder? loadingBuilder;

  final EdgeInsetsGeometry padding;

  @override
  State<PaginatedListView<T>> createState() => _PaginatedListViewState<T>();
}

class _PaginatedListViewState<T> extends State<PaginatedListView<T>> {
  PaginatedController<T>? _owned;

  PaginatedController<T> get _controller => widget.controller ?? _owned!;

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void didUpdateWidget(PaginatedListView<T> old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      _owned?.dispose();
      _owned = null;
      _bind();
    }
  }

  void _bind() {
    if (widget.controller == null) {
      _owned = PaginatedController<T>(fetchPage: widget.fetchPage!);
    }
  }

  @override
  void dispose() {
    _owned?.dispose();
    super.dispose();
  }

  Future<void> _refresh() => Future.wait([
    _controller.refresh(),
    if (widget.onRefresh != null) widget.onRefresh!(),
  ]);

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => _body(context, _controller),
      ),
    );
  }

  Widget _body(BuildContext context, PaginatedController<T> c) {
    final headers = widget.headers;

    Widget list(int count, IndexedWidgetBuilder item) => ListView.separated(
      // Sempre rolável: o pull-to-refresh tem de funcionar com pouco conteúdo.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: widget.padding,
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: item,
    );

    Widget single(Widget child) => list(
      headers.length + 1,
      (context, i) => i < headers.length ? headers[i] : child,
    );

    switch (c.status) {
      case PaginatedStatus.loading:
        return single(
          widget.loadingBuilder?.call(context) ?? const SkeletonList(),
        );
      case PaginatedStatus.error:
        final retry = c.load;
        return single(
          widget.errorBuilder?.call(context, c.error!, retry) ??
              ErrorState(error: c.error!, onRetry: retry),
        );
      case PaginatedStatus.data:
        if (c.items.isEmpty) return single(widget.empty);
        final footer = c.hasMore ? 1 : 0;
        return list(headers.length + c.items.length + footer, (context, i) {
          if (i < headers.length) return headers[i];
          final index = i - headers.length;
          if (index == c.items.length) {
            // Construído (lazy) só quando chega perto do fim do ecrã.
            return _LoadMoreFooter(
              // Nova posição = novo rodapé: uma página vazia com cursor
              // seguinte (itens iguais, cursor diferente) volta a pedir.
              key: ValueKey((index, c.nextCursor)),
              failed: c.loadMoreFailed,
              onShown: c.loadMore,
            );
          }
          return widget.itemBuilder(context, c.items[index], index);
        });
    }
  }
}

/// Rodapé da lista: ao aparecer pede a página seguinte; se falhou, oferece
/// "Tentar novamente" em vez de repetir em ciclo.
class _LoadMoreFooter extends StatefulWidget {
  const _LoadMoreFooter({
    required this.onShown,
    required this.failed,
    super.key,
  });

  final VoidCallback onShown;
  final bool failed;

  @override
  State<_LoadMoreFooter> createState() => _LoadMoreFooterState();
}

class _LoadMoreFooterState extends State<_LoadMoreFooter> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.failed) widget.onShown();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.failed) {
      return Center(
        child: AppButton(
          key: const Key('paginatedRetryButton'),
          label: AppLocalizations.of(context).commonRetry,
          variant: AppButtonVariant.outline,
          onPressed: widget.onShown,
        ),
      );
    }
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: SizedBox.square(
          dimension: AppSizes.spinner,
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }
}
