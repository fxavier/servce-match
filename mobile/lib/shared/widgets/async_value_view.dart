import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_tokens.dart';
import 'error_state.dart';
import 'skeleton_list.dart';

/// Trata de forma uniforme os quatro estados de um ecrã com I/O —
/// carregamento (esqueleto), dados (com vazio opcional) e erro (incluindo
/// offline) — para não repetir a lógica em cada *feature* (skill
/// flutter-feature-slice e CLAUDE.md §Qualidade).
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    required this.value,
    required this.dataBuilder,
    this.onRetry,
    this.isEmpty,
    this.emptyBuilder,
    this.loadingBuilder,
    super.key,
  });

  final AsyncValue<T> value;
  final Widget Function(BuildContext context, T data) dataBuilder;
  final VoidCallback? onRetry;
  final bool Function(T data)? isEmpty;
  final WidgetBuilder? emptyBuilder;

  /// Omissão: `SkeletonList`. Passar outro quando a forma do conteúdo não
  /// for uma lista de cartões.
  final WidgetBuilder? loadingBuilder;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: (data) {
        if (isEmpty != null && isEmpty!(data) && emptyBuilder != null) {
          return emptyBuilder!(context);
        }
        return dataBuilder(context, data);
      },
      loading: () => loadingBuilder?.call(context) ?? const SkeletonList(),
      error: (error, _) => ListView(
        // Rolável para o pull-to-refresh funcionar também no erro.
        padding: const EdgeInsets.all(AppSpacing.lg),
        shrinkWrap: true,
        children: [ErrorState(error: error, onRetry: onRetry)],
      ),
    );
  }
}
