package com.grupo2_sem2_2026.medisync.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.TokenExpiradoException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

/**
 * Tests unitarios de {@link AuthService#validarSesion(String)} (CU 1.1): la
 * firma la verifica {@link SupabaseAuthIntegration#validarToken(String)}
 * (probada aparte); acá se prueba el formato del header y que el perfil y el
 * estado salgan de la tabla {@code usuario}. Sin Spring ni BD.
 */
@ExtendWith(MockitoExtension.class)
class AuthServiceValidarSesionTest {

    private static final UUID AUTH_ID = UUID.fromString("7d1f6a9e-3b2c-4f5d-8e9a-0b1c2d3e4f50");
    private static final String JWT = "header.payload.firma";

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private SupabaseAuthIntegration supabaseAuthIntegration;

    @InjectMocks
    private AuthService authService;

    @Test
    void sinTokenLanzaTokenInvalido() {
        assertThrows(TokenInvalidoException.class, () -> authService.validarSesion(null));
        verify(supabaseAuthIntegration, never()).validarToken(anyString());
    }

    @Test
    void esquemaDistintoDeBearerLanzaTokenInvalido() {
        assertThrows(TokenInvalidoException.class, () -> authService.validarSesion("Basic dXN1YXJpbw=="));
        verify(supabaseAuthIntegration, never()).validarToken(anyString());
    }

    @Test
    void bearerVacioLanzaTokenInvalido() {
        assertThrows(TokenInvalidoException.class, () -> authService.validarSesion("Bearer "));
        verify(supabaseAuthIntegration, never()).validarToken(anyString());
    }

    @Test
    void tokenValidoDevuelveElIdYElPerfilDeLaTablaUsuario() {
        when(supabaseAuthIntegration.validarToken(JWT)).thenReturn(sesionVerificada());
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.of(medico(true)));

        SesionDTO sesion = authService.validarSesion("Bearer " + JWT);

        assertThat(sesion.accessToken()).isEqualTo(JWT);
        assertThat(sesion.usuarioId()).isEqualTo("9");
        assertThat(sesion.perfil()).isEqualTo(Perfil.MEDICO);
        assertThat(sesion.email()).isEqualTo("medico@medisync.uy");
        assertThat(sesion.nombreCompleto()).isEqualTo("Ana Pérez");
    }

    @Test
    void tokenVencidoSePropagaComoTokenExpirado() {
        when(supabaseAuthIntegration.validarToken(JWT))
                .thenThrow(new TokenExpiradoException("El token de sesión está vencido."));

        assertThrows(TokenExpiradoException.class, () -> authService.validarSesion("Bearer " + JWT));
    }

    @Test
    void firmaInvalidaSePropagaComoTokenInvalido() {
        when(supabaseAuthIntegration.validarToken(JWT))
                .thenThrow(new TokenInvalidoException("El token de sesión no es válido."));

        assertThrows(TokenInvalidoException.class, () -> authService.validarSesion("Bearer " + JWT));
    }

    @Test
    void cuentaSinUsuarioEnLaBaseLanzaTokenInvalido() {
        when(supabaseAuthIntegration.validarToken(JWT)).thenReturn(sesionVerificada());
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.empty());

        assertThrows(TokenInvalidoException.class, () -> authService.validarSesion("Bearer " + JWT));
    }

    @Test
    void cuentaDadaDeBajaDejaDeAutenticarAunqueElTokenNoHayaVencido() {
        when(supabaseAuthIntegration.validarToken(JWT)).thenReturn(sesionVerificada());
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.of(medico(false)));

        assertThrows(TokenInvalidoException.class, () -> authService.validarSesion("Bearer " + JWT));
    }

    @Test
    void pacienteSinRegistroCompletoLanzaTokenInvalido() {
        Paciente paciente = new Paciente();
        paciente.setId(42L);
        paciente.setActivo(true);
        paciente.setRegistrado(false);
        when(supabaseAuthIntegration.validarToken(JWT)).thenReturn(sesionVerificada());
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.of(paciente));

        assertThrows(TokenInvalidoException.class, () -> authService.validarSesion("Bearer " + JWT));
    }

    @Test
    void subQueNoEsUuidLanzaTokenInvalido() {
        when(supabaseAuthIntegration.validarToken(JWT))
                .thenReturn(new SesionDTO(JWT, null, "no-es-uuid", null, null, null));

        assertThrows(TokenInvalidoException.class, () -> authService.validarSesion("Bearer " + JWT));
    }

    private SesionDTO sesionVerificada() {
        return new SesionDTO(JWT, null, AUTH_ID.toString(), "medico@medisync.uy", null, null);
    }

    private Usuario medico(boolean activo) {
        Medico medico = new Medico();
        medico.setId(9L);
        medico.setNombre("Ana");
        medico.setApellido("Pérez");
        medico.setCorreo("medico@medisync.uy");
        medico.setTipo(Perfil.MEDICO);
        medico.setActivo(activo);
        return medico;
    }
}
