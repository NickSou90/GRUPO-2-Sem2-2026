package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ReservaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.ReservaInexistenteException;
import com.grupo2_sem2_2026.medisync.integration.PdfGenerator;
import com.grupo2_sem2_2026.medisync.model.Consultorio;
import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoPase;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Pase;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.access.AccessDeniedException;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** RF-11 — Detalle de una reserva propia. */
@ExtendWith(MockitoExtension.class)
class ObtenerReservaTest {

    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private ReservaRepository reservaRepository;
    @Mock
    private PaseRepository paseRepository;
    @Mock
    private EspecialidadRepository especialidadRepository;
    @Mock
    private ConsultaRepository consultaRepository;
    @Mock
    private NotificacionService notificacionService;
    @Mock
    private PdfGenerator pdfGenerator;

    @InjectMocks
    private ReservaService reservaService;

    @Test
    void devuelveElDetalleCompletoConPase() {
        ReservaOrden reserva = reserva();
        Pase pase = new Pase();
        pase.setId(7L);
        pase.setEstado(EstadoPase.EN_USO);
        pase.setFechaValidez(LocalDate.of(2026, 12, 31));
        reserva.setPase(pase);
        prepararPaciente();
        when(reservaRepository.buscarDetalleDelPaciente(73L, 42L)).thenReturn(Optional.of(reserva));

        ReservaDetalleDTO detalle = reservaService.obtenerReserva(sesionPaciente(42L), 73L);

        assertEquals(73L, detalle.id());
        assertEquals(EstadoReserva.RESERVADO, detalle.estado());
        assertEquals(LocalDate.of(2026, 11, 4), detalle.fecha());
        assertEquals(LocalTime.of(14, 0), detalle.hora());
        assertEquals(3, detalle.numeroEnTurno());
        assertEquals(18L, detalle.turnoId());
        assertEquals(9L, detalle.medico().id());
        assertEquals("Marta", detalle.medico().nombre());
        assertEquals("Suárez", detalle.medico().apellido());
        assertEquals(2L, detalle.especialidad().id());
        assertEquals("Cardiología", detalle.especialidad().nombre());
        assertEquals(true, detalle.especialidad().requierePase());
        assertEquals(5L, detalle.consultorio().id());
        assertEquals(3, detalle.consultorio().numero());
        assertEquals(1, detalle.consultorio().piso());
        assertEquals("Ala norte", detalle.consultorio().ubicacion());
        assertEquals(7L, detalle.pase().id());
        assertEquals(LocalDate.of(2026, 12, 31), detalle.pase().fechaVencimiento());
    }

    @Test
    void sinPaseElCampoVieneNulo() {
        prepararPaciente();
        when(reservaRepository.buscarDetalleDelPaciente(73L, 42L)).thenReturn(Optional.of(reserva()));

        assertNull(reservaService.obtenerReserva(sesionPaciente(42L), 73L).pase());
    }

    @Test
    void unaReservaCanceladaSigueVisibleSinInformarElPaseLiberado() {
        ReservaOrden reserva = reserva();
        Pase pase = new Pase();
        pase.setId(7L);
        pase.setFechaValidez(LocalDate.of(2026, 12, 31));
        reserva.setPase(pase);
        reserva.setEstado(EstadoReserva.CANCELADO);
        prepararPaciente();
        when(reservaRepository.buscarDetalleDelPaciente(73L, 42L)).thenReturn(Optional.of(reserva));

        ReservaDetalleDTO detalle = reservaService.obtenerReserva(sesionPaciente(42L), 73L);

        assertEquals(EstadoReserva.CANCELADO, detalle.estado());
        assertNull(detalle.pase());
    }

    @Test
    void laBusquedaSeHaceSiempreConElPacienteDeLaSesion() {
        // una reserva ajena o inexistente no aparece: el repositorio no la devuelve
        prepararPaciente();
        when(reservaRepository.buscarDetalleDelPaciente(73L, 42L)).thenReturn(Optional.empty());

        assertThrows(ReservaInexistenteException.class,
                () -> reservaService.obtenerReserva(sesionPaciente(42L), 73L));
    }

    @Test
    void rechazaIdentificadorNulo() {
        prepararPaciente();

        assertThrows(DatosInvalidosException.class,
                () -> reservaService.obtenerReserva(sesionPaciente(42L), null));
        verifyNoInteractions(reservaRepository);
    }

    @Test
    void rechazaSesionNulaDeOtroPerfilOUsuarioNoPaciente() {
        assertThrows(AccessDeniedException.class, () -> reservaService.obtenerReserva(null, 73L));
        assertThrows(AccessDeniedException.class, () -> reservaService.obtenerReserva(
                new SesionDTO("t", null, "7", "f@x.uy", "F", Perfil.FUNCIONARIO), 73L));
        when(usuarioRepository.findById(5L)).thenReturn(Optional.of(new Funcionario()));
        assertThrows(AccesoNoAutorizadoException.class,
                () -> reservaService.obtenerReserva(sesionPaciente(5L), 73L));

        verifyNoInteractions(reservaRepository);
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

    private ReservaOrden reserva() {
        Medico medico = new Medico();
        medico.setId(9L);
        medico.setNombre("Marta");
        medico.setApellido("Suárez");
        Especialidad especialidad = new Especialidad();
        especialidad.setId(2L);
        especialidad.setNombre("Cardiología");
        especialidad.setRequierePase(true);
        Consultorio consultorio = new Consultorio();
        consultorio.setId(5L);
        consultorio.setNumero(3);
        consultorio.setPiso(1);
        consultorio.setUbicacion("Ala norte");
        TurnoSemanal turno = new TurnoSemanal();
        turno.setId(18L);
        turno.setDia(DiaSemana.MIERCOLES);
        turno.setMedico(medico);
        turno.setEspecialidad(especialidad);
        turno.setConsultorio(consultorio);

        ReservaOrden reserva = new ReservaOrden();
        reserva.setId(73L);
        reserva.setEstado(EstadoReserva.RESERVADO);
        reserva.setFecha(LocalDate.of(2026, 11, 4));
        reserva.setHora(LocalTime.of(14, 0));
        reserva.setNumero(3);
        reserva.setTurno(turno);
        return reserva;
    }
}
