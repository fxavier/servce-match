package pt.servimatch.modules.requests.internal.web;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Size;

/**
 * Espelha {@code components.schemas.Address}. {@code @Size} alinhado com as
 * colunas de {@code service_request} (V7, V24, V25) — sem isto, um valor acima
 * do limite atravessava o bean validation e só a base de dados o rejeitava,
 * com {@code 409} em vez de {@code 400} (achado M5 da auditoria; ver
 * {@link pt.servimatch.modules.requests.UrgencyLevel} para o mesmo padrão no
 * campo irmão {@code urgency}). Não há código postal (ADR-0017 D2):
 * <ul>
 *   <li>{@code line1}/{@code line2} — {@code VARCHAR(200)}; bairro e ponto de referência em texto livre.</li>
 *   <li>{@code city} — {@code VARCHAR(120)}.</li>
 *   <li>{@code regionCode} — {@code VARCHAR(20)}: P-code do distrito
 *       ({@code MOZ.NNN.NNN}). Aqui só o comprimento é validado; a pertença ao
 *       catálogo de distritos ({@code geo.AdminDivisions}) é verificada em
 *       {@code RequestsService#createDraft}, que devolve {@code 400}.</li>
 *   <li>{@code provinceCode} — {@code VARCHAR(6)}, ISO 3166-2:MZ ({@code MZ-MPM}).
 *       Opcional: é derivado do distrito e, se enviado, tem de coincidir.</li>
 *   <li>{@code country} — {@code CHAR(2)}: exatamente 2 quando presente;
 *       {@code null} significa o omisso {@code MZ}, e qualquer outro valor é
 *       rejeitado em {@code createDraft}.</li>
 * </ul>
 */
public record AddressDto(
        @Size(max = 200) String line1,
        @Size(max = 200) String line2,
        @Size(max = 120) String city,
        @Size(max = 20) String regionCode,
        @Size(max = 6) String provinceCode,
        @Size(min = 2, max = 2) String country,
        @Valid GeoPointDto location) {
}
