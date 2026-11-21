package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.CambioPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.ResetPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.CredencialesInvalidasException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.PasswordActualIncorrectaException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.repository.SesionAuthRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InOrder;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.inOrder;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** RF-03 (cambiar contraseña) y RF-04 (recuperar contraseña) — AuthService. */
@ExtendWith(MockitoExtension.class)
class AuthServicePasswordTest {

    private static final SesionDTO SESION =
            new SesionDTO("jwt-actual", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    private static final SesionDTO VERIFICACION =
            new SesionDTO("jwt-verificacion", "refresh", "auth-id", "ana@example.uy", null, null);

    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private SesionAuthRepository sesionAuthRepository;
    @Mock
    private SupabaseAuthIntegration supabaseAuthIntegration;
    @Mock
    private NotificacionService notificacionService;

    private AuthService authService;

    @BeforeEach
    void setUp() {
        authService = new AuthService(usuarioRepository, sesionAuthRepository, supabaseAuthIntegration,
                notificacionService, new EnlacesFront("https://front.medisync.uy/"), mock(DosPasosService.class));
    }

    // ---------------------------------------------------------------- RF-03

    @Test
    void cambiarPassword_verificaLaActualYCambiaConElTokenDelUsuarioParaConservarSuSesion() {
        when(supabaseAuthIntegration.iniciarSesion("ana@example.uy", "vieja-123")).thenReturn(VERIFICACION);

        authService.cambiarPassword(SESION, new CambioPasswordRequest("vieja-123", "nueva-456"));

        InOrder orden = inOrder(supabaseAuthIntegration);
        orden.verify(supabaseAuthIntegration).iniciarSesion("ana@example.uy", "vieja-123");
        // Supabase cierra todas las sesiones salvo la del token con que se cambia la contraseña
        orden.verify(supabaseAuthIntegration).actualizarPassword("jwt-actual", "nueva-456");
    }

    @Test
    void cambiarPassword_conLaActualIncorrectaNoCambiaNada() {
        when(supabaseAuthIntegration.iniciarSesion("ana@example.uy", "mal-123"))
                .thenThrow(new CredencialesInvalidasException("El correo o la contraseña son incorrectos."));

        assertThrows(PasswordActualIncorrectaException.class, () ->
                authService.cambiarPassword(SESION, new CambioPasswordRequest("mal-123", "nueva-456")));
        verify(supabaseAuthIntegration, never()).actualizarPassword(anyString(), anyString());
    }

    @Test
    void cambiarPassword_datosInvalidosNoLlamanASupabase() {
        for (CambioPasswordRequest request : new CambioPasswordRequest[]{
                null,
                new CambioPasswordRequest(null, "nueva-456"),
                new CambioPasswordRequest("vieja-123", " "),
                new CambioPasswordRequest("vieja-123", "12345"),
                new CambioPasswordRequest("igual-123", "igual-123")}) {
            assertThrows(DatosInvalidosException.class, () -> authService.cambiarPassword(SESION, request));
        }
        verifyNoInteractions(supabaseAuthIntegration);
    }


    // ------------------------------------------------------- RF-04 (paso 1)

    @Test
    void solicitarRecuperacion_conCuentaEnviaElEnlaceAlFrontConElTokenCodificado() {
        when(supabaseAuthIntegration.generarTokenRecuperacion("ana@example.uy")).thenReturn(Optional.of("abc+/="));

        authService.solicitarRecuperacionPassword("  ana@example.uy ");

        verify(notificacionService).enviarCorreoRecuperacion("ana@example.uy",
                "https://front.medisync.uy/restablecer-password?token=abc%2B%2F%3D");
        // en la interfaz queda solo el aviso de que se envió (sin el enlace)
        verify(notificacionService).avisarRecuperacionEnviada("ana@example.uy");
    }

    @Test
    void solicitarRecuperacion_siFallaElAvisoDeLaInterfazElCorreoSaleIgualYNoInformaError() {
        when(supabaseAuthIntegration.generarTokenRecuperacion("ana@example.uy")).thenReturn(Optional.of("abc"));
        doThrow(new RuntimeException("base caída")).when(notificacionService)
                .avisarRecuperacionEnviada("ana@example.uy");

        assertDoesNotThrow(() -> authService.solicitarRecuperacionPassword("ana@example.uy"));
        verify(notificacionService).enviarCorreoRecuperacion(eq("ana@example.uy"), anyString());
    }

    @Test
    void solicitarRecuperacion_sinCuentaNoEnviaNadaYNoInformaError() {
        when(supabaseAuthIntegration.generarTokenRecuperacion("nadie@example.uy")).thenReturn(Optional.empty());

        assertDoesNotThrow(() -> authService.solicitarRecuperacionPassword("nadie@example.uy"));
        verifyNoInteractions(notificacionService);
    }

    @Test
    void solicitarRecuperacion_correoInvalidoResponde400SinLlamarASupabase() {
        for (String correo : new String[]{null, " ", "ana", "ana@example"}) {
            assertThrows(DatosInvalidosException.class, () -> authService.solicitarRecuperacionPassword(correo));
        }
        verifyNoInteractions(supabaseAuthIntegration, notificacionService);
    }

    // ------------------------------------------------------- RF-04 (paso 2)

    @Test
    void restablecer_canjeaElTokenCambiaLaContraseñaYCierraTodasLasSesiones() {
        when(supabaseAuthIntegration.verificarTokenRecuperacion("token-hash")).thenReturn("jwt-recuperacion");

        authService.restablecerPassword(new ResetPasswordRequest(" token-hash ", "nueva-456"));

        InOrder orden = inOrder(supabaseAuthIntegration);
        orden.verify(supabaseAuthIntegration).verificarTokenRecuperacion("token-hash");
        orden.verify(supabaseAuthIntegration).actualizarPassword("jwt-recuperacion", "nueva-456");
        orden.verify(supabaseAuthIntegration).cerrarTodasLasSesiones("jwt-recuperacion");
    }

    @Test
    void restablecer_conContraseñaCortaNoConsumeElEnlace() {
        assertThrows(DatosInvalidosException.class, () ->
                authService.restablecerPassword(new ResetPasswordRequest("token-hash", "12345")));
        assertThrows(DatosInvalidosException.class, () ->
                authService.restablecerPassword(new ResetPasswordRequest("token-hash", null)));
        verifyNoInteractions(supabaseAuthIntegration);
    }

    @Test
    void restablecer_sinTokenLanzaTokenInvalido() {
        assertThrows(TokenInvalidoException.class, () ->
                authService.restablecerPassword(new ResetPasswordRequest(" ", "nueva-456")));
        assertThrows(TokenInvalidoException.class, () -> authService.restablecerPassword(null));
        verifyNoInteractions(supabaseAuthIntegration);
    }
}
