# Cliente gerado a partir de `docs/api/openapi.yaml`

**Não editar `*.g.dart` / `*.freezed.dart` à mão.** São produzidos por
`build_runner` a partir de:

- `servimatch_api.dart` — interface `retrofit` (`@RestApi`) com um método por
  `operationId` do contrato.
- `models/*.dart` — modelos `freezed` + `json_serializable`, um por schema do
  contrato (mesmo nome, mesmos campos, mesma obrigatoriedade).

## Comando de geração

```bash
cd mobile
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

Corre isto sempre que `docs/api/openapi.yaml` mudar (o `api-contract` avisa
os consumidores) ou sempre que editares as interfaces/modelos acima.

## Nota sobre esta ronda (fast-follow, onda 1)

Não existe, neste momento, um gerador (`openapi-generator` ou equivalente)
que produza diretamente **retrofit + freezed** — a stack escolhida no
`CLAUDE.md`/skill `flutter-feature-slice` — a partir de OpenAPI 3.1. As
alternativas disponíveis (ex. gerador `dart-dio`) produzem um cliente Dio
próprio com modelos `built_value`, o que trocaria de stack a meio do
projeto. Optou-se por manter a interface `retrofit` e os modelos `freezed`
**escritos à mão para espelhar 1:1 o contrato** (nome de schema, campos,
obrigatoriedade, enums) e deixar a `build_runner` gerar toda a
implementação (serialização JSON, corpo dos métodos HTTP) — é o fluxo
normal de trabalho com `retrofit` em Dart, que **sempre** exige uma
interface anotada manualmente (não existe geração 100% automática da
interface a partir do OpenAPI para esta combinação).

Cobertura atual: todas as operações do contrato usadas pela app (clientes
e prestadores), **exceto as de administração** (`decideProviderApproval`,
`listAllSubscriptionPlans`, `updateSubscriptionPlan`, `listAdminPayments`,
`resolvePaymentReview`), bloqueadas por ADR pendente, e `paymentWebhook`
(só servidor-a-servidor):

- App/dispositivo: `getAppVersionStatus`, `registerDeviceToken`,
  `deleteDeviceToken`
- Catálogo: `listCategories`, `listRegions`, `listSubscriptionPlans`
- Uploads: `createUpload` (o `PUT` ao storage vive em
  `core/network/signed_upload.dart`, fora deste cliente, sem token)
- Pedidos: `createRequest`, `getRequest`, `publishRequest`, `listMyRequests`
- Propostas: `listRequestProposals`, `createProposal`, `listMyProposals`,
  `acceptProposal`
- Prestadores: `searchProviders`, `getProvider`, `listProviderReviews`,
  `getMyProviderProfile`, `updateMyProviderProfile`, `listProviderInbox`
- Chat: `listConversations`, `listMessages`, `sendMessage`
- Marcações/avaliações: `getBooking`, `completeBooking`, `createReview`
- Subscrições: `createSubscription`, `getMySubscription`,
  `payMySubscriptionNow`, `changeMyPayer`, `declareNonRenewal`,
  `withdrawNonRenewal`

Notas de forma: parâmetros `status` (enum em query) são `String` — usar
`RequestStatus.outboundValue`; os `allOf` do contrato (`ProviderProfile`,
`BookingDetail`, `CreateSubscription`) estão achatados num único modelo;
`RatingDistribution` mapeia as chaves JSON `"5"`…`"1"` para
`fiveStars`…`oneStar`. O `Idempotency-Key` é obrigatório em todos os
métodos novos (`registerDeviceToken` e `payMySubscriptionNow` mantêm-no
opcional por compatibilidade com o código existente). Se a equipa adotar um
gerador OpenAPI dedicado no futuro, substitui-se este diretório por inteiro —
os consumidores (`features/**`) só dependem de `models/models.dart` e
`servimatch_api.dart`, nunca dos ficheiros `.g.dart`/`.freezed.dart`
diretamente. O teste `test/core/network/servimatch_api_operations_test.dart`
verifica método, caminho, query, `Idempotency-Key` e corpo de cada operação.

## Aviso conhecido do gerador (`toJson()`)

`dart run build_runner build` avisa, para os `@Body()` (`RegisterDeviceToken`,
`CreateServiceRequest`, e os restantes corpos): *"must provide a `toJson()` method which return a
Map"*. É uma limitação de ordenação de fases entre `retrofit_generator` e
`freezed`/`json_serializable` (o primeiro resolve `servimatch_api.dart`
antes de os `.freezed.dart` dos modelos existirem nessa passagem) — os
modelos **têm** `toJson()`, gerado corretamente. Por causa do aviso, o
código gerado passa o objeto `freezed` diretamente como `data:` em vez de
chamar `.toJson()` explicitamente; funciona à mesma porque
`BaseOptions.contentType` está fixado como `application/json`
(`dio_provider.dart`), o que faz o transformador por omissão do Dio chamar
`jsonEncode(data)` — e o `jsonEncode` do `dart:convert`, quando não sabe
codificar um objeto diretamente, invoca `data.toJson()` dinamicamente. Não
mexer nisto à mão; se um dia o aviso desaparecer (nova versão do gerador),
o comportamento não muda.

## Compatibilidade

Todos os modelos toleram campos desconhecidos (comportamento por omissão do
`json_serializable`: só lê o que conhece). Os enums que o servidor pode
alargar de forma aditiva (`RequestStatus`, `ProposalStatus`,
`VersionStatus.status`) têm um valor `unknown` de reserva via
`@JsonKey(unknownEnumValue: ...)`, para que um valor novo não rebente o
parse — a UI trata `unknown` como um estado neutro, nunca como erro fatal.
