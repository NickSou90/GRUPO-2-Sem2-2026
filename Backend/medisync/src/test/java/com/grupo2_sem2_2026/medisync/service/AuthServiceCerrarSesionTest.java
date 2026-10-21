package com.grupo2_sem2_2026.medisync.service;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.repository.SesionAuthRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

/** Tests unitarios de {@link AuthService#cerrarSesion(String)} (RF-02). */
@ExtendWith(MockitoExtension.class)
class AuthServiceCerrarSesionTest {

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private SesionAuthRepository sesionAuthRepository;

    @Mock
    private SupabaseAuthIntegration supabaseAuthIntegration;

    @InjectMocks
    private AuthService authService;

    @Test
    void cerrarSesionRevocaLaSesionEnSupabase() {
        authService.cerrarSesion("access-jwt");

        verify(supabaseAuthIntegration).cerrarSesion("access-jwt");
    }

    @Test
    void sinTokenLanzaTokenInvalidoSinLlamarASupabase() {
        assertThrows(TokenInvalidoException.class, () -> authService.cerrarSesion(" "));
        assertThrows(TokenInvalidoException.class, () -> authService.cerrarSesion(null));
        verify(supabaseAuthIntegration, never()).cerrarSesion(anyString());
    }
}
