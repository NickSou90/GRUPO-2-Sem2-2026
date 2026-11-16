package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AgendaTurnoDTO;
import com.grupo2_sem2_2026.medisync.dto.DiaAgendaDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.TurnoDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.repository.ConsultorioRepository;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.TurnoRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.List;
import java.util.stream.IntStream;

import static com.grupo2_sem2_2026.medisync.service.FotosEnListadosTest.medico;
import static com.grupo2_sem2_2026.medisync.service.FotosEnListadosTest.paciente;
import static com.grupo2_sem2_2026.medisync.service.FotosEnListadosTest.reserva;
import static com.grupo2_sem2_2026.medisync.service.FotosEnListadosTest.turno;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/**
 * CU 2.2 — turnos habilitados (E1) y agenda por lote (E2): un solo listado y una sola consulta
 * de reservas en lugar de un pedido por consultorio y por fecha.
 */
@ExtendWith(MockitoExtension.class)
class AgendaDeTurnosTest {

    /** Lunes: los turnos de la fábrica son de LUNES. */
    private static final LocalDate LUNES = LocalDate.of(2026, 11, 16);
    private static final PageRequest PAGINA = PageRequest.of(0, 100);

    @Mock CatalogoService catalogoService;
    @Mock UsuarioRepository usuarioRepository;
    @Mock ConsultorioRepository consultorioRepository;
    @Mock EspecialidadRepository especialidadRepository;
    @Mock TurnoRepository turnoRepository;
    @Mock ReservaRepository reservaRepository;
    @Mock SupabaseStorageIntegration storage;
    @InjectMocks TurnoService turnoService;

    private static SesionDTO sesion(Perfil perfil) {
        return new SesionDTO(null, null, "1", null, null, perfil);
    }

    private static ReservaOrden reservaEn(TurnoSemanal turno, LocalDate fecha, LocalTime hora, EstadoReserva estado) {
        ReservaOrden reserva = reserva(fecha.getDayOfYear(), paciente(90L, null), turno);
        reserva.setFecha(fecha);
        reserva.setHora(hora);
        reserva.setEstado(estado);
        return reserva;
    }

    // ─── E1 · GET /api/turnos/habilitados ───────────────────────────────────

    @Test
    void habilitadosListaSoloHabilitadoParaCualquierPerfil() {
        TurnoSemanal turno = turno(51L, medico(17L, null));
        when(turnoRepository.buscarPorEstado(EstadoTurno.HABILITADO, PAGINA))
                .thenReturn(new PageImpl<>(List.of(turno), PAGINA, 1));

        List<TurnoDTO> turnos = turnoService.listarTurnosHabilitados(sesion(Perfil.PACIENTE), PAGINA).getContent();

        assertEquals(51L, turnos.getFirst().id());
        verify(turnoRepository, never()).buscarTodos(any());
    }

    @Test
    void habilitadosSinTurnosDevuelvePaginaVacia() {
        when(turnoRepository.buscarPorEstado(EstadoTurno.HABILITADO, PAGINA))
                .thenReturn(new PageImpl<>(List.of(), PAGINA, 0));

        assertTrue(turnoService.listarTurnosHabilitados(sesion(Perfil.PACIENTE), PAGINA).isEmpty());
    }

    // ─── E2 · GET /api/turnos/agenda ────────────────────────────────────────

    @Test
    void agendaRechazaLotesVaciosOMayoresA50() {
        SesionDTO paciente = sesion(Perfil.PACIENTE);
        assertThrows(DatosInvalidosException.class, () -> turnoService.agendaDeLote(paciente, null, null, null));
        assertThrows(DatosInvalidosException.class, () -> turnoService.agendaDeLote(paciente, List.of(), null, null));
        List<Long> cincuentaYUno = IntStream.rangeClosed(1, 51).mapToObj(i -> (long) i).toList();
        assertThrows(DatosInvalidosException.class,
                () -> turnoService.agendaDeLote(paciente, cincuentaYUno, null, null));
        verify(turnoRepository, never()).findAllById(any());
    }

    @Test
    void agendaRechazaVentanaInvertidaOMayorA31Dias() {
        SesionDTO paciente = sesion(Perfil.PACIENTE);
        assertThrows(DatosInvalidosException.class,
                () -> turnoService.agendaDeLote(paciente, List.of(51L), LUNES, LUNES.minusDays(1)));
        assertThrows(DatosInvalidosException.class,
                () -> turnoService.agendaDeLote(paciente, List.of(51L), LUNES, LUNES.plusDays(31)));
    }

    @Test
    void agendaAceptaVentanaDeExactamente31Dias() {
        when(turnoRepository.findAllById(List.of(51L))).thenReturn(List.of(turno(51L, medico(17L, null))));

        List<AgendaTurnoDTO> agenda =
                turnoService.agendaDeLote(sesion(Perfil.PACIENTE), List.of(51L), LUNES, LUNES.plusDays(30));

        assertEquals(1, agenda.size());
    }

    @Test
    void agendaOmiteTurnosNoHabilitadosYRespetaElOrdenPedido() {
        TurnoSemanal habilitadoA = turno(51L, medico(17L, null));
        TurnoSemanal suspendido = turno(52L, medico(18L, null));
        suspendido.setEstadoTurno(EstadoTurno.SUSPENDIDO_PERMANENTE);
        TurnoSemanal habilitadoB = turno(53L, medico(19L, null));
        when(turnoRepository.findAllById(List.of(53L, 52L, 51L, 99L)))
                .thenReturn(List.of(habilitadoA, suspendido, habilitadoB));

        List<AgendaTurnoDTO> agenda = turnoService.agendaDeLote(
                sesion(Perfil.PACIENTE), List.of(53L, 52L, 51L, 99L), LUNES, LUNES.plusDays(6));

        assertEquals(List.of(53L, 51L), agenda.stream().map(AgendaTurnoDTO::turnoId).toList());
        verify(reservaRepository, times(1)).buscarActivasPorTurnosEntreFechas(any(), any(), any());
    }

    @Test
    void agendaGeneraSoloLasFechasDelDiaDelTurnoDentroDeLaVentanaInclusive() {
        when(turnoRepository.findAllById(List.of(51L))).thenReturn(List.of(turno(51L, medico(17L, null))));

        // del lunes 16 al lunes 30 inclusive: 16, 23 y 30
        List<LocalDate> fechas = turnoService
                .agendaDeLote(sesion(Perfil.PACIENTE), List.of(51L), LUNES, LUNES.plusDays(14))
                .getFirst().dias().stream().map(DiaAgendaDTO::fecha).toList();

        assertEquals(List.of(LUNES, LUNES.plusWeeks(1), LUNES.plusWeeks(2)), fechas);
        assertTrue(fechas.stream().allMatch(f -> f.getDayOfWeek() == DayOfWeek.MONDAY));
    }

    @Test
    void agendaSinVentanaUsaHoyMas27Dias() {
        when(turnoRepository.findAllById(List.of(51L))).thenReturn(List.of(turno(51L, medico(17L, null))));
        LocalDate hoy = LocalDate.now(ZoneId.of("America/Montevideo"));

        List<LocalDate> fechas = turnoService.agendaDeLote(sesion(Perfil.PACIENTE), List.of(51L), null, null)
                .getFirst().dias().stream().map(DiaAgendaDTO::fecha).toList();

        verify(reservaRepository).buscarActivasPorTurnosEntreFechas(List.of(51L), hoy, hoy.plusDays(27));
        assertEquals(4, fechas.size()); // 28 días corridos: siempre 4 lunes
        assertTrue(fechas.stream().allMatch(f -> !f.isBefore(hoy) && !f.isAfter(hoy.plusDays(27))));
    }

    @Test
    void agendaDescuentaReservasActivasPorTurnoYFechaSinMezclarSemanas() {
        TurnoSemanal turno = turno(51L, medico(17L, null)); // 09:00 a 12:00, cada 30 min
        when(turnoRepository.findAllById(List.of(51L))).thenReturn(List.of(turno));
        when(reservaRepository.buscarActivasPorTurnosEntreFechas(List.of(51L), LUNES, LUNES.plusDays(7)))
                .thenReturn(List.of(
                        reservaEn(turno, LUNES, LocalTime.of(9, 0), EstadoReserva.RESERVADO),
                        reservaEn(turno, LUNES, LocalTime.of(9, 30), EstadoReserva.EMITIDO),
                        reservaEn(turno, LUNES.plusWeeks(1), LocalTime.of(11, 0), EstadoReserva.RESERVADO)));

        List<DiaAgendaDTO> dias = turnoService
                .agendaDeLote(sesion(Perfil.PACIENTE), List.of(51L), LUNES, LUNES.plusDays(7))
                .getFirst().dias();

        List<LocalTime> primera = dias.get(0).horasDisponibles();
        List<LocalTime> segunda = dias.get(1).horasDisponibles();
        assertFalse(primera.contains(LocalTime.of(9, 0)));
        assertFalse(primera.contains(LocalTime.of(9, 30)));
        assertTrue(primera.contains(LocalTime.of(11, 0)));   // la de 11:00 es de la otra semana
        assertTrue(segunda.contains(LocalTime.of(9, 0)));
        assertFalse(segunda.contains(LocalTime.of(11, 0)));
    }

    @Test
    void agendaIncluyeLasHorasPasadasDeHoyYTransportaFechasSinCupo() {
        TurnoSemanal turno = turno(51L, medico(17L, null));
        LocalDate hoy = LocalDate.now(ZoneId.of("America/Montevideo"));
        turno.setDia(DiaSemana.values()[hoy.getDayOfWeek().getValue() - 1]);
        when(turnoRepository.findAllById(List.of(51L))).thenReturn(List.of(turno));
        // la semana siguiente queda completa: 6 reservas para las 6 horas
        List<ReservaOrden> completa = turno.getHoras().stream()
                .map(hora -> reservaEn(turno, hoy.plusWeeks(1), hora, EstadoReserva.RESERVADO))
                .toList();
        when(reservaRepository.buscarActivasPorTurnosEntreFechas(List.of(51L), hoy, hoy.plusDays(7)))
                .thenReturn(completa);

        List<DiaAgendaDTO> dias = turnoService
                .agendaDeLote(sesion(Perfil.PACIENTE), List.of(51L), hoy, hoy.plusDays(7))
                .getFirst().dias();

        assertEquals(turno.getHoras(), dias.get(0).horasDisponibles()); // sin corte de «ahora»
        assertEquals(hoy.plusWeeks(1), dias.get(1).fecha());
        assertTrue(dias.get(1).horasDisponibles().isEmpty());            // viaja aunque esté vacía
    }
}
