package com.grupo2_sem2_2026.medisync.config;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import jakarta.persistence.EntityManager;
import org.aspectj.lang.ProceedingJoinPoint;
import org.aspectj.lang.annotation.Around;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.reflect.MethodSignature;
import org.springframework.aop.support.AopUtils;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.AnnotatedElementUtils;
import org.springframework.core.annotation.Order;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.lang.reflect.Method;

/**
 * Informa a PostgreSQL quién origina las escrituras de cada transacción, para que el trigger
 * {@code public.auditar_cambio()} (migración V5) lo registre sin tocar los repositorios.
 *
 * <p><b>Qué cubre.</b> Todo método público de {@code ..medisync.service..} con
 * {@code @Transactional} (en el método o en la clase) que no sea {@code readOnly}. Incluye los
 * procesadores CSV, que abren su propia transacción ({@code REQUIRES_NEW}): cada una recibe el
 * contexto al abrirse. Los métodos de solo lectura quedan fuera. Los repositorios no se
 * interceptan: sus escrituras se auditan porque ocurren dentro de la transacción de un servicio.
 * Una escritura hecha fuera de un método transaccional de servicio no tiene actor y el trigger
 * la rechaza.</p>
 *
 * <p><b>Self-invocation.</b> Una llamada {@code this.otro()} no pasa por el proxy, así que no
 * se intercepta, pero no hace falta: el método de entrada sí lo fue y {@code otro()} corre en su
 * misma transacción y conexión (por ejemplo {@code darBajaUsuario(sesion, id)} →
 * {@code darBajaUsuario(id)}). Solo quedaría sin cobertura un {@code @Transactional} llamado por
 * self-invocation desde código sin transacción, que de todos modos no abre transacción
 * (el proxy tampoco la crea) y sus escrituras el trigger las rechaza.</p>
 *
 * <p><b>Actor.</b> (1) Método con {@link ActorSistema}: sistema, con ese nombre. (2) Si no, el
 * principal {@link SesionDTO} del {@code SecurityContextHolder}: su {@code usuarioId} es el id de
 * {@code public.usuario} (no el UUID de Supabase ni el token) y se valida como entero positivo.
 * (3) Si no hay ninguno (sin autenticar, tarea programada, hilo {@code @Async}, que no hereda el
 * contexto de seguridad) no se establece nada y el trigger rechaza cualquier escritura: no se
 * inventa ni se hereda una atribución. El actor jamás viene de parámetros del request.</p>
 *
 * <p><b>Misma transacción y conexión.</b> {@code set_config(..., true)} se ejecuta con el
 * {@link EntityManager} compartido dentro de la transacción activa, que usa la misma conexión
 * JDBC que las escrituras de JPA; el valor es local a la transacción y desaparece al terminar
 * (commit o rollback), así que no pasa a otra petición que reutilice la conexión del pool. Si
 * no hay transacción activa o la consulta falla, se lanza la excepción y la operación no se
 * ejecuta (o se revierte); no se captura nada.</p>
 *
 * <p><b>Orden.</b> {@link #ORDEN} es posterior a {@link #ORDEN_TRANSACCION}, fijado en
 * {@link AuditoriaTransaccionConfig}: el aspecto corre dentro de la transacción ya abierta y
 * antes de que el método de servicio escriba.</p>
 *
 * <p>La variable {@code app.usuario_id} es contexto de aplicación, no una identidad autenticada
 * por PostgreSQL ni un sustituto de la autenticación o la autorización.</p>
 */
@Aspect
@Component
@Order(UsuarioAuditoriaAspect.ORDEN)
public class UsuarioAuditoriaAspect {

    /** Orden del interceptor de transacciones: más externo que el aspecto. */
    public static final int ORDEN_TRANSACCION = Ordered.LOWEST_PRECEDENCE - 100;
    /** Orden del aspecto: dentro de la transacción. */
    public static final int ORDEN = Ordered.LOWEST_PRECEDENCE - 50;

    /** Marca, en la transacción en curso, el actor ya informado a PostgreSQL. */
    private static final Object CLAVE_ACTOR = new Object();

    private static final String SQL_ESTABLECER_ACTOR =
            "select set_config('app.usuario_id', cast(:usuarioId as text), true),"
                    + " set_config('app.actor_sistema', cast(:proceso as text), true)";

    private final EntityManager entityManager;

    public UsuarioAuditoriaAspect(EntityManager entityManager) {
        this.entityManager = entityManager;
    }

    @Around("execution(public * com.grupo2_sem2_2026.medisync.service..*(..))"
            + " && (@annotation(org.springframework.transaction.annotation.Transactional)"
            + " || @within(org.springframework.transaction.annotation.Transactional))")
    public Object establecerActor(ProceedingJoinPoint joinPoint) throws Throwable {
        Method metodo = AopUtils.getMostSpecificMethod(
                ((MethodSignature) joinPoint.getSignature()).getMethod(), joinPoint.getTarget().getClass());
        if (esSoloLectura(metodo, joinPoint.getTarget().getClass())) {
            return joinPoint.proceed();
        }
        if (!TransactionSynchronizationManager.isActualTransactionActive()) {
            throw new IllegalStateException("La auditoría exige una transacción activa para "
                    + metodo.getDeclaringClass().getSimpleName() + "." + metodo.getName()
                    + ": el aspecto de auditoría debe ejecutarse después del interceptor de transacciones.");
        }

        Actor actor = resolverActor(metodo);
        if (actor == null) {
            return joinPoint.proceed();
        }
        Object informado = TransactionSynchronizationManager.getResource(CLAVE_ACTOR);
        if (informado == null) {
            establecerEnPostgres(actor);
            TransactionSynchronizationManager.bindResource(CLAVE_ACTOR, actor);
            TransactionSynchronizationManager.registerSynchronization(new LimpiezaActor(actor));
        } else if (!informado.equals(actor)) {
            throw new IllegalStateException("La transacción ya tiene como actor de auditoría a " + informado
                    + " y no puede cambiarlo a " + actor + ".");
        }
        return joinPoint.proceed();
    }

    private static boolean esSoloLectura(Method metodo, Class<?> clase) {
        Transactional transaccional = AnnotatedElementUtils.findMergedAnnotation(metodo, Transactional.class);
        if (transaccional == null) {
            transaccional = AnnotatedElementUtils.findMergedAnnotation(clase, Transactional.class);
        }
        return transaccional != null && transaccional.readOnly();
    }

    private static Actor resolverActor(Method metodo) {
        ActorSistema sistema = AnnotatedElementUtils.findMergedAnnotation(metodo, ActorSistema.class);
        if (sistema != null) {
            if (sistema.value().isBlank() || sistema.value().length() > 100) {
                throw new IllegalStateException("El nombre del proceso del sistema debe tener de 1 a 100 caracteres.");
            }
            return new Actor("", sistema.value().trim());
        }
        Authentication autenticacion = SecurityContextHolder.getContext().getAuthentication();
        if (autenticacion == null || !autenticacion.isAuthenticated()
                || !(autenticacion.getPrincipal() instanceof SesionDTO sesion)) {
            return null;
        }
        return new Actor(validarUsuarioId(sesion.usuarioId()), "");
    }

    private static String validarUsuarioId(String usuarioId) {
        long id;
        try {
            id = Long.parseLong(usuarioId);
        } catch (NumberFormatException exception) {
            throw new IllegalStateException("La sesión autenticada no tiene un usuarioId numérico.", exception);
        }
        if (id <= 0) {
            throw new IllegalStateException("La sesión autenticada tiene un usuarioId no positivo.");
        }
        return Long.toString(id);
    }

    private void establecerEnPostgres(Actor actor) {
        entityManager.createNativeQuery(SQL_ESTABLECER_ACTOR)
                .setParameter("usuarioId", actor.usuarioId())
                .setParameter("proceso", actor.proceso())
                .getSingleResult();
    }

    /** Uno de los dos campos viene vacío: usuario humano o proceso del sistema. */
    private record Actor(String usuarioId, String proceso) {
    }

    /**
     * Mantiene {@link #CLAVE_ACTOR} atada a su transacción: se retira al suspenderse (una
     * {@code REQUIRES_NEW} no hereda el actor de la exterior), se repone al reanudarse y se
     * libera al terminar.
     */
    private static final class LimpiezaActor implements TransactionSynchronization {

        private final Actor actor;

        private LimpiezaActor(Actor actor) {
            this.actor = actor;
        }

        @Override
        public void suspend() {
            TransactionSynchronizationManager.unbindResourceIfPossible(CLAVE_ACTOR);
        }

        @Override
        public void resume() {
            TransactionSynchronizationManager.bindResource(CLAVE_ACTOR, actor);
        }

        @Override
        public void afterCompletion(int status) {
            TransactionSynchronizationManager.unbindResourceIfPossible(CLAVE_ACTOR);
        }
    }
}
