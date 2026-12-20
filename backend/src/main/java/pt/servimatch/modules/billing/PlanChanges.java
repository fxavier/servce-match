package pt.servimatch.modules.billing;

/**
 * Valores editáveis de um plano existente (ADR-0019 D9). A moeda é fixa {@code MZN}, o
 * preço mínimo é 10 MT = 1000 centavos (D21) e {@code rankingBoost} vai de 0 a 100 (D26).
 * Violação → {@link IllegalArgumentException} cuja mensagem é só o nome do campo (sem valores).
 */
public record PlanChanges(
        String name,
        long priceAmountCents,
        String priceCurrency,
        Integer maxCategories,
        Integer maxAreas,
        int rankingBoost,
        boolean hasBadge,
        boolean active) {

    public static final String CURRENCY = "MZN";
    public static final long MIN_PRICE_CENTS = 1000;
    public static final int MAX_NAME_LENGTH = 120;
    public static final int MAX_RANKING_BOOST = 100;

    public PlanChanges {
        require(name != null && !name.isBlank() && name.length() <= MAX_NAME_LENGTH, "name");
        require(CURRENCY.equals(priceCurrency), "price.currency");
        require(priceAmountCents >= MIN_PRICE_CENTS, "price.amountCents");
        require(maxCategories == null || maxCategories >= 1, "maxCategories");
        require(maxAreas == null || maxAreas >= 1, "maxAreas");
        require(rankingBoost >= 0 && rankingBoost <= MAX_RANKING_BOOST, "rankingBoost");
    }

    private static void require(boolean valid, String field) {
        if (!valid) {
            throw new IllegalArgumentException(field);
        }
    }
}
