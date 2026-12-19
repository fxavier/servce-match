package pt.servimatch.modules.geo;

import java.util.List;

/** Província moçambicana ({@code code} ISO 3166-2:MZ, ex. {@code MZ-MPM}) com os seus distritos, ordenados por nome. */
public record Province(String code, String name, List<District> districts) {
}
