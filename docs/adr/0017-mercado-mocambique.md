# ADR-0017: Mercado Moçambique — moradas por distrito, MZN e `pt-MZ`, com uma quebra de contrato única

- **Estado:** Aceite
- **Data:** 2026-12-19
- **Decisores:** humano (dono do produto), `arquiteto`
- **Relacionado:** ADR-0004 (parcialmente substituído), ADR-0008 (exceção única à
  regra aditiva), ADR-0011, ADR-0013, ADR-0018, ADR-0019
- **Decisões do ledger registadas:** D1, D2, D6, D10, D11 (run `mozambique-market`);
  D18, D19, D24 na [adenda de 2026-12-20](#adenda--2026-12-20-d18-d19-d24-fonte-dos-distritos-confirmada)

## Contexto e Problema

Em 2026-12-19 o dono do produto decidiu que **Moçambique substitui Portugal como
único mercado** do ServiMatch. Não é um segundo mercado: Portugal sai. Não há
dados de produção — só *seed* de desenvolvimento (ADR-0013).

O sistema traz, espalhadas pelo contrato, pelo schema e pelos clientes,
suposições portuguesas:

- **Morada** com `postalCode` no formato `1000-001` e `regionCode` descrito como
  "concelho/distrito" — divisões administrativas portuguesas. O ADR-0004 assume-as
  no modo de cobertura `ADMIN_REGION`.
- **Moeda** `EUR` nos exemplos do contrato, nos planos (V15) e em código de
  produção (por exemplo, o registo de pagamento falhado em `payments`).
- **Formatação** `pt-PT` e, implicitamente, o fuso de Lisboa.
- **Métodos de pagamento** portugueses (MB WAY, Multibanco) — tratados no
  ADR-0018.

Factos do mercado moçambicano que condicionam o desenho:

- A divisão administrativa tem **províncias** (10 + a cidade de Maputo, que a
  ISO 3166-2:MZ codifica como `MZ-MPM`) e **distritos** (nível 2, na ordem de 150).
  O distrito é a unidade que um prestador reconhece quando diz onde trabalha.
- O **código postal quase não se usa** na morada do dia a dia; a morada
  descreve-se por bairro, rua/avenida e ponto de referência.
- O metical (`MZN`) tem 2 casas decimais na ISO 4217 (centavos); o CLDR formata
  `pt-MZ` como `1200,00 MTn` (verificado com ICU 78.3).
- Moçambique está em **CAT, UTC+2, sem hora de verão** (`Africa/Maputo`).

A pergunta que este ADR fecha é **como representar o mercado novo sem deixar
campos mortos do mercado antigo**, sabendo que o ADR-0008 impõe evolução aditiva
do contrato.

## Fatores de Decisão

- **Não existem clientes publicados.** A app móvel ainda não está nas lojas e o
  web não tem utilizadores reais: a regra aditiva do ADR-0008 protege versões
  instaladas que ainda não existem.
- **Campos mortos são defeitos** (ADR-0011 D9): uma coluna sem leitor nem escritor
  é dívida com aparência de funcionalidade.
- **Códigos de região têm de vir de uma fonte autoritativa**, não de uma lista
  escrita à mão, porque são a chave do matching `ADMIN_REGION`.
- **Determinismo do matching** sem depender de geocodificação fina (a cobertura
  do OpenStreetMap em moradas moçambicanas é desigual).
- **Uma constante por cliente** para formatação, em vez de `locale` espalhado.

## Opções Consideradas

### Compatibilidade do contrato (D1)

1. **Evolução estritamente aditiva**: manter `postalCode`, os valores de enum PT
   e a semântica antiga de `regionCode`, acrescentando campos novos ao lado.
2. **Nova versão de prefixo (`/v2`)** com o modelo moçambicano, mantendo `/v1`.
3. **Uma quebra única e controlada em `/v1`**, registada aqui, retomando a regra
   aditiva logo a seguir.

### Unidade de região (D2)

1. **Província** como `regionCode`.
2. **Distrito** como `regionCode`, com códigos de fonte autoritativa.
3. **Posto administrativo / bairro**, com lista própria.
4. **Só raio** (`RADIUS`), sem regiões administrativas.

## Decisão

### D1 — Uma quebra de contrato única e controlada; depois, regra aditiva

O contrato `docs/api/openapi.yaml` sofre **uma** quebra, num único conjunto de
alterações do `api-contract` (nó A7.1 do run), limitada a:

- remoção de `Address.postalCode`;
- mudança de significado de `regionCode` (de concelho/distrito português para
  distrito moçambicano, D2) e acréscimo de `provinceCode`;
- moeda `MZN` em todos os exemplos e valores por omissão;
- remoção dos métodos/gateways portugueses e dos *endpoints* de autosserviço
  Stripe, e acréscimo do que o ADR-0018 e o ADR-0019 exigem.

Recomenda-se subir a versão major em `info.version` para marcar a quebra; o
prefixo de caminho continua `/v1`, porque não há cliente antigo a proteger.

**Depois desta alteração entrar no `main`, a regra aditiva do ADR-0008 volta a
vigorar sem exceções.** Esta exceção não é precedente: uma segunda quebra exige
ADR próprio e só é defensável enquanto continuar a não existir cliente publicado.

### D2 — `regionCode` é o distrito, com P-code autoritativo; `provinceCode` é ISO 3166-2:MZ

- **`regionCode`** passa a identificar o **distrito** (nível administrativo 2),
  usando o **P-code admin2 do conjunto OCHA COD-AB de Moçambique** (dados de
  fronteiras do INE de Moçambique, limpos e publicados pelo OCHA; inclui os
  distritos municipais da cidade de Maputo). **A fonte está pendente de
  confirmação**: o ficheiro `data/SOURCE.md`, a criar com a tabela de referência,
  regista a versão do conjunto, a data de revisão, a licença e o número exato de
  distritos. Até essa confirmação, nenhum código de distrito é considerado
  definitivo.
- Os distritos vivem numa **tabela de referência** criada por migração versionada
  (`db-migrations`), com código, nome e província. `regionCode` em pedidos e em
  áreas de cobertura `ADMIN_REGION` é validado contra ela **à entrada**: distrito
  inexistente → `400` Problem Details (RFC 9457).
- **`provinceCode`** usa **ISO 3166-2:MZ** (`MZ-A` … `MZ-T`, incluindo `MZ-MPM` para
  a cidade de Maputo e `MZ-L` para a província de Maputo). Deriva do distrito; se
  vier no pedido e não coincidir com a província do distrito → `400`.
- **Bairro e ponto de referência** são **texto livre** em `line1`/`line2`. Não se
  modela bairro como entidade: não há fonte autoritativa nacional e não entra em
  nenhum predicado.
- **`postalCode` sai** do contrato e do schema.
- O modo `RADIUS` do ADR-0004 mantém-se inalterado; só muda o que
  `ADMIN_REGION` significa.

### D6 — NUIT adiado; `company.tax_id` continua sem leitor

Não se introduz validação, API nem UI de NUIT (número de contribuinte
moçambicano, 9 dígitos). `company.tax_id` mantém-se como está, sem leitor, e só o
seu comentário passa a referir NUIT em vez de NIF. A validação entra quando existir
faturação ou verificação de prestador que a consuma. Acrescentar agora regras a
uma coluna sem consumidor seria repetir o padrão que o ADR-0011 D9 fechou.

### D10 — Formatação `pt-MZ`, fuso `Africa/Maputo`, armazenamento em UTC, ortografia pt-PT

- Formatação de números, moeda e datas em **`pt-MZ`** (Intl/CLDR; `MZN` → `MTn`),
  definida **numa constante única por cliente** (web e mobile).
- Fuso **`Africa/Maputo`** para apresentação e para o cálculo de fronteiras de
  período nos *jobs*; **armazenamento sempre em UTC** (`timestamptz`).
- **Textos em português europeu como estão** — Moçambique segue a norma europeia;
  não se reescreve a interface. A pesquisa mantém `portuguese` + `unaccent`.
- Dinheiro continua `amountCents` + `currency` (CLAUDE.md §5); para `MZN`,
  `amountCents` é em **centavos de metical**. Nenhum `EUR` em código de produção,
  migrações novas ou *seed*.

### D11 — *Seed* de demonstração moçambicano

Dentro das regras do ADR-0013 (só `db/seed/**`, dev-only): localidades em Maputo
(KaMpfumo, KaMaxakeni, KaMubukwana), Matola, Beira, Nampula e Chimoio; coordenadas
reais de centro de distrito; moradas em formato local (bairro, rua, referência);
empresas inventadas; propostas entre 1 500 e 15 000 MZN; telefones fictícios no
formato `+258 84 000 00xx`. Nenhuma pessoa, empresa ou número real.

## Racional

**D1 — porquê a quebra única e não as alternativas.** A opção aditiva deixaria
`postalCode` e os métodos portugueses no contrato **para sempre**, sem leitor nem
escritor, e obrigaria o gerador de clientes a transportá-los. Isso protege um
cliente instalado que não existe, ao preço de um defeito permanente. Um `/v2`
paga o custo de manter duas versões em paralelo para servir zero clientes. A
quebra única tem um custo (todos os consumidores regeneram e adaptam-se ao mesmo
tempo) que só é aceitável **agora** — e é por isso que fica limitada no tempo e no
âmbito.

**D2 — porquê o distrito.** A província é demasiado larga para matching (Maputo
província mistura Matola com distritos rurais a 100 km). O posto administrativo e
o bairro não têm fonte nacional estável nem são o nível com que o prestador
descreve a sua área. O distrito tem códigos publicados, é o nível que o prestador
entende, e mantém o matching determinístico sem geocodificação — exatamente a
razão pela qual o ADR-0004 começou por `ADMIN_REGION`. Escolhe-se o **P-code** do
COD-AB em vez de uma codificação própria porque é a chave usada por bases de dados
humanitárias e estatísticas para ligar dados ao mesmo distrito, e é publicado com
versão; a ISO 3166-2 só cobre o nível província, daí ser usada apenas para
`provinceCode`.

**D6.** Estado sem consumidor não se acrescenta.

**D10.** O CLDR já cobre `pt-MZ`; uma constante única evita a formatação `pt-PT`
residual em ecrãs esquecidos. Guardar em UTC evita que o fuso entre no schema.

## Consequências

**Positivas**

- O contrato descreve o mercado real e mais nenhum; nada fica morto.
- O matching `ADMIN_REGION` continua determinístico e com chave validada.
- Formatação e fuso num único ponto por cliente.
- A regra aditiva volta a valer, agora sobre um contrato limpo.

**Negativas / Custos**

- **Quebra coordenada**: backend, web, mobile e *seed* têm de mudar no mesmo run;
  qualquer ramo aberto contra o contrato antigo parte ao regenerar.
- **Dependência de uma fonte externa versionada** para os distritos. Uma revisão
  do COD-AB (divisão de distritos, códigos novos) exige migração nova e decisão
  sobre o que fazer a áreas de cobertura com códigos retirados. Enquanto
  `data/SOURCE.md` não estiver confirmado, a tabela é provisória.
- **Os P-codes não são legíveis por humanos**: a UI tem sempre de mostrar o nome
  do distrito, e o contrato tem de expor a lista (nome + código) para os
  formulários.
- **Dois códigos de província coexistem** em potência (ISO no contrato, P-code
  admin1 na fonte); a tabela de referência tem de guardar a correspondência e
  ela tem de ser verificada uma vez, à mão.
- **Sem código postal**, a geocodificação de moradas (Nominatim, §10.1) perde um
  sinal; o modo `RADIUS` fica mais dependente da qualidade do OpenStreetMap em
  Moçambique.
- **NUIT adiado** significa que, quando chegar faturação, a validação e a
  migração de dados de `tax_id` entram nesse momento, sob pressão de prazo.
- O ADR-0008 passa a ter uma exceção registada; o argumento "não há clientes
  publicados" deixa de estar disponível a partir do momento em que a app entrar
  nas lojas.

## Alternativas rejeitadas

- **Evolução estritamente aditiva:** deixa campos e valores de enum mortos
  permanentemente, para proteger clientes que não existem.
- **`/v2`:** duas versões a manter para zero consumidores da antiga.
- **Província como região:** demasiado larga para matching útil.
- **Posto administrativo/bairro como região:** sem fonte nacional estável;
  não é o nível que o prestador usa.
- **Só raio:** depende de geocodificação fina, que é precisamente o ponto fraco em
  Moçambique; o ADR-0004 já faseou `RADIUS` para depois.
- **Lista de distritos escrita à mão:** sem versão nem origem verificável; a chave
  do matching não pode depender de memória.
- **Validar NUIT já:** regra sobre uma coluna sem leitor.

## Adenda — 2026-12-20 (D18, D19, D24): fonte dos distritos confirmada

A confirmação que D2 deixava pendente foi feita no run `mozambique-market`. Não muda
nenhuma decisão deste ADR; fecha a condição "enquanto a fonte não estiver
confirmada, a tabela é provisória".

- **D18 — Fonte e formato.** OCHA HDX COD-AB `cod-ab-moz`, ficheiro
  `moz_admin_boundaries.xlsx` (folhas `moz_admin1` e `moz_admin2`), versão 1,
  atualizado em 2026-12-18, válido desde 2025-01-01, SHA-256
  `c569eae38a291036add8250bec7c85bf461ad12c0e3df960c1675ea1a7db9d5a`, descarregado em
  2026-12-19. **161 distritos, 11 províncias.** `regionCode` = `adm2_pcode` atual,
  copiado sem alteração (formato `MOZ.NNN.NNN`); a província guarda o ISO 3166-2:MZ
  (chave do contrato) e o `adm1_pcode` (`MOZ.NNN`) como atributo. Os códigos antigos
  (`MZ0101`) **não entram no schema**. A tabela vive na migração
  `V23__mozambique_admin_divisions.sql`, cujo cabeçalho repete esta proveniência.
- **Onde fica a proveniência.** O ficheiro de trabalho `data/SOURCE.md` referido em D2
  ficou no diretório de trabalho do run, que não é versionado. **O registo
  vinculativo da proveniência é esta adenda e o cabeçalho da V23**; não há
  `data/SOURCE.md` no repositório.
- **Grafia.** Os nomes vêm de `adm2_name` tal como publicados — por exemplo
  **KaMaxaqueni** (a fonte escreve com "qu"; a grafia "KaMaxakeni" de D11 fica
  corrigida por esta).
- **D19 — Coordenadas do *seed*.** A folha não traz centroides. As coordenadas dos
  distritos usados no *seed* foram calculadas a partir do GeoJSON oficial do mesmo
  conjunto (camada admin2, centroides ponderados por área); a tabela de referência
  **não** guarda centroides. Nenhuma coordenada inventada.
- **D24 — *Seed* reescrito no lugar.** O *seed* dev-only (ADR-0013) foi reescrito
  sobre as mesmas versões `V900`–`V905`. Uma base de desenvolvimento criada antes
  deste run tem *checksums* divergentes e exige `docker compose … down -v`.

- **D10 no mobile — `pt_PT` como dados de formatação.** O pacote `intl` usado
  pela app (0.19.0, `mobile/pubspec.lock`) não traz dados de `pt_MZ` — só `pt`,
  `pt_BR` e `pt_PT` — e `NumberFormat.localeExists('pt_MZ')` é falso. A constante
  única (`mobile/lib/core/locale/market_locale.dart`, `kMarketLocale`) é por isso
  `pt_PT`, com o símbolo `MTn` fixado à parte e o fuso `Africa/Maputo` como
  desfasamento fixo UTC+2 (sem hora de verão). A decisão D10 não muda; muda o
  identificador de dados num cliente. **Custo:** qualquer divergência futura entre
  as convenções CLDR de `pt-PT` e `pt-MZ` passa despercebida no mobile; se o `intl`
  ganhar `pt_MZ`, só a constante muda.

**Custo declarado:** a proveniência completa (folha de trabalho com a tabela por
província) não fica no repositório, só o essencial para reproduzir o ficheiro
(URL, versão, SHA-256). Uma auditoria futura que queira repetir a contagem tem de
voltar a descarregar e verificar o *hash*.

## Ligações

- ISO 3166-2:MZ (lista de subdivisões; consultada em 2026-12-19 via
  https://en.wikipedia.org/wiki/ISO_3166-2:MZ — a página oficial da ISO,
  https://www.iso.org/obp/ui/#iso:code:3166:MZ, recusou acesso automatizado e tem de
  ser confirmada à mão).
- OCHA COD-AB Moçambique (níveis 0–3; fonte INE): https://data.humdata.org/dataset/cod-ab-moz
  — acesso automatizado recusado em 2026-12-19; **fonte pendente de confirmação em
  `data/SOURCE.md`**.
- Guia COD-AB (P-codes como chave de ligação): https://humanitarian.atlassian.net/wiki/spaces/imtoolbox/pages/2557378679
- ISO 4217 (MZN, 2 casas decimais): https://www.iso.org/iso-4217-currency-codes.html
- Unicode CLDR (locale `pt_MZ`): https://cldr.unicode.org/
- IANA tz database (`Africa/Maputo`): https://www.iana.org/time-zones
