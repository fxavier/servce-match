package pt.servimatch.modules.payments.internal;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Optional;

/**
 * Limite de pushes USSD por subscrição (auditoria M1): cada push faz o telemóvel de um
 * terceiro tocar, pelo que um prestador mal-intencionado não pode pedir pushes sem fim a um
 * número qualquer. Conta-se na tabela {@code payment}: no máximo {@link #PER_HOUR} por hora,
 * {@link #PER_DAY} por dia, e uma pausa de {@link #AFTER_FAILURE} depois de um push falhado (contada desde a criação do push: a recusa do pagador chega na própria resposta; a tabela {@code payment} não guarda o instante da falha, e {@code updated_at} é relógio da base de dados e muda também com marcas de revisão)
 * (ex.: recusa do pagador). Função pura: devolve quanto esperar, ou vazio se pode enviar.
 */
final class PushThrottle {

    static final int PER_HOUR = 3;
    static final int PER_DAY = 6;
    static final Duration AFTER_FAILURE = Duration.ofMinutes(10);
    static final Duration WINDOW = Duration.ofDays(1);

    private PushThrottle() {
    }

    /** @param attempts pushes das últimas 24 h, do mais recente para o mais antigo */
    static Optional<Duration> retryAfter(List<JdbcPaymentRepository.PushAttempt> attempts, Instant now) {
        Duration wait = Duration.ZERO;
        for (JdbcPaymentRepository.PushAttempt attempt : attempts) {
            if (JdbcPaymentRepository.FAILED.equals(attempt.status())) {
                wait = max(wait, Duration.between(now, attempt.createdAt().plus(AFTER_FAILURE)));
                break; // o mais recente falhado decide a pausa
            }
        }
        wait = max(wait, windowWait(attempts, now, Duration.ofHours(1), PER_HOUR));
        wait = max(wait, windowWait(attempts, now, WINDOW, PER_DAY));
        return wait.isPositive() ? Optional.of(wait) : Optional.empty();
    }

    /** Se já há {@code limit} pushes na janela, espera até o mais antigo deles sair. */
    private static Duration windowWait(List<JdbcPaymentRepository.PushAttempt> attempts, Instant now, Duration window, int limit) {
        List<Instant> inWindow = attempts.stream().map(JdbcPaymentRepository.PushAttempt::createdAt)
                .filter(created -> created.isAfter(now.minus(window))).toList();
        if (inWindow.size() < limit) {
            return Duration.ZERO;
        }
        return Duration.between(now, inWindow.get(limit - 1).plus(window));
    }

    private static Duration max(Duration a, Duration b) {
        return a.compareTo(b) >= 0 ? a : b;
    }
}
