package pt.servimatch.modules.providers.internal.web;

/** Espelha {@code components.schemas.ProviderZone}. {@code label} é o nome do distrito vindo de {@code geo.AdminDivisions}. */
public record ProviderZoneDto(String regionCode, String label) {
}
