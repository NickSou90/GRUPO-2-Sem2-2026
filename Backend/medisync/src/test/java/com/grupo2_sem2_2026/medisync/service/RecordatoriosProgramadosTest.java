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

/** RF-35 — Tarea programada de recordatorios. */
@ExtendWith(MockitoExtension.class)
class RecordatoriosProgramadosTest {

    @Mock
    private NotificacionService notificacionService;

    @InjectMocks
    private RecordatoriosProgramados recordatorios;

    @Test
    void unRecordatorioQueFallaNoFrenaAlResto() {
        when(notificacionService.buscarReservasParaRecordar()).thenReturn(List.of(1L, 2L));
        doThrow(new RuntimeException("caído")).when(notificacionService).notificarRecordatorio(1L);

        recordatorios.procesarRecordatoriosPendientes();

        verify(notificacionService).notificarRecordatorio(2L);
    }
}
