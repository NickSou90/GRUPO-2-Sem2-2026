package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.dto.AccesoHistoriaClinicaDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroAccesosHistoriaClinica;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.RecursoHistoriaClinica;
import com.grupo2_sem2_2026.medisync.service.RegistroAccesosHistoriaClinicaService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.context.annotation.Import;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.PageRequest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;

import java.time.LocalDate;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * Registro de accesos a la historia clínica (V19) contra un PostgreSQL real y descartable: la
 * migración, el mapeo de la entidad (Hibernate la valida), los filtros y los nombres resueltos.
 * Si no hay Docker, la clase se omite.
 */
@DataJpaTest(properties = "spring.jpa.hibernate.ddl-auto=validate")
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@Testcontainers(disabledWithoutDocker = true)
@Import(RegistroAccesosHistoriaClinicaService.class)
class AccesoHistoriaClinicaIntegrationTest {

    @Container
    static final PostgreSQLContainer POSTGRES = new PostgreSQLContainer("postgres:17-alpine")
            .withInitScript("db/supabase-stub.sql");

    @DynamicPropertySource
    static void datasource(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", POSTGRES::getJdbcUrl);
        registry.add("spring.datasource.username", POSTGRES::getUsername);
        registry.add("spring.datasource.password", POSTGRES::getPassword);
    }

    @Autowired
    private RegistroAccesosHistoriaClinicaService registro;
    @Autowired
    private JdbcTemplate jdbc;

    private long medico;
    private long paciente;
    private SesionDTO sesionMedico;
    private SesionDTO sesionPaciente;

    @BeforeEach
    void prepararDatos() {
        // las altas de usuario pasan por el trigger de auditoría (V5): necesitan actor
        jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
        medico = nuevoUsuario("39800001", "Marta", "Suárez", "MEDICO");
        jdbc.update("insert into medico (id) values (?)", medico);
        paciente = nuevoUsuario("39800002", "Ana", "Pérez", "PACIENTE");
        jdbc.update("insert into paciente (id, registrado) values (?, true)", paciente);
        sesionMedico = new SesionDTO("jwt", null, String.valueOf(medico), "m@test.local", "Marta Suárez", Perfil.MEDICO);
        sesionPaciente = new SesionDTO("jwt", null, String.valueOf(paciente), "p@test.local", "Ana Pérez", Perfil.PACIENTE);
    }

    @Test
    void unaLecturaDelMedicoSeGuardaYSeListaConLosNombresResueltos() {
        registro.registrar(sesionMedico, RecursoHistoriaClinica.HISTORIA, paciente, null, true);

        List<AccesoHistoriaClinicaDTO> accesos = registro.listar(
                new FiltroAccesosHistoriaClinica(paciente, null, null, null, null), PageRequest.of(0, 20)).getContent();

        assertEquals(1, accesos.size());
        AccesoHistoriaClinicaDTO acceso = accesos.get(0);
        assertEquals(medico, acceso.usuarioId());
        assertEquals("Marta Suárez", acceso.usuarioNombre());
        assertEquals(Perfil.MEDICO, acceso.perfil());
        assertEquals("Ana Pérez", acceso.pacienteNombre());
        assertEquals("39800002", acceso.pacienteCi());
        assertEquals(RecursoHistoriaClinica.HISTORIA, acceso.recurso());
        assertTrue(acceso.permitido());
    }

    @Test
    void lasLecturasDelPropioPacienteNoSeRegistran() {
        registro.registrar(sesionPaciente, RecursoHistoriaClinica.CONSULTA, null, 5L, true);

        assertEquals(0, contarAccesos());
    }

    @Test
    void unaConsultaInexistenteSeRegistraSinPaciente() {
        registro.registrar(sesionMedico, RecursoHistoriaClinica.CONSULTA, null, 999_999L, false);

        AccesoHistoriaClinicaDTO acceso = registro.listar(null, PageRequest.of(0, 20)).getContent().get(0);
        assertNull(acceso.pacienteId());
        assertEquals(999_999L, acceso.consultaId());
        assertFalse(acceso.permitido());
    }

    @Test
    void elPacienteSoloVeLosAccesosConcedidosASuHistoria() {
        registro.registrar(sesionMedico, RecursoHistoriaClinica.HISTORIA, paciente, null, true);
        registro.registrar(sesionMedico, RecursoHistoriaClinica.ANTECEDENTES, paciente, null, false);

        List<AccesoHistoriaClinicaDTO> accesos =
                registro.listarDelPaciente(sesionPaciente, PageRequest.of(0, 20)).getContent();

        assertEquals(1, accesos.size());
        assertEquals(RecursoHistoriaClinica.HISTORIA, accesos.get(0).recurso());
    }

    @Test
    void elAdministradorFiltraPorLaCedulaDelPaciente() {
        registro.registrar(sesionMedico, RecursoHistoriaClinica.HISTORIA, paciente, null, true);
        long otro = nuevoUsuario("39800003", "Luis", "Gómez", "PACIENTE");
        jdbc.update("insert into paciente (id, registrado) values (?, true)", otro);
        registro.registrar(sesionMedico, RecursoHistoriaClinica.HISTORIA, otro, null, true);

        List<AccesoHistoriaClinicaDTO> accesos = registro.listar(
                null, " 39800002 ", PageRequest.of(0, 20)).getContent();

        assertEquals(1, accesos.size());
        assertEquals("Ana Pérez", accesos.get(0).pacienteNombre());
        // cédula fuera del padrón, o que no coincide con el id pedido: nada
        assertEquals(0, registro.listar(null, "1234567", PageRequest.of(0, 20)).getTotalElements());
        assertEquals(0, registro.listar(new FiltroAccesosHistoriaClinica(otro, null, null, null, null),
                "39800002", PageRequest.of(0, 20)).getTotalElements());
        assertThrows(DatosInvalidosException.class,
                () -> registro.listar(null, "12a", PageRequest.of(0, 20)));
    }

    @Test
    void losFiltrosDeFechaUsanElDiaDeUruguay() {
        // 23:30 del 1/12 en Uruguay = 02:30 del 2/12 en UTC
        jdbc.update("insert into acceso_historia_clinica (fecha, id_usuario, perfil, id_paciente, recurso, permitido) "
                + "values ('2026-12-01 23:30:00-03', ?, 'MEDICO', ?, 'HISTORIA', true)", medico, paciente);

        assertEquals(1, registro.listar(new FiltroAccesosHistoriaClinica(null, null, null,
                LocalDate.of(2026, 12, 1), LocalDate.of(2026, 12, 1)), PageRequest.of(0, 20)).getTotalElements());
        assertEquals(0, registro.listar(new FiltroAccesosHistoriaClinica(null, null, null,
                LocalDate.of(2026, 12, 2), null), PageRequest.of(0, 20)).getTotalElements());
    }

    @Test
    void elDetalleDeConsultaExigeLaConsulta() {
        assertThrows(DataIntegrityViolationException.class, () -> jdbc.update(
                "insert into acceso_historia_clinica (id_usuario, perfil, id_paciente, recurso, permitido) "
                        + "values (?, 'MEDICO', ?, 'CONSULTA', true)", medico, paciente));
    }

    @Test
    void laHistoriaYLosAntecedentesExigenElPaciente() {
        assertThrows(DataIntegrityViolationException.class, () -> jdbc.update(
                "insert into acceso_historia_clinica (id_usuario, perfil, recurso, permitido) "
                        + "values (?, 'MEDICO', 'HISTORIA', true)", medico));
    }

    private long contarAccesos() {
        return jdbc.queryForObject("select count(*) from acceso_historia_clinica", Long.class);
    }

    private long nuevoUsuario(String ci, String nombre, String apellido, String tipo) {
        return jdbc.queryForObject("insert into usuario (ci, nombre, apellido, email, tipo) "
                + "values (?, ?, ?, ?, ?) returning id", Long.class, ci, nombre, apellido, ci + "@test.local", tipo);
    }
}
