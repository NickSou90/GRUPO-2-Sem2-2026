package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.exception.ReservaNoCancelableException;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.integration.PdfGenerator;
import com.grupo2_sem2_2026.medisync.model.EstadoPase;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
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
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/** RN-06 / RN-15 — Expiración de reservas por inasistencia y sanción. */
@ExtendWith(MockitoExtension.class)
class ExpirarReservaTest {

    private static final ZoneId MONTEVIDEO = ZoneId.of("America/Montevideo");
    /** "Ahora" fijo: sábado 24/10/2026 10:00. */
    private static final LocalDate HOY = LocalDate.of(2026, 10, 24);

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
        reservaService.setReloj(Clock.fixed(HOY.atTime(10, 0).atZone(MONTEVIDEO).toInstant(), MONTEVIDEO));
    }

    @Test
    void detectaFechasPasadasYHoyConElPlazoVencidoEIgnoraElResto() {
        ReservaOrden pasada = reserva(1L, HOY.minusDays(1), LocalTime.of(15, 0));
        ReservaOrden hoyVencida = reserva(2L, HOY, LocalTime.of(10, 14));   // límite 09:59
        ReservaOrden hoyEnPlazo = reserva(3L, HOY, LocalTime.of(10, 15));   // límite 10:00 exacto
        ReservaOrden hoyFutura = reserva(4L, HOY, LocalTime.of(16, 0));
        ReservaOrden yaEmitida = reserva(5L, HOY.minusDays(2), LocalTime.of(9, 0));
        yaEmitida.setEstado(EstadoReserva.EMITIDO);
        when(reservaRepository.buscarReservadasHasta(HOY))
                .thenReturn(List.of(pasada, hoyVencida, hoyEnPlazo, hoyFutura, yaEmitida));

        assertEquals(List.of(1L, 2L), reservaService.buscarReservasVencidasSinEmitir());
    }

    @Test
    void expiraLaReservaYConsumeElPaseEnUso() {
        Pase pase = pase(9L, EstadoPase.EN_USO);
        ReservaOrden reserva = reserva(7L, HOY.minusDays(1), LocalTime.of(9, 0));
        reserva.setPase(pase);
        when(reservaRepository.bloquearReservaParaExpiracion(7L)).thenReturn(Optional.of(reserva));
        when(paseRepository.bloquearPorId(9L)).thenReturn(Optional.of(pase));

        reservaService.expirarReservaPorInasistencia(7L);

        assertEquals(EstadoReserva.EXPIRADO, reserva.getEstado());
        assertEquals(EstadoPase.CONSUMIDO, pase.getEstado());
        verify(paseRepository).save(pase);
        verify(reservaRepository).saveAndFlush(reserva);
        verify(notificacionService).notificarSancionPorInasistencia(reserva, true);
    }

    @Test
    void expiraSinPaseYAvisaIgual() {
        ReservaOrden reserva = reserva(7L, HOY, LocalTime.of(9, 0));
        when(reservaRepository.bloquearReservaParaExpiracion(7L)).thenReturn(Optional.of(reserva));

        reservaService.expirarReservaPorInasistencia(7L);

        assertEquals(EstadoReserva.EXPIRADO, reserva.getEstado());
        verify(paseRepository, never()).save(any(Pase.class));
        verify(notificacionService).notificarSancionPorInasistencia(reserva, false);
    }

    @Test
    void esIdempotenteSiLaReservaYaNoEstaReservada() {
        Pase pase = pase(9L, EstadoPase.CONSUMIDO);
        ReservaOrden reserva = reserva(7L, HOY.minusDays(1), LocalTime.of(9, 0));
        reserva.setEstado(EstadoReserva.EXPIRADO);
        reserva.setPase(pase);
        when(reservaRepository.bloquearReservaParaExpiracion(7L)).thenReturn(Optional.of(reserva));

        reservaService.expirarReservaPorInasistencia(7L);

        verify(paseRepository, never()).save(any(Pase.class));
        verify(reservaRepository, never()).saveAndFlush(any(ReservaOrden.class));
        verify(notificacionService, never()).notificarSancionPorInasistencia(any(), org.mockito.ArgumentMatchers.anyBoolean());
    }

    @Test
    void noExpiraUnaReservaTodaviaEnPlazo() {
        ReservaOrden reserva = reserva(7L, HOY, LocalTime.of(16, 0));
        when(reservaRepository.bloquearReservaParaExpiracion(7L)).thenReturn(Optional.of(reserva));

        reservaService.expirarReservaPorInasistencia(7L);

        assertEquals(EstadoReserva.RESERVADO, reserva.getEstado());
        verify(notificacionService, never()).notificarSancionPorInasistencia(any(), org.mockito.ArgumentMatchers.anyBoolean());
    }

    @Test
    void cancelarUnaReservaExpiradaSeRechaza() {
        ReservaOrden reserva = reserva(7L, HOY.minusDays(1), LocalTime.of(9, 0));
        reserva.setEstado(EstadoReserva.EXPIRADO);
        Paciente paciente = paciente(42L);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));
        when(reservaRepository.bloquearReservaParaCancelacion(7L, 42L)).thenReturn(Optional.of(reserva));
        SesionDTO sesion = new SesionDTO("token", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);

        assertThrows(ReservaNoCancelableException.class, () -> reservaService.cancelarReserva(sesion, 7L));
        verify(reservaRepository, never()).saveAndFlush(any(ReservaOrden.class));
    }

    private Paciente paciente(Long id) {
        Paciente paciente = new Paciente();
        paciente.setId(id);
        paciente.setRegistrado(true);
        paciente.setActivo(true);
        return paciente;
    }

    private ReservaOrden reserva(Long id, LocalDate fecha, LocalTime hora) {
        ReservaOrden reserva = new ReservaOrden();
        reserva.setId(id);
        reserva.setPaciente(paciente(42L));
        reserva.setTurno(new TurnoSemanal());
        reserva.setFecha(fecha);
        reserva.setHora(hora);
        reserva.setEstado(EstadoReserva.RESERVADO);
        return reserva;
    }

    private Pase pase(Long id, EstadoPase estado) {
        Pase pase = new Pase();
        pase.setId(id);
        pase.setEstado(estado);
        return pase;
    }
}
