package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.AltaPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.ConfigurarPasePrevioRequest;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadFiltro;
import com.grupo2_sem2_2026.medisync.dto.PacienteDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.CatalogoService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.web.util.UriComponentsBuilder;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class CatalogoControllerTest {

    private static final SesionDTO ADMIN =
            new SesionDTO("access-jwt", null, "1", "admin@medisync.uy", "Admin Prueba", Perfil.ADMINISTRADOR);

    @Mock
    private CatalogoService catalogoService;

    @InjectMocks
    private CatalogoController catalogoController;

    @Test
    void getListaEspecialidadesIncluyendoIndicadorDePasePrevio() {
        Pageable pageable = Pageable.unpaged();
        EspecialidadFiltro filtro = new EspecialidadFiltro("cardio", true, DireccionOrden.DESC);
        EspecialidadDTO especialidad = new EspecialidadDTO(3L, "Cardiología", "Descripción", true);
        when(catalogoService.listarEspecialidades(filtro, pageable))
                .thenReturn(new PageImpl<>(List.of(especialidad)));

        var response = catalogoController.listarEspecialidades(
                "cardio", true, DireccionOrden.DESC, pageable
        );

        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertEquals(especialidad, response.getBody().contenido().getFirst());
        verify(catalogoService).listarEspecialidades(filtro, pageable);
    }

    @Test
    void postPacienteDevuelve201ConLocationYElPacienteDelPadron() {
        AltaPacienteRequest request = new AltaPacienteRequest("12345678", "Ana", "Pérez", "ana@correo.com");
        PacienteDTO paciente = new PacienteDTO(21L, "12345678", "Ana", "Pérez", "ana@correo.com");
        when(catalogoService.darAltaPaciente(request)).thenReturn(paciente);

        var response = catalogoController.darAltaPaciente(
                request, UriComponentsBuilder.fromUriString("http://localhost")
        );

        assertEquals(HttpStatus.CREATED, response.getStatusCode());
        assertEquals(paciente, response.getBody());
        assertEquals("http://localhost/api/pacientes/21", response.getHeaders().getLocation().toString());
    }

    @Test
    void patchPasaLaSesionYElNuevoValorYDevuelveLaEspecialidad() {
        EspecialidadDTO especialidad = new EspecialidadDTO(3L, "Cardiología", "Descripción", true);
        when(catalogoService.configurarPasePrevio(ADMIN, 3L, true)).thenReturn(especialidad);

        var response = catalogoController.configurarPasePrevio(
                ADMIN, 3L, new ConfigurarPasePrevioRequest(true)
        );

        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertEquals(especialidad, response.getBody());
        verify(catalogoService).configurarPasePrevio(ADMIN, 3L, true);
    }

    @Test
    void patchPermiteDesactivarElPasePrevio() {
        EspecialidadDTO especialidad = new EspecialidadDTO(3L, "Cardiología", "Descripción", false);
        when(catalogoService.configurarPasePrevio(ADMIN, 3L, false)).thenReturn(especialidad);

        var response = catalogoController.configurarPasePrevio(
                ADMIN, 3L, new ConfigurarPasePrevioRequest(false)
        );

        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertEquals(especialidad, response.getBody());
        verify(catalogoService).configurarPasePrevio(ADMIN, 3L, false);
    }
}
