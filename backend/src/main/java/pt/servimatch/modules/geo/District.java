package pt.servimatch.modules.geo;

/** Distrito moçambicano: {@code code} é o P-code OCHA ({@code MOZ.NNN.NNN}); {@code provinceCode} é ISO 3166-2:MZ. */
public record District(String code, String name, String provinceCode) {
}
