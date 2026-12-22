import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/problem_mapping.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/errors/problem_message.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/confirm_sheet.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../domain/editor_state.dart';
import 'multi_select_sheet.dart';
import 'portfolio_section.dart';
import 'provider_profile_editor.dart';

const _headlineMax = 160;
const _bioMax = 4000;

/// Editor do perfil do próprio prestador (`GET`/`PUT /v1/providers/me`).
/// Substituição total: o que está no ecrã é o estado final enviado.
class ProviderProfileScreen extends ConsumerWidget {
  const ProviderProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(providerProfileEditorProvider);
    final gate = ref.read(providerProfileEditorProvider.notifier);
    final editor = gate.loadedState;
    final editable = gate.editable;
    final dirty = editor?.dirty ?? false;

    Future<void> confirmLeave() async {
      final leave = await ConfirmSheet.show(
        context,
        title: l10n.provider_profile_discard_title,
        message: l10n.provider_profile_discard_message,
        confirmLabel: l10n.provider_profile_discard_action,
      );
      if (leave && context.mounted) Navigator.of(context).pop();
    }

    Future<void> reload() async {
      // Recarregar a meio de um PUT descartaria a resposta.
      if (editor != null && !editable) return;
      if (dirty) {
        final ok = await ConfirmSheet.show(
          context,
          title: l10n.provider_profile_discard_title,
          message: l10n.provider_profile_reload_message,
          confirmLabel: l10n.provider_profile_discard_action,
        );
        if (!ok) return;
      }
      ref.invalidate(providerProfileEditorProvider);
      try {
        await ref.read(providerProfileEditorProvider.future);
      } catch (_) {
        // O erro aparece no próprio ecrã.
      }
    }

    return PopScope(
      canPop: !(editor != null && (dirty || !editable)),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && editable) confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.provider_profile_title)),
        body: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: reload,
                child: AsyncValueView<EditorState>(
                  // Ao recarregar mostra-se o esqueleto, para o formulário
                  // renascer com os valores novos.
                  value: async.isRefreshing ? const AsyncLoading() : async,
                  onRetry: () => ref.invalidate(providerProfileEditorProvider),
                  dataBuilder:
                      (context, state) =>
                          _EditorForm(state: state, editable: editable),
                ),
              ),
            ),
          ],
        ),
        // Sem barra enquanto recarrega: o estado antigo já não vale.
        bottomNavigationBar:
            editor == null ? null : _SaveBar(state: editor, editable: editable),
      ),
    );
  }
}

class _EditorForm extends ConsumerStatefulWidget {
  const _EditorForm({required this.state, required this.editable});

  final EditorState state;
  final bool editable;

  @override
  ConsumerState<_EditorForm> createState() => _EditorFormState();
}

class _EditorFormState extends ConsumerState<_EditorForm> {
  late final _headline = TextEditingController(text: widget.state.headline);
  late final _bio = TextEditingController(text: widget.state.bio);

  final _formKey = GlobalKey<FormState>();

  @override
  void didUpdateWidget(_EditorForm old) {
    super.didUpdateWidget(old);
    // Depois de guardar, mostra os valores que o servidor devolveu.
    if (!old.state.saved && widget.state.saved) {
      _headline.text = widget.state.headline;
      _bio.text = widget.state.bio;
    }
    // "Guardar" sem frase de destaque: mostra o erro no campo.
    if (!old.state.headlineMissing && widget.state.headlineMissing) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _formKey.currentState?.validate(),
      );
    }
  }

  @override
  void dispose() {
    _headline.dispose();
    _bio.dispose();
    super.dispose();
  }

  ProviderProfileEditor get _editor =>
      ref.read(providerProfileEditorProvider.notifier);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final s = widget.state;
    final verified = s.profile.verified;

    final categoryLabels = {for (final c in s.categories) c.id: c.name};
    final districtLabels = <String, String>{
      for (final province in s.provinces)
        for (final d in province.districts)
          d.code: '${d.name}, ${province.name}',
    };

    Future<void> chooseCategories() async {
      final picked = await MultiSelectSheet.show(
        context,
        title: l10n.provider_profile_categories_title,
        groups: [
          SheetGroup(
            options: [
              for (final c in s.categories)
                if (c.active || s.categoryIds.contains(c.id))
                  SheetOption(id: c.id, label: c.name),
            ],
          ),
        ],
        selected: s.categoryIds,
      );
      if (picked != null) _editor.setCategories(picked);
    }

    Future<void> chooseDistricts() async {
      final picked = await MultiSelectSheet.show(
        context,
        title: l10n.provider_profile_districts_title,
        groups: [
          for (final province in s.provinces)
            SheetGroup(
              title: province.name,
              options: [
                for (final d in province.districts)
                  SheetOption(id: d.code, label: d.name),
              ],
            ),
        ],
        selected: s.regionCodes,
      );
      if (picked != null) _editor.setRegions(picked);
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              if (verified != null) ...[
                InlineNotice(
                  tone: verified ? AppTone.success : AppTone.signal,
                  message:
                      verified
                          ? l10n.provider_profile_verified
                          : l10n.provider_profile_not_verified,
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              AppTextField(
                enabled: widget.editable,
                fieldKey: const Key('profileHeadlineField'),
                label: l10n.provider_profile_headline_label,
                hint: l10n.provider_profile_headline_hint,
                controller: _headline,
                required: true,
                maxLength: _headlineMax,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                onChanged: _editor.setHeadline,
                validator:
                    (v) =>
                        s.headlineMissing && (v ?? '').trim().isEmpty
                            ? l10n.provider_profile_headline_required
                            : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                enabled: widget.editable,
                fieldKey: const Key('profileBioField'),
                label: l10n.provider_profile_bio_label,
                helper: l10n.provider_profile_bio_helper,
                controller: _bio,
                minLines: 4,
                maxLines: 8,
                maxLength: _bioMax,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                onChanged: _editor.setBio,
              ),
              const SizedBox(height: AppSpacing.xl),
              _ChipSection(
                enabled: widget.editable,
                title: l10n.provider_profile_categories_title,
                emptyText: l10n.provider_profile_categories_empty,
                labels: {
                  for (final id in s.categoryIds)
                    if (categoryLabels[id] != null) id: categoryLabels[id]!,
                },
                actionKey: const Key('profileCategoriesButton'),
                actionLabel:
                    s.categoryIds.isEmpty
                        ? l10n.provider_profile_categories_choose
                        : l10n.provider_profile_categories_edit,
                onAction: chooseCategories,
                onRemove:
                    (id) =>
                        _editor.setCategories({...s.categoryIds}..remove(id)),
              ),
              const SizedBox(height: AppSpacing.xl),
              _ChipSection(
                enabled: widget.editable,
                title: l10n.provider_profile_districts_title,
                emptyText: l10n.provider_profile_districts_empty,
                labels: {
                  for (final code in s.regionCodes)
                    code: districtLabels[code] ?? s.zoneLabels[code] ?? code,
                },
                actionKey: const Key('profileDistrictsButton'),
                actionLabel:
                    s.regionCodes.isEmpty
                        ? l10n.provider_profile_districts_choose
                        : l10n.provider_profile_districts_edit,
                onAction: chooseDistricts,
                onRemove:
                    (code) =>
                        _editor.setRegions({...s.regionCodes}..remove(code)),
              ),
              const SizedBox(height: AppSpacing.xl),
              PortfolioSection(
                enabled: widget.editable,
                state: s,
                onAdd: _editor.addPhoto,
                onRetry: _editor.retryPhoto,
                onRemove: _editor.removePhoto,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.provider_profile_plan_hint,
                style: text.bodySmall?.copyWith(color: colors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipSection extends StatelessWidget {
  const _ChipSection({
    required this.enabled,
    required this.title,
    required this.emptyText,
    required this.labels,
    required this.actionKey,
    required this.actionLabel,
    required this.onAction,
    required this.onRemove,
  });

  final String title;
  final String emptyText;
  final Map<String, String> labels;
  final Key actionKey;
  final String actionLabel;
  final bool enabled;
  final VoidCallback onAction;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(title, style: text.titleMedium)),
        const SizedBox(height: AppSpacing.sm),
        if (labels.isEmpty)
          Text(emptyText, style: text.bodyMedium?.copyWith(color: colors.muted))
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              for (final entry in labels.entries)
                InputChip(
                  key: Key('chip_${entry.key}'),
                  label: Text(entry.value),
                  deleteButtonTooltipMessage: l10n.provider_profile_remove_item(
                    entry.value,
                  ),
                  onDeleted: enabled ? () => onRemove(entry.key) : null,
                ),
            ],
          ),
        const SizedBox(height: AppSpacing.md),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            key: actionKey,
            label: actionLabel,
            variant: AppButtonVariant.outline,
            onPressed: enabled ? onAction : null,
          ),
        ),
      ],
    );
  }
}

/// Barra fixa em baixo (ao alcance do polegar): erro do servidor (incluindo
/// o `422` do limite do plano) junto à ação, e o botão de guardar.
class _SaveBar extends ConsumerWidget {
  const _SaveBar({required this.state, required this.editable});

  final EditorState state;
  final bool editable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final error = state.saveError;

    Future<void> save() async {
      final warnings = [
        if (state.existingPhotoCount > 0)
          l10n.provider_profile_save_confirm_message(state.existingPhotoCount),
        if (state.unmatchedCategories.isNotEmpty)
          l10n.provider_profile_save_confirm_categories(
            state.unmatchedCategories.join(', '),
          ),
      ];
      if (warnings.isNotEmpty) {
        final ok = await ConfirmSheet.show(
          context,
          title: l10n.provider_profile_save_confirm_title,
          message: warnings.join('\n\n'),
          confirmLabel: l10n.provider_profile_save_confirm_action,
        );
        if (!ok) return;
      }
      await ref.read(providerProfileEditorProvider.notifier).save();
    }

    final pending = state.hasUploading || state.hasFailedPhoto;

    return Material(
      color: colors.surface,
      shape: Border(top: BorderSide(color: colors.line)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.35,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (error != null) ...[
                          InlineNotice(
                            key: const Key('profileSaveError'),
                            message: problemMessage(l10n, mapProblem(error)),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ] else if (state.saved) ...[
                          InlineNotice(
                            key: const Key('profileSaved'),
                            tone: AppTone.success,
                            message: l10n.provider_profile_saved,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ] else if (pending) ...[
                          Text(
                            l10n.provider_profile_portfolio_pending,
                            style: text.bodySmall?.copyWith(
                              color: colors.muted,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              AppButton(
                key: const Key('profileSaveButton'),
                label:
                    state.saving
                        ? l10n.provider_profile_saving
                        : l10n.provider_profile_save,
                expand: true,
                loading: state.saving,
                onPressed:
                    editable && state.canSave && state.dirty ? save : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
