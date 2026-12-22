import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/models/auth_state.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../shared/idempotency/intent_key.dart';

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
    this.idempotencyKey,
    this.createdRequestId,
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

  /// `Idempotency-Key` da intenção "publicar este pedido": nasce no primeiro
  /// envio, repete-se nos retries e morre com o rascunho (sucesso ou
  /// alteração do conteúdo).
  final String? idempotencyKey;

  /// Id do pedido já criado (`DRAFT`) cuja publicação falhou: o retry só
  /// volta a publicar este id, não cria outro. Só vale para o conteúdo com
  /// que foi criado.
  final String? createdRequestId;

  /// O conteúdo **enviado** como valor comparável: a intenção do `IntentKey`.
  Object get contentIntent => (
    category?.id,
    urgency,
    title.trim(),
    description.trim(),
    province?.code,
    district?.code,
    city.trim(),
    line1.trim(),
    line2.trim(),
  );

  /// Mesmo conteúdo **enviado** (ignora o passo e a chave; compara os valores
  /// já aparados, como [toInput] os envia).
  bool sameContentAs(CreateRequestDraft other) =>
      category == other.category &&
      urgency == other.urgency &&
      title.trim() == other.title.trim() &&
      description.trim() == other.description.trim() &&
      province == other.province &&
      district == other.district &&
      city.trim() == other.city.trim() &&
      line1.trim() == other.line1.trim() &&
      line2.trim() == other.line2.trim();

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
    String? idempotencyKey,
    String? createdRequestId,
    bool clearKey = false,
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
    idempotencyKey: clearKey ? null : idempotencyKey ?? this.idempotencyKey,
    createdRequestId:
        clearKey ? null : createdRequestId ?? this.createdRequestId,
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
  /// A regra única de chaves (`IntentKey`): a intenção é o conteúdo enviado.
  final _key = IntentKey();

  @override
  CreateRequestDraft build() {
    _key.clear();
    // O rascunho (morada, chave, pedido já criado) é de um utilizador: muda o
    // `sub` ou termina a sessão e recomeça vazio. Exceção: o rascunho de um
    // visitante passa para a conta com que entra (login só ao publicar).
    ref.listen(
      authControllerProvider.select(
        (s) => s is AuthStateAuthenticated ? s.user.subject : null,
      ),
      (previous, _) {
        if (previous != null) ref.invalidateSelf();
      },
    );
    return const CreateRequestDraft();
  }

  /// Mudar o conteúdo é outra intenção: a chave e o pedido já criado deixam de
  /// valer (mudar só de passo não os altera).
  // ponytail: limitação conhecida — se o conteúdo muda depois de o pedido ter
  // sido criado mas não publicado, o `DRAFT` antigo fica no servidor (o
  // contrato admite pedidos em DRAFT) e cria-se outro com chave nova. Apagar
  // o rascunho antigo só se o contrato ganhar essa operação.
  void update(CreateRequestDraft Function(CreateRequestDraft) change) {
    final next = change(state);
    if (!next.sameContentAs(state)) _key.clear();
    state = next.sameContentAs(state) ? next : next.copyWith(clearKey: true);
  }

  /// A chave para o envio em curso: gera-a no primeiro envio e devolve a
  /// mesma nos retries.
  String keyForSubmit() {
    final key = _key.take(state.contentIntent);
    if (state.idempotencyKey != key) {
      state = state.copyWith(idempotencyKey: key);
    }
    return key;
  }

  /// Falha do envio: uma resposta definitiva (4xx) descarta a chave (o
  /// retry é outra tentativa); offline, timeout e 5xx mantêm-na. O pedido já
  /// criado (`createdRequestId`) mantém-se: o retry só o volta a publicar.
  void settleSubmit(Object error) {
    _key.settle(error);
    if (_key.intent == null && state.idempotencyKey != null) {
      state = CreateRequestDraft(
        step: state.step,
        category: state.category,
        urgency: state.urgency,
        title: state.title,
        description: state.description,
        province: state.province,
        district: state.district,
        city: state.city,
        line1: state.line1,
        line2: state.line2,
        createdRequestId: state.createdRequestId,
      );
    }
  }

  /// Regista o pedido criado para o envio que foi feito com [content]; ignora
  /// se o utilizador já alterou o conteúdo entretanto.
  void markCreated(String requestId, CreateRequestDraft content) {
    if (!state.sameContentAs(content)) return;
    state = state.copyWith(createdRequestId: requestId);
  }

  /// Mudar de província limpa o distrito (pode não pertencer à nova).
  void setProvince(Province province) => update(
    (d) =>
        d.copyWith(province: province, clearDistrict: province != d.province),
  );

  void reset() {
    _key.clear();
    state = const CreateRequestDraft();
  }
}

final createRequestDraftProvider =
    NotifierProvider<CreateRequestDraftController, CreateRequestDraft>(
      CreateRequestDraftController.new,
    );
