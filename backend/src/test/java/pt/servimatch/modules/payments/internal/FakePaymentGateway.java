package pt.servimatch.modules.payments.internal;

import pt.servimatch.modules.payments.Charge;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;
import pt.servimatch.modules.payments.Inbound;
import pt.servimatch.modules.payments.PaymentGateway;

import java.util.ArrayDeque;
import java.util.Deque;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.function.Consumer;
import java.util.function.Supplier;

/**
 * Gateway de teste (ADR-0018 D12): programável e sem rede. Responde ao pedido de
 * cobrança com o próximo desfecho em fila (omissão: {@code Pending}), guarda
 * cada {@link Charge} recebida e responde a {@code status(ref)} com o que lhe
 * for ensinado (omissão: {@code Pending}). {@code receive} devolve o que o teste
 * programar — a verificação real de assinatura tem a sua suíte própria
 * ({@code ImaliwayWebhookTest}).
 */
public class FakePaymentGateway implements PaymentGateway {

    public final List<Charge> charges = new CopyOnWriteArrayList<>();
    public final List<ChargeRef> statusCalls = new CopyOnWriteArrayList<>();

    private final Deque<Supplier<ChargeStatus>> chargeResponses = new ArrayDeque<>();
    private final Map<String, Supplier<ChargeStatus>> statuses = new ConcurrentHashMap<>();
    private volatile Consumer<Charge> beforeResponding = charge -> { };
    private volatile Supplier<Inbound> inbound = () -> new Inbound.Rejected("not programmed", null);

    /** Próximos desfechos de {@code requestCharge}, por ordem. */
    public synchronized FakePaymentGateway willRespond(ChargeStatus... responses) {
        for (ChargeStatus response : responses) {
            chargeResponses.add(() -> response);
        }
        return this;
    }

    public synchronized FakePaymentGateway willThrow(RuntimeException error) {
        chargeResponses.add(() -> {
            throw error;
        });
        return this;
    }

    public FakePaymentGateway statusOf(ChargeRef ref, ChargeStatus status) {
        statuses.put(ref.value(), () -> status);
        return this;
    }

    public FakePaymentGateway statusThrows(ChargeRef ref, RuntimeException error) {
        statuses.put(ref.value(), () -> {
            throw error;
        });
        return this;
    }

    /** Corre dentro de {@code requestCharge}, antes de responder: serve para observar o estado a meio da chamada. */
    public FakePaymentGateway beforeResponding(Consumer<Charge> observer) {
        this.beforeResponding = observer;
        return this;
    }

    public FakePaymentGateway willReceive(Inbound result) {
        this.inbound = () -> result;
        return this;
    }

    public Charge lastCharge() {
        return charges.getLast();
    }

    @Override
    public ChargeStatus requestCharge(Charge charge) {
        charges.add(charge);
        beforeResponding.accept(charge);
        Supplier<ChargeStatus> next;
        synchronized (this) {
            next = chargeResponses.poll();
        }
        return next == null ? new ChargeStatus.Pending() : next.get();
    }

    @Override
    public Inbound receive(byte[] rawBody, Map<String, String> headers) {
        return inbound.get();
    }

    @Override
    public ChargeStatus status(ChargeRef ref) {
        statusCalls.add(ref);
        Supplier<ChargeStatus> programmed = statuses.get(ref.value());
        return programmed == null ? new ChargeStatus.Pending() : programmed.get();
    }
}
