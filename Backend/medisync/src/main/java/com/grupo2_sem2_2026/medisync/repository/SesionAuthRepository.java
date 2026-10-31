package com.grupo2_sem2_2026.medisync.repository;

import java.util.UUID;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

/**
 * Lectura de las sesiones de Supabase Auth (tabla {@code auth.sessions}, en la
 * misma base Postgres del proyecto) para el RF-02: cuando el usuario cierra
 * sesión, Supabase borra la fila y el access token deja de autenticar aunque
 * su firma siga siendo válida hasta el {@code exp}.
 *
 * <p>Es solo lectura sobre un esquema que administra Supabase: no hay entidad
 * JPA ni migración Flyway para esta tabla.</p>
 */
@Repository
public class SesionAuthRepository {

    private final JdbcTemplate jdbcTemplate;

    public SesionAuthRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    /** Indica si la sesión de Supabase (claim {@code session_id} del JWT) sigue activa. */
    public boolean existe(UUID sessionId) {
        Boolean existe = jdbcTemplate.queryForObject(
                "select exists(select 1 from auth.sessions where id = ?)",
                Boolean.class,
                sessionId
        );
        return Boolean.TRUE.equals(existe);
    }
}
