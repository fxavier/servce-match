# Textos (ARB) por feature

`lib/l10n/app_pt.arb` é **saída gerada** por `tool/merge_arb.dart` a partir dos
ficheiros desta pasta. **Nunca o edites à mão** — o teste
`test/l10n/arb_parts_test.dart` falha se ele divergir das partes.

Porquê: várias lanes acrescentam texto em paralelo. Cada uma edita só o seu
ficheiro, por isso o ARB deixa de ser um ponto de conflito de merge.

## Partes

| Parte | Dono | Chaves |
|---|---|---|
| `core.arb` | base | as existentes, **sem prefixo** (só aqui são permitidas) |
| `info.arb`, `search.arb`, `chat.arb`, `provider_profile.arb`, `provider_work.arb`, `customer_flow.arb`, `subscription.arb` | a lane da feature | obrigatoriamente `<parte>_…` |

Exemplo (`chat.arb`): `"chat_title": "Conversas"`, `"chat_unread": "{count} por ler"`
com `"@chat_unread"` logo a seguir. No código: `l10n.chat_title`
(`lib/l10n/generated/**` está excluído da análise; o uso de getters com
sublinhado não gera avisos — verificado com `flutter analyze --fatal-infos`).

## Fluxo da lane

1. Edita **só** `lib/l10n/parts/<a-tua-feature>.arb` (chaves com o prefixo).
2. `dart run tool/merge_arb.dart && flutter gen-l10n` (a partir de `mobile/`).
3. Faz commit da parte + `lib/l10n/app_pt.arb` + `lib/l10n/generated/**`
   (saída da ferramenta, nunca editada à mão).
4. Em conflito de merge em `app_pt.arb` ou `generated/**`: **não resolvas à
   mão** — fica com qualquer versão, volta a correr o passo 2 e faz commit. A
   integração faz o mesmo.

A ferramenta falha (exit 1, mensagem clara) com chave duplicada entre partes,
chave sem o prefixo da sua parte, `@chave` sem a chave, ou `@@locale` ≠ `pt`.
`dart run tool/merge_arb.dart --check` só verifica, sem escrever.

Textos em português europeu; moeda, datas e números via `core/locale`
(pt-MZ), nunca em strings.
