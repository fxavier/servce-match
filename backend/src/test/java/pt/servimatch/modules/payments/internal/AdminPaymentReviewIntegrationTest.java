package pt.servimatch.modules.payments.internal;

import com.jayway.jsonpath.JsonPath;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.test.web.servlet.request.RequestPostProcessor;
import pt.servimatch.modules.billing.Subscription;
import pt.servimatch.modules.payments.ChargeRef;
import pt.servimatch.modules.payments.ChargeStatus;
import pt.servimatch.testsupport.SharedPostgis;

import java.time.Duration;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * {@code GET /v1/admin/payments} e {@code POST /v1/admin/payments/{id}/review-resolution} ponta a ponta (issue #22).
 * Os pagamentos marcados chegam lá pelo caminho de produção ({@link ChargeOutcomeApplier} sobre o gateway de teste),
 * não por INSERT (ADR-0011 D9).
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.MOCK)
@AutoConfigureMockMvc
@ActiveProfiles({"payments-it", "test"})
class AdminPaymentReviewIntegrationTest {

    private static final String ADMIN_SUB = "6f0c1d5e-5d44-4a36-9d7a-0c7d1f2f9a11";

    @Autowired
    private MockMvc mockMvc;

    private PaymentsHarness h;

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", SharedPostgis::jdbcUrl);
        registry.add("spring.datasource.username", SharedPostgis::username);
        registry.add("spring.datasource.password", SharedPostgis::password);
        registry.add("IMALIWAY_BASE_URL", () -> "http://localhost:1/api/v2");
        registry.add("IMALIWAY_CLIENT_ID", () -> "client-test");
        registry.add("IMALIWAY_API_KEY", () -> "placeholder-credential-for-tests");
        registry.add("IMALIWAY_PUBLIC_KEY", () -> "-----BEGIN PUBLIC KEY-----\nAA==\n-----END PUBLIC KEY-----");
        registry.add("IMALIWAY_STORE_ACCOUNT", () -> "123456789");
        registry.add("IMALIWAY_WEBHOOK_SECRET", () -> "placeholder-hmac-key-for-admin-payment-tests");
    }

    @BeforeEach
    void harness() {
        h = new PaymentsHarness();
    }

    @AfterEach
    void close() {
        h.close();
    }

    private static RequestPostProcessor as(String role) {
        return jwt().jwt(b -> b.subject(ADMIN_SUB)).authorities(new SimpleGrantedAuthority("ROLE_" + role));
    }

    private ChargeRef pushFor(Subscription subscription) {
        h.charging.charge(subscription.id());
        return h.liveRefOf(subscription.id());
    }

    /** Pagamento recebido por um montante diferente do acordado: AMOUNT_MISMATCH pelo caminho de produção. */
    private ChargeRef amountMismatch(Subscription active) {
        ChargeRef ref = pushFor(active);
        h.jdbc.sql("UPDATE subscription SET agreed_amount_cents = 9900 WHERE id = :id").param("id", active.id()).update();
        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));
        return ref;
    }

    private static String resolution(String outcome, String note) {
        return "{\"outcome\":\"" + outcome + "\",\"note\":\"" + note + "\"}";
    }

    private org.springframework.test.web.servlet.ResultActions resolve(UUID id, String body, RequestPostProcessor who) throws Exception {
        return mockMvc.perform(post("/v1/admin/payments/{id}/review-resolution", id).with(who)
                .contentType(MediaType.APPLICATION_JSON).content(body));
    }

    @Test
    void aFlaggedPaymentIsListedWithItsReasonAndAMaskedPayerAndResolvingItLeavesTheSubscriptionAlone() throws Exception {
        Subscription active = h.activeEndedAgo(Duration.ofHours(1));
        ChargeRef ref = amountMismatch(active);
        UUID paymentId = h.payment(ref).id();
        Subscription before = h.reload(active.id());

        MvcResult listed = mockMvc.perform(get("/v1/admin/payments").param("requiresManualReview", "true").param("limit", "100")
                        .with(as("ADMIN")))
                .andExpect(status().isOk()).andReturn();
        String json = listed.getResponse().getContentAsString();
        List<String> ids = JsonPath.read(json, "$.items[*].id");
        assertThat(ids).contains(paymentId.toString());
        String path = "$.items[?(@.id=='" + paymentId + "')]";
        assertThat(JsonPath.<List<String>>read(json, path + ".reviewReason")).containsExactly("AMOUNT_MISMATCH");
        assertThat(JsonPath.<List<String>>read(json, path + ".payer.maskedMsisdn")).containsExactly("+258 84 ••• ••12");
        assertThat(JsonPath.<List<String>>read(json, path + ".payer.wallet")).containsExactly("MPESA");
        assertThat(JsonPath.<List<String>>read(json, path + ".status")).containsExactly("SUCCEEDED");
        assertThat(JsonPath.<List<Object>>read(json, path + ".resolution")).containsExactly((Object) null);
        assertThat(json).as("the raw MSISDN never leaves the server").doesNotContain("840000012").doesNotContain("+258840000012");

        resolve(paymentId, resolution("REFUNDED_EXTERNALLY", "Refunded the surplus by hand"), as("ADMIN"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(paymentId.toString()))
                .andExpect(jsonPath("$.reviewReason").value("AMOUNT_MISMATCH"))
                .andExpect(jsonPath("$.requiresManualReview").value(true))
                .andExpect(jsonPath("$.resolution.outcome").value("REFUNDED_EXTERNALLY"))
                .andExpect(jsonPath("$.resolution.note").value("Refunded the surplus by hand"))
                .andExpect(jsonPath("$.resolution.reviewedBy").value(ADMIN_SUB))
                .andExpect(jsonPath("$.resolution.reviewedAt").exists())
                .andExpect(jsonPath("$.payer.maskedMsisdn").value("+258 84 ••• ••12"))
                .andExpect(content().string(org.hamcrest.Matchers.not(org.hamcrest.Matchers.containsString("840000012"))));

        assertThat(h.jdbc.sql("SELECT review_outcome || '|' || reviewed_by FROM payment WHERE id = :id").param("id", paymentId)
                .query(String.class).single()).isEqualTo("REFUNDED_EXTERNALLY|" + ADMIN_SUB);
        assertThat(h.reload(active.id())).as("resolving never touches the subscription").isEqualTo(before);
        assertThat(h.payment(ref).status()).isEqualTo("SUCCEEDED");
    }

    @Test
    void anAdminFilterOfFalseExcludesFlaggedPayments() throws Exception {
        ChargeRef ref = amountMismatch(h.activeEndedAgo(Duration.ofHours(1)));

        String json = mockMvc.perform(get("/v1/admin/payments").param("requiresManualReview", "false").param("limit", "100")
                        .with(as("ADMIN")))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();

        assertThat(JsonPath.<List<String>>read(json, "$.items[*].id")).doesNotContain(h.payment(ref).id().toString());
    }

    @Test
    void aNonAdminIsForbiddenOnBothEndpointsAndNothingIsWritten() throws Exception {
        ChargeRef ref = amountMismatch(h.activeEndedAgo(Duration.ofHours(1)));
        UUID paymentId = h.payment(ref).id();

        mockMvc.perform(get("/v1/admin/payments").with(as("PROVIDER"))).andExpect(status().isForbidden());
        resolve(paymentId, resolution("NO_ACTION_NEEDED", "nope"), as("PROVIDER")).andExpect(status().isForbidden());
        resolve(paymentId, resolution("NO_ACTION_NEEDED", "nope"), as("CUSTOMER")).andExpect(status().isForbidden());

        assertThat(h.jdbc.sql("SELECT review_outcome FROM payment WHERE id = :id").param("id", paymentId)
                .query(String.class).optional()).isEmpty();
    }

    @Test
    void anUnauthenticatedCallerIsRejected() throws Exception {
        mockMvc.perform(get("/v1/admin/payments")).andExpect(status().isUnauthorized());
    }

    @Test
    void resolvingTwiceIsAConflictAndTheFirstResolutionIsKept() throws Exception {
        UUID paymentId = h.payment(amountMismatch(h.activeEndedAgo(Duration.ofHours(1)))).id();
        resolve(paymentId, resolution("NO_ACTION_NEEDED", "first"), as("ADMIN")).andExpect(status().isOk());

        resolve(paymentId, resolution("REFUNDED_EXTERNALLY", "second"), as("ADMIN"))
                .andExpect(status().isConflict())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
                .andExpect(jsonPath("$.type").value("https://errors.servimatch.pt/payment-review-already-resolved"));

        assertThat(h.jdbc.sql("SELECT review_outcome || '|' || review_note FROM payment WHERE id = :id").param("id", paymentId)
                .query(String.class).single()).isEqualTo("NO_ACTION_NEEDED|first");
    }

    @Test
    void aPaymentThatIsNotFlaggedCannotBeResolved() throws Exception {
        ChargeRef ref = pushFor(h.pending(4500));
        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));
        assertThat(h.payment(ref).requiresManualReview()).isFalse();

        resolve(h.payment(ref).id(), resolution("NO_ACTION_NEEDED", "not needed"), as("ADMIN"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.type").value("https://errors.servimatch.pt/payment-not-flagged-for-review"));
    }

    @Test
    void anUnknownPaymentIsNotFound() throws Exception {
        resolve(UUID.randomUUID(), resolution("NO_ACTION_NEEDED", "x"), as("ADMIN"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.type").value("https://errors.servimatch.pt/not-found"));
    }

    @Test
    void aBlankOrMissingNoteOrAnUnknownOutcomeIsABadRequestAndNothingIsWritten() throws Exception {
        UUID paymentId = h.payment(amountMismatch(h.activeEndedAgo(Duration.ofHours(1)))).id();

        resolve(paymentId, resolution("NO_ACTION_NEEDED", "   "), as("ADMIN")).andExpect(status().isBadRequest());
        resolve(paymentId, resolution("NO_ACTION_NEEDED", ""), as("ADMIN")).andExpect(status().isBadRequest());
        resolve(paymentId, "{\"outcome\":\"NO_ACTION_NEEDED\"}", as("ADMIN")).andExpect(status().isBadRequest());
        resolve(paymentId, resolution("NO_ACTION_NEEDED", "x".repeat(2001)), as("ADMIN")).andExpect(status().isBadRequest());
        resolve(paymentId, resolution("REFUND_BY_API", "note"), as("ADMIN")).andExpect(status().isBadRequest());

        assertThat(h.jdbc.sql("SELECT review_outcome FROM payment WHERE id = :id").param("id", paymentId)
                .query(String.class).optional()).isEmpty();
    }

    @Test
    void repeatingTheSameIdempotencyKeyReturnsTheOriginalResultInsteadOfAConflict() throws Exception {
        UUID paymentId = h.payment(amountMismatch(h.activeEndedAgo(Duration.ofHours(1)))).id();
        String key = UUID.randomUUID().toString();
        String body = resolution("NO_ACTION_NEEDED", "once");

        for (int i = 0; i < 2; i++) {
            mockMvc.perform(post("/v1/admin/payments/{id}/review-resolution", paymentId).with(as("ADMIN"))
                            .header("Idempotency-Key", key).contentType(MediaType.APPLICATION_JSON).content(body))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.resolution.outcome").value("NO_ACTION_NEEDED"));
        }
    }

    @Test
    void theListIsPagedByCursorWithoutRepeatsOrGapsInCreatedAtDescIdDescOrder() throws Exception {
        List<String> mine = new ArrayList<>();
        for (int i = 0; i < 3; i++) {
            mine.add(h.payment(amountMismatch(h.activeEndedAgo(Duration.ofHours(1)))).id().toString());
        }

        List<String> seen = new ArrayList<>();
        List<String> createdAts = new ArrayList<>();
        String cursor = null;
        int pages = 0;
        do {
            var request = get("/v1/admin/payments").param("requiresManualReview", "true").param("limit", "2").with(as("ADMIN"));
            if (cursor != null) {
                request = request.param("cursor", cursor);
            }
            String json = mockMvc.perform(request).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
            List<String> pageIds = JsonPath.read(json, "$.items[*].id");
            assertThat(pageIds.size()).isLessThanOrEqualTo(2);
            seen.addAll(pageIds);
            createdAts.addAll(JsonPath.read(json, "$.items[*].createdAt"));
            cursor = JsonPath.read(json, "$.page.nextCursor");
            pages++;
        } while (cursor != null && pages < 500);

        assertThat(pages).as("more than one page was needed").isGreaterThan(1);
        assertThat(seen).doesNotHaveDuplicates().containsAll(mine);
        assertThat(createdAts).isSortedAccordingTo(java.util.Comparator.<String, java.time.Instant>comparing(java.time.Instant::parse).reversed());
    }

    @Test
    void aMalformedCursorIsABadRequest() throws Exception {
        mockMvc.perform(get("/v1/admin/payments").param("cursor", "not-a-cursor").with(as("ADMIN")))
                .andExpect(status().isBadRequest());
    }

    @Test
    void aResolvedStuckPushSettledWithAWrongAmountIsReopenedInTheQueueWithTheNewReason() throws Exception {
        Subscription active = h.activeEndedAgo(Duration.ofHours(1));
        ChargeRef ref = pushFor(active);
        h.clock.advance(Duration.ofHours(3));
        h.applier.apply(ref, new ChargeStatus.Unreachable("transport"));
        UUID paymentId = h.payment(ref).id();
        resolve(paymentId, resolution("NO_ACTION_NEEDED", "looked at it"), as("ADMIN")).andExpect(status().isOk());
        h.jdbc.sql("UPDATE subscription SET agreed_amount_cents = 9900 WHERE id = :id").param("id", active.id()).update();

        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        String json = mockMvc.perform(get("/v1/admin/payments").param("requiresManualReview", "true").param("limit", "100")
                        .with(as("ADMIN"))).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        String path = "$.items[?(@.id=='" + paymentId + "')]";
        assertThat(JsonPath.<List<String>>read(json, path + ".reviewReason")).containsExactly("AMOUNT_MISMATCH");
        assertThat(JsonPath.<List<Object>>read(json, path + ".resolution")).containsExactly((Object) null);
        assertThat(h.jdbc.sql("SELECT count(*) FROM payment WHERE id = :id AND review_outcome IS NULL AND reviewed_by IS NULL "
                        + "AND reviewed_at IS NULL AND review_note IS NULL").param("id", paymentId).query(Long.class).single()).isEqualTo(1L);
        // E volta a poder ser resolvido.
        resolve(paymentId, resolution("REFUNDED_EXTERNALLY", "refunded"), as("ADMIN")).andExpect(status().isOk());
    }

    @Test
    void aResolvedStuckPushSettledCleanlyStaysResolved() throws Exception {
        ChargeRef ref = pushFor(h.pending(4500));
        h.clock.advance(Duration.ofHours(3));
        h.applier.apply(ref, new ChargeStatus.Unreachable("transport"));
        UUID paymentId = h.payment(ref).id();
        resolve(paymentId, resolution("NO_ACTION_NEEDED", "looked at it"), as("ADMIN")).andExpect(status().isOk());

        h.applier.apply(ref, new ChargeStatus.Succeeded(h.clock.instant()));

        resolve(paymentId, resolution("NO_ACTION_NEEDED", "again"), as("ADMIN"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.type").value("https://errors.servimatch.pt/payment-review-already-resolved"));
        assertThat(h.jdbc.sql("SELECT review_reason || '|' || review_note FROM payment WHERE id = :id").param("id", paymentId)
                .query(String.class).single()).isEqualTo("STUCK_LIVE_PUSH|looked at it");
    }

    @Test
    void aResolvedPaymentOfACycleLaterDuplicatedIsReopenedAsDuplicatePayment() throws Exception {
        Subscription subscription = h.pending(4500);
        ChargeRef first = pushFor(subscription);
        h.applier.apply(first, new ChargeStatus.Expired());
        ChargeRef second = pushFor(subscription);
        h.clock.advance(Duration.ofHours(3));
        h.applier.apply(second, new ChargeStatus.Unreachable("transport"));
        UUID secondId = h.payment(second).id();
        resolve(secondId, resolution("NO_ACTION_NEEDED", "stuck, checked"), as("ADMIN")).andExpect(status().isOk());
        h.applier.apply(first, new ChargeStatus.Succeeded(h.clock.instant()));

        h.applier.apply(second, new ChargeStatus.Succeeded(h.clock.instant().plusSeconds(1)));

        assertThat(h.jdbc.sql("SELECT review_reason || '|' || (review_outcome IS NULL) FROM payment WHERE id = :id")
                .param("id", secondId).query(String.class).single()).isEqualTo("DUPLICATE_PAYMENT|true");
    }
}
