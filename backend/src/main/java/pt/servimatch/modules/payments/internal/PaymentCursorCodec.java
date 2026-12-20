package pt.servimatch.modules.payments.internal;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Base64;
import java.util.Optional;
import java.util.UUID;

/**
 * Cursor opaco da lista administrativa de pagamentos: a mesma convenção dos restantes módulos
 * (base64url de {@code epochMicros:uuid}, fronteira exclusiva da página seguinte, ordem
 * {@code created_at DESC, id DESC}). Em microssegundos, a precisão do {@code timestamptz}: com milissegundos, linhas
 * criadas no mesmo milissegundo podiam saltar ou repetir-se entre páginas. Cada módulo tem a sua cópia por fronteira: o codec é privado do módulo.
 */
final class PaymentCursorCodec {

    private PaymentCursorCodec() {
    }

    record Position(Instant createdAt, UUID id) {
    }

    static String encode(Instant createdAt, UUID id) {
        String raw = micros(createdAt) + ":" + id;
        return Base64.getUrlEncoder().withoutPadding().encodeToString(raw.getBytes(StandardCharsets.UTF_8));
    }

    private static long micros(Instant instant) {
        return Math.addExact(Math.multiplyExact(instant.getEpochSecond(), 1_000_000L), instant.getNano() / 1_000);
    }

    static Optional<Position> decode(String cursor) {
        if (cursor == null || cursor.isBlank()) {
            return Optional.empty();
        }
        try {
            String raw = new String(Base64.getUrlDecoder().decode(cursor), StandardCharsets.UTF_8);
            int sep = raw.indexOf(':');
            return Optional.of(new Position(Instant.EPOCH.plus(Long.parseLong(raw.substring(0, sep)), java.time.temporal.ChronoUnit.MICROS),
                    UUID.fromString(raw.substring(sep + 1))));
        } catch (RuntimeException e) {
            throw new PaymentReviewService.InvalidCursorException();
        }
    }
}
