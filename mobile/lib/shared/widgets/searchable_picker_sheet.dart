import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../l10n/generated/app_localizations.dart';

/// Escolha numa lista longa (categoria, província, distrito) em *bottom
/// sheet* com pesquisa — em vez de um *dropdown*. A pesquisa ignora
/// maiúsculas e acentos ("zambezia" encontra "Zambézia").
abstract final class SearchablePickerSheet {
  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required List<T> items,
    required String Function(T item) labelOf,
    T? selected,
  }) => showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _PickerBody<T>(
      title: title,
      items: items,
      labelOf: labelOf,
      selected: selected,
    ),
  );

  /// Minúsculas e sem diacríticos do português.
  static String fold(String input) {
    const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
    const to = 'aaaaaeeeeiiiiooooouuuuc';
    final lower = input.toLowerCase();
    final out = StringBuffer();
    for (final rune in lower.runes) {
      final char = String.fromCharCode(rune);
      final i = from.indexOf(char);
      out.write(i < 0 ? char : to[i]);
    }
    return out.toString();
  }
}

class _PickerBody<T> extends StatefulWidget {
  const _PickerBody({
    required this.title,
    required this.items,
    required this.labelOf,
    this.selected,
  });

  final String title;
  final List<T> items;
  final String Function(T item) labelOf;
  final T? selected;

  @override
  State<_PickerBody<T>> createState() => _PickerBodyState<T>();
}

class _PickerBodyState<T> extends State<_PickerBody<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final query = SearchablePickerSheet.fold(_query.trim());
    final visible = [
      for (final item in widget.items)
        if (SearchablePickerSheet.fold(widget.labelOf(item)).contains(query))
          item,
    ];

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 1,
      builder: (context, scrollController) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Text(widget.title, style: text.titleLarge),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: TextField(
                key: const Key('pickerSearchField'),
                autofocus: widget.items.length > 8,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.pickerSearchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: visible.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        l10n.pickerNoResults,
                        style: text.bodyMedium?.copyWith(color: colors.muted),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.builder(
                      controller: scrollController,
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final item = visible[index];
                        final isSelected = item == widget.selected;
                        return ListTile(
                          title: Text(widget.labelOf(item)),
                          selected: isSelected,
                          selectedColor: colors.foreground,
                          selectedTileColor: colors.toneBackground(
                            AppTone.accent,
                          ),
                          trailing: isSelected
                              ? Icon(Icons.check_rounded, color: colors.accent)
                              : null,
                          onTap: () => Navigator.of(context).pop(item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
