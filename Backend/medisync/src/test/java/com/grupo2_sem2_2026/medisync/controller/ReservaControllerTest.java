package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.OrdenDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDate;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ReservaControllerTest {

    @Mock
    private ReservaService reservaService;

    @InjectMocks
    private ReservaController reservaController;

    @Test
    void emitirOrdenDelegaAlServicioYDevuelveElPdf() {
        SesionDTO sesion = new SesionDTO("token", null, "7", "funcionario@example.uy",
                "Funcionario", Perfil.FUNCIONARIO);
        ReservaDTO reserva = new ReservaDTO(73L, 42L, 9L, 3L, 18L,
                LocalDate.of(2026, 10, 26), 2, EstadoReserva.EMITIDO);
        OrdenDTO orden = new OrdenDTO(reserva, "orden-73.pdf", "%PDF-test".getBytes());
        when(reservaService.emitirOrden(sesion, 73L)).thenReturn(orden);

        var response = reservaController.emitirOrden(sesion, 73L);

        assertEquals(200, response.getStatusCode().value());
        assertEquals(orden, response.getBody());
        verify(reservaService).emitirOrden(sesion, 73L);
    }
}
