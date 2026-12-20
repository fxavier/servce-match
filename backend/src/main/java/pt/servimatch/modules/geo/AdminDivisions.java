package pt.servimatch.modules.geo;

import java.util.List;
import java.util.Optional;

/**
 * Catálogo da divisão administrativa de Moçambique (ADR-0017 D2): 11
 * províncias e 161 distritos, fonte OCHA COD-AB (ver cabeçalho de
 * {@code V23__mozambique_admin_divisions.sql}). É a autoridade única para
 * validar {@code regionCode} (P-code de distrito) e {@code provinceCode} à
 * entrada, em {@code requests} e {@code providers}.
 *
 * <p>Dados de referência: só mudam por migração, pelo que a implementação
 * carrega-os uma vez e serve-os de memória.
 */
public interface AdminDivisions {

    /** Províncias ordenadas por nome (ordem alfabética pt-PT, {@link java.text.Collator}); distritos idem. */
    List<Province> provinces();

    /** Correspondência exata por P-code; {@code null} ou em branco devolve vazio. */
    Optional<District> district(String code);
}
