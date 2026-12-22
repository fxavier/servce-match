import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_paths.dart';
import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/models/auth_state.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/connectivity/connectivity_provider.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/picker_field.dart';
import '../../../shared/widgets/segmented_choice.dart';
import '../../../shared/widgets/skeleton_list.dart';
import '../../../shared/widgets/urgency_label.dart';
import '../../regions/data/regions_repository.dart';
import '../data/request_repository.dart';
import 'create_request_controller.dart';
import 'create_request_draft.dart';

/// "Publicar um pedido" (`POST /v1/requests` + `publish`) como assistente
/// de um passo por ecrã: Categoria → Descrição → Morada → Rever. O botão
/// "Seguinte" fica fixo por cima do teclado; o rascunho sobrevive a sair e
/// voltar (`createRequestDraftProvider`).
///
/// [initialCategoryId] (`/requests/new?categoryId=…`) pré-seleciona a
/// categoria assim que o catálogo carrega; um id desconhecido é ignorado.
class CreateRequestScreen extends ConsumerStatefulWidget {
  const CreateRequestScreen({this.initialCategoryId, super.key});

  final String? initialCategoryId;

  @override
  ConsumerState<CreateRequestScreen> createState() =>
      _CreateRequestScreenState();
}

class _CreateRequestScreenState extends ConsumerState<CreateRequestScreen> {
  static const _stepCount = 4;
  static const _reviewStep = 3;
  static const _addressStep = 2;

  final _formKeys = List.generate(_stepCount, (_) => GlobalKey<FormState>());
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _city;
  late final TextEditingController _line1;
  late final TextEditingController _line2;

  CreateRequestDraftController get _draft =>
      ref.read(createRequestDraftProvider.notifier);

  @override
  void initState() {
    super.initState();
    final draft = ref.read(createRequestDraftProvider);
    _title = TextEditingController(text: draft.title);
    _description = TextEditingController(text: draft.description);
    _city = TextEditingController(text: draft.city);
    _line1 = TextEditingController(text: draft.line1);
    _line2 = TextEditingController(text: draft.line2);
    if (widget.initialCategoryId != null) {
      ref.listenManual(
        categoriesProvider,
        (_, next) => _preselectCategory(next.valueOrNull),
      );
      // Catálogo já em cache: aplica depois do primeiro frame (não se mexe
      // em providers durante o `build`).
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _preselectCategory(ref.read(categoriesProvider).valueOrNull),
      );
    }
  }

  var _categoryPreselected = false;

  void _preselectCategory(List<Category>? categories) {
    if (_categoryPreselected || categories == null || !mounted) return;
    _categoryPreselected = true;
    for (final category in categories) {
      if (category.id == widget.initialCategoryId) {
        _draft.update((d) => d.copyWith(category: category));
        return;
      }
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _description, _city, _line1, _line2]) {
      c.dispose();
    }
    super.dispose();
  }

  void _goTo(int step) {
    FocusScope.of(context).unfocus();
    _draft.update((d) => d.copyWith(step: step));
  }

  void _next() {
    final draft = ref.read(createRequestDraftProvider);
    final valid = _formKeys[draft.step].currentState?.validate() ?? false;
    // Sem regiões carregadas não há província/distrito: não avança.
    final addressReady =
        draft.step != _addressStep ||
        (draft.province != null && draft.district != null);
    if (valid && addressReady) _goTo(draft.step + 1);
  }

  void _publish() {
    final draft = ref.read(createRequestDraftProvider);
    if (draft.category == null || draft.district == null) return;
    // Visitante: entra primeiro e volta a este passo, com o rascunho intacto.
    if (ref.read(authControllerProvider) is! AuthStateAuthenticated) {
      unawaited(context.push(loginPath));
      return;
    }
    unawaited(
      ref
          .read(createRequestControllerProvider.notifier)
          .submit(
            draft.toInput(),
            idempotencyKey: _draft.keyForSubmit(),
            createdRequestId: draft.createdRequestId,
            draft: draft,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final draft = ref.watch(createRequestDraftProvider);
    final submission = ref.watch(createRequestControllerProvider);
    final isOnline = ref.watch(isOnlineProvider);
    final step = draft.step;
    final stepLabels = [
      l10n.requestStepCategory,
      l10n.requestStepDetails,
      l10n.requestStepAddress,
      l10n.requestStepReview,
    ];

    ref.listen(createRequestControllerProvider, (previous, next) {
      final created = next.valueOrNull;
      if (created == null || next.isLoading) return;
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.requestFormSuccess)));
      _draft.reset();
      context.pushReplacement(proposalsRoutePath(created.id));
    });

    final body = switch (step) {
      0 => _categoryStep(l10n, draft),
      1 => _detailsStep(l10n, draft),
      2 => _addressStepBody(l10n, draft),
      _ => _reviewStepBody(l10n, draft, submission, isOnline),
    };

    final Widget action =
        step < _reviewStep
            ? AppButton(
              key: const Key('wizardNextButton'),
              label: l10n.commonNext,
              icon: Icons.arrow_forward_rounded,
              expand: true,
              onPressed: _next,
            )
            : AppButton(
              key: const Key('submitRequestButton'),
              label: l10n.requestFormSubmit,
              expand: true,
              loading: submission.isLoading,
              onPressed: isOnline ? _publish : null,
            );

    return PopScope(
      // O "voltar" do sistema recua um passo antes de sair do assistente.
      canPop: step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(step - 1);
      },
      child: Scaffold(
        appBar: AppBar(
          leading:
              step == 0
                  ? CloseButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                  )
                  : BackButton(onPressed: () => _goTo(step - 1)),
          title: Text(l10n.requestFormTitle),
        ),
        body: Column(
          children: [
            const OfflineBanner(),
            _WizardProgress(
              step: step,
              total: _stepCount,
              label: stepLabels[step],
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: AppMotion.of(context, AppMotion.transition),
                switchInCurve: AppMotion.easeOut,
                // Por omissão o AnimatedSwitcher centra; o passo cola ao topo.
                layoutBuilder:
                    (current, previous) => Stack(
                      alignment: Alignment.topCenter,
                      children: [...previous, if (current != null) current],
                    ),
                child: SingleChildScrollView(
                  key: ValueKey(step),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Form(key: _formKeys[step], child: body),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: action,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryStep(AppLocalizations l10n, CreateRequestDraft draft) {
    final categories = ref.watch(categoriesProvider);
    return switch (categories) {
      AsyncData(:final value) => PickerField<Category>(
        key: const Key('categoryField'),
        label: l10n.requestFormCategoryLabel,
        required: true,
        items: value,
        labelOf: (c) => c.name,
        value: draft.category,
        onChanged: (c) => _draft.update((d) => d.copyWith(category: c)),
        validator: (c) => c == null ? l10n.requestFormValidationRequired : null,
      ),
      AsyncError(:final error) => ErrorState(
        error: error,
        onRetry: () => ref.invalidate(categoriesProvider),
      ),
      _ => const SkeletonList(count: 1),
    };
  }

  Widget _detailsStep(AppLocalizations l10n, CreateRequestDraft draft) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          fieldKey: const Key('titleField'),
          label: l10n.requestFormTitleLabel,
          hint: l10n.requestFormTitleHint,
          controller: _title,
          required: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          maxLength: 140,
          onChanged: (v) => _draft.update((d) => d.copyWith(title: v)),
          validator: (value) {
            final length = value?.trim().length ?? 0;
            return length < 3 || length > 140
                ? l10n.requestFormValidationTitleLength
                : null;
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          fieldKey: const Key('descriptionField'),
          label: l10n.requestFormDescriptionLabel,
          helper: l10n.requestFormDescriptionHelper,
          controller: _description,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          textCapitalization: TextCapitalization.sentences,
          minLines: 3,
          maxLines: 6,
          onChanged: (v) => _draft.update((d) => d.copyWith(description: v)),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          l10n.requestFormUrgencyLabel,
          style: Theme.of(context).textTheme.labelMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        SegmentedChoice<UrgencyLevel>(
          options: const [
            UrgencyLevel.low,
            UrgencyLevel.normal,
            UrgencyLevel.high,
            UrgencyLevel.urgent,
          ],
          selected: draft.urgency,
          labelOf: (u) => urgencyLabel(l10n, u),
          optionKeyOf: (u) => Key('urgency_${u.name}'),
          onChanged: (u) => _draft.update((d) => d.copyWith(urgency: u)),
        ),
      ],
    );
  }

  Widget _addressStepBody(AppLocalizations l10n, CreateRequestDraft draft) {
    final regions = ref.watch(regionsProvider);
    final pickers = switch (regions) {
      AsyncData(:final value) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PickerField<Province>(
            key: const Key('provinceField'),
            label: l10n.requestFormProvinceLabel,
            required: true,
            items: value,
            labelOf: (p) => p.name,
            value: draft.province,
            onChanged: _draft.setProvince,
            validator:
                (p) => p == null ? l10n.requestFormValidationRequired : null,
          ),
          const SizedBox(height: AppSpacing.lg),
          PickerField<District>(
            key: const Key('districtField'),
            label: l10n.requestFormDistrictLabel,
            required: true,
            items: draft.province?.districts ?? const [],
            labelOf: (d) => d.name,
            value: draft.district,
            disabledHint: l10n.requestFormDistrictNeedsProvince,
            onChanged:
                (district) =>
                    _draft.update((d) => d.copyWith(district: district)),
            validator:
                (d) => d == null ? l10n.requestFormValidationRequired : null,
          ),
        ],
      ),
      AsyncError(:final error) => ErrorState(
        error: error,
        onRetry: () => ref.invalidate(regionsProvider),
      ),
      _ => const SkeletonList(count: 1),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        pickers,
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          fieldKey: const Key('cityField'),
          label: l10n.requestFormCityLabel,
          controller: _city,
          required: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.addressCity],
          onChanged: (v) => _draft.update((d) => d.copyWith(city: v)),
          validator:
              (v) =>
                  (v == null || v.trim().isEmpty)
                      ? l10n.requestFormValidationRequired
                      : null,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          fieldKey: const Key('line1Field'),
          label: l10n.requestFormLine1Label,
          hint: l10n.requestFormLine1Hint,
          controller: _line1,
          keyboardType: TextInputType.streetAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.streetAddressLine1],
          onChanged: (v) => _draft.update((d) => d.copyWith(line1: v)),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          fieldKey: const Key('line2Field'),
          label: l10n.requestFormLine2Label,
          helper: l10n.requestFormLine2Helper,
          controller: _line2,
          keyboardType: TextInputType.streetAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.streetAddressLine2],
          onChanged: (v) => _draft.update((d) => d.copyWith(line2: v)),
          onFieldSubmitted: (_) => _next(),
        ),
      ],
    );
  }

  Widget _reviewStepBody(
    AppLocalizations l10n,
    CreateRequestDraft draft,
    AsyncValue<ServiceRequest?> submission,
    bool isOnline,
  ) {
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    String orNone(String v) =>
        v.trim().isEmpty ? l10n.requestReviewNotProvided : v.trim();

    Widget section(String title, int step, List<String> lines) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: EyebrowText(title)),
                TextButton(
                  onPressed: () => _goTo(step),
                  child: Text(l10n.commonEdit),
                ),
              ],
            ),
            for (final (i, line) in lines.indexed)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  line,
                  style:
                      i == 0
                          ? text.titleMedium
                          : text.bodyMedium?.copyWith(color: colors.muted),
                ),
              ),
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section(l10n.requestStepCategory, 0, [draft.category?.name ?? '']),
        section(l10n.requestStepDetails, 1, [
          draft.title,
          orNone(draft.description),
          '${l10n.requestFormUrgencyLabel}: ${urgencyLabel(l10n, draft.urgency)}',
        ]),
        section(
          l10n.requestStepAddress,
          2,
          [
            [draft.district?.name, draft.province?.name].nonNulls.join(', '),
            draft.city,
            [
              draft.line1,
              draft.line2,
            ].where((l) => l.trim().isNotEmpty).join(' · '),
          ].where((l) => l.trim().isNotEmpty).toList(),
        ),
        if (!isOnline)
          InlineNotice(message: l10n.requestFormOfflineDisabled)
        else if (submission case AsyncError(:final error))
          ErrorState(error: error, onRetry: _publish),
      ],
    );
  }

}

class _WizardProgress extends StatelessWidget {
  const _WizardProgress({
    required this.step,
    required this.total,
    required this.label,
  });

  final int step;
  final int total;
  final String label;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EyebrowText(l10n.requestWizardEyebrow, accent: true),
          const SizedBox(height: AppSpacing.sm),
          TweenAnimationBuilder<double>(
            tween: Tween(end: (step + 1) / total),
            duration: AppMotion.of(context, AppMotion.transition),
            curve: AppMotion.easeOut,
            builder:
                (context, value, _) => ClipRRect(
                  borderRadius: AppRadii.smAll,
                  child: LinearProgressIndicator(
                    value: value,
                    semanticsLabel: l10n.requestWizardProgress(
                      step + 1,
                      total,
                      label,
                    ),
                  ),
                ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.requestWizardProgress(step + 1, total, label),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
