package pt.servimatch.modules.payments.internal;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;

/**
 * Retenção dos webhooks em quarentena (assinatura inválida): guardam só {@code {sha256, size}} e
 * o id alegado, para forense, mas sem limite acumulavam-se indefinidamente.
 *
 * <p><b>Só apaga quarentena.</b> Um evento verificado nunca é apagado por este job: o seu
 * {@code raw_event_id} é a garantia de idempotência (UNIQUE) e o prazo de reentrega do
 * iMaliWay não está documentado (TODO_PAYTEK), pelo que não se assume nenhuma janela em que
 * seja seguro libertá-lo — uma reentrega tardia voltaria a ser processada. Assume-se apenas
 * que reentregas legítimas ocorrem em horas/dias; a retenção da quarentena nada tem a ver
 * com isso, porque as linhas de quarentena têm chave sintética e não guardam idempotência.
 *
 * <p>Configuração (variáveis de ambiente): {@code SERVIMATCH_PAYMENTS_QUARANTINE_RETENTION_DAYS}
 * (omissão <b>30</b>, mínimo 1) e {@code SERVIMATCH_PAYMENTS_QUARANTINE_RETENTION_CRON}
 * (omissão diário às 03:30, {@code Africa/Maputo}).
 */
@Component
public class QuarantineRetentionJob {

    private static final Logger log = LoggerFactory.getLogger(QuarantineRetentionJob.class);

    static final long DEFAULT_RETENTION_DAYS = 30;

    private final JdbcPaymentGatewayEventRepository eventRepository;
    private final Clock clock;
    private final Duration retention;

    @Autowired
    public QuarantineRetentionJob(JdbcPaymentGatewayEventRepository eventRepository,
                                  @Value("${SERVIMATCH_PAYMENTS_QUARANTINE_RETENTION_DAYS:30}") long retentionDays) {
        this(eventRepository, Clock.systemUTC(), Duration.ofDays(retentionDays));
    }

    QuarantineRetentionJob(JdbcPaymentGatewayEventRepository eventRepository, Clock clock, Duration retention) {
        if (retention == null || retention.compareTo(Duration.ofDays(1)) < 0) {
            throw new IllegalArgumentException("Quarantine retention must be at least one day");
        }
        this.eventRepository = eventRepository;
        this.clock = clock;
        this.retention = retention;
    }

    @Scheduled(cron = "${SERVIMATCH_PAYMENTS_QUARANTINE_RETENTION_CRON:0 30 3 * * *}", zone = "Africa/Maputo")
    public int purge() {
        Instant cutoff = clock.instant().minus(retention);
        int deleted = eventRepository.deleteQuarantinedBefore(cutoff);
        if (deleted > 0) {
            log.info("Quarantined payment webhooks past retention deleted (count={}, retentionDays={})", deleted, retention.toDays());
        }
        return deleted;
    }
}
