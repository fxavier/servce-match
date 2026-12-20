package pt.servimatch.modules.requests.internal.web;

import jakarta.validation.Valid;

public record AddressDto(
        String line1,
        String line2,
        String city,
        String regionCode,
        String provinceCode,
        String country,
        @Valid GeoPointDto location) {
}
