package com.grupo2_sem2_2026.medisync.config;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;
import org.springframework.mock.env.MockEnvironment;

class GuardaBaseProduccionTest {

    private static final String PRODUCCION = GuardaBaseProduccion.PROYECTOS_PRODUCCION.getFirst();

    @Test
    void detectaElProyectoDeProduccionEnUsuarioUrlOSupabase() {
        assertEquals("spring.datasource.username", GuardaBaseProduccion.propiedadQueApuntaAProduccion(
                new MockEnvironment()
                        .withProperty("spring.datasource.url", "jdbc:postgresql://aws-2-us-east-1.pooler.supabase.com:5432/postgres")
                        .withProperty("spring.datasource.username", "postgres." + PRODUCCION)));
        assertEquals("SUPABASE_URL", GuardaBaseProduccion.propiedadQueApuntaAProduccion(
                new MockEnvironment().withProperty("SUPABASE_URL", "https://" + PRODUCCION.toUpperCase() + ".supabase.co")));
    }

    @Test
    void dejaPasarOtrasBasesYPropiedadesSinDefinir() {
        assertNull(GuardaBaseProduccion.propiedadQueApuntaAProduccion(new MockEnvironment()
                .withProperty("spring.datasource.url", "jdbc:postgresql://localhost:32768/postgres")
                .withProperty("spring.datasource.username", "postgres.otroproyecto")
                .withProperty("SUPABASE_URL", "")));
        // placeholder sin .env: no apunta a ningún lado y no debe romper la verificación
        assertNull(GuardaBaseProduccion.propiedadQueApuntaAProduccion(
                new MockEnvironment().withProperty("spring.datasource.url", "${DB_URL}")));
    }

    @Test
    void comparaSinDistinguirMayusculas() {
        assertTrue(GuardaBaseProduccion.nombraProyectoDeProduccion("POSTGRES." + PRODUCCION.toUpperCase()));
        assertFalse(GuardaBaseProduccion.nombraProyectoDeProduccion("postgres.otroproyecto"));
    }
}
