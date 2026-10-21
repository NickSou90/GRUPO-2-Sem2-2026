package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.ConfigurarPasePrevioRequest;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadFiltro;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.service.CatalogoService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class CatalogoControllerTest {

    @Mock
    private CatalogoService catalogoService;

    @InjectMocks
    private CatalogoController catalogoController;

    @Test
    void getListaEspecialidadesIncluyendoIndicadorDePasePrevio() {
        Pageable pageable = Pageable.unpaged();
        EspecialidadFiltro filtro = new EspecialidadFiltro("cardio", true, DireccionOrden.DESC);
        EspecialidadDTO especialidad = new EspecialidadDTO(3L, "Cardiología", "Descripción", true);
        when(catalogoService.listarEspecialidades("token", filtro, pageable))
                .thenReturn(new PageImpl<>(List.of(especialidad)));

        var response = catalogoController.listarEspecialidades(
                "Bearer token", "cardio", true, DireccionOrden.DESC, pageable
        );

        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertEquals(especialidad, response.getBody().getContent().getFirst());
        verify(catalogoService).listarEspecialidades("token", filtro, pageable);
    }

    @Test
    void patchPasaElTokenYElNuevoValorYDevuelveLaEspecialidad() {
        EspecialidadDTO especialidad = new EspecialidadDTO(3L, "Cardiología", "Descripción", true);
        when(catalogoService.configurarPasePrevio("token", 3L, true)).thenReturn(especialidad);

        var response = catalogoController.configurarPasePrevio(
                "Bearer token", 3L, new ConfigurarPasePrevioRequest(true)
        );

        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertEquals(especialidad, response.getBody());
        verify(catalogoService).configurarPasePrevio("token", 3L, true);
    }

    @Test
    void patchAceptaTokenSinPrefijoBearerYPermiteDesactivarElPasePrevio() {
        EspecialidadDTO especialidad = new EspecialidadDTO(3L, "Cardiología", "Descripción", false);
        when(catalogoService.configurarPasePrevio("token", 3L, false)).thenReturn(especialidad);

        var response = catalogoController.configurarPasePrevio(
                "token", 3L, new ConfigurarPasePrevioRequest(false)
        );

        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertEquals(especialidad, response.getBody());
        verify(catalogoService).configurarPasePrevio("token", 3L, false);
    }
}
