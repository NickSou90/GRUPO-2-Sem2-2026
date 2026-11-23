package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.LoginRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.CanalAcceso;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.dto.CodigoDosPasosRequest;
import com.grupo2_sem2_2026.medisync.dto.EstadoDosPasosDTO;
import com.grupo2_sem2_2026.medisync.dto.PasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.SegundoPasoRequeridoDTO;
import com.grupo2_sem2_2026.medisync.exception.SegundoPasoRequeridoException;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.DosPasosService;
import com.grupo2_sem2_2026.medisync.service.UsoCanalService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doThrow;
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

    @Mock
    private DosPasosService dosPasosService;

    @Mock
    private UsoCanalService usoCanalService;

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
    void loginDePacienteRegistraElCanalUsado() {
        when(authService.iniciarSesion(CREDENCIALES, CanalAcceso.MOVIL)).thenReturn(SESION);

        autentificacionController.iniciarSesion(CREDENCIALES, "MOVIL");

        verify(usoCanalService).registrarAcceso(42L, CanalAcceso.MOVIL);
    }

    @Test
    void loginDeOtroPerfilNoRegistraCanal() {
        SesionDTO admin = new SesionDTO("jwt", "r", "7", "a@medisync.uy", "Admin", Perfil.ADMINISTRADOR);
        when(authService.iniciarSesion(CREDENCIALES, CanalAcceso.WEB)).thenReturn(admin);

        autentificacionController.iniciarSesion(CREDENCIALES, null);

        verifyNoInteractions(usoCanalService);
    }

    @Test
    void siFallaElRegistroDelCanalElLoginIgualResponde() {
        when(authService.iniciarSesion(CREDENCIALES, CanalAcceso.WEB)).thenReturn(SESION);
        doThrow(new IllegalStateException("base caída")).when(usoCanalService).registrarAcceso(42L, CanalAcceso.WEB);

        var response = autentificacionController.iniciarSesion(CREDENCIALES, "WEB");

        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertEquals(SESION, response.getBody());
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

    // ------------------------------------------------ verificación en dos pasos

    @Test
    void loginQueEsperaElCodigoRespondeAccepted() {
        var response = autentificacionController.handleSegundoPasoRequerido(
                new SegundoPasoRequeridoException("a***@example.uy"));

        assertEquals(HttpStatus.ACCEPTED, response.getStatusCode());
        assertEquals(new SegundoPasoRequeridoDTO(true, "a***@example.uy"), response.getBody());
    }

    @Test
    void estadoDosPasosDevuelveSiEstaActiva() {
        when(dosPasosService.estaActiva(SESION)).thenReturn(true);

        assertEquals(new EstadoDosPasosDTO(true), autentificacionController.estadoDosPasos(SESION).getBody());
    }

    @Test
    void solicitarActivacionRespondeAcceptedConElCorreoOculto() {
        when(dosPasosService.solicitarActivacion(SESION, "Clave-2026")).thenReturn("a***@example.uy");

        var response = autentificacionController.solicitarActivacionDosPasos(SESION, new PasswordRequest("Clave-2026"));

        assertEquals(HttpStatus.ACCEPTED, response.getStatusCode());
        assertEquals("a***@example.uy", response.getBody().correo());
    }

    @Test
    void activarYDesactivarResponden204() {
        assertEquals(HttpStatus.NO_CONTENT,
                autentificacionController.activarDosPasos(SESION, new CodigoDosPasosRequest("123456")).getStatusCode());
        assertEquals(HttpStatus.NO_CONTENT,
                autentificacionController.desactivarDosPasos(SESION, new PasswordRequest("Clave-2026")).getStatusCode());

        verify(dosPasosService).activar(SESION, "123456");
        verify(dosPasosService).desactivar(SESION, "Clave-2026");
    }

    @Test
    void sinCuerpoPasaNullYElServicioDecide() {
        autentificacionController.activarDosPasos(SESION, null);

        verify(dosPasosService).activar(SESION, null);
    }
}
