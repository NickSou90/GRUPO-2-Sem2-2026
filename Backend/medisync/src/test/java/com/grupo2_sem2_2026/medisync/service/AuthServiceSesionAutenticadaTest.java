package com.grupo2_sem2_2026.medisync.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.SesionAuthRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.oauth2.jwt.Jwt;

/**
 * Tests unitarios de {@link AuthService#sesionAutenticada(Jwt)} (CU 1.1 y
 * RF-02): la regla única de "sesión válida" que aplica la cadena de seguridad
 * sobre un JWT ya verificado. La firma, el emisor, la audiencia y la expiración
 * se prueban con tokens firmados en {@code SupabaseAuthIntegrationSinRedTest}.
 * Sin Spring ni BD.
 */
@ExtendWith(MockitoExtension.class)
class AuthServiceSesionAutenticadaTest {

    private static final UUID AUTH_ID = UUID.fromString("7d1f6a9e-3b2c-4f5d-8e9a-0b1c2d3e4f50");
    private static final UUID SESSION_ID = UUID.fromString("5f0c2d1e-7a3b-4c9d-8e1f-2a3b4c5d6e7f");
    private static final String TOKEN = "header.payload.firma";

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private SesionAuthRepository sesionAuthRepository;

    @Mock
    private SupabaseAuthIntegration supabaseAuthIntegration;

    @Mock
    private DosPasosService dosPasosService;

    @InjectMocks
    private AuthService authService;

    @Test
    void sesionAbiertaDevuelveElIdYElPerfilDeLaTablaUsuario() {
        when(sesionAuthRepository.existe(SESSION_ID)).thenReturn(true);
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.of(medico(true)));

        SesionDTO sesion = authService.sesionAutenticada(jwt(AUTH_ID.toString(), SESSION_ID.toString()));

        assertThat(sesion.accessToken()).isEqualTo(TOKEN);
        assertThat(sesion.usuarioId()).isEqualTo("9");
        assertThat(sesion.perfil()).isEqualTo(Perfil.MEDICO);
        assertThat(sesion.email()).isEqualTo("medico@medisync.uy");
        assertThat(sesion.nombreCompleto()).isEqualTo("Ana Pérez");
    }

    @Test
    void rf02_sesionCerradaLanzaTokenInvalidoAunqueElTokenNoHayaVencido() {
        when(sesionAuthRepository.existe(SESSION_ID)).thenReturn(false);

        TokenInvalidoException error = assertThrows(TokenInvalidoException.class,
                () -> authService.sesionAutenticada(jwt(AUTH_ID.toString(), SESSION_ID.toString())));
        assertThat(error.getMessage()).isEqualTo("La sesión fue cerrada o ya no es válida.");
        verify(usuarioRepository, never()).buscarPorAuthId(any());
    }

    @Test
    void tokenSinSessionIdLanzaTokenInvalido() {
        assertThrows(TokenInvalidoException.class,
                () -> authService.sesionAutenticada(jwt(AUTH_ID.toString(), null)));
        verify(sesionAuthRepository, never()).existe(any());
    }

    @Test
    void cuentaSinUsuarioEnLaBaseLanzaTokenInvalido() {
        when(sesionAuthRepository.existe(SESSION_ID)).thenReturn(true);
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.empty());

        assertThrows(TokenInvalidoException.class,
                () -> authService.sesionAutenticada(jwt(AUTH_ID.toString(), SESSION_ID.toString())));
    }

    @Test
    void cuentaDadaDeBajaDejaDeAutenticarAunqueElTokenNoHayaVencido() {
        when(sesionAuthRepository.existe(SESSION_ID)).thenReturn(true);
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.of(medico(false)));

        assertThrows(TokenInvalidoException.class,
                () -> authService.sesionAutenticada(jwt(AUTH_ID.toString(), SESSION_ID.toString())));
    }

    @Test
    void conVerificacionEnDosPasosUnaSesionSinCodigoNoAutentica() {
        var medico = medico(true);
        medico.setDosPasosActivo(true);
        when(sesionAuthRepository.existe(SESSION_ID)).thenReturn(true);
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.of(medico));
        when(dosPasosService.sesionVerificada(SESSION_ID)).thenReturn(false);

        TokenInvalidoException error = assertThrows(TokenInvalidoException.class,
                () -> authService.sesionAutenticada(jwt(AUTH_ID.toString(), SESSION_ID.toString())));
        assertThat(error.getMessage()).isEqualTo("La sesión no completó la verificación en dos pasos.");
    }

    @Test
    void conVerificacionEnDosPasosLaSesionVerificadaAutentica() {
        var medico = medico(true);
        medico.setDosPasosActivo(true);
        when(sesionAuthRepository.existe(SESSION_ID)).thenReturn(true);
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.of(medico));
        when(dosPasosService.sesionVerificada(SESSION_ID)).thenReturn(true);

        assertThat(authService.sesionAutenticada(jwt(AUTH_ID.toString(), SESSION_ID.toString()))).isNotNull();
    }

    @Test
    void pacienteSinRegistroCompletoLanzaTokenInvalido() {
        Paciente paciente = new Paciente();
        paciente.setId(42L);
        paciente.setActivo(true);
        paciente.setRegistrado(false);
        when(sesionAuthRepository.existe(SESSION_ID)).thenReturn(true);
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.of(paciente));

        assertThrows(TokenInvalidoException.class,
                () -> authService.sesionAutenticada(jwt(AUTH_ID.toString(), SESSION_ID.toString())));
    }

    @Test
    void subQueNoEsUuidLanzaTokenInvalido() {
        when(sesionAuthRepository.existe(SESSION_ID)).thenReturn(true);

        assertThrows(TokenInvalidoException.class,
                () -> authService.sesionAutenticada(jwt("no-es-uuid", SESSION_ID.toString())));
        verify(usuarioRepository, never()).buscarPorAuthId(any());
    }

    private static Jwt jwt(String sub, String sessionId) {
        Jwt.Builder builder = Jwt.withTokenValue(TOKEN)
                .header("alg", "RS256")
                .subject(sub)
                .claim("email", "medico@medisync.uy")
                .issuedAt(Instant.now())
                .expiresAt(Instant.now().plusSeconds(3600));
        if (sessionId != null) {
            builder.claim("session_id", sessionId);
        }
        return builder.build();
    }

    private static Usuario medico(boolean activo) {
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
