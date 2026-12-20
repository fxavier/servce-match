package pt.servimatch.modules.geo;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import pt.servimatch.testsupport.SharedPostgis;

import java.text.Collator;
import java.util.List;
import java.util.Locale;

import static org.assertj.core.api.Assertions.assertThat;

/** Catálogo de distritos (ADR-0017 D2) lido de V23 sobre PostGIS real. */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.MOCK)
@ActiveProfiles("requests-it")
class AdminDivisionsIntegrationTest {

    private static final Collator PT_COLLATOR = Collator.getInstance(Locale.forLanguageTag("pt-PT"));

    @Autowired
    private AdminDivisions adminDivisions;

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", SharedPostgis::jdbcUrl);
        registry.add("spring.datasource.username", SharedPostgis::username);
        registry.add("spring.datasource.password", SharedPostgis::password);
    }

    @Test
    void publishesElevenProvincesAndOneHundredSixtyOneDistricts() {
        List<Province> provinces = adminDivisions.provinces();

        assertThat(provinces).hasSize(11);
        assertThat(provinces.stream().mapToInt(p -> p.districts().size()).sum()).isEqualTo(161);
    }

    @Test
    void districtLookupHitReturnsNameAndProvince() {
        District district = adminDivisions.district("MOZ.011.001").orElseThrow();

        assertThat(district.name()).isEqualTo("KaMpfumo");
        assertThat(district.provinceCode()).isEqualTo("MZ-MPM");
    }

    @Test
    void districtLookupMissOrBlankIsEmpty() {
        assertThat(adminDivisions.district("PT-LIS")).isEmpty();
        assertThat(adminDivisions.district(null)).isEmpty();
        assertThat(adminDivisions.district("  ")).isEmpty();
    }

    @Test
    void provincesAreSortedByPtCollator() {
        List<String> names = adminDivisions.provinces().stream().map(Province::name).toList();

        assertThat(names.indexOf("Zambézia")).isGreaterThan(names.indexOf("Tete"));
        assertThat(names).isSortedAccordingTo(PT_COLLATOR::compare);
    }

    /** Em ordem de code point "Mágoe" ficaria depois de "Marara" (á &gt; r); o Collator pt-PT trata-o como "Magoe". */
    @Test
    void districtsAreSortedByPtCollatorNotCodePoint() {
        List<String> tete = adminDivisions.provinces().stream()
                .filter(p -> p.code().equals("MZ-T")).findFirst().orElseThrow()
                .districts().stream().map(District::name).toList();

        assertThat(tete).isSortedAccordingTo(PT_COLLATOR::compare);
        assertThat(tete.indexOf("Mágoe")).isNotNegative().isLessThan(tete.indexOf("Marara"));
    }

    @Test
    void everyDistrictBelongsToItsParentProvince() {
        adminDivisions.provinces().forEach(p ->
                assertThat(p.districts()).allSatisfy(d -> assertThat(d.provinceCode()).isEqualTo(p.code())));
    }
}
