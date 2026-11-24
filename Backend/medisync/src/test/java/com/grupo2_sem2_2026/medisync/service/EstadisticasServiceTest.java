package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.OcupacionCuposDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservasCanceladasDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservasMesDTO;
import com.grupo2_sem2_2026.medisync.dto.UsoCanalesDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.TurnoRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.Month;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class EstadisticasServiceTest {

    @Mock
    private ReservaRepository reservaRepository;
    @Mock
    private TurnoRepository turnoRepository;
    @Mock
    private UsuarioRepository usuarioRepository;

    @InjectMocks
    private EstadisticasService estadisticasService;

    @Test
    void reservasPorMesDevuelveLosDoceMesesCompletandoConCero() {
        when(reservaRepository.contarReservasPorMes(LocalDate.of(2026, 1, 1), LocalDate.of(2027, 1, 1)))
                .thenReturn(List.of(new Object[]{3, 5L}, new Object[]{12, 2L}));

        List<ReservasMesDTO> resultado = estadisticasService.reservasPorMes(2026);

        assertEquals(12, resultado.size());
        assertEquals(new ReservasMesDTO(Month.JANUARY, 0), resultado.get(0));
        assertEquals(new ReservasMesDTO(Month.MARCH, 5), resultado.get(2));
        assertEquals(new ReservasMesDTO(Month.DECEMBER, 2), resultado.get(11));
        assertEquals(7, resultado.stream().mapToLong(ReservasMesDTO::cantidadReservas).sum());
    }

    @Test
    void reservasPorMesRechazaAnioFueraDeRango() {
        assertThrows(DatosInvalidosException.class, () -> estadisticasService.reservasPorMes(1999));
        assertThrows(DatosInvalidosException.class, () -> estadisticasService.reservasPorMes(2101));
        verifyNoInteractions(reservaRepository);
    }

    private static TurnoSemanal turno(long id, DiaSemana dia, int cupos, EstadoTurno estado, LocalDate suspension) {
        TurnoSemanal turno = new TurnoSemanal();
        turno.setId(id);
        turno.setDia(dia);
        turno.setCantidadCupos(cupos);
        turno.setEstadoTurno(estado);
        turno.setFechaSuspension(suspension);
        return turno;
    }

    @Test
    void reservasCanceladasDevuelveTotalYCanceladas() {
        LocalDate desde = LocalDate.of(2026, 1, 1);
        LocalDate hasta = LocalDate.of(2026, 1, 31);
        when(reservaRepository.contarReservasYCanceladas(desde, hasta))
                .thenReturn(List.<Object[]>of(new Object[]{12L, 3L}));

        assertEquals(new ReservasCanceladasDTO(12, 3), estadisticasService.reservasCanceladas(desde, hasta));
    }

    @Test
    void reservasCanceladasSinReservasDevuelveCeros() {
        LocalDate dia = LocalDate.of(2026, 1, 1);
        when(reservaRepository.contarReservasYCanceladas(dia, dia))
                .thenReturn(List.<Object[]>of(new Object[]{0L, null}));

        assertEquals(new ReservasCanceladasDTO(0, 0), estadisticasService.reservasCanceladas(dia, dia));
    }

    @Test
    void periodoInvalidoSeRechazaSinConsultar() {
        LocalDate enero = LocalDate.of(2026, 1, 1);
        assertThrows(DatosInvalidosException.class,
                () -> estadisticasService.reservasCanceladas(enero.plusDays(1), enero));
        assertThrows(DatosInvalidosException.class, () -> estadisticasService.ocupacionCupos(null, enero));
        assertThrows(DatosInvalidosException.class,
                () -> estadisticasService.ocupacionCupos(LocalDate.of(1999, 12, 31), enero));
        verifyNoInteractions(reservaRepository, turnoRepository);
    }

    @Test
    void ocurrenciasCuentaLosDiasDeLaSemanaDelPeriodo() {
        // enero de 2026: empieza jueves; tiene 4 lunes y 5 jueves
        LocalDate desde = LocalDate.of(2026, 1, 1);
        LocalDate hasta = LocalDate.of(2026, 1, 31);
        assertEquals(4, EstadisticasService.ocurrencias(DayOfWeek.MONDAY, desde, hasta));
        assertEquals(5, EstadisticasService.ocurrencias(DayOfWeek.THURSDAY, desde, hasta));
        assertEquals(1, EstadisticasService.ocurrencias(DayOfWeek.THURSDAY, desde, desde));
        assertEquals(0, EstadisticasService.ocurrencias(DayOfWeek.FRIDAY, desde, desde));
        assertEquals(0, EstadisticasService.ocurrencias(DayOfWeek.FRIDAY, hasta, desde));
    }

    @Test
    void ocupacionCuposSumaLosCuposDeLosDiasDisponiblesDeCadaTurno() {
        LocalDate desde = LocalDate.of(2026, 1, 1);
        LocalDate hasta = LocalDate.of(2026, 1, 31);
        when(turnoRepository.findAll()).thenReturn(List.of(
                // 4 lunes × 10 cupos = 40
                turno(1, DiaSemana.LUNES, 10, EstadoTurno.HABILITADO, null),
                // suspendido desde el jueves 15: solo ofrece los jueves 1 y 8 → 2 × 5 = 10
                turno(2, DiaSemana.JUEVES, 5, EstadoTurno.SUSPENDIDO_TEMPORAL, LocalDate.of(2026, 1, 15)),
                // suspendido sin fecha de vigencia: no ofrece cupos
                turno(3, DiaSemana.MARTES, 8, EstadoTurno.SUSPENDIDO_PERMANENTE, null)));
        when(reservaRepository.contarActivasPorTurnoEntreFechas(desde, hasta)).thenReturn(List.of(
                new Object[]{1L, 25L},
                // más reservas que cupos ofrecidos: se acota a lo ofrecido
                new Object[]{2L, 12L}));

        assertEquals(new OcupacionCuposDTO(50, 35), estadisticasService.ocupacionCupos(desde, hasta));
    }

    @Test
    void usoCanalesCalculaLosQueNoUsanNinguna() {
        when(usuarioRepository.contarUsoDeCanales()).thenReturn(List.<Object[]>of(new Object[]{10L, 3L, 2L, 4L}));

        assertEquals(new UsoCanalesDTO(10, 3, 2, 4, 1), estadisticasService.usoCanales());
    }

    @Test
    void usoCanalesSinPacientesDevuelveCeros() {
        when(usuarioRepository.contarUsoDeCanales()).thenReturn(List.<Object[]>of(new Object[]{0L, 0L, 0L, 0L}));

        assertEquals(new UsoCanalesDTO(0, 0, 0, 0, 0), estadisticasService.usoCanales());
    }
}
