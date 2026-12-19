package pt.servimatch.modules.geo.internal.web;

import org.springframework.context.annotation.Lazy;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;
import pt.servimatch.modules.geo.AdminDivisions;

import java.time.Duration;
import java.util.List;

/**
 * {@code GET /v1/regions} — público ({@code security: []}; permitAll em
 * {@code SecurityConfig}), cacheável 1 dia: dados de referência (ADR-0017 D2).
 *
 * <p>{@code @Lazy}: mesma nota de {@code CategoriesController}.
 */
@RestController
@Lazy
class RegionsController {

    private final AdminDivisions adminDivisions;

    RegionsController(AdminDivisions adminDivisions) {
        this.adminDivisions = adminDivisions;
    }

    @GetMapping("/v1/regions")
    ResponseEntity<List<ProvinceDto>> listRegions() {
        List<ProvinceDto> body = adminDivisions.provinces().stream()
                .map(p -> new ProvinceDto(p.code(), p.name(),
                        p.districts().stream().map(d -> new ProvinceDto.DistrictDto(d.code(), d.name())).toList()))
                .toList();
        return ResponseEntity.ok()
                .cacheControl(CacheControl.maxAge(Duration.ofDays(1)).cachePublic())
                .body(body);
    }
}
