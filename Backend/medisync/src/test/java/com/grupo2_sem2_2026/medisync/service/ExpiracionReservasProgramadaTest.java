package com.grupo2_sem2_2026.medisync.service;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;

import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/** RN-15 — Tarea programada de expiración de reservas. */
@ExtendWith(MockitoExtension.class)
class ExpiracionReservasProgramadaTest {

    @Mock
    private ReservaService reservaService;

    @InjectMocks
    private ExpiracionReservasProgramada expiracion;

    @Test
    void unaExpiracionQueFallaNoFrenaAlResto() {
        when(reservaService.buscarReservasVencidasSinEmitir()).thenReturn(List.of(1L, 2L));
        doThrow(new RuntimeException("caído")).when(reservaService).expirarReservaPorInasistencia(1L);

        expiracion.expirarReservasVencidas();

        verify(reservaService).expirarReservaPorInasistencia(2L);
    }
}
