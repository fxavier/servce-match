# Paridade com o web — lanes paralelas

A base (`feat/mobile-flutter/parity-base`) já contém tudo o que é partilhado.
Cada lane escreve **só** no seu âmbito; o resto é leitura.

## Âmbitos de escrita

| Lane | Feature | Pode escrever |
|---|---|---|
| L1 | search | `lib/features/search/**`, `lib/l10n/parts/search.arb`, `test/features/search/**`, `test_goldens/search/**` |
| L2 | chat | `lib/features/chat/**`, `lib/l10n/parts/chat.arb`, `test/features/chat/**`, `test_goldens/chat/**` |
| L3 | provider_profile | `lib/features/provider_profile/**`, `lib/l10n/parts/provider_profile.arb`, `test/features/provider_profile/**`, `test_goldens/provider_profile/**` |
| L4 | provider_work | `lib/features/provider_work/**`, `lib/l10n/parts/provider_work.arb`, `test/features/provider_work/**`, `test_goldens/provider_work/**` |
| L5 | customer_flow + proposals | `lib/features/customer_flow/**`, `lib/features/proposals/**` (aceitar proposta e "Conversar" vivem no ecrã de propostas), `lib/l10n/parts/customer_flow.arb`, `test/features/customer_flow/**`, `test/features/proposals/**`, `test_goldens/customer_flow/**` |
| L6 | subscription | `lib/features/subscription/**`, `lib/l10n/parts/subscription.arb`, `test/features/subscription/**`, `test_goldens/subscription/**` |

Todas as lanes podem ainda fazer commit da saída de ferramentas:
`lib/l10n/app_pt.arb`, `lib/l10n/generated/**` e os `*.g.dart`/`*.freezed.dart`
**dentro do seu âmbito** (`dart run build_runner build --delete-conflicting-outputs`).

## Ficheiros proibidos (para todas as lanes)

`lib/app/router.dart`, `lib/app/app.dart`, `lib/app/app_shell.dart`,
`lib/app/feature_registry.dart`, `lib/app/feature_routes.dart`,
`lib/app/route_paths.dart`, `pubspec.yaml`/`pubspec.lock`, `lib/l10n/app_pt.arb`
**à mão**, `lib/l10n/parts/core.arb`, `lib/core/**`, `lib/shared/**`,
`lib/core/network/generated/**`, `ios/**`, `android/**`, `tool/**`,
`test/widget_helpers/**` e `test_goldens/golden_harness.dart` (+ os testes na
raiz de `test_goldens/`).

Faltou algo na base (um widget, um método do cliente, uma dependência, uma
constante de rota)? **Para e reporta** — não contornes. Faltou algo no contrato?
Pedido ao `api-contract`; nunca `docs/api/**`.

## Rotas e separadores

* Cada feature expõe **um** valor `FeatureRoutes` em
  `lib/features/<f>/<f>_routes.dart` (já existe, vazio, para as 5 features
  novas). A lane substitui `const xRoutes = FeatureRoutes.empty` pelo seu valor:

  ```dart
  final chatRoutes = FeatureRoutes(
    routes: (rootKey) => [            // por cima do shell
      GoRoute(parentNavigatorKey: rootKey,
              path: conversationRoutePattern,
              builder: (c, s) => ChatScreen(id: s.pathParameters['conversationId']!)),
    ],
    tabs: [                           // 0..n separadores
      ShellTab(feature: 'chat', id: 'conversations',
               roles: {ShellRole.customer}, order: 20,
               label: (l10n) => l10n.chat_tab, icon: Icons.chat_bubble_outline,
               selectedIcon: Icons.chat_bubble, rootPath: conversationsPath,
               routes: [GoRoute(path: conversationsPath, builder: ...)]),
    ],
  );
  ```
* Ordem na barra (`order`): Início 0 · feature 10 · feature 20 · Conta 100.
  Cliente: Início · Pedidos (`customer_flow`, 10) · Conversas (`chat`, 20) ·
  Conta. Prestador: Painel · Pedidos (`provider_work`, 10) · Propostas
  (`provider_work`, 20) · Conta. A chave do destino é `nav_<feature>_<id>`.
* Para navegar para um ecrã **de outra feature** usa as constantes de
  `lib/app/route_paths.dart` com `context.push(...)`. Uma feature **nunca**
  importa a `presentation` de outra. A feature dona regista a `GoRoute`
  (padrões `*RoutePattern` no mesmo ficheiro). Cada caminho tem um só dono:

  | Constante | Caminho | Dono |
  |---|---|---|
  | `providerProfilePath(id)` | `/providers/:id` | L1 search |
  | `conversationsPath`, `conversationPath(id)` | `/conversations[/:id]` | L2 chat |
  | `myProviderProfilePath` | `/me/provider-profile` | L3 provider_profile |
  | `providerRequestPath(id)` (+ todo o prefixo `/work/**`) | `/work/requests/:id` | L4 provider_work |
  | `bookingPath(id)` | `/bookings/:id` | L5 customer_flow |
  | `proposalsRoutePath(id)` = detalhe do pedido do **cliente** | `/requests/:id/proposals` | L5 (via `features/proposals`) |
  | `subscriptionPath` | `/subscription` | L6 subscription |
  | `newRequestPath({categoryId})` | `/requests/new` | base (`features/requests`) |

  Não existe rota genérica `/requests/:requestId`. O registo declara as
  features da base antes das lanes (o GoRouter casa por ordem) e o
  `feature_registry_test` falha com caminhos repetidos (ignorando nomes de
  parâmetros) ou um padrão que sombreie o literal de outra feature.
* Teste de navegação: `pumpRouterApp(tester, roles, registry: [...])` em
  `test/widget_helpers/pump_router_app.dart` injeta um registo de teste.

## Textos (ARB)

Edita só `lib/l10n/parts/<feature>.arb`, com chaves `<feature>_…`
(`chat_title`, `provider_work_empty`). Depois:

```bash
dart run tool/merge_arb.dart && flutter gen-l10n
```

e faz commit da parte + `lib/l10n/app_pt.arb` + `lib/l10n/generated/**`.
Detalhes e regras em `lib/l10n/parts/README.md`. Em conflito de merge nos
ficheiros gerados, volta a correr o comando; nunca resolvas à mão.

## Peças partilhadas disponíveis

* `PaginatedListView<T>` + `PaginatedController<T>` (`lib/shared/`): lista por
  cursor com esqueleto, vazio, erro/offline, pull-to-refresh e "carregar mais".
* `mapProblem(error)` → `MappedProblem{kind,…}` e `problemMessage(l10n, p)`:
  403 (com `isSubscriptionRequired`), 404, 409 (`retryAfter`), 422, 429,
  offline, server (`correlationId`), `uploadTooLarge`. `ErrorState` já os usa.
  `ProblemKind.server` mostra o `detail` do servidor quando existe (o `detail`
  dos 5xx do backend é seguro para o utilizador e está em pt-PT).
* `StatusBadge.request/.proposal/.subscription/.booking/.chargeAttempt`.
* `urgencyLabel(l10n, urgency)` (`lib/shared/widgets/urgency_label.dart`):
  rótulo pt de `UrgencyLevel`; `unknown` mostra "Estado desconhecido".
* `AppPoller` / `Polling` / `pollWhileAlive` (`lib/shared/polling/`): só com a
  app em primeiro plano; `Duration.zero` desativa nos testes. Para refrescar
  uma lista paginada **ordenada por criação** (mensagens do chat) usa
  `controller.mergeFirstPage((item) => item.id)` — **não** `refresh()`, que
  descarta as páginas antigas já carregadas. O merge só acontece se a primeira
  página nova **se sobrepõe** ao que está carregado: então substitui no sítio
  os itens com o mesmo id, põe os novos à frente e mantém o resto e o cursor.
  Em qualquer outro caso (lista vazia, sem sobreposição) a lista é substituída
  pela página e adota o seu cursor, como `refresh()`. **Listas reordenadas por
  atividade (conversas, caixa de entrada) não usam `mergeFirstPage`: fazem poll
  com `refresh()`.**
* `SignedUploader` (`lib/core/network/signed_upload.dart`): `PUT` ao URL
  pré-assinado sem token, devolve o `imageId`. `image_picker` já está no
  `pubspec.yaml`. Se o ficheiro excede `maxSizeBytes`
  lança `UploadRejectedException` sem fazer pedido; **não** se verifica a
  expiração no dispositivo (o relógio pode estar errado; o storage decide e
  responde com `UnexpectedApiException`). Depois de qualquer falha de upload,
  o retry pede um **novo** alvo (`POST /v1/uploads`); nunca reutiliza um alvo
  expirado. As lanes mostram o erro com
  `problemMessage(l10n, mapProblem(e))` (`ProblemKind.uploadTooLarge`), nunca com
  texto próprio.
* `ServiMatchApi` cobre todas as operações não-admin do contrato; parâmetros
  `status` em query são `String`: obtém-nos com `RequestStatus.outboundValue`
  (recusa `unknown` com `ArgumentError`). Os enums têm `wireValue` como fonte
  única (JSON e query); enviar um `unknown` num corpo também lança
  `ArgumentError` (dentro de `DioException.error`). Corpos de pedido omitem
  campos opcionais ausentes; datas de pedido saem em UTC com `Z`.

## Testes

`flutter analyze --fatal-infos`, `flutter test` e `flutter test test_goldens`
têm de ficar verdes. Os *goldens* vivem **fora** de `test/`, em
`mobile/test_goldens/<feature>/` (a CI corre em Ubuntu e os *goldens* geram-se
em macOS — decisão já aprovada), e **não** se regeneram sem motivo explicado.
Um *golden* de lane: `test_goldens/<feature>/<nome>_golden_test.dart` com
`import '../golden_harness.dart';` e `goldenMatrix(...)`; os PNG ficam em
`test_goldens/<feature>/goldens/` (verificado). Atualizar só os da tua lane:
`flutter test --update-goldens test_goldens/<feature>`, sempre em macOS.
Sem cores/tamanhos literais fora de `lib/core/theme/`; todo o texto por
`AppLocalizations`.

## Idempotência

Uma `Idempotency-Key` por **intenção do utilizador** (publicar este pedido,
enviar esta mensagem, pagar agora). Regra ÚNICA, implementada uma só vez em
`lib/shared/idempotency/intent_key.dart` (`IntentKey`); nenhuma funcionalidade
reimplementa a sua:

1. **Reutiliza** a chave só para uma intenção **igual** (`==`) à que a criou
   (`take(intent)`) e, se a funcionalidade definir um `ttl`, enquanto for mais
   nova que ele. Outra intenção ou chave caducada = chave nova.
2. **Mantém** a chave quando o resultado é incerto: sem rede, timeout,
   resposta ilegível ou **5xx** (o servidor pode ter gravado).
3. **Descarta** a chave em qualquer resposta definitiva: sucesso (`clear()`) ou
   **4xx** (`settle(error)`).

Nunca uma chave nova por tentativa — é isso que anula a idempotência. A chave
vive com o estado da intenção (controlador), em memória, não no repositório.
Quem a usa: enviar orçamento (intenção = corpo), mensagem do chat (um
`IntentKey` por mensagem), guardar perfil (intenção = corpo do `PUT`),
aceitar proposta, concluir serviço, avaliar. O **checkout** constrói a sua
intenção tipada sobre o mesmo `IntentKey`: `('pay', pagador mascarado)` ou
`('subscribe', corpo)`, ambas com `ttl = kPushWaitWindow` (um pagamento ou
subscrição repetido horas depois tem chave nova, senão o servidor repetiria a
resposta antiga em cache). `CreateRequestDraft.idempotencyKey`
(`keyForSubmit()`) segue a mesma regra com o conteúdo do rascunho como
intenção; o rascunho (e a chave) reinicia com o utilizador autenticado.
`registerDeviceToken` e `payMySubscriptionNow` mantêm a chave opcional no
cliente (compatibilidade); as restantes escritas exigem-na.

Intenção em duas chamadas (criar + publicar): guarda também o id do que já foi
criado (`CreateRequestDraft.createdRequestId`, registado pelo próprio
controlador, que apanha o notificador do rascunho antes do primeiro `await`). Se a segunda
falha, o retry com o mesmo conteúdo só repete a segunda chamada; se o conteúdo
muda, é outra intenção (chave nova, novo pedido; o `DRAFT` antigo fica no
servidor). Se a segunda chamada responde `409`, **lê o recurso** para confirmar:
`getRequest(id)` com estado diferente de `DRAFT` é sucesso (a publicação anterior
chegou ao servidor) e segue-se como uma publicação bem-sucedida. Chave e id só
vivem em memória; "mesmo conteúdo" compara os valores aparados que `toInput()`
envia.
