package com.grupo2_sem2_2026.medisync.config;

import java.lang.annotation.Documented;
import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

/**
 * Marca un método transaccional de servicio cuyas escrituras se auditan como del
 * <b>sistema</b> y no de un usuario: procesos sin sesión autenticada (registro
 * público, activación de cuenta por enlace, tareas programadas).
 *
 * <p>{@link UsuarioAuditoriaAspect} informa el nombre a PostgreSQL
 * ({@code app.actor_sistema}) y la auditoría guarda {@code tipo_actor = 'SISTEMA'}
 * con ese proceso. Un método marcado se audita siempre como sistema, aunque la
 * petición traiga un token: no se le atribuye a quien llamó a un endpoint público.</p>
 */
@Documented
@Retention(RetentionPolicy.RUNTIME)
@Target(ElementType.METHOD)
public @interface ActorSistema {

    /** Nombre del proceso, en mayúsculas con guiones bajos (máximo 100 caracteres). */
    String value();
}
