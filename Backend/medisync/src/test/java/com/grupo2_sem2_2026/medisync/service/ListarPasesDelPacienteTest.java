package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.PasePacienteDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoPase;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Pase;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.access.AccessDeniedException;

import java.time.Clock;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** GET /api/pases — ReservaService.listarPasesDelPaciente (el paciente ve sus pases). */
@ExtendWith(MockitoExtension.class)
class ListarPasesDelPacienteTest {

    private static final ZoneId MONTEVIDEO = ZoneId.of("America/Montevideo");
    private static final LocalDate HOY = LocalDate.of(2026, 11, 18);

    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private PaseRepository paseRepository;

    @InjectMocks
    private ReservaService service;

    private Especialidad cardiologia;

    @BeforeEach
    void preparar() {
        service.setReloj(Clock.fixed(HOY.atStartOfDay(MONTEVIDEO).toInstant(), MONTEVIDEO));
        cardiologia = new Especialidad();
        cardiologia.setId(3L);
        cardiologia.setNombre("Cardiología");
        cardiologia.setRequierePase(true);
    }

    @Test
    void devuelveLosPasesConVigenciaCalculadaYElMedicoQueLosOtorgo() {
        pacienteActivo();
        Pase vigente = pase(1L, EstadoPase.HABILITADO, HOY.plusDays(30), "Ana", "Pérez");
        Pase venceHoy = pase(2L, EstadoPase.HABILITADO, HOY, "Ana", "Pérez");
        Pase vencido = pase(3L, EstadoPase.HABILITADO, HOY.minusDays(1), "Ana", "Pérez");
        when(paseRepository.buscarDelPaciente(42L)).thenReturn(List.of(vencido, vigente, venceHoy));

        List<PasePacienteDTO> pases = service.listarPasesDelPaciente(sesion(Perfil.PACIENTE));

        // vigentes primero, el que vence antes primero; el vencido al final
        assertEquals(List.of(2L, 1L, 3L), pases.stream().map(PasePacienteDTO::id).toList());
        assertTrue(pases.get(0).vigente(), "un pase que vence hoy todavía sirve hoy");
        assertTrue(pases.get(1).vigente());
        assertFalse(pases.get(2).vigente(), "HABILITADO con fecha pasada es un pase vencido");
        assertEquals("Ana Pérez", pases.get(1).medico());
        assertEquals("Cardiología", pases.get(1).especialidad().nombre());
        assertEquals(HOY.plusDays(30), pases.get(1).fechaVencimiento());
    }

    @Test
    void ordenaVigentesEnUsoVencidosYConsumidos() {
        pacienteActivo();
        Pase consumido = pase(10L, EstadoPase.CONSUMIDO, HOY.plusDays(50), "Ana", "Pérez");
        Pase vencido = pase(11L, EstadoPase.HABILITADO, HOY.minusDays(3), "Ana", "Pérez");
        Pase enUso = pase(12L, EstadoPase.EN_USO, HOY.plusDays(20), "Ana", "Pérez");
        Pase vigente = pase(13L, EstadoPase.HABILITADO, HOY.plusDays(90), "Ana", "Pérez");
        when(paseRepository.buscarDelPaciente(42L)).thenReturn(List.of(consumido, vencido, enUso, vigente));

        List<PasePacienteDTO> pases = service.listarPasesDelPaciente(sesion(Perfil.PACIENTE));

        assertEquals(List.of(13L, 12L, 11L, 10L), pases.stream().map(PasePacienteDTO::id).toList());
        // en uso y consumido no sirven para una reserva nueva aunque la fecha no haya pasado
        assertFalse(pases.get(1).vigente());
        assertFalse(pases.get(3).vigente());
    }

    @Test
    void sinMedicoResolubleElCampoQuedaNulo() {
        pacienteActivo();
        Pase sinConsulta = pase(20L, EstadoPase.HABILITADO, HOY.plusDays(5), null, null);
        sinConsulta.setConsulta(null);
        when(paseRepository.buscarDelPaciente(42L)).thenReturn(List.of(sinConsulta));

        assertNull(service.listarPasesDelPaciente(sesion(Perfil.PACIENTE)).get(0).medico());
    }

    @Test
    void sinPasesDevuelveListaVacia() {
        pacienteActivo();
        when(paseRepository.buscarDelPaciente(42L)).thenReturn(List.of());

        assertTrue(service.listarPasesDelPaciente(sesion(Perfil.PACIENTE)).isEmpty());
    }

    @Test
    void otroPerfilNoPuedeListarPases() {
        assertThrows(AccessDeniedException.class,
                () -> service.listarPasesDelPaciente(sesion(Perfil.MEDICO)));
        verifyNoInteractions(paseRepository);
    }

    private void pacienteActivo() {
        Paciente paciente = new Paciente();
        paciente.setId(42L);
        paciente.setActivo(true);
        paciente.setRegistrado(true);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));
    }

    private Pase pase(Long id, EstadoPase estado, LocalDate vence, String nombreMedico, String apellidoMedico) {
        Medico medico = new Medico();
        medico.setNombre(nombreMedico);
        medico.setApellido(apellidoMedico);
        TurnoSemanal turno = new TurnoSemanal();
        turno.setMedico(medico);
        ReservaOrden reserva = new ReservaOrden();
        reserva.setTurno(turno);
        Consulta consulta = new Consulta();
        consulta.setReserva(reserva);

        Pase pase = new Pase();
        pase.setId(id);
        pase.setEstado(estado);
        pase.setFechaValidez(vence);
        pase.setEspecialidad(cardiologia);
        pase.setConsulta(consulta);
        return pase;
    }

    private static SesionDTO sesion(Perfil perfil) {
        return new SesionDTO("jwt", null, "42", "p@institucion.uy", "Paciente", perfil);
    }
}
