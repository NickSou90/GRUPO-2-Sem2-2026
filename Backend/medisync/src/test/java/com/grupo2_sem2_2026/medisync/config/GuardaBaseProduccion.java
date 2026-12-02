package com.grupo2_sem2_2026.medisync.config;

import java.util.List;
import java.util.Locale;

import org.springframework.context.ConfigurableApplicationContext;
import org.springframework.core.env.Environment;
import org.springframework.test.context.ContextConfigurationAttributes;
import org.springframework.test.context.ContextCustomizer;
import org.springframework.test.context.ContextCustomizerFactory;
import org.springframework.test.context.MergedContextConfiguration;

/**
 * Impide que las pruebas de integración ({@code ./mvnw test -Pintegration}) escriban en la base de
 * producción. Ese perfil usa la base del {@code .env}, y el {@code .env} local apunta por defecto al
 * proyecto Supabase que usa Render: si la configuración resuelta lo nombra, el contexto de Spring no
 * arranca y ninguna prueba llega a conectarse.
 *
 * <p>Se registra en {@code META-INF/spring.factories}, así que aplica a todo contexto de prueba sin
 * anotar cada clase. Fuera del modo integración no hace nada: las pruebas comunes no usan la base
 * real aunque la propiedad esté definida.
 */
public class GuardaBaseProduccion implements ContextCustomizerFactory {

    /** Ref del proyecto Supabase de producción (us-east-1, desde el 30/11/2026). */
    static final List<String> PROYECTOS_PRODUCCION = List.of("shagjagnvrvzibgdappi");

    /** Propiedades que identifican a qué proyecto se conectaría la prueba. */
    static final List<String> PROPIEDADES_REVISADAS =
            List.of("spring.datasource.url", "spring.datasource.username", "SUPABASE_URL");

    @Override
    public ContextCustomizer createContextCustomizer(
            Class<?> testClass, List<ContextConfigurationAttributes> configAttributes) {
        return modoIntegracionActivo() ? new Personalizador() : null;
    }

    static boolean modoIntegracionActivo() {
        return "true".equals(System.getProperty("medisync.integration"))
                || "true".equals(System.getenv("MEDISYNC_DB_INTEGRATION"));
    }

    /** Devuelve la propiedad que apunta a producción, o {@code null} si ninguna lo hace. */
    static String propiedadQueApuntaAProduccion(Environment entorno) {
        for (String propiedad : PROPIEDADES_REVISADAS) {
            String valor = leerSiSeResuelve(entorno, propiedad);
            if (valor != null && nombraProyectoDeProduccion(valor)) {
                return propiedad;
            }
        }
        return null;
    }

    static boolean nombraProyectoDeProduccion(String valor) {
        String normalizado = valor.toLowerCase(Locale.ROOT);
        return PROYECTOS_PRODUCCION.stream().anyMatch(normalizado::contains);
    }

    // una propiedad con un placeholder sin definir (p. ej. ${DB_URL} sin .env) no apunta a ningún lado
    private static String leerSiSeResuelve(Environment entorno, String propiedad) {
        try {
            return entorno.getProperty(propiedad);
        } catch (IllegalArgumentException placeholderSinDefinir) {
            return null;
        }
    }

    /**
     * Revisa el entorno recién al refrescar el contexto: para entonces ya se sumaron las propiedades
     * de {@code @DynamicPropertySource} (Testcontainers), que apuntan a una base local y no deben
     * bloquearse.
     */
    private static final class Personalizador implements ContextCustomizer {

        @Override
        public void customizeContext(ConfigurableApplicationContext contexto, MergedContextConfiguration configuracion) {
            contexto.addBeanFactoryPostProcessor(fabrica -> verificar(contexto.getEnvironment()));
        }

        private static void verificar(Environment entorno) {
            String propiedad = propiedadQueApuntaAProduccion(entorno);
            if (propiedad != null) {
                throw new IllegalStateException("""
                        Pruebas de integración bloqueadas: '%s' apunta al proyecto Supabase de PRODUCCIÓN.
                        El perfil -Pintegration escribe datos reales. Apuntá DB_URL, DB_USER, DB_PASSWORD y
                        SUPABASE_URL a otra base solo en esta terminal ($env:DB_URL = "...") y volvé a correr."""
                        .formatted(propiedad));
            }
        }

        // un único personalizador sin estado: iguales entre sí para no romper la caché de contextos
        @Override
        public boolean equals(Object otro) {
            return otro instanceof Personalizador;
        }

        @Override
        public int hashCode() {
            return Personalizador.class.hashCode();
        }
    }
}
