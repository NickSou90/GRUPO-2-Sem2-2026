package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.ConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.OtorgarPaseRequest;
import com.grupo2_sem2_2026.medisync.dto.PaseDTO;
import com.grupo2_sem2_2026.medisync.dto.RegistrarConsultaRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaYaRealizadaException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoPermitidaException;
import com.grupo2_sem2_2026.medisync.exception.VigenciaPaseInvalidaException;
import com.grupo2_sem2_2026.medisync.model.EstadoPase;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.HistoriaClinicaService;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
import org.junit.jupiter.api.Test;
import org.springframework.test.annotation.DirtiesContext;
import org.junit.jupiter.api.condition.EnabledIfSystemProperty;
import jakarta.persistence.EntityManager;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * CU 5.1 y CU 5.2 contra PostgreSQL real (opt-in: {@code -Dmedisync.integration=true}).
 * Descubre sus datos en la base (un turno con médico, un paciente activo, un
 * funcionario) y corre todo en una transacción que se revierte: no deja filas.
 */
// sin clave de Resend: aunque el .env la tenga, los tests nunca mandan correos reales
@SpringBootTest(properties = "RESEND_API_KEY=")
@EnabledIfSystemProperty(named = "medisync.integration", matches = "true")
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS) // libera el pool: Supabase limita las conexiones
class ConsultaPaseIntegrationTest {

    private static final LocalDate HOY = LocalDate.now(ZoneId.of("America/Montevideo"));

    @Autowired
    private HistoriaClinicaService historiaClinicaService;
    @Autowired
    private ReservaService reservaService;
    @Autowired
    private JdbcTemplate jdbc;
    @Autowired
    private EntityManager entityManager;
    @Autowired
    private PlatformTransactionManager transactionManager;

    @Test
    void registrarConsultaYOtorgarPaseDeExtremoAExtremo() {
        new TransactionTemplate(transactionManager).executeWithoutResult(status -> {
            escenario();
            status.setRollbackOnly();
        });
    }

    private void escenario() {
        // la auditoría (V5) rechaza escrituras sin actor: los datos de prueba son del sistema.
        // Es local a la transacción; las llamadas a los services fijan su propio actor.
        jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
        Map<String, Object> turno = jdbc.queryForMap(
                "select id, id_medico, id_especialidad from public.turno_semanal order by id limit 1");
        long turnoId = (Long) turno.get("id");
        long medicoId = (Long) turno.get("id_medico");
        long especialidadDelTurno = (Long) turno.get("id_especialidad");
        Map<String, Object> paciente = jdbc.queryForMap("""
                select p.id, u.ci from public.paciente p join public.usuario u on u.id = p.id
                where u.activo order by p.id limit 1""");
        long pacienteId = (Long) paciente.get("id");
        String ci = (String) paciente.get("ci");
        long funcionarioId = jdbc.queryForObject("select min(id) from public.funcionario", Long.class);
        // Especialidad descartable (se revierte): el test no depende de pases que ya existan en la base.
        long otraEspecialidad = jdbc.queryForObject(
                "insert into public.especialidad (nombre, descripcion, requiere_pase) values (?, 'test', true) returning id",
                Long.class, "Test-Pase-" + System.nanoTime());
        // El médico de la sesión debe tener cuenta activa para pasar el control de acceso.
        jdbc.update("update public.usuario set activo = true where id = ?", medicoId);

        SesionDTO medico = new SesionDTO("t", null, String.valueOf(medicoId), null, null, Perfil.MEDICO);
        // la consulta se registra el mismo día de la reserva
        long reservaId = insertarReserva(turnoId, pacienteId, "RESERVADO", null, HOY);
        RegistrarConsultaRequest request = new RegistrarConsultaRequest(
                ci, reservaId, "Dolor de cabeza", "Migraña", "Reposo", "Control en 15 días", null);

        // Reserva todavía no emitida -> rechazada.
        assertThrows(ReservaNoPermitidaException.class, () -> historiaClinicaService.registrarConsulta(medico, request));
        jdbc.update("update public.reserva_orden set estado = 'EMITIDO', id_funcionario = ? where id = ?",
                funcionarioId, reservaId);
        entityManager.clear(); // el update por JDBC no refresca entidades ya cargadas en la sesión

        // Sin consulta todavía no hay a qué anclar un pase.
        OtorgarPaseRequest pedidoPase = new OtorgarPaseRequest(ci, otraEspecialidad, 1);
        assertThrows(ConsultaInexistenteException.class, () -> reservaService.otorgarPase(medico, pedidoPase));

        // CU 5.1: camino feliz.
        ConsultaDTO consulta = historiaClinicaService.registrarConsulta(medico, request);
        assertEquals(pacienteId, consulta.pacienteId());
        assertEquals(medicoId, consulta.medicoId());
        assertEquals(especialidadDelTurno, consulta.especialidadId());
        assertEquals(1, contar("select count(*) from public.consulta where id = ? and id_reserva = ?",
                consulta.id(), reservaId));
        assertEquals(1, contar("select count(*) from public.notificacion where id_consulta = ? and id_paciente = ?",
                consulta.id(), pacienteId));
        assertThrows(ConsultaYaRealizadaException.class, () -> historiaClinicaService.registrarConsulta(medico, request));
        assertThrows(PacienteInexistenteException.class, () -> historiaClinicaService.registrarConsulta(medico,
                new RegistrarConsultaRequest("0000000", reservaId, "m", "d", "t", "i", null)));
        SesionDTO otroMedico = new SesionDTO("t", null, String.valueOf(pacienteId), null, null, Perfil.MEDICO);
        assertThrows(AccesoNoAutorizadoException.class, () -> historiaClinicaService.registrarConsulta(otroMedico, request));

        // CU 5.2: camino feliz, renovación y reglas.
        PaseDTO pase = reservaService.otorgarPase(medico, pedidoPase);
        assertEquals(EstadoPase.HABILITADO, pase.estado());
        assertEquals(1, contar("select count(*) from public.pase where id = ? and id_consulta = ?",
                pase.id(), consulta.id()));
        assertEquals(2, contar("select count(*) from public.notificacion where id_paciente = ? and id_consulta = ?",
                pacienteId, consulta.id()));
        PaseDTO renovado = reservaService.otorgarPase(medico,
                new OtorgarPaseRequest(ci, otraEspecialidad, 3));
        assertEquals(pase.id(), renovado.id());
        assertEquals(HOY.plusMonths(3), renovado.fechaVencimiento());
        assertEquals(1, contar("select count(*) from public.pase where id_paciente = ? and id_especialidad = ?",
                pacienteId, otraEspecialidad));
        assertThrows(VigenciaPaseInvalidaException.class, () -> reservaService.otorgarPase(medico,
                new OtorgarPaseRequest(ci, otraEspecialidad, 13)));
        assertTrue(contar("select count(*) from public.pase where id_paciente = ?", pacienteId) >= 1);
    }

    private long insertarReserva(long turnoId, long pacienteId, String estado, Long funcionarioId, LocalDate fecha) {
        return jdbc.queryForObject("""
                insert into public.reserva_orden (fecha, hora, numero, estado, id_paciente, id_turno, id_funcionario)
                select ?, t.hora_inicio,
                       coalesce((select max(r.numero) from public.reserva_orden r
                                 where r.id_turno = t.id and r.fecha = ?), 0) + 1,
                       ?, ?, t.id, ?
                from public.turno_semanal t where t.id = ?
                returning id""", Long.class, fecha, fecha, estado, pacienteId, funcionarioId, turnoId);
    }

    private long contar(String sql, Object... args) {
        return jdbc.queryForObject(sql, Long.class, args);
    }
}
