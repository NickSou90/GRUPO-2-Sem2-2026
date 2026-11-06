package com.grupo2_sem2_2026.medisync.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.grupo2_sem2_2026.medisync.dto.LoginRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.CanalNoPermitidoException;
import com.grupo2_sem2_2026.medisync.exception.CredencialesInvalidasException;
import com.grupo2_sem2_2026.medisync.exception.CuentaDadaDeBajaException;
import com.grupo2_sem2_2026.medisync.exception.CuentaNoActivadaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.model.CanalAcceso;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.repository.SesionAuthRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

/**
 * Tests unitarios de {@link AuthService#iniciarSesion} (CU 1.1, flujo
 * principal y flujos alternativos A a D). Supabase Auth se mockea.
 */
@ExtendWith(MockitoExtension.class)
class AuthServiceIniciarSesionTest {

    private static final UUID AUTH_ID = UUID.fromString("2b8e4c1a-9f3d-4a6b-8c7e-1d2f3a4b5c6d");
    private static final LoginRequest CREDENCIALES = new LoginRequest(" ana@example.uy ", "Clave-2026");

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private SesionAuthRepository sesionAuthRepository;

    @Mock
    private SupabaseAuthIntegration supabaseAuthIntegration;

    @InjectMocks
    private AuthService authService;

    @Test
    void pacienteActivoIniciaSesionConLosTokensDeSupabaseYSuPerfil() {
        when(supabaseAuthIntegration.iniciarSesion("ana@example.uy", "Clave-2026")).thenReturn(sesionSupabase());
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.of(paciente(true, true)));

        SesionDTO sesion = authService.iniciarSesion(CREDENCIALES, CanalAcceso.MOVIL);

        assertThat(sesion.accessToken()).isEqualTo("access-jwt");
        assertThat(sesion.refreshToken()).isEqualTo("refresh-token");
        assertThat(sesion.usuarioId()).isEqualTo("42");
        assertThat(sesion.email()).isEqualTo("ana@example.uy");
        assertThat(sesion.nombreCompleto()).isEqualTo("Ana Pérez");
        assertThat(sesion.perfil()).isEqualTo(Perfil.PACIENTE);
    }

    @Test
    void funcionarioIniciaSesionDesdeLaWeb() {
        when(supabaseAuthIntegration.iniciarSesion("ana@example.uy", "Clave-2026")).thenReturn(sesionSupabase());
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.of(funcionario()));

        SesionDTO sesion = authService.iniciarSesion(CREDENCIALES, CanalAcceso.WEB);

        assertThat(sesion.perfil()).isEqualTo(Perfil.FUNCIONARIO);
        assertThat(sesion.usuarioId()).isEqualTo("7");
    }

    @Test
    void sinCorreoOContrasenaLanzaDatosInvalidosSinLlamarASupabase() {
        assertThrows(DatosInvalidosException.class,
                () -> authService.iniciarSesion(new LoginRequest(" ", "clave"), CanalAcceso.WEB));
        assertThrows(DatosInvalidosException.class,
                () -> authService.iniciarSesion(new LoginRequest("ana@example.uy", null), CanalAcceso.WEB));
        assertThrows(DatosInvalidosException.class, () -> authService.iniciarSesion(null, CanalAcceso.WEB));
        verify(supabaseAuthIntegration, never()).iniciarSesion(anyString(), anyString());
    }

    @Test
    void flujoAlternativoA_credencialesIncorrectasSePropagan() {
        when(supabaseAuthIntegration.iniciarSesion("ana@example.uy", "Clave-2026"))
                .thenThrow(new CredencialesInvalidasException("El correo o la contraseña son incorrectos."));

        assertThrows(CredencialesInvalidasException.class,
                () -> authService.iniciarSesion(CREDENCIALES, CanalAcceso.WEB));
    }

    @Test
    void cuentaDeSupabaseSinUsuarioEnLaBaseSeInformaComoCredencialesIncorrectas() {
        when(supabaseAuthIntegration.iniciarSesion("ana@example.uy", "Clave-2026")).thenReturn(sesionSupabase());
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.empty());

        assertThrows(CredencialesInvalidasException.class,
                () -> authService.iniciarSesion(CREDENCIALES, CanalAcceso.WEB));
    }

    @Test
    void flujoAlternativoB_correoSinConfirmarEnSupabaseSePropaga() {
        when(supabaseAuthIntegration.iniciarSesion("ana@example.uy", "Clave-2026"))
                .thenThrow(new CuentaNoActivadaException("La cuenta todavía no fue activada."));

        assertThrows(CuentaNoActivadaException.class,
                () -> authService.iniciarSesion(CREDENCIALES, CanalAcceso.WEB));
    }

    @Test
    void flujoAlternativoB_pacienteSinRegistroCompletoLanzaCuentaNoActivada() {
        when(supabaseAuthIntegration.iniciarSesion("ana@example.uy", "Clave-2026")).thenReturn(sesionSupabase());
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.of(paciente(true, false)));

        assertThrows(CuentaNoActivadaException.class,
                () -> authService.iniciarSesion(CREDENCIALES, CanalAcceso.WEB));
    }

    @Test
    void flujoAlternativoC_cuentaDadaDeBajaLanzaCuentaDadaDeBaja() {
        when(supabaseAuthIntegration.iniciarSesion("ana@example.uy", "Clave-2026")).thenReturn(sesionSupabase());
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.of(paciente(false, true)));

        assertThrows(CuentaDadaDeBajaException.class,
                () -> authService.iniciarSesion(CREDENCIALES, CanalAcceso.WEB));
    }

    @Test
    void flujoAlternativoD_perfilInternoDesdeLaAppMovilLanzaCanalNoPermitido() {
        when(supabaseAuthIntegration.iniciarSesion("ana@example.uy", "Clave-2026")).thenReturn(sesionSupabase());
        when(usuarioRepository.buscarPorAuthId(AUTH_ID)).thenReturn(Optional.of(funcionario()));

        assertThrows(CanalNoPermitidoException.class,
                () -> authService.iniciarSesion(CREDENCIALES, CanalAcceso.MOVIL));
    }

    private SesionDTO sesionSupabase() {
        return new SesionDTO("access-jwt", "refresh-token", AUTH_ID.toString(), "ana@example.uy", null, null);
    }

    private Paciente paciente(boolean activo, boolean registrado) {
        Paciente paciente = new Paciente();
        paciente.setId(42L);
        paciente.setNombre("Ana");
        paciente.setApellido("Pérez");
        paciente.setCorreo("ana@example.uy");
        paciente.setTipo(Perfil.PACIENTE);
        paciente.setActivo(activo);
        paciente.setRegistrado(registrado);
        return paciente;
    }

    private Funcionario funcionario() {
        Funcionario funcionario = new Funcionario();
        funcionario.setId(7L);
        funcionario.setNombre("Luis");
        funcionario.setApellido("Gómez");
        funcionario.setCorreo("luis@medisync.uy");
        funcionario.setTipo(Perfil.FUNCIONARIO);
        funcionario.setActivo(true);
        return funcionario;
    }
}
