package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.LoginRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.CanalAcceso;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class AutentificacionControllerTest {

    private static final LoginRequest CREDENCIALES = new LoginRequest("ana@example.uy", "Clave-2026");
    private static final SesionDTO SESION =
            new SesionDTO("access-jwt", "refresh-token", "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);

    @Mock
    private AuthService authService;

    @InjectMocks
    private AutentificacionController autentificacionController;

    @Test
    void loginSinHeaderDeCanalSeTrataComoWeb() {
        when(authService.iniciarSesion(CREDENCIALES, CanalAcceso.WEB)).thenReturn(SESION);

        var response = autentificacionController.iniciarSesion(CREDENCIALES, null);

        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertEquals(SESION, response.getBody());
    }

    @Test
    void loginDesdeLaAppMovilPasaElCanalSinImportarMayusculas() {
        when(authService.iniciarSesion(CREDENCIALES, CanalAcceso.MOVIL)).thenReturn(SESION);

        var response = autentificacionController.iniciarSesion(CREDENCIALES, "movil");

        assertEquals(SESION, response.getBody());
        verify(authService).iniciarSesion(CREDENCIALES, CanalAcceso.MOVIL);
    }

    @Test
    void canalDesconocidoLanzaDatosInvalidos() {
        assertThrows(DatosInvalidosException.class,
                () -> autentificacionController.iniciarSesion(CREDENCIALES, "tablet"));
        verify(authService, never()).iniciarSesion(any(), any());
    }

    @Test
    void sessionDevuelveLaSesionYaAutenticadaSinRevalidarElToken() {
        var response = autentificacionController.obtenerSesion(SESION);

        assertEquals(SESION, response.getBody());
        verifyNoInteractions(authService);
    }

    @Test
    void logoutCierraLaSesionDelTokenAutenticadoYResponde204() {
        var response = autentificacionController.cerrarSesion(SESION);

        assertEquals(HttpStatus.NO_CONTENT, response.getStatusCode());
        verify(authService).cerrarSesion("access-jwt");
    }
}
