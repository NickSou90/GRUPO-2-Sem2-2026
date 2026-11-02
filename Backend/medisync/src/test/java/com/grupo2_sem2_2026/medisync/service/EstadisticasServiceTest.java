package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ReservasMesDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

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
}
