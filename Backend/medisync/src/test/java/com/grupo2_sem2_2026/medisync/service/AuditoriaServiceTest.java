package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AuditoriaDTO;
import com.grupo2_sem2_2026.medisync.dto.AuditoriaFiltro;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.OperacionAuditoria;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.TipoActor;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.repository.AuditoriaRepository;
import com.grupo2_sem2_2026.medisync.repository.ReferenciasAuditoriaRepository;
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
import java.time.OffsetDateTime;
import java.util.List;
import java.util.Map;
import java.util.Set;
import tools.jackson.databind.json.JsonMapper;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** Listado de auditoría del administrador: validación de filtros y normalización. */
@ExtendWith(MockitoExtension.class)
class AuditoriaServiceTest {

    @Mock
    private AuditoriaRepository auditoriaRepository;
    @Mock
    private SupabaseStorageIntegration storage;
    @Mock
    private ReferenciasAuditoriaRepository referenciasRepository;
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

        assertEquals(esperada.getContent(), resultado.getContent());
        assertEquals(pagina, resultado.getPageable());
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
    void elTextoDeUsuarioSeRecortaYEnBlancoNoFiltra() {
        when(auditoriaRepository.buscar(any(), any())).thenReturn(Page.empty());
        ArgumentCaptor<AuditoriaFiltro> enviado = ArgumentCaptor.forClass(AuditoriaFiltro.class);

        auditoriaService.listarAuditoria(new AuditoriaFiltro(null, null, null, null, null, null, null, null,
                "  Ana  ", Perfil.MEDICO), PageRequest.of(0, 20));
        auditoriaService.listarAuditoria(new AuditoriaFiltro(null, null, null, null, null, null, null, null,
                "   ", null), PageRequest.of(0, 20));

        verify(auditoriaRepository, times(2)).buscar(enviado.capture(), any());
        assertEquals("Ana", enviado.getAllValues().get(0).usuario());
        assertEquals(Perfil.MEDICO, enviado.getAllValues().get(0).perfil());
        assertNull(enviado.getAllValues().get(1).usuario());
    }

    @Test
    void rechazaUnTextoDeUsuarioDemasiadoLargo() {
        AuditoriaFiltro largo = new AuditoriaFiltro(null, null, null, null, null, null, null, null,
                "a".repeat(101), null);
        assertThrows(DatosInvalidosException.class,
                () -> auditoriaService.listarAuditoria(largo, PageRequest.of(0, 20)));
        verifyNoInteractions(auditoriaRepository);
    }

    private static AuditoriaDTO conRuta(long id, String ruta) {
        return new AuditoriaDTO(id, OffsetDateTime.parse("2026-11-20T10:00:00-03:00"), "public", "reserva_orden",
                OperacionAuditoria.INSERT, null, TipoActor.USUARIO, 7L, "Ana Pérez", null, null, null,
                "12345678", Perfil.PACIENTE, null, null, Map.of(), null, null, ruta);
    }

    @Test
    void firmaLasFotosDeLosAutoresEnUnaSolaLlamada() {
        when(auditoriaRepository.buscar(any(), any())).thenReturn(new PageImpl<>(List.of(
                conRuta(1, "7/foto.jpg"), conRuta(2, "7/foto.jpg"), conRuta(3, null), conRuta(4, "8/foto.jpg"))));
        when(storage.urlsFirmadasFotoPerfil(List.of("7/foto.jpg", "8/foto.jpg"), 300))
                .thenReturn(Map.of("7/foto.jpg", "https://firmada/7"));

        List<AuditoriaDTO> registros = auditoriaService.listarAuditoria(null, PageRequest.of(0, 20)).getContent();

        assertEquals("https://firmada/7", registros.get(0).actorUrlFoto());
        assertEquals("https://firmada/7", registros.get(1).actorUrlFoto());
        assertNull(registros.get(2).actorUrlFoto());
        // no se pudo firmar: queda sin foto
        assertNull(registros.get(3).actorUrlFoto());
        verify(storage, times(1)).urlsFirmadasFotoPerfil(any(), anyInt());
    }

    @Test
    void resuelveLosNombresDeLaPaginaEnUnaSolaPasada() {
        JsonMapper json = JsonMapper.builder().build();
        AuditoriaDTO reserva = new AuditoriaDTO(1L, OffsetDateTime.parse("2026-11-20T10:00:00-03:00"), "public",
                "reserva_orden", OperacionAuditoria.UPDATE, json.readTree("{\"id\": 5}"), TipoActor.USUARIO, 7L,
                "Ana Pérez", null, json.readTree("{\"id\": 5, \"id_funcionario\": null}"),
                json.readTree("{\"id\": 5, \"id_funcionario\": 9}"));
        when(auditoriaRepository.buscar(any(), any())).thenReturn(new PageImpl<>(List.of(reserva)));
        when(referenciasRepository.etiquetas(Map.of("reserva", Set.of(5L), "usuario", Set.of(9L))))
                .thenReturn(Map.of("reserva:5", "20/11/2026 10:30 · Juan Pérez (CI 1)",
                        "usuario:9", "Marta Ruiz (CI 2)"));

        AuditoriaDTO resultado = auditoriaService.listarAuditoria(null, PageRequest.of(0, 20)).getContent().getFirst();

        assertEquals("Reserva 20/11/2026 10:30 · Juan Pérez (CI 1)", resultado.objeto());
        assertEquals(Map.of("usuario:9", "Marta Ruiz (CI 2)"), resultado.referencias());
        verify(referenciasRepository, times(1)).etiquetas(any());
    }

    @Test
    void sinFotosNoLlamaAStorage() {
        when(auditoriaRepository.buscar(any(), any())).thenReturn(new PageImpl<>(List.of(conRuta(1, null))));

        auditoriaService.listarAuditoria(null, PageRequest.of(0, 20));

        verifyNoInteractions(storage);
    }

    @Test
    void desdeIgualAHastaEsUnSoloDiaValido() {
        when(auditoriaRepository.buscar(any(), any())).thenReturn(Page.empty());
        LocalDate dia = LocalDate.of(2026, 11, 10);

        auditoriaService.listarAuditoria(filtro(null, null, null, dia, dia), PageRequest.of(0, 20));

        verify(auditoriaRepository).buscar(any(), any());
    }
}
