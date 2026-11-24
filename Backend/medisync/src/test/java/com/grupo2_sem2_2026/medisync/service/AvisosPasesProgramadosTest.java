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

/** Tarea programada de avisos de pases por vencer. */
@ExtendWith(MockitoExtension.class)
class AvisosPasesProgramadosTest {

    @Mock
    private NotificacionService notificacionService;

    @InjectMocks
    private AvisosPasesProgramados avisos;

    @Test
    void unAvisoQueFallaNoFrenaAlResto() {
        when(notificacionService.buscarPasesPorVencer()).thenReturn(List.of(1L, 2L));
        doThrow(new RuntimeException("caído")).when(notificacionService).notificarPasePorVencer(1L);

        avisos.avisarPasesPorVencer();

        verify(notificacionService).notificarPasePorVencer(2L);
    }
}
