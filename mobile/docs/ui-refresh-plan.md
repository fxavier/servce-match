# Plano — refresh visual da app móvel (identidade do web, UX nativa)

Ramo `feat/mobile-flutter/ui-refresh`. Fonte visual: `web/site/src/styles/theme.css`,
`global.css`, `components/ui/**`. Âmbito de escrita: `mobile/**` apenas.

## 1. Tokens mapeados (`lib/core/theme/app_tokens.dart`)

| Web (`theme.css`) | Flutter |
|---|---|
| `navy-950/900/800/700/600/300/100`, `orange-600/500/400/300`, `signal-500/400`, `mist-50/100/200`, `success`, `whatsapp` | `AppPalette` — hex copiados literalmente |
| `:root` (escuro) / `:root.light` (claro): `background`, `foreground`, `muted`, `surface`, `surface-2`, `line`, `accent`, `accent-fg`, `whatsapp-fg` | `AppColors.dark` / `AppColors.light` (`ThemeExtension`) + `ColorScheme` completo |
| `line` escuro = `rgb(255 255 255 / 8%)` | `0x14FFFFFF` |
| `shadow-card(-hover)` (escuro: `none`) | `AppShadows` na extensão, por tema |
| `radius-sm/md/lg/xl/full` = 8/14/20/28/pílula | `AppRadii` |
| `duration-micro/transition` 180/320 ms, `ease-out (0.22,1,0.36,1)` | `AppMotion`; `Duration.zero` se `MediaQuery.disableAnimations` |
| Archivo / Instrument Sans / IBM Plex Mono | `AppTypography`, ficheiros TTF estáticos em `assets/fonts/` + `OFL.txt` |
| `h1 clamp(2rem…3.25rem)`, `h2 clamp(1.5rem…2rem)`, card-title 1.125rem, body 1rem/1.65, caption .875rem, eyebrow .75rem/+0.08em | h1 30, h2 23, título de cartão 18, corpo 16 (altura 1.5), caption 14, eyebrow 12 mono maiúsculas; `textScaler` do sistema respeitado (sem alturas fixas em texto) |

Mapeamento `ColorScheme`: `primary` = orange-500, `secondary` = signal-500,
`surface` = surface, `surfaceContainerHigh` = surface-2, `outline(Variant)` = line,
`error` = orange-600 (o web não usa vermelho — `Field.tsx`: "o laranja carrega
a semântica de erro").

## 2. Componentes (`lib/shared/widgets/`)

`AppButton` (primary com gradiente orange-600→400 e brilho; secondary; ghost;
outline; loading/disabled; altura ≥ 48), `AppCard` (surface-card: raio lg, linha,
sombra por tema), `StatusBadge` (tons neutral/accent/signal/success/warning; mapa
enum→rótulo pt, `unknown` → "Estado desconhecido", nunca o valor cru),
`EyebrowText`, `MoneyText` (reusa `formatMoney` de `core/locale` — já é a
constante única), `RatingStars`, `EmptyState`, `ErrorState` (Problem Details →
título/detalhe + `REF <correlationId>` em mono), `SkeletonList`, `AppTextField`,
`SegmentedChoice`, `RequestStatusStepper` (Rascunho → Publicado → Em negociação
→ Confirmado → Em curso → Concluído; Cancelado à parte), `SearchablePickerSheet`
(categoria/província/distrito), `ConfirmSheet`, `OfflineBanner` (refeito).
`AsyncValueView` passa a usar `SkeletonList`/`ErrorState`/`EmptyState`.
Catálogo `/debug/design-system` só com `kDebugMode`.

## 3. Ecrãs a migrar (um commit cada)

| Ecrã atual | Depois |
|---|---|
| Splash (`router.dart`) + splash do `VersionGate` | Marca + indicador no tema |
| `VersionGate` (bloqueio) | Redesenho; `UPDATE_RECOMMENDED` passa a mostrar aviso dispensável (a chave l10n já existe e não é usada) |
| `LoginScreen` | Hero navy, CTA gradiente em baixo; fluxo RFC 8252 intocado |
| `HomeScreen` (cliente) | Separador **Início**: saudação + FAB estendido "Publicar pedido" |
| `HomeScreen` (prestador) | Separador **Painel**: cartão de estado da subscrição → Conta › Subscrição |
| `CreateRequestScreen` (formulário único) | Assistente de 4 passos (Categoria → Detalhes → Morada → Rever), barra de progresso, "Seguinte" fixo acima do teclado, pickers em bottom sheet, rascunho num provider `keepAlive` |
| `ProposalsScreen` | Título "Orçamentos" (como `RequestDetailPage`), cabeçalho com `StatusBadge`, stepper e `proposalCount`; cartões com nome, `MoneyText`, prazo; scroll infinito por cursor (o repositório já aceita `cursor`) |
| `SubscriptionScreen` + `PayerFormDialog` | Cartões de estado/pagador; pagador em bottom sheet com `SegmentedChoice` de carteira; estados do checkout com o novo tema |
| (novo) **Conta** | Nome/email, tema (Sistema/Claro/Escuro), Subscrição (prestador), terminar sessão. Necessário: é onde vive a escolha de tema e o logout sai do AppBar |

Shell: `StatefulShellRoute.indexedStack`. Só aparecem separadores com ecrã real:
**Cliente: Início · Conta. Prestador: Painel · Conta.** Pedidos, Conversas e
Propostas (prestador) não existem na app (o cliente gerado nem tem
`listMyRequests`/`listMyProposals`) e ficam como lacunas.

## 4. Dependências novas

- `shared_preferences` — preferência de tema (não é segredo; não vai para secure storage).
- Nada mais: goldens com `flutter_test`; fontes carregadas nos testes por
  `FontLoader` em `test/flutter_test_config.dart`.

## 5. Riscos e decisões pendentes

1. **Contraste AA — a paleta do web falha em pares que o prompt exige AA**
   (cálculo WCAG):
   - texto branco no CTA: orange-600 3.50, orange-500 **2.87**, orange-400 **2.34**
     (corpo exige 4.5; o rótulo de 16 px não conta como texto grande);
   - claro: orange-600 sobre branco 3.50, success **2.54**, signal-500 **2.01**.
   - Escuro passa em todos os pares de texto medidos.

   Opções: (a) texto navy-950 sobre o laranja (6.8–8.4, hex existente, muda a
   aparência do CTA); (b) manter branco e aceitar só AA-large, com botões a
   18 px semibold; (c) tons mais escuros derivados para o tema claro (hex novos,
   que o prompt proíbe inventar). **Proposta: (a) no CTA; badges/erros no claro
   com texto `navy-900` sobre fundo tonal da cor, mantendo a cor no fundo e na
   borda.** O teste de contraste codifica a decisão.
2. **Goldens vs CI**: a CI corre `flutter test` em `ubuntu-latest`; goldens gerados
   em macOS diferem na rasterização do texto e partiriam a CI. Proposta: goldens
   com `tags: ['golden']`, excluídos do `flutter test` por omissão
   (`dart_test.yaml`), corridos com `--tags golden` numa só plataforma. Alterar o
   workflow é do `platform-infra`; fica como pedido.
3. **Formato de dinheiro**: o prompt dá "1 200,00 MTn"; o ADR-0017 e o web
   fixam **"1200,00 MTn"** (CLDR, sem agrupamento a 4 dígitos). Sigo o ADR.
4. **Ações destrutivas inexistentes**: "aceitar orçamento" e "não renovar" não
   existem na app (§2 manda reportar como lacuna). Construo o `ConfirmSheet` e
   uso-o na troca de pagador; as duas ações ficam como lacunas.
5. **404 da subscrição → escolha de plano**: a app já trata 404 como "nunca
   subscreveu", mas listar planos exige `GET /v1/subscription-plans` (fora do
   cliente gerado) e subscrever é o checkout (fora de âmbito). Proposta: estado
   vazio com explicação + botão que abre `/pro/subscricao` no browser; planos
   como lacuna.
6. **Rascunho do pedido** sobrevive a navegar para fora e voltar (provider
   `keepAlive`), não a matar a app. Persistir em disco é fácil depois, se quiserem.
7. **`rtk bypass` não existe** no rtk 0.43.0; uso `rtk proxy` (sem filtro, com tracking).
8. Testes existentes encontram widgets por `Key`; mantenho as keys, para que
   continuem a validar comportamento.
