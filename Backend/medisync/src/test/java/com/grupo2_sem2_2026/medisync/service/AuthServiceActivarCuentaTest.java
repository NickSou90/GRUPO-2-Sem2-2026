package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.SesionAuthRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InOrder;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.inOrder;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** RF-27 — AuthService.activarCuenta (CU 3.3, cierre). */
@ExtendWith(MockitoExtension.class)
class AuthServiceActivarCuentaTest {

    private static final UUID AUTH_ID = UUID.fromString("2b8e4c1a-9f3d-4a6b-8c7e-1d2f3a4b5c6d");
    private static final SupabaseAuthIntegration.SesionDeCodigo SESION =
            new SupabaseAuthIntegration.SesionDeCodigo("jwt-activacion", AUTH_ID);

    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private SesionAuthRepository sesionAuthRepository;
    @Mock
    private SupabaseAuthIntegration supabaseAuthIntegration;
    @Mock
    private NotificacionService notificacionService;

    private AuthService authService;
    private Funcionario pendiente;

    @BeforeEach
    void setUp() {
        authService = new AuthService(usuarioRepository, sesionAuthRepository, supabaseAuthIntegration,
                notificacionService, new EnlacesFront("http://localhost:3000"), mock(DosPasosService.class));
        pendiente = new Funcionario();
        pendiente.setId(7L);
        pendiente.setActivo(false);
        pendiente.setAuthId(AUTH_ID);
    }

    @Test
    void activarCuenta_canjeaElCodigoDefineLaContraseñaActivaLaCuentaYCierraLaSesion() {
        when(supabaseAuthIntegration.verificarTokenActivacion("token-hash")).thenReturn(SESION);
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.<Usuario>of(pendiente));

        authService.activarCuenta(" token-hash ", "clave-123");

        assertTrue(pendiente.isActivo());
        verify(usuarioRepository).save(pendiente);
        InOrder orden = inOrder(supabaseAuthIntegration);
        orden.verify(supabaseAuthIntegration).verificarTokenActivacion("token-hash");
        orden.verify(supabaseAuthIntegration).actualizarPassword("jwt-activacion", "clave-123");
        orden.verify(supabaseAuthIntegration).cerrarSesion("jwt-activacion");
    }

    @Test
    void activarCuenta_contraseñaFaltanteOCortaNoConsumeElEnlace() {
        assertThrows(DatosInvalidosException.class, () -> authService.activarCuenta("token-hash", null));
        assertThrows(DatosInvalidosException.class, () -> authService.activarCuenta("token-hash", "12345"));
        verifyNoInteractions(supabaseAuthIntegration);
    }

    @Test
    void activarCuenta_sinTokenLanzaTokenInvalido() {
        assertThrows(TokenInvalidoException.class, () -> authService.activarCuenta(" ", "clave-123"));
        assertThrows(TokenInvalidoException.class, () -> authService.activarCuenta(null, "clave-123"));
        verifyNoInteractions(supabaseAuthIntegration);
    }

    @Test
    void activarCuenta_deUnaCuentaQueNoEstaEnElSistemaNoDefineContraseña() {
        when(supabaseAuthIntegration.verificarTokenActivacion("token-hash")).thenReturn(SESION);
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.empty());

        assertThrows(TokenInvalidoException.class, () -> authService.activarCuenta("token-hash", "clave-123"));
        verify(supabaseAuthIntegration, never()).actualizarPassword(anyString(), anyString());
        verify(usuarioRepository, never()).save(any());
    }

    @Test
    void activarCuenta_siSupabaseRechazaLaContraseñaLaCuentaSigueInactiva() {
        when(supabaseAuthIntegration.verificarTokenActivacion("token-hash")).thenReturn(SESION);
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.<Usuario>of(pendiente));
        doThrow(new DatosInvalidosException("La nueva contraseña no cumple los requisitos mínimos de seguridad."))
                .when(supabaseAuthIntegration).actualizarPassword("jwt-activacion", "clave-123");

        assertThrows(DatosInvalidosException.class, () -> authService.activarCuenta("token-hash", "clave-123"));
        assertFalse(pendiente.isActivo());
        verify(usuarioRepository, never()).save(any());
    }

    @Test
    void activarCuenta_siNoSePuedeCerrarLaSesionDeActivacionIgualTerminaBien() {
        when(supabaseAuthIntegration.verificarTokenActivacion("token-hash")).thenReturn(SESION);
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.<Usuario>of(pendiente));
        doThrow(new FallaServicioAuthException("caída")).when(supabaseAuthIntegration).cerrarSesion("jwt-activacion");

        assertDoesNotThrow(() -> authService.activarCuenta("token-hash", "clave-123"));
        assertTrue(pendiente.isActivo());
    }
}
