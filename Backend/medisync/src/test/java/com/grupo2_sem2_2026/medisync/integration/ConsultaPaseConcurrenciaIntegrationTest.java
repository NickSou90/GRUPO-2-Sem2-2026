package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.OtorgarPaseRequest;
import com.grupo2_sem2_2026.medisync.dto.RegistrarConsultaRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.ConsultaYaRealizadaException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.HistoriaClinicaService;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
import org.junit.jupiter.api.Test;
import org.springframework.test.annotation.DirtiesContext;
import org.junit.jupiter.api.condition.EnabledIfSystemProperty;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.Callable;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.function.Supplier;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertInstanceOf;

/**
 * Concurrencia de CU 5.1 y CU 5.2 contra PostgreSQL real (opt-in:
 * {@code -Dmedisync.integration=true}). Necesita el médico y el paciente demo del
 * seed. Las filas se confirman (los hilos usan transacciones propias) y se borran al final.
 */
// sin clave de Resend: aunque el .env la tenga, los tests nunca mandan correos reales
@SpringBootTest(properties = "RESEND_API_KEY=")
@EnabledIfSystemProperty(named = "medisync.integration", matches = "true")
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS) // libera el pool: Supabase limita las conexiones
class ConsultaPaseConcurrenciaIntegrationTest {

    private static final LocalDate FECHA = LocalDate.now(ZoneId.of("America/Montevideo")); // la consulta es del mismo día

    @Autowired
    private HistoriaClinicaService historiaClinicaService;
    @Autowired
    private ReservaService reservaService;
    @Autowired
    private JdbcTemplate jdbc;
    @Autowired
    private PlatformTransactionManager transactionManager;

    @Test
    void dosRegistrosSimultaneosCreanUnaSolaConsultaYDosPasesUnoSolo() throws Exception {
        long medicoId = jdbc.queryForObject(
                "select id from public.usuario where lower(email) = 'medico.demo@medisync.uy'", Long.class);
        long pacienteId = jdbc.queryForObject(
                "select id from public.usuario where ci = '10000004' and tipo = 'PACIENTE'", Long.class);
        long turnoId = jdbc.queryForObject(
                "select min(id) from public.turno_semanal where id_medico = ?", Long.class, medicoId);
        long especialidadParaPase = jdbc.queryForObject(
                "select id from public.especialidad where nombre = 'Medicina General'", Long.class);
        SesionDTO sesion = new SesionDTO("t", null, String.valueOf(medicoId), null, null, Perfil.MEDICO);

        Long reservaId = comoSistema(() -> jdbc.queryForObject("""
                insert into public.reserva_orden (fecha, hora, numero, estado, id_paciente, id_turno, id_funcionario)
                select ?, t.hora_inicio,
                       coalesce((select max(r.numero) from public.reserva_orden r
                                 where r.id_turno = t.id and r.fecha = ?), 0) + 1,
                       'EMITIDO', ?, t.id, t.id_funcionario
                from public.turno_semanal t where t.id = ?
                returning id""", Long.class, FECHA, FECHA, pacienteId, turnoId));
        try {
            RegistrarConsultaRequest consulta = new RegistrarConsultaRequest(
                    "10000004", reservaId, "Concurrencia", "d", "t", "i", null);
            List<Object> resultadoConsultas = enParalelo(
                    () -> AutenticacionDePrueba.como(sesion, () -> historiaClinicaService.registrarConsulta(sesion, consulta)),
                    () -> AutenticacionDePrueba.como(sesion, () -> historiaClinicaService.registrarConsulta(sesion, consulta)));
            long exitos = resultadoConsultas.stream().filter(r -> !(r instanceof Throwable)).count();
            assertEquals(1, exitos, "solo un registro debe ganar: " + resultadoConsultas);
            resultadoConsultas.stream().filter(r -> r instanceof Throwable)
                    .forEach(r -> assertInstanceOf(ConsultaYaRealizadaException.class, r));
            assertEquals(1, contar("select count(*) from public.consulta where id_reserva = ?", reservaId));

            OtorgarPaseRequest pase = new OtorgarPaseRequest("10000004", especialidadParaPase, 2);
            List<Object> resultadoPases = enParalelo(
                    () -> AutenticacionDePrueba.como(sesion, () -> reservaService.otorgarPase(sesion, pase)),
                    () -> AutenticacionDePrueba.como(sesion, () -> reservaService.otorgarPase(sesion, pase)));
            resultadoPases.forEach(r -> assertEquals(false, r instanceof Throwable, "falló un pase: " + r));
            assertEquals(1, contar("select count(*) from public.pase where id_paciente = ? and id_especialidad = ?",
                    pacienteId, especialidadParaPase));
        } finally {
            comoSistema(() -> {
                jdbc.update("delete from public.notificacion where id_consulta in "
                        + "(select id from public.consulta where id_reserva = ?)", reservaId);
                jdbc.update("delete from public.pase where id_consulta in "
                        + "(select id from public.consulta where id_reserva = ?)", reservaId);
                jdbc.update("delete from public.consulta where id_reserva = ?", reservaId);
                return jdbc.update("delete from public.reserva_orden where id = ?", reservaId);
            });
        }
    }

    /**
     * Ejecuta la preparación o la limpieza en una transacción propia con actor de sistema:
     * la auditoría (V5) rechaza escrituras sin actor, y el JDBC suelto hace autocommit.
     */
    private <T> T comoSistema(Supplier<T> escrituras) {
        return new TransactionTemplate(transactionManager).execute(status -> {
            jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
            return escrituras.get();
        });
    }

    /** Lanza las tareas a la vez y devuelve, por tarea, su resultado o la excepción de negocio. */
    private static List<Object> enParalelo(Callable<?>... tareas) throws Exception {
        ExecutorService pool = Executors.newFixedThreadPool(tareas.length);
        CountDownLatch salida = new CountDownLatch(1);
        try {
            List<Future<Object>> futuros = new ArrayList<>();
            for (Callable<?> tarea : tareas) {
                futuros.add(pool.submit(() -> {
                    salida.await();
                    try {
                        return tarea.call();
                    } catch (RuntimeException e) {
                        return e;
                    }
                }));
            }
            salida.countDown();
            List<Object> resultados = new ArrayList<>();
            for (Future<Object> futuro : futuros) {
                try {
                    resultados.add(futuro.get());
                } catch (ExecutionException e) {
                    resultados.add(e.getCause());
                }
            }
            return resultados;
        } finally {
            pool.shutdown();
        }
    }

    private long contar(String sql, Object... args) {
        return jdbc.queryForObject(sql, Long.class, args);
    }
}
