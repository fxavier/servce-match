package pt.servimatch.modules.geo.internal.web;

import java.util.List;

/** Espelha {@code docs/api/openapi.yaml#/components/schemas/Province}. */
public record ProvinceDto(String code, String name, List<DistrictDto> districts) {

    /** Espelha {@code #/components/schemas/District}. */
    public record DistrictDto(String code, String name) {
    }
}
