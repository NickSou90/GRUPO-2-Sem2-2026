package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.CancelacionFueraDePlazoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.ReservaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoCancelableException;
import com.grupo2_sem2_2026.medisync.integration.PdfGenerator;
import com.grupo2_sem2_2026.medisync.model.EstadoPase;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Pase;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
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
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** RF-09 — Cancelar una reserva propia (RN-05, RN-13). */
@ExtendWith(MockitoExtension.class)
class CancelarReservaTest {

    private static final ZoneId MONTEVIDEO = ZoneId.of("America/Montevideo");
    /** "Ahora" fijo: sábado 24/10/2026 10:00. */
    private static final LocalDate HOY = LocalDate.of(2026, 10, 24);
    private static final LocalTime AHORA = LocalTime.of(10, 0);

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

    @BeforeEach
    void fijarElReloj() {
        reservaService.setReloj(Clock.fixed(HOY.atTime(AHORA).atZone(MONTEVIDEO).toInstant(), MONTEVIDEO));
    }

    @Test
    void cancelaConMasDe48HorasDeAntelacion() {
        ReservaOrden reserva = reserva(73L, 42L, HOY.plusDays(3), LocalTime.of(9, 0));
        prepararReserva(reserva);

        reservaService.cancelarReserva(sesionPaciente(42L), 73L);

        assertEquals(EstadoReserva.CANCELADO, reserva.getEstado());
        verify(reservaRepository).saveAndFlush(reserva);
        verify(paseRepository, never()).save(any(Pase.class));
    }

    @Test
    void cancelaJustoConExactamente48Horas() {
        ReservaOrden reserva = reserva(73L, 42L, HOY.plusDays(2), AHORA);
        prepararReserva(reserva);

        reservaService.cancelarReserva(sesionPaciente(42L), 73L);

        assertEquals(EstadoReserva.CANCELADO, reserva.getEstado());
    }

    @Test
    void rechazaConUnMinutoMenosDe48Horas() {
        ReservaOrden reserva = reserva(73L, 42L, HOY.plusDays(2), AHORA.minusMinutes(1));
        prepararReserva(reserva);

        assertThrows(CancelacionFueraDePlazoException.class,
                () -> reservaService.cancelarReserva(sesionPaciente(42L), 73L));

        assertEquals(EstadoReserva.RESERVADO, reserva.getEstado());
        verify(reservaRepository, never()).saveAndFlush(any(ReservaOrden.class));
    }

    @Test
    void rechazaReservaDeHoyOYaPasada() {
        ReservaOrden deHoy = reserva(73L, 42L, HOY, LocalTime.of(15, 0));
        prepararReserva(deHoy);

        assertThrows(CancelacionFueraDePlazoException.class,
                () -> reservaService.cancelarReserva(sesionPaciente(42L), 73L));
    }

    @Test
    void rehabilitaElPaseEnUsoSinModificarSuVigencia() {
        Pase pase = pase(7L, EstadoPase.EN_USO, LocalDate.of(2026, 12, 31));
        ReservaOrden reserva = reserva(73L, 42L, HOY.plusDays(5), LocalTime.of(14, 0));
        reserva.setPase(pase);
        prepararReserva(reserva);
        when(paseRepository.bloquearPorId(7L)).thenReturn(Optional.of(pase));

        reservaService.cancelarReserva(sesionPaciente(42L), 73L);

        assertEquals(EstadoPase.HABILITADO, pase.getEstado());
        assertEquals(LocalDate.of(2026, 12, 31), pase.getFechaValidez());
        verify(paseRepository).save(pase);
        assertEquals(EstadoReserva.CANCELADO, reserva.getEstado());
    }

    @Test
    void cancelarFueraDePlazoNoTocaElPase() {
        Pase pase = pase(7L, EstadoPase.EN_USO, LocalDate.of(2026, 12, 31));
        ReservaOrden reserva = reserva(73L, 42L, HOY.plusDays(1), LocalTime.of(9, 0));
        reserva.setPase(pase);
        prepararReserva(reserva);

        assertThrows(CancelacionFueraDePlazoException.class,
                () -> reservaService.cancelarReserva(sesionPaciente(42L), 73L));

        assertEquals(EstadoPase.EN_USO, pase.getEstado());
        verify(paseRepository, never()).save(any(Pase.class));
    }

    @Test
    void unaReservaAjenaSeInformaComoInexistenteYSeBuscaSiempreConElPacienteDeLaSesion() {
        // el repositorio filtra por dueño: para otro paciente la reserva "no existe" y no se bloquea
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente(42L)));
        when(reservaRepository.bloquearReservaParaCancelacion(73L, 42L)).thenReturn(Optional.empty());

        assertThrows(ReservaInexistenteException.class,
                () -> reservaService.cancelarReserva(sesionPaciente(42L), 73L));

        verify(reservaRepository).bloquearReservaParaCancelacion(73L, 42L);
        verify(reservaRepository, never()).saveAndFlush(any(ReservaOrden.class));
    }

    @Test
    void rechazaReservaInexistente() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente(42L)));
        when(reservaRepository.bloquearReservaParaCancelacion(73L, 42L)).thenReturn(Optional.empty());

        assertThrows(ReservaInexistenteException.class,
                () -> reservaService.cancelarReserva(sesionPaciente(42L), 73L));
    }

    @Test
    void noCancelaDosVecesLaMismaReserva() {
        ReservaOrden reserva = reserva(73L, 42L, HOY.plusDays(5), LocalTime.of(9, 0));
        reserva.setEstado(EstadoReserva.CANCELADO);
        prepararReserva(reserva);

        assertThrows(ReservaNoCancelableException.class,
                () -> reservaService.cancelarReserva(sesionPaciente(42L), 73L));
        verify(reservaRepository, never()).saveAndFlush(any(ReservaOrden.class));
    }

    @Test
    void noCancelaUnaOrdenYaEmitida() {
        ReservaOrden reserva = reserva(73L, 42L, HOY.plusDays(5), LocalTime.of(9, 0));
        reserva.setEstado(EstadoReserva.EMITIDO);
        prepararReserva(reserva);

        assertThrows(ReservaNoCancelableException.class,
                () -> reservaService.cancelarReserva(sesionPaciente(42L), 73L));
        assertEquals(EstadoReserva.EMITIDO, reserva.getEstado());
    }

    @Test
    void rechazaSesionNulaOQueNoEsDePaciente() {
        assertThrows(AccessDeniedException.class, () -> reservaService.cancelarReserva(null, 73L));
        assertThrows(AccessDeniedException.class, () -> reservaService.cancelarReserva(
                new SesionDTO("t", null, "42", "f@x.uy", "F", Perfil.FUNCIONARIO), 73L));

        verifyNoInteractions(reservaRepository);
    }

    @Test
    void rechazaSesionConIdNoNumericoOUsuarioQueNoEsPacienteActivo() {
        assertThrows(AccesoNoAutorizadoException.class, () -> reservaService.cancelarReserva(
                new SesionDTO("t", null, "no-numerico", "p@x.uy", "P", Perfil.PACIENTE), 73L));

        when(usuarioRepository.findById(5L)).thenReturn(Optional.of(new Funcionario()));
        assertThrows(AccesoNoAutorizadoException.class,
                () -> reservaService.cancelarReserva(sesionPaciente(5L), 73L));

        Paciente inactivo = paciente(6L);
        inactivo.setActivo(false);
        when(usuarioRepository.findById(6L)).thenReturn(Optional.of(inactivo));
        assertThrows(AccesoNoAutorizadoException.class,
                () -> reservaService.cancelarReserva(sesionPaciente(6L), 73L));

        verifyNoInteractions(reservaRepository);
    }

    @Test
    void rechazaIdentificadorNulo() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente(42L)));

        assertThrows(DatosInvalidosException.class,
                () -> reservaService.cancelarReserva(sesionPaciente(42L), null));
        verifyNoInteractions(reservaRepository);
    }

    private void prepararReserva(ReservaOrden reserva) {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente(42L)));
        when(reservaRepository.bloquearReservaParaCancelacion(reserva.getId(), 42L)).thenReturn(Optional.of(reserva));
    }

    private SesionDTO sesionPaciente(Long id) {
        return new SesionDTO("token", null, id.toString(), "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    }

    private Paciente paciente(Long id) {
        Paciente paciente = new Paciente();
        paciente.setId(id);
        paciente.setRegistrado(true);
        paciente.setActivo(true);
        return paciente;
    }

    private ReservaOrden reserva(Long id, Long pacienteId, LocalDate fecha, LocalTime hora) {
        ReservaOrden reserva = new ReservaOrden();
        reserva.setId(id);
        reserva.setPaciente(paciente(pacienteId));
        reserva.setFecha(fecha);
        reserva.setHora(hora);
        reserva.setEstado(EstadoReserva.RESERVADO);
        return reserva;
    }

    private Pase pase(Long id, EstadoPase estado, LocalDate vigencia) {
        Pase pase = new Pase();
        pase.setId(id);
        pase.setEstado(estado);
        pase.setFechaValidez(vigencia);
        return pase;
    }
}
