package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Especialidad;
import org.junit.jupiter.api.Test;
import org.springframework.test.annotation.DirtiesContext;
import org.junit.jupiter.api.condition.EnabledIfSystemProperty;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.data.domain.PageRequest;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionTemplate;

import java.util.UUID;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

// La auditoría (V5) rechaza escrituras sin actor. Este test escribe en transacciones propias
// (REQUIRES_NEW, hilos), así que cada conexión del pool del test arranca con el actor de sistema.
// Sin el aspecto de auditoría en el slice, nadie lo pisa; @DirtiesContext descarta el pool al final.
@DataJpaTest(properties = {
        "spring.jpa.hibernate.ddl-auto=validate",
        "spring.datasource.hikari.connection-init-sql=select set_config('app.actor_sistema', 'FIXTURE_TEST', false)"
})
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@EnabledIfSystemProperty(named = "medisync.integration", matches = "true")
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS) // libera el pool: Supabase limita las conexiones
class EspecialidadRepositoryIntegrationTest {

    @Autowired
    private EspecialidadRepository especialidadRepository;

    @Autowired
    private PlatformTransactionManager transactionManager;

    @Test
    void buscaEspecialidadesPorNombreYRequierePaseConPaginacion() {
        String clave = "cu35-" + UUID.randomUUID();
        guardarEspecialidad(clave + "-con-pase", true);
        guardarEspecialidad(clave + "-sin-pase", false);

        var todasLasEspecialidades = especialidadRepository.findAll(
                (root, query, cb) -> cb.and(),
                PageRequest.of(0, 100)
        );

        assertTrue(todasLasEspecialidades.getContent().stream()
                .anyMatch(especialidad -> especialidad.getNombre().equals(clave + "-con-pase")));
        assertTrue(todasLasEspecialidades.getContent().stream()
                .anyMatch(especialidad -> especialidad.getNombre().equals(clave + "-sin-pase")));
        var paginaConPase = especialidadRepository.findAll(
                (root, query, cb) -> cb.and(
                        cb.like(cb.lower(root.get("nombre")), "%" + clave.toLowerCase() + "%"),
                        cb.isTrue(root.get("requierePase"))
                ),
                PageRequest.of(0, 10)
        );
        var paginaSinPase = especialidadRepository.findAll(
                (root, query, cb) -> cb.and(
                        cb.like(cb.lower(root.get("nombre")), "%" + clave.toLowerCase() + "%"),
                        cb.isFalse(root.get("requierePase"))
                ),
                PageRequest.of(0, 10)
        );

        assertEquals(1, paginaConPase.getTotalElements());
        assertTrue(paginaConPase.getContent().getFirst().isRequierePase());
        assertEquals(1, paginaSinPase.getTotalElements());
        assertFalse(paginaSinPase.getContent().getFirst().isRequierePase());
    }

    @Test
    void bloqueoPesimistaSerializaCambiosConcurrentesDeConfiguracion()
            throws Exception {
        TransactionTemplate transaction = new TransactionTemplate(transactionManager);
        transaction.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
        Especialidad especialidad = new Especialidad();
        especialidad.setNombre("cu35-lock-" + UUID.randomUUID());
        especialidad.setRequierePase(false);
        Long especialidadId = transaction.execute(status ->
                especialidadRepository.saveAndFlush(especialidad).getId());
        assertNotNull(especialidadId);

        ExecutorService executor = Executors.newFixedThreadPool(2);
        CountDownLatch primeraTransaccionTieneBloqueo = new CountDownLatch(1);
        CountDownLatch liberarPrimeraTransaccion = new CountDownLatch(1);
        CountDownLatch segundaTransaccionIntentoBloqueo = new CountDownLatch(1);
        Future<?> actualizacion;
        Future<Boolean> lecturaReserva;
        try {
            actualizacion = executor.submit(() -> transaction.executeWithoutResult(status -> {
                Especialidad bloqueada = especialidadRepository.bloquearPorId(especialidadId)
                        .orElseThrow();
                primeraTransaccionTieneBloqueo.countDown();
                await(liberarPrimeraTransaccion);
                bloqueada.setRequierePase(true);
                especialidadRepository.flush();
            }));
            assertTrue(primeraTransaccionTieneBloqueo.await(5, TimeUnit.SECONDS));

            lecturaReserva = executor.submit(() -> transaction.execute(status -> {
                segundaTransaccionIntentoBloqueo.countDown();
                return especialidadRepository.bloquearPorId(especialidadId)
                        .orElseThrow()
                        .isRequierePase();
            }));
            assertTrue(segundaTransaccionIntentoBloqueo.await(5, TimeUnit.SECONDS));
            try {
                lecturaReserva.get(300, TimeUnit.MILLISECONDS);
                throw new AssertionError("La segunda transacción no esperó el bloqueo de la primera.");
            } catch (TimeoutException expected) {
                assertFalse(lecturaReserva.isDone());
            }

            liberarPrimeraTransaccion.countDown();
            actualizacion.get(5, TimeUnit.SECONDS);
            assertTrue(lecturaReserva.get(5, TimeUnit.SECONDS));
        } finally {
            liberarPrimeraTransaccion.countDown();
            executor.shutdownNow();
            executor.awaitTermination(5, TimeUnit.SECONDS);
            transaction.executeWithoutResult(status -> especialidadRepository.deleteById(especialidadId));
        }
    }

    private void guardarEspecialidad(String nombre, boolean requierePase) {
        Especialidad especialidad = new Especialidad();
        especialidad.setNombre(nombre);
        especialidad.setRequierePase(requierePase);
        especialidadRepository.saveAndFlush(especialidad);
    }

    private void await(CountDownLatch latch) {
        try {
            if (!latch.await(5, TimeUnit.SECONDS)) {
                throw new IllegalStateException("La prueba agotó la espera para liberar el bloqueo.");
            }
        } catch (InterruptedException exception) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException("La prueba fue interrumpida mientras retenía el bloqueo.", exception);
        }
    }
}
