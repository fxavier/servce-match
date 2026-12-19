import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/app_exception.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../regions/data/regions_repository.dart';
import '../data/request_repository.dart';
import 'create_request_controller.dart';

/// `POST /v1/requests` + `POST /v1/requests/{id}/publish` — primeiro passo
/// do fluxo mínimo desta ronda: autenticar → **criar pedido** → ver
/// propostas.
class CreateRequestScreen extends ConsumerStatefulWidget {
  const CreateRequestScreen({super.key});

  @override
  ConsumerState<CreateRequestScreen> createState() =>
      _CreateRequestScreenState();
}

class _CreateRequestScreenState extends ConsumerState<CreateRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _cityController = TextEditingController();
  final _line1Controller = TextEditingController();
  final _line2Controller = TextEditingController();

  String? _categoryId;
  Province? _province;
  District? _district;
  UrgencyLevel _urgency = UrgencyLevel.normal;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _cityController.dispose();
    _line1Controller.dispose();
    _line2Controller.dispose();
    super.dispose();
  }

  String? _optional(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  void _submit() {
    final l10n = AppLocalizations.of(context);
    if (_categoryId == null || !_formKey.currentState!.validate()) return;

    final input = CreateServiceRequest(
      categoryId: _categoryId!,
      title: _titleController.text.trim(),
      description:
          _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
      address: Address(
        line1: _optional(_line1Controller),
        line2: _optional(_line2Controller),
        city: _cityController.text.trim(),
        regionCode: _district!.code,
        provinceCode: _province!.code,
        country: 'MZ',
      ),
      urgency: _urgency,
    );

    unawaited(ref.read(createRequestControllerProvider.notifier).submit(input));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.requestFormSubmitting)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(categoriesProvider);
    final regions = ref.watch(regionsProvider);
    final submission = ref.watch(createRequestControllerProvider);

    ref.listen(createRequestControllerProvider, (previous, next) {
      next.whenOrNull(
        data: (created) {
          if (created == null) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(l10n.requestFormSuccess)));
          context.pushReplacement('/requests/${created.id}/proposals');
        },
        error: (error, stackTrace) {
          final message =
              error is ServerProblemException
                  ? (error.problem.detail ?? error.problem.title)
                  : l10n.commonGenericErrorMessage;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
        },
      );
    });

    final isSubmitting = submission.isLoading;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.requestFormTitle)),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: AsyncValueView<List<Category>>(
              value: categories,
              onRetry: () => ref.invalidate(categoriesProvider),
              dataBuilder:
                  (context, items) => SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DropdownButtonFormField<String>(
                            key: const Key('categoryField'),
                            value: _categoryId,
                            decoration: InputDecoration(
                              labelText: l10n.requestFormCategoryLabel,
                            ),
                            items: [
                              for (final category in items)
                                DropdownMenuItem(
                                  value: category.id,
                                  child: Text(category.name),
                                ),
                            ],
                            onChanged:
                                (value) => setState(() => _categoryId = value),
                            validator:
                                (value) =>
                                    value == null
                                        ? l10n.requestFormValidationRequired
                                        : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('titleField'),
                            controller: _titleController,
                            decoration: InputDecoration(
                              labelText: l10n.requestFormTitleLabel,
                            ),
                            validator: (value) {
                              final length = value?.trim().length ?? 0;
                              if (length < 3 || length > 140) {
                                return l10n.requestFormValidationTitleLength;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('descriptionField'),
                            controller: _descriptionController,
                            decoration: InputDecoration(
                              labelText: l10n.requestFormDescriptionLabel,
                            ),
                            maxLines: 3,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('cityField'),
                            controller: _cityController,
                            decoration: InputDecoration(
                              labelText: l10n.requestFormCityLabel,
                            ),
                            validator:
                                (value) =>
                                    (value == null || value.trim().isEmpty)
                                        ? l10n.requestFormValidationRequired
                                        : null,
                          ),
                          const SizedBox(height: 12),
                          AsyncValueView<List<Province>>(
                            value: regions,
                            onRetry: () => ref.invalidate(regionsProvider),
                            dataBuilder:
                                (context, provinces) => Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    DropdownButtonFormField<Province>(
                                      key: const Key('provinceField'),
                                      value: _province,
                                      decoration: InputDecoration(
                                        labelText:
                                            l10n.requestFormProvinceLabel,
                                      ),
                                      items: [
                                        for (final province in provinces)
                                          DropdownMenuItem(
                                            value: province,
                                            child: Text(province.name),
                                          ),
                                      ],
                                      onChanged:
                                          (value) => setState(() {
                                            _province = value;
                                            _district = null;
                                          }),
                                      validator:
                                          (value) =>
                                              value == null
                                                  ? l10n
                                                      .requestFormValidationRequired
                                                  : null,
                                    ),
                                    const SizedBox(height: 12),
                                    DropdownButtonFormField<District>(
                                      key: const Key('districtField'),
                                      value: _district,
                                      decoration: InputDecoration(
                                        labelText:
                                            l10n.requestFormDistrictLabel,
                                      ),
                                      items: [
                                        for (final district
                                            in _province?.districts ??
                                                const <District>[])
                                          DropdownMenuItem(
                                            value: district,
                                            child: Text(district.name),
                                          ),
                                      ],
                                      onChanged:
                                          (value) =>
                                              setState(() => _district = value),
                                      validator:
                                          (value) =>
                                              value == null
                                                  ? l10n
                                                      .requestFormValidationRequired
                                                  : null,
                                    ),
                                  ],
                                ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('line1Field'),
                            controller: _line1Controller,
                            decoration: InputDecoration(
                              labelText: l10n.requestFormLine1Label,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('line2Field'),
                            controller: _line2Controller,
                            decoration: InputDecoration(
                              labelText: l10n.requestFormLine2Label,
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<UrgencyLevel>(
                            key: const Key('urgencyField'),
                            value: _urgency,
                            decoration: InputDecoration(
                              labelText: l10n.requestFormUrgencyLabel,
                            ),
                            items: [
                              DropdownMenuItem(
                                value: UrgencyLevel.low,
                                child: Text(l10n.urgencyLow),
                              ),
                              DropdownMenuItem(
                                value: UrgencyLevel.normal,
                                child: Text(l10n.urgencyNormal),
                              ),
                              DropdownMenuItem(
                                value: UrgencyLevel.high,
                                child: Text(l10n.urgencyHigh),
                              ),
                              DropdownMenuItem(
                                value: UrgencyLevel.urgent,
                                child: Text(l10n.urgencyUrgent),
                              ),
                            ],
                            onChanged:
                                (value) => setState(
                                  () => _urgency = value ?? UrgencyLevel.normal,
                                ),
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            key: const Key('submitRequestButton'),
                            onPressed: isSubmitting ? null : _submit,
                            child:
                                isSubmitting
                                    ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                    : Text(l10n.requestFormSubmit),
                          ),
                        ],
                      ),
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
