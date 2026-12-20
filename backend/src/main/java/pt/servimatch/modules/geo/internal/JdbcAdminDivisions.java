package pt.servimatch.modules.geo.internal;

import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Component;
import pt.servimatch.modules.geo.AdminDivisions;
import pt.servimatch.modules.geo.District;
import pt.servimatch.modules.geo.Province;

import java.text.Collator;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;

/**
 * {@link AdminDivisions} sobre as tabelas {@code province}/{@code district}
 * (V23, ADR-0017 D2; fonte OCHA COD-AB). Carrega-as uma única vez e mantém
 * mapas imutáveis — os dados só mudam por migração e um deploy reinicia a
 * aplicação. O carregamento é aquecido em {@link ApplicationReadyEvent}
 * (migrações já aplicadas; falha o arranque se o catálogo estiver vazio) e,
 * como salvaguarda, é preguiçoso no primeiro acesso — nunca no construtor.
 */
@Component
class JdbcAdminDivisions implements AdminDivisions {

    private record Snapshot(List<Province> provinces, Map<String, District> districtsByCode) {
    }

    private final JdbcClient jdbc;
    private volatile Snapshot snapshot;

    JdbcAdminDivisions(JdbcClient jdbc) {
        this.jdbc = jdbc;
    }

    @EventListener(ApplicationReadyEvent.class)
    void warmUp() {
        Snapshot loaded = snapshot();
        if (loaded.provinces().isEmpty() || loaded.districtsByCode().isEmpty()) {
            throw new IllegalStateException("Admin division catalogue is empty: V23 migration not applied?");
        }
    }

    @Override
    public List<Province> provinces() {
        return snapshot().provinces();
    }

    @Override
    public Optional<District> district(String code) {
        if (code == null || code.isBlank()) {
            return Optional.empty();
        }
        return Optional.ofNullable(snapshot().districtsByCode().get(code));
    }

    private Snapshot snapshot() {
        Snapshot current = snapshot;
        if (current == null) {
            synchronized (this) {
                current = snapshot;
                if (current == null) {
                    current = load();
                    snapshot = current;
                }
            }
        }
        return current;
    }

    private Snapshot load() {
        Collator collator = Collator.getInstance(Locale.forLanguageTag("pt-PT"));
        Comparator<String> byName = collator::compare;
        List<District> districts = jdbc.sql("SELECT code, name, province_code FROM district")
                .query((rs, n) -> new District(rs.getString("code"), rs.getString("name"), rs.getString("province_code")))
                .list();
        Map<String, District> byCode = new LinkedHashMap<>();
        districts.stream().sorted(Comparator.comparing(District::name, byName).thenComparing(District::code))
                .forEach(d -> byCode.put(d.code(), d));
        List<Province> provinces = jdbc.sql("SELECT code, name FROM province")
                .query((rs, n) -> new String[] {rs.getString("code"), rs.getString("name")})
                .list().stream()
                .sorted(Comparator.comparing((String[] p) -> p[1], byName).thenComparing(p -> p[0]))
                .map(p -> new Province(p[0], p[1], byCode.values().stream()
                        .filter(d -> d.provinceCode().equals(p[0])).toList()))
                .toList();
        return new Snapshot(provinces, Map.copyOf(byCode));
    }
}
