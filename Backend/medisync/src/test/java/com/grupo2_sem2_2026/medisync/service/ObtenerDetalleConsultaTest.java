package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ConsultaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.access.AccessDeniedException;

import java.time.LocalDate;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** RF-13 — Detalle de una consulta de la historia clínica del paciente. */
@ExtendWith(MockitoExtension.class)
class ObtenerDetalleConsultaTest {

    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private ReservaRepository reservaRepository;
    @Mock
    private ConsultaRepository consultaRepository;
    @Mock
    private NotificacionService notificacionService;

    @InjectMocks
    private HistoriaClinicaService historiaClinicaService;

    @Test
    void devuelveElDetalleClinicoCompletoConMedicoYEspecialidad() {
        prepararPaciente();
        when(consultaRepository.buscarDetalleDelPaciente(5L, 42L)).thenReturn(Optional.of(consulta()));

        ConsultaDetalleDTO detalle = historiaClinicaService.obtenerDetalleConsulta(sesionPaciente(42L), 5L);

        assertEquals(5L, detalle.id());
        assertEquals(73L, detalle.reservaId());
        assertEquals(LocalDate.of(2026, 11, 4), detalle.fecha());
        assertEquals(9L, detalle.medico().id());
        assertEquals("Marta", detalle.medico().nombre());
        assertEquals("Suárez", detalle.medico().apellido());
        assertEquals(2L, detalle.especialidad().id());
        assertEquals("Cardiología", detalle.especialidad().nombre());
        assertEquals("Palpitaciones", detalle.motivoConsulta());
        assertEquals("Hipertensión leve", detalle.diagnostico());
        assertEquals("Enalapril 10 mg", detalle.tratamientoIndicado());
        assertEquals("Control de presión semanal", detalle.instruccionesSeguimiento());
        assertEquals("Antecedente familiar", detalle.otrosDatos());
    }

    @Test
    void otrosDatosOpcionalViajaComoNulo() {
        prepararPaciente();
        Consulta consulta = consulta();
        consulta.setOtrosDatos(null);
        when(consultaRepository.buscarDetalleDelPaciente(5L, 42L)).thenReturn(Optional.of(consulta));

        assertNull(historiaClinicaService.obtenerDetalleConsulta(sesionPaciente(42L), 5L).otrosDatos());
    }

    @Test
    void laBusquedaSeHaceSiempreConElPacienteDeLaSesion() {
        // una consulta ajena o inexistente no aparece: el repositorio no la devuelve
        prepararPaciente();
        when(consultaRepository.buscarDetalleDelPaciente(5L, 42L)).thenReturn(Optional.empty());

        assertThrows(ConsultaInexistenteException.class,
                () -> historiaClinicaService.obtenerDetalleConsulta(sesionPaciente(42L), 5L));
    }

    @Test
    void rechazaIdentificadorNulo() {
        prepararPaciente();

        assertThrows(DatosInvalidosException.class,
                () -> historiaClinicaService.obtenerDetalleConsulta(sesionPaciente(42L), null));
        verifyNoInteractions(consultaRepository);
    }

    @Test
    void rechazaSesionNulaDeOtroPerfilOUsuarioNoPaciente() {
        assertThrows(AccessDeniedException.class, () -> historiaClinicaService.obtenerDetalleConsulta(null, 5L));
        assertThrows(AccessDeniedException.class, () -> historiaClinicaService.obtenerDetalleConsulta(
                new SesionDTO("t", null, "1", "f@x.uy", "F", Perfil.FUNCIONARIO), 5L));
        when(usuarioRepository.findById(5L)).thenReturn(Optional.of(new Funcionario()));
        assertThrows(AccesoNoAutorizadoException.class,
                () -> historiaClinicaService.obtenerDetalleConsulta(sesionPaciente(5L), 5L));

        verifyNoInteractions(consultaRepository);
    }

    private void prepararPaciente() {
        Paciente paciente = new Paciente();
        paciente.setId(42L);
        paciente.setRegistrado(true);
        paciente.setActivo(true);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));
    }

    private SesionDTO sesionPaciente(Long id) {
        return new SesionDTO("token", null, id.toString(), "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    }

    private Consulta consulta() {
        Medico medico = new Medico();
        medico.setId(9L);
        medico.setNombre("Marta");
        medico.setApellido("Suárez");
        Especialidad especialidad = new Especialidad();
        especialidad.setId(2L);
        especialidad.setNombre("Cardiología");
        TurnoSemanal turno = new TurnoSemanal();
        turno.setMedico(medico);
        turno.setEspecialidad(especialidad);
        ReservaOrden reserva = new ReservaOrden();
        reserva.setId(73L);
        reserva.setFecha(LocalDate.of(2026, 11, 4));
        reserva.setTurno(turno);
        Consulta consulta = new Consulta();
        consulta.setId(5L);
        consulta.setReserva(reserva);
        consulta.setMotivo("Palpitaciones");
        consulta.setDiagnostico("Hipertensión leve");
        consulta.setTratamiento("Enalapril 10 mg");
        consulta.setInstruccionesSeguimiento("Control de presión semanal");
        consulta.setOtrosDatos("Antecedente familiar");
        return consulta;
    }
}
