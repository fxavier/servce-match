package pt.servimatch.modules.payments.internal;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

/**
 * Persistência de {@code payment_gateway_event} — a garantia de
 * idempotência é o {@code UNIQUE (gateway, raw_event_id)} da base de
 * dados (V12), não uma verificação em memória. {@link #insertVerified}
 * usa {@code ON CONFLICT DO NOTHING}: se não inserir nada, é uma
 * reentrega e o chamador não repete efeito de domínio nenhum.
 *
 * <p><b>Essa chave é reservada a eventos com assinatura verificada.</b>
 * Um evento com assinatura inválida nunca é gravado como
 * {@code (gateway, raw_event_id)} real — ver {@link #insertQuarantined}
 * — porque isso permitiria a um atacante que conheça ou adivinhe o
 * {@code raw_event_id} de um evento futuro genuíno ocupar essa linha primeiro
 * e bloquear o evento real para sempre: o {@code INSERT} genuíno bateria no
 * {@code ON CONFLICT DO NOTHING} e seria tratado como duplicado.
 */
@Repository
public class JdbcPaymentGatewayEventRepository {

    static final int PURGE_BATCH = 5000;

    private final JdbcClient jdbcClient;

    public JdbcPaymentGatewayEventRepository(JdbcClient jdbcClient) {
        this.jdbcClient = jdbcClient;
    }

    /**
     * Regista um evento com assinatura <b>já verificada</b>
     * ({@code PaymentGateway#receive} devolveu {@code Verified}), de
     * forma idempotente pela chave real {@code (gateway, raw_event_id)}.
     * Nunca chamar isto antes de verificar a assinatura — ver a nota da
     * classe.
     *
     * @param transactionId a nossa referência (12 caracteres), ou {@code null} se o evento não a traz
     * @return o {@code id} da linha inserida, ou vazio se {@code (gateway, rawEventId)} já existia (duplicado).
     */
    public Optional<UUID> insertVerified(String gateway, String rawEventId, String eventType, String payloadJson,
                                         String transactionId) {
        UUID id = UUID.randomUUID();
        int inserted = jdbcClient.sql("""
                        INSERT INTO payment_gateway_event
                            (id, gateway, raw_event_id, event_type, payload, signature_verified, processing_status, error_detail,
                             transaction_id)
                        VALUES
                            (:id, :gateway, :rawEventId, :eventType, :payload::jsonb, true, 'RECEIVED', null, :transactionId)
                        ON CONFLICT (gateway, raw_event_id) DO NOTHING
                        """)
                .param("id", id)
                .param("gateway", gateway)
                .param("rawEventId", rawEventId)
                .param("eventType", eventType)
                .param("payload", payloadJson)
                .param("transactionId", transactionId)
                .update();
        return inserted > 0 ? Optional.of(id) : Optional.empty();
    }

    /**
     * Regista, para investigação, um evento cuja assinatura falhou a
     * verificação — mas sob uma chave <b>sintética e sempre única</b>
     * ({@code "quarantine:" + id da linha}), nunca sob o
     * {@code raw_event_id} alegado pelo remetente. Isto é o que impede o
     * envenenamento descrito na nota da classe: o espaço de chaves
     * {@code (gateway, raw_event_id)} usado por {@link #insertVerified}
     * fica sempre livre para o evento genuíno, mesmo que um forjado com o
     * mesmo id alegado tenha chegado primeiro.
     *
     * <p>O corpo <b>não</b> é gravado (M2): {@code payload} traz só o resumo (SHA-256 e tamanho) e o
     * {@code raw_event_id} que o remetente alegou fica em
     * {@code error_detail}, para que a auditoria/forense não perca nada
     * do que a gravação anterior dava — só deixa de competir pela
     * unicidade real.
     *
     * @return o {@code id} da linha de quarentena inserida (sempre inserida; não há conflito possível).
     */
    public UUID insertQuarantined(String gateway, String allegedRawEventId, String eventType, String payloadJson) {
        UUID id = UUID.randomUUID();
        String quarantineKey = "quarantine:" + id;
        jdbcClient.sql("""
                        INSERT INTO payment_gateway_event
                            (id, gateway, raw_event_id, event_type, payload, signature_verified, processing_status, error_detail)
                        VALUES
                            (:id, :gateway, :rawEventId, :eventType, :payload::jsonb, false, 'FAILED', :errorDetail)
                        """)
                .param("id", id)
                .param("gateway", gateway)
                .param("rawEventId", quarantineKey)
                .param("eventType", eventType)
                .param("payload", payloadJson)
                .param("errorDetail", "invalid signature; alleged_raw_event_id=" + allegedRawEventId)
                .update();
        return id;
    }

    public void markProcessed(UUID id) {
        jdbcClient.sql("UPDATE payment_gateway_event SET processing_status = 'PROCESSED', processed_at = now() WHERE id = :id")
                .param("id", id)
                .update();
    }

    public void markIgnored(UUID id, String reason) {
        jdbcClient.sql("UPDATE payment_gateway_event SET processing_status = 'IGNORED', error_detail = :reason, processed_at = now() WHERE id = :id")
                .param("id", id)
                .param("reason", reason)
                .update();
    }

    public void markFailed(UUID id, String errorDetail) {
        jdbcClient.sql("UPDATE payment_gateway_event SET processing_status = 'FAILED', error_detail = :errorDetail, processed_at = now() WHERE id = :id")
                .param("id", id)
                .param("errorDetail", errorDetail)
                .update();
    }

    /**
     * Eventos verificados mas ainda não concluídos (falha transitória de
     * processamento, reinício a meio, ou ainda sem correlação possível) —
     * candidatos a retentativa pelo job de reconciliação. {@code olderThan}
     * evita correr atrás de um evento que ainda está a ser processado na
     * mesma transação síncrona.
     *
     * <p>{@code newerThan} limita a janela: um evento que nunca chegará a
     * correlacionar-se (ex.: cobrança criada fora deste sistema) deixaria,
     * sem este limite, a reconciliação a reprocessá-lo indefinidamente, e o
     * custo cresceria com a idade da instalação. Fora da janela, fica onde
     * está para auditoria — nunca é apagado.
     */
    public java.util.List<StoredEvent> findStaleUnprocessed(Instant olderThan, Instant newerThan, int limit) {
        return jdbcClient.sql("""
                        SELECT id, gateway, raw_event_id, event_type, payload::text AS payload_text,
                               signature_verified, processing_status, received_at, transaction_id
                        FROM payment_gateway_event
                        WHERE signature_verified = true
                          AND processing_status IN ('RECEIVED', 'FAILED')
                          AND transaction_id IS NOT NULL
                          AND received_at < :olderThan
                          AND received_at > :newerThan
                        ORDER BY received_at
                        LIMIT :limit
                        """)
                .param("olderThan", Timestamp.from(olderThan))
                .param("newerThan", Timestamp.from(newerThan))
                .param("limit", limit)
                .query(JdbcPaymentGatewayEventRepository::mapRow)
                .list();
    }

    /**
     * Apaga só quarentena (assinatura inválida, chave sintética {@code quarantine:*}) recebida antes de
     * {@code cutoff}. Nunca toca num evento verificado: o seu {@code raw_event_id} guarda a idempotência.
     */
    public int deleteQuarantinedBefore(Instant cutoff) {
        return deleteQuarantinedBefore(cutoff, PURGE_BATCH);
    }

    /** Em lotes de {@code batchSize} até um lote sair incompleto: uma inundação de forjados não gera um só DELETE gigante. */
    int deleteQuarantinedBefore(Instant cutoff, int batchSize) {
        int total = 0;
        int deleted;
        do {
            deleted = jdbcClient.sql("""
                            DELETE FROM payment_gateway_event
                            WHERE id IN (SELECT id FROM payment_gateway_event
                                         WHERE signature_verified = false AND raw_event_id LIKE 'quarantine:%'
                                           AND received_at < :cutoff
                                         LIMIT :batch)
                            """)
                    .param("cutoff", Timestamp.from(cutoff))
                    .param("batch", batchSize)
                    .update();
            total += deleted;
        } while (deleted >= batchSize);
        return total;
    }

    public Optional<StoredEvent> findById(UUID id) {
        return jdbcClient.sql("""
                        SELECT id, gateway, raw_event_id, event_type, payload::text AS payload_text,
                               signature_verified, processing_status, received_at, transaction_id
                        FROM payment_gateway_event WHERE id = :id
                        """)
                .param("id", id)
                .query(JdbcPaymentGatewayEventRepository::mapRow)
                .optional();
    }

    /** Contagem de linhas por {@code (gateway, raw_event_id)} — usada em testes para provar idempotência ao nível da BD. */
    public long countByGatewayAndRawEventId(String gateway, String rawEventId) {
        return jdbcClient.sql("SELECT count(*) FROM payment_gateway_event WHERE gateway = :gateway AND raw_event_id = :rawEventId")
                .param("gateway", gateway)
                .param("rawEventId", rawEventId)
                .query(Long.class)
                .single();
    }

    private static StoredEvent mapRow(ResultSet rs, int rowNum) throws SQLException {
        return new StoredEvent(
                (UUID) rs.getObject("id"),
                rs.getString("gateway"),
                rs.getString("raw_event_id"),
                rs.getString("event_type"),
                rs.getString("payload_text"),
                rs.getBoolean("signature_verified"),
                rs.getString("processing_status"),
                toInstant(rs.getTimestamp("received_at")),
                rs.getString("transaction_id") == null ? null : rs.getString("transaction_id").trim());
    }

    private static Instant toInstant(Timestamp timestamp) {
        return timestamp == null ? null : timestamp.toInstant();
    }

    public record StoredEvent(UUID id, String gateway, String rawEventId, String eventType, String payloadJson,
                               boolean signatureVerified, String processingStatus, Instant receivedAt,
                               String transactionId) {
    }
}
