import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/searchable_picker_sheet.dart';

/// Opção de um [MultiSelectSheet].
class SheetOption {
  const SheetOption({required this.id, required this.label});

  final String id;
  final String label;
}

/// Grupo de opções (ex. os distritos de uma província); [title] nulo = sem
/// cabeçalho.
class SheetGroup {
  const SheetGroup({required this.options, this.title});

  final String? title;
  final List<SheetOption> options;
}

/// Escolha múltipla em *bottom sheet* com pesquisa e grupos (distritos por
/// província). Devolve o conjunto final ao tocar em "Concluir"; fechar sem
/// concluir devolve `null` (nada muda).
abstract final class MultiSelectSheet {
  static Future<Set<String>?> show(
    BuildContext context, {
    required String title,
    required List<SheetGroup> groups,
    required Set<String> selected,
  }) => showModalBottomSheet<Set<String>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _Body(title: title, groups: groups, initial: selected),
  );
}

class _Body extends StatefulWidget {
  const _Body({
    required this.title,
    required this.groups,
    required this.initial,
  });

  final String title;
  final List<SheetGroup> groups;
  final Set<String> initial;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  late final Set<String> _selected = {...widget.initial};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final query = SearchablePickerSheet.fold(_query.trim());

    bool matches(String label) =>
        query.isEmpty || SearchablePickerSheet.fold(label).contains(query);

    final rows = <Widget>[];
    for (final group in widget.groups) {
      final groupMatches = group.title != null && matches(group.title!);
      final visible = [
        for (final o in group.options)
          if (groupMatches || matches(o.label)) o,
      ];
      if (visible.isEmpty) continue;
      if (group.title != null) {
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.xs,
            ),
            child: Semantics(
              header: true,
              child: Text(
                group.title!,
                style: text.labelLarge?.copyWith(color: colors.muted),
              ),
            ),
          ),
        );
      }
      for (final o in visible) {
        rows.add(
          CheckboxListTile(
            key: Key('option_${o.id}'),
            value: _selected.contains(o.id),
            title: Text(o.label),
            controlAffinity: ListTileControlAffinity.trailing,
            onChanged:
                (on) => setState(() {
                  if (on ?? false) {
                    _selected.add(o.id);
                  } else {
                    _selected.remove(o.id);
                  }
                }),
          ),
        );
      }
    }

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.4,
      maxChildSize: 1,
      builder:
          (context, scrollController) => Padding(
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: TextField(
                    key: const Key('pickerSearchField'),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: l10n.pickerSearchHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                    ),
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                Expanded(
                  child:
                      rows.isEmpty
                          ? Padding(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            child: Text(
                              l10n.pickerNoResults,
                              style: text.bodyMedium?.copyWith(
                                color: colors.muted,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          )
                          : ListView(
                            controller: scrollController,
                            children: rows,
                          ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: AppButton(
                    key: const Key('multiSelectDone'),
                    label:
                        '${l10n.provider_profile_picker_done} · '
                        '${l10n.provider_profile_picker_selected(_selected.length)}',
                    expand: true,
                    onPressed: () => Navigator.of(context).pop(_selected),
                  ),
                ),
              ],
            ),
          ),
    );
  }
}
