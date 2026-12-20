package pt.servimatch.config;

import com.fasterxml.jackson.databind.DeserializationFeature;
import com.fasterxml.jackson.databind.cfg.CoercionAction;
import com.fasterxml.jackson.databind.cfg.CoercionInputShape;
import com.fasterxml.jackson.databind.type.LogicalType;
import org.springframework.boot.autoconfigure.jackson.Jackson2ObjectMapperBuilderCustomizer;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Configuração do Jackson em código (e não em {@code application.yml}: os
 * recursos de teste sombreiam o ficheiro de produção, e uma regra de
 * integridade de dados não pode depender do perfil).
 *
 * <p>{@code ACCEPT_FLOAT_AS_INT} desligado: um campo inteiro (ex.
 * {@code amountCents}) que receba {@code 1000.9} é rejeitado com 400 em vez de
 * ser truncado em silêncio. Decisão: rejeitam-se <b>todos</b> os números com
 * ponto decimal para campos inteiros, incluindo os de fração zero
 * ({@code 1000.0}), embora o JSON Schema os trate como inteiros — os clientes
 * gerados enviam sempre inteiros.
 *
 * <p>Coerção String→inteiro também desligada (D31): {@code "amountCents":"1000"}
 * é 400. A coerção é restrita a {@link LogicalType#Integer}, por isso o binding
 * de String para enum, UUID e datas não é afetado (ao contrário de
 * {@code ALLOW_COERCION_OF_SCALARS=false}, que é global).
 */
@Configuration
public class JacksonConfig {

    @Bean
    public Jackson2ObjectMapperBuilderCustomizer strictIntegerCustomizer() {
        return builder -> builder
                .featuresToDisable(DeserializationFeature.ACCEPT_FLOAT_AS_INT)
                .postConfigurer(mapper -> mapper.coercionConfigFor(LogicalType.Integer)
                        .setCoercion(CoercionInputShape.String, CoercionAction.Fail));
    }
}
