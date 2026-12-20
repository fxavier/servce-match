package pt.servimatch.modules.payments;

import java.util.Map;

/**
 * Porta de domínio (ADR-0018 D3, D12): o domínio conhece "cobrar", "consultar"
 * e "receber um evento" — nunca o fornecedor. A identidade do gateway é o nome do
 * bean (por exemplo {@code @Component("imaliway")}); o controlador de webhooks
 * resolve o adaptador pelo segmento do caminho.
 *
 * <p>Três métodos, um só vocabulário de desfecho ({@link ChargeStatus}),
 * aplicado por um só {@code ChargeOutcomeApplier}: a resposta síncrona, o
 * webhook e a reconciliação não têm ramos divergentes.
 */
public interface PaymentGateway {

    /**
     * Pede o pagamento por push ao pagador. A referência ({@link Charge#ref()}) é
     * nossa e já está gravada antes desta chamada; a chamada é feita fora de
     * qualquer transação. Nunca lança por falha do gateway: devolve
     * {@link ChargeStatus.Unreachable}.
     */
    ChargeStatus requestCharge(Charge charge);

    /**
     * Verificação de assinatura, de <i>timestamp</i> e <i>parsing</i>
     * <b>fundidos</b> (ADR-0018 D12): é impossível, por tipo, obter um estado de
     * um corpo não verificado — só {@link Inbound.Verified} transporta um
     * {@link ChargeStatus}. Corpo e cabeçalhos tal como chegaram (bytes
     * exatos); nomes de cabeçalho em qualquer capitalização.
     */
    Inbound receive(byte[] rawBody, Map<String, String> headers);

    /** Consulta o estado atual junto do gateway — fonte de verdade da reconciliação. */
    ChargeStatus status(ChargeRef ref);
}
