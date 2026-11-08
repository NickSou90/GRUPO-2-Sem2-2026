package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AuditoriaDTO;
import com.grupo2_sem2_2026.medisync.dto.AuditoriaFiltro;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.OperacionAuditoria;
import com.grupo2_sem2_2026.medisync.repository.AuditoriaRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;

import java.time.LocalDate;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** Listado de auditoría del administrador: validación de filtros y normalización. */
@ExtendWith(MockitoExtension.class)
class AuditoriaServiceTest {

    @Mock
    private AuditoriaRepository auditoriaRepository;
    @InjectMocks
    private AuditoriaService auditoriaService;

    private static AuditoriaFiltro filtro(String tabla, Long usuarioId, Long filaId, LocalDate desde, LocalDate hasta) {
        return new AuditoriaFiltro(tabla, null, usuarioId, null, filaId, desde, hasta, null);
    }

    @Test
    void devuelveLaPaginaDelRepositorioYNormalizaLaTabla() {
        Pageable pagina = PageRequest.of(1, 5);
        Page<AuditoriaDTO> esperada = new PageImpl<>(List.of(), pagina, 0);
        when(auditoriaRepository.buscar(any(), any())).thenReturn(esperada);

        Page<AuditoriaDTO> resultado = auditoriaService.listarAuditoria(
                new AuditoriaFiltro("  Reserva_Orden ", OperacionAuditoria.UPDATE, 7L, null, 3L,
                        LocalDate.of(2026, 11, 1), LocalDate.of(2026, 11, 30), DireccionOrden.ASC),
                pagina);

        assertSame(esperada, resultado);
        ArgumentCaptor<AuditoriaFiltro> enviado = ArgumentCaptor.forClass(AuditoriaFiltro.class);
        verify(auditoriaRepository).buscar(enviado.capture(), any());
        assertEquals("reserva_orden", enviado.getValue().tabla());
        assertEquals(OperacionAuditoria.UPDATE, enviado.getValue().operacion());
        assertEquals(7L, enviado.getValue().usuarioId());
        assertEquals(DireccionOrden.ASC, enviado.getValue().orden());
    }

    @Test
    void sinFiltroNiPaginaUsaLosValoresPorDefecto() {
        when(auditoriaRepository.buscar(any(), any())).thenReturn(Page.empty());

        auditoriaService.listarAuditoria(null, null);

        ArgumentCaptor<AuditoriaFiltro> enviado = ArgumentCaptor.forClass(AuditoriaFiltro.class);
        ArgumentCaptor<Pageable> pagina = ArgumentCaptor.forClass(Pageable.class);
        verify(auditoriaRepository).buscar(enviado.capture(), pagina.capture());
        assertNull(enviado.getValue().tabla());
        assertEquals(PageRequest.of(0, 20), pagina.getValue());
    }

    @Test
    void unaTablaEnBlancoEquivaleASinFiltroDeTabla() {
        when(auditoriaRepository.buscar(any(), any())).thenReturn(Page.empty());

        auditoriaService.listarAuditoria(filtro("  ", null, null, null, null), PageRequest.of(0, 20));

        ArgumentCaptor<AuditoriaFiltro> enviado = ArgumentCaptor.forClass(AuditoriaFiltro.class);
        verify(auditoriaRepository).buscar(enviado.capture(), any());
        assertNull(enviado.getValue().tabla());
    }

    @Test
    void rechazaFiltrosInvalidosSinConsultarLaBase() {
        Pageable pagina = PageRequest.of(0, 20);
        LocalDate dia = LocalDate.of(2026, 11, 10);
        List<AuditoriaFiltro> invalidos = List.of(
                filtro("usuario; drop table usuario", null, null, null, null),
                filtro("x' or '1'='1", null, null, null, null),
                filtro("tabla con espacios", null, null, null, null),
                filtro("1tabla", null, null, null, null),
                filtro(null, null, 5L, null, null),
                filtro("usuario", 0L, null, null, null),
                filtro("usuario", -4L, null, null, null),
                filtro("usuario", null, 0L, null, null),
                filtro("usuario", null, null, dia, dia.minusDays(1))
        );
        for (AuditoriaFiltro invalido : invalidos) {
            assertThrows(DatosInvalidosException.class, () -> auditoriaService.listarAuditoria(invalido, pagina),
                    invalido.toString());
        }
        verifyNoInteractions(auditoriaRepository);
    }

    @Test
    void desdeIgualAHastaEsUnSoloDiaValido() {
        when(auditoriaRepository.buscar(any(), any())).thenReturn(Page.empty());
        LocalDate dia = LocalDate.of(2026, 11, 10);

        auditoriaService.listarAuditoria(filtro(null, null, null, dia, dia), PageRequest.of(0, 20));

        verify(auditoriaRepository).buscar(any(), any());
    }
}
