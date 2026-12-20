package pt.servimatch.modules.payments.internal;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.time.temporal.ChronoUnit;

/** Relógio de teste que só anda quando o teste o manda — o tempo de um push (TTL, folga, graça) nunca depende de {@code sleep}. */
final class MutableClock extends Clock {

    private volatile Instant now;

    MutableClock() {
        this.now = Instant.now().truncatedTo(ChronoUnit.MICROS);
    }

    void advance(Duration duration) {
        now = now.plus(duration);
    }

    void set(Instant instant) {
        now = instant.truncatedTo(ChronoUnit.MICROS);
    }

    @Override
    public ZoneId getZone() {
        return ZoneOffset.UTC;
    }

    @Override
    public Clock withZone(ZoneId zone) {
        return this;
    }

    @Override
    public Instant instant() {
        return now;
    }
}
