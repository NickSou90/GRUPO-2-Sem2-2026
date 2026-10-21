package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.ReporteImportacionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.CatalogoService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.mock.web.MockMultipartFile;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class CsvImportControllerTest {

    @Mock
    private CatalogoService catalogoService;

    @Mock
    private AuthService authService;

    @InjectMocks
    private CsvImportController csvImportController;

    @Test
    void exponeFormatosCsvEnElOrdenAcordadoSoloAlAdministrador() {
        when(authService.validarSesion("Bearer token")).thenReturn(sesionAdministrador());

        var response = csvImportController.listarFormatos("Bearer token");

        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertEquals(List.of(
                List.of("nombre", "descripcion", "requierePase"),
                List.of("cedula", "nombre", "apellido", "email"),
                List.of("numero", "piso")
        ), response.getBody().stream().map(esquema -> esquema.columnas()).toList());
    }

    @Test
    void rechazaLaImportacionSiElActorNoEsAdministrador() {
        when(authService.validarSesion("Bearer token"))
                .thenReturn(new SesionDTO("token", null, "10", null, null, Perfil.FUNCIONARIO));
        MockMultipartFile archivo = new MockMultipartFile(
                "archivo", "especialidades.csv", "text/csv", "nombre,descripcion,requierePase".getBytes()
        );

        assertThrows(AccesoNoAutorizadoException.class,
                () -> csvImportController.importarEspecialidades("Bearer token", archivo));

        verify(catalogoService, never()).importarEspecialidadesCsv(archivo);
    }

    @Test
    void importaConsultoriosYDevuelveElReporte() {
        when(authService.validarSesion("Bearer token")).thenReturn(sesionAdministrador());
        MockMultipartFile archivo = new MockMultipartFile(
                "archivo", "consultorios.csv", "text/csv", "numero,piso\n12,3".getBytes()
        );
        ReporteImportacionDTO reporte = new ReporteImportacionDTO(1, 1, List.of());
        when(catalogoService.importarConsultoriosCsv(archivo)).thenReturn(reporte);

        var response = csvImportController.importarConsultorios("Bearer token", archivo);

        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertEquals(reporte, response.getBody());
        verify(catalogoService).importarConsultoriosCsv(archivo);
    }

    private SesionDTO sesionAdministrador() {
        return new SesionDTO("token", null, "1", null, null, Perfil.ADMINISTRADOR);
    }
}
