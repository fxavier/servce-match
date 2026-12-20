package pt.servimatch.config;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * Liga o processamento de {@code @Scheduled}. Ligado por omissão (produção);
 * os testes definem {@code servimatch.scheduling.enabled=false} para que os
 * jobs de produção não corram no relógio real contra a base de dados
 * partilhada e não mutem linhas de outros testes. Os testes de jobs chamam
 * {@code run()} explicitamente.
 */
@Configuration
@EnableScheduling
@ConditionalOnProperty(name = "servimatch.scheduling.enabled", havingValue = "true", matchIfMissing = true)
public class SchedulingConfig {
}
