package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.OrdenDTO;
import com.grupo2_sem2_2026.medisync.dto.PagedResponse;
import com.grupo2_sem2_2026.medisync.dto.ReservaDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaParaEmisionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;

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

    @Test
    void buscarPendientesDeEmisionDelegaFiltrosYPaginacion() {
        SesionDTO sesion = new SesionDTO("token", null, "7", "funcionario@example.uy",
                "Funcionario", Perfil.FUNCIONARIO);
        var pageable = PageRequest.of(0, 20);
        var reserva = new ReservaParaEmisionDTO(
                73L, 2, LocalDate.of(2026, 10, 28), LocalTime.of(10, 30),
                "Romina Oliveira", "48219342", "Terapia", "Orlando Fernández",
                "Consultorio 3", EstadoReserva.RESERVADO
        );
        when(reservaService.buscarPendientesDeEmision(
                sesion, 73L, "Romina", "4821", "Orlando", pageable
        )).thenReturn(new PageImpl<>(List.of(reserva), pageable, 1));

        var response = reservaController.buscarPendientesDeEmision(
                sesion, 73L, "Romina", "4821", "Orlando", pageable
        );

        assertEquals(200, response.getStatusCode().value());
        PagedResponse<ReservaParaEmisionDTO> cuerpo = response.getBody();
        assertEquals(List.of(reserva), cuerpo.contenido());
        assertEquals(1, cuerpo.totalElementos());
        verify(reservaService).buscarPendientesDeEmision(
                sesion, 73L, "Romina", "4821", "Orlando", pageable
        );
    }
}
