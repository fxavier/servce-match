import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/generated/models/models.dart';

/// Rascunho do assistente "Publicar um pedido". Vive num provider **sem**
/// `autoDispose`: sair do ecrã e voltar retoma o passo e os campos.
// ponytail: só em memória — sobrevive à navegação, não a matar a app.
// Persistir em SharedPreferences se o produto o pedir.
class CreateRequestDraft {
  const CreateRequestDraft({
    this.step = 0,
    this.category,
    this.urgency = UrgencyLevel.normal,
    this.title = '',
    this.description = '',
    this.province,
    this.district,
    this.city = '',
    this.line1 = '',
    this.line2 = '',
  });

  final int step;
  final Category? category;
  final UrgencyLevel urgency;
  final String title;
  final String description;
  final Province? province;
  final District? district;
  final String city;
  final String line1;
  final String line2;

  CreateRequestDraft copyWith({
    int? step,
    Category? category,
    UrgencyLevel? urgency,
    String? title,
    String? description,
    Province? province,
    District? district,
    bool clearDistrict = false,
    String? city,
    String? line1,
    String? line2,
  }) => CreateRequestDraft(
    step: step ?? this.step,
    category: category ?? this.category,
    urgency: urgency ?? this.urgency,
    title: title ?? this.title,
    description: description ?? this.description,
    province: province ?? this.province,
    district: clearDistrict ? null : district ?? this.district,
    city: city ?? this.city,
    line1: line1 ?? this.line1,
    line2: line2 ?? this.line2,
  );

  /// Corpo de `POST /v1/requests`. Só chamar com o rascunho validado.
  CreateServiceRequest toInput() {
    String? optional(String value) =>
        value.trim().isEmpty ? null : value.trim();
    return CreateServiceRequest(
      categoryId: category!.id,
      title: title.trim(),
      description: optional(description),
      address: Address(
        line1: optional(line1),
        line2: optional(line2),
        city: city.trim(),
        regionCode: district!.code,
        provinceCode: province!.code,
        country: 'MZ',
      ),
      urgency: urgency,
    );
  }
}

class CreateRequestDraftController extends Notifier<CreateRequestDraft> {
  @override
  CreateRequestDraft build() => const CreateRequestDraft();

  void update(CreateRequestDraft Function(CreateRequestDraft) change) =>
      state = change(state);

  /// Mudar de província limpa o distrito (pode não pertencer à nova).
  void setProvince(Province province) =>
      state = state.copyWith(
        province: province,
        clearDistrict: province != state.province,
      );

  void reset() => state = const CreateRequestDraft();
}

final createRequestDraftProvider =
    NotifierProvider<CreateRequestDraftController, CreateRequestDraft>(
      CreateRequestDraftController.new,
    );
