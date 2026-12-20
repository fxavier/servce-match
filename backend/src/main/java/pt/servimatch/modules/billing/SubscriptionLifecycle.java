package pt.servimatch.modules.billing;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * API pública do módulo {@code billing}: planos, criação de subscrição e
 * transições de ciclo de vida (ARQUITETURA §12.1). É a <b>única</b> forma
 * como o módulo {@code payments} (que a consome, ver ARQUITETURA §6.3:
 * {@code payments} depende de {@code subscriptions}/{@code billing}) e
 * quaisquer outros módulos futuros devem mutar ou ler o estado de uma
 * subscrição — nunca por leitura/escrita direta às tabelas
 * {@code subscription}/{@code subscription_plan} (CLAUDE.md §4).
 *
 * <p><b>A transição para {@code ACTIVE} exige um pagamento confirmado pelo
 * gateway</b> do lado de quem chama. Nenhum método aqui aceita "porque o
 * cliente disse que pagou" — apenas {@code payments}, a partir de um webhook
 * de assinatura verificada ou de uma consulta de estado ao gateway
 * (reconciliação), invoca {@link #confirmPayment}.
 *
 * <p>Implementações têm de respeitar o invariante de estados terminais:
 * {@code CANCELLED} nunca transita para outro estado
 * (proteção contra eventos tardios/fora de ordem que tentem "ressuscitar"
 * uma subscrição já terminada).
 */
public interface SubscriptionLifecycle {

    java.util.List<SubscriptionPlan> listActivePlans();

    Optional<SubscriptionPlan> findPlan(UUID planId);

    Optional<Subscription> findById(UUID subscriptionId);

    Optional<Subscription> findByProvider(UUID providerId);

    /**
     * Subscrição mais recente do prestador, em <b>qualquer</b> estado —
     * inclui {@code CANCELLED} (contrato de
     * {@code GET /v1/subscriptions/me}: "subscrição mais recente ... em
     * qualquer estado ... não só a ativa"). "Mais recente" é
     * {@code created_at DESC} com desempate determinístico — ver
     * {@code JdbcSubscriptionRepository.findMostRecentByProvider}.
     * {@code Optional.empty()} apenas quando o prestador nunca teve nenhuma
     * linha em {@code subscription} (nunca subscreveu).
     *
     * <p><b>Não é gating.</b> Ao contrário de {@link #findByProvider}, não
     * filtra por estado — devolve o histórico completo, uma linha. Para
     * decidir se o prestador pode operar, usar {@link #isVisibilityEligible};
     * nunca inferir gating a partir do
     * {@code status} devolvido aqui num consumidor fora deste módulo — o
     * servidor decide, a UI só espelha (CLAUDE.md §4).
     */
    Optional<Subscription> findMostRecentByProvider(UUID providerId);

    /**
     * Gating de visibilidade — P1 "elegibilidade de operação" (ARQUITETURA
     * §12.1, ADR-0011 D2/D4/D5, ADR-0018 D13): {@code ACTIVE} com
     * {@code current_period_end} ainda não passado (com tolerância de relógio
     * explícita, ver
     * {@link SubscriptionVisibilitySql#DEFAULT_PERIOD_END_TOLERANCE_SECONDS}),
     * <b>ou</b> {@code PAST_DUE} dentro da graça ({@code grace_ends_at} ainda
     * não passado). Ambos os fins são comparados na leitura (falha fechada): o
     * predicado nunca depende de o job de cancelamento
     * ({@code GraceExpiryJob}/{@code NonRenewalPeriodEndJob}) já ter corrido.
     *
     * <p>Este é o método que a composição de P1 em {@code providers}
     * (ADR-0011 D3, {@code ProvidersApi.checkEligibility}) deve chamar — não
     * uma reimplementação local da regra.
     */
    boolean isVisibilityEligible(UUID providerId);

    /**
     * O plano <b>em vigor</b> do prestador (ADR-0019 D32 emendada), ou vazio. É a única definição da
     * regra "que subscrição define o plano": consumidores (limites, selo premium) usam este método e
     * nunca filtram {@link SubscriptionStatus} eles próprios.
     *
     * <p>Devolve o plano da subscrição {@code ACTIVE}, ou {@code PAST_DUE} ainda dentro da graça
     * ({@code grace_ends_at} no futuro, comparado na leitura). Vazio para {@code PENDING} (plano
     * pedido, não pago), {@code CANCELLED}, sem subscrição, e para {@code PAST_DUE} com graça
     * esgotada ou sem {@code grace_ends_at} (falha fechada, como o literal de visibilidade: um
     * {@code GraceExpiryJob} atrasado não prolonga o plano). {@code ACTIVE} não olha ao fim do
     * período (D32 só fala de estado; a passagem a {@code PAST_DUE} é do push de renovação).
     *
     * <p>O plano devolve-se mesmo que o administrador o tenha desativado (D9). Vazio significa
     * "nenhum plano em vigor": o que fazer então (limites mais restritivos dos planos ativos,
     * sem selo) é política do consumidor, não regra de subscrição. Não é gating de visibilidade
     * (usar {@link #isVisibilityEligible}).
     */
    Optional<SubscriptionPlan> planInForce(UUID providerId);

    // --- ADR-0018: pagador, preço acordado, ciclo de renovação conduzido por nós ---

    /**
     * Cria (ou reutiliza) a subscrição {@code PENDING} do prestador. Fixa o
     * <b>preço acordado</b> = preço atual do plano (D8) e o pagador (D5).
     * Uma {@code PENDING} existente é reapontada ao plano pedido, com novo preço
     * e pagador; {@code ACTIVE}/{@code PAST_DUE} devolve-se intacta. Plano
     * inativo: {@link IllegalArgumentException} (só no checkout — renovações
     * ignoram {@code active}, D20).
     *
     * <p>{@code hasLivePush} é o facto "há um push vivo para esta subscrição", que vem de
     * {@code payments} (billing não lê a tabela de pagamentos). Avalia-se <b>depois</b> de
     * {@code billing} bloquear a linha da subscrição ({@code FOR UPDATE}), por isso não corre com
     * {@link #beginCharge}, que bloqueia a mesma linha antes de ler o preço. Com push vivo, o mesmo
     * plano e pagador é um retry sem efeito (preço acordado intacto); qualquer mudança lança
     * {@link PaymentInProgressException}.
     */
    Subscription createPending(UUID providerId, UUID planId, PayerAccount payer, java.util.function.Predicate<UUID> hasLivePush);

    /** Troca o pagador de uma subscrição não-terminal (D5); terminal → {@link IllegalStateException}. */
    Subscription changePayer(UUID subscriptionId, PayerAccount payer);

    /**
     * Abre um ciclo de cobrança sem publicar evento de pagamento (D4/D14):
     * {@code PENDING} com pagador → bilhete de primeira cobrança
     * ({@code cycleStart = null}); {@code ACTIVE} com período terminado e sem
     * não-renovação → CAS para {@code PAST_DUE} com
     * {@code grace_ends_at = fim do período anterior + 3 dias} e bilhete
     * ({@code cycleStart = fim do período}); {@code PAST_DUE} dentro da graça →
     * novo bilhete ("pagar agora"/repetição). Qualquer outro caso: vazio.
     * O bilhete de renovação só existe enquanto {@code agora < grace_ends_at}: se
     * a graça já terminou (também no {@code ACTIVE → PAST_DUE} aberto tarde), o
     * resultado é vazio. O
     * montante é sempre o preço acordado (D8).
     */
    Optional<ChargeTicket> beginCharge(UUID subscriptionId, Instant now);

    /** Publica {@code SubscriptionChargeRequested} (sem MSISDN) quando o push é enviado; não muda estado. */
    void chargeRequested(UUID subscriptionId, Instant cycleStart, Instant expiresAt);

    /**
     * Aplica um pagamento confirmado por evento verificado do gateway ou pela
     * reconciliação. O período calcula-o {@code billing} (D15): primeira
     * cobrança {@code [paidAt, paidAt+1 mês)}; renovação
     * {@code [cycleStart, cycleStart+1 mês)} — âncora fixa. Compare-and-set:
     * {@code APPLIED} uma única vez; {@code ALREADY_APPLIED} só se o ciclo foi
     * mesmo aplicado antes ({@code cycleStart < current_period_end}, ou primeira
     * cobrança numa subscrição que já tem período); {@code TERMINAL} sem reativar
     * (D16) — também para um pagamento de renovação depois de
     * {@code grace_ends_at + LATE_PAYMENT_TOLERANCE} (D28), haja ou não o
     * {@code GraceExpiryJob} corrido. Qualquer outra divergência de ciclo é um
     * defeito de quem chama: {@link IllegalArgumentException} ({@code CYCLE_MISMATCH}).
     *
     * <p>{@code paidAmountCents} é o montante da linha de pagamento: se difere do preço
     * acordado, nada se aplica e o resultado é {@code AMOUNT_MISMATCH}.
     */
    PaymentApplication confirmPayment(UUID subscriptionId, Instant cycleStart, Instant paidAt, long paidAmountCents);

    /** Subscrições {@code ACTIVE} com período terminado e sem não-renovação — candidatas ao push de renovação. */
    List<UUID> findDueForRenewal(Instant now, int limit);

    /** Declara a não-renovação ({@code ACTIVE}/{@code PAST_DUE}); terminal → {@link IllegalStateException}. */
    Subscription declareNonRenewal(UUID subscriptionId);

    /** Retira a não-renovação ({@code PENDING}/{@code ACTIVE}/{@code PAST_DUE}); terminal → {@link IllegalStateException}. */
    Subscription withdrawNonRenewal(UUID subscriptionId);
}
