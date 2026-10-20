package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteResponse;
import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.repository.PacienteRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class RegistroPacienteTest {

    private static final UUID SUPABASE_USER_ID = UUID.fromString("550e8400-e29b-41d4-a716-446655440000");

    @Mock
    private PacienteRepository pacienteRepository;

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private SupabaseAuthIntegration supabaseAuthIntegration;

    @InjectMocks
    private UsuarioService usuarioService;

    @Test
    void registraPacienteDelPadronYDevuelveSusDatos() {
        Paciente paciente = pacienteEnPadron();
        when(pacienteRepository.buscarPorCi("11111111")).thenReturn(Optional.of(paciente));
        when(usuarioRepository.existsByEmail("ana.perez@example.uy")).thenReturn(false);
        when(supabaseAuthIntegration.registrarCuenta("ana.perez@example.uy", "Passw0rd!"))
                .thenReturn(SUPABASE_USER_ID);
        when(usuarioRepository.save(any(Paciente.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));

        RegistroPacienteResponse response = usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!")
        );

        ArgumentCaptor<Paciente> pacienteGuardado = ArgumentCaptor.forClass(Paciente.class);
        verify(usuarioRepository).save(pacienteGuardado.capture());
        verify(supabaseAuthIntegration).registrarCuenta("ana.perez@example.uy", "Passw0rd!");
        assertTrue(pacienteGuardado.getValue().isActivo());
        assertTrue(pacienteGuardado.getValue().isRegistrado());
        assertEquals(SUPABASE_USER_ID, pacienteGuardado.getValue().getAuthId());
        assertEquals("ana.perez@example.uy", pacienteGuardado.getValue().getCorreo());
        assertEquals(42L, response.usuarioId());
        assertEquals("Ana", response.nombre());
        assertEquals("Pérez", response.apellido());
        assertEquals("ana.perez@example.uy", response.email());
    }

    @Test
    void rechazaCiQueNoEstaEnElPadronAntesDeLlamarSupabase() {
        when(pacienteRepository.buscarPorCi("11111111")).thenReturn(Optional.empty());

        assertThrows(PacienteInexistenteException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!")
        ));

        verifyNoInteractions(supabaseAuthIntegration);
        verify(usuarioRepository, never()).save(any(Paciente.class));
    }

    @Test
    void rechazaCorreoConCuentaExistente() {
        when(pacienteRepository.buscarPorCi("11111111")).thenReturn(Optional.of(pacienteEnPadron()));
        when(usuarioRepository.existsByEmail("ana.perez@example.uy")).thenReturn(true);

        assertThrows(CuentaYaRegistradaException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!")
        ));

        verifyNoInteractions(supabaseAuthIntegration);
        verify(usuarioRepository, never()).save(any(Paciente.class));
    }

    @Test
    void rechazaPacienteQueYaCompletoElRegistro() {
        Paciente paciente = pacienteEnPadron();
        paciente.setRegistrado(true);
        when(pacienteRepository.buscarPorCi("11111111")).thenReturn(Optional.of(paciente));

        assertThrows(CuentaYaRegistradaException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!")
        ));

        verifyNoInteractions(supabaseAuthIntegration);
        verify(usuarioRepository, never()).save(any(Paciente.class));
    }

    @Test
    void noPersisteElRegistroLocalSiFallaSupabase() {
        when(pacienteRepository.buscarPorCi("11111111")).thenReturn(Optional.of(pacienteEnPadron()));
        when(usuarioRepository.existsByEmail("ana.perez@example.uy")).thenReturn(false);
        doThrow(new FallaServicioAuthException("Falla de proveedor"))
                .when(supabaseAuthIntegration)
                .registrarCuenta("ana.perez@example.uy", "Passw0rd!");

        assertThrows(FallaServicioAuthException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!")
        ));

        verify(usuarioRepository, never()).save(any(Paciente.class));
    }

    @Test
    void rechazaDatosInvalidosAntesDeConsultarElPadron() {
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("ci-invalida", "email-invalido", "")
        ));

        verifyNoInteractions(usuarioRepository, supabaseAuthIntegration);
    }

    @Test
    void rechazaRequestNuloAntesDeConsultarDependencias() {
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(null));

        verifyNoInteractions(pacienteRepository, usuarioRepository, supabaseAuthIntegration);
    }

    @Test
    void rechazaCadaCampoObligatorioSiFalta() {
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest(null, "ana.perez@example.uy", "Passw0rd!")
        ));
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", null, "Passw0rd!")
        ));
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", null)
        ));
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "   ")
        ));

        verifyNoInteractions(pacienteRepository, usuarioRepository, supabaseAuthIntegration);
    }

    @Test
    void rechazaCedulasFueraDeLongitudPermitida() {
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("123456", "ana.perez@example.uy", "Passw0rd!")
        ));
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("123456789", "ana.perez@example.uy", "Passw0rd!")
        ));

        verifyNoInteractions(pacienteRepository, usuarioRepository, supabaseAuthIntegration);
    }

    @Test
    void rechazaEmailMayorAlMaximoPermitido() {
        String emailDemasiadoLargo = "a".repeat(244) + "@example.uy";

        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", emailDemasiadoLargo, "Passw0rd!")
        ));

        verifyNoInteractions(pacienteRepository, usuarioRepository, supabaseAuthIntegration);
    }

    @Test
    void normalizaCiYEmailAntesDeConsultarYGuardar() {
        Paciente paciente = pacienteEnPadron();
        when(pacienteRepository.buscarPorCi("11111111")).thenReturn(Optional.of(paciente));
        when(usuarioRepository.existsByEmail("ana.perez@example.uy")).thenReturn(false);
        when(supabaseAuthIntegration.registrarCuenta("ana.perez@example.uy", "Passw0rd!"))
                .thenReturn(SUPABASE_USER_ID);
        when(usuarioRepository.save(paciente)).thenReturn(paciente);

        RegistroPacienteResponse response = usuarioService.registrarPaciente(
                new RegistroPacienteRequest(" 11111111 ", " ana.perez@example.uy ", "Passw0rd!")
        );

        verify(pacienteRepository).buscarPorCi("11111111");
        verify(usuarioRepository).existsByEmail("ana.perez@example.uy");
        verify(supabaseAuthIntegration).registrarCuenta("ana.perez@example.uy", "Passw0rd!");
        assertEquals("ana.perez@example.uy", response.email());
    }

    @Test
    void noGuardaSiElRepositorioNoDevuelvePacientePersistido() {
        Paciente paciente = pacienteEnPadron();
        when(pacienteRepository.buscarPorCi("11111111")).thenReturn(Optional.of(paciente));
        when(usuarioRepository.existsByEmail("ana.perez@example.uy")).thenReturn(false);
        when(supabaseAuthIntegration.registrarCuenta("ana.perez@example.uy", "Passw0rd!"))
                .thenReturn(SUPABASE_USER_ID);
        when(usuarioRepository.save(paciente)).thenReturn(null);

        assertThrows(IllegalStateException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!")
        ));
    }

    private Paciente pacienteEnPadron() {
        Paciente paciente = new Paciente();
        paciente.setId(42L);
        paciente.setDni(11111111);
        paciente.setNombre("Ana");
        paciente.setApellido("Pérez");
        paciente.setRegistrado(false);
        paciente.setActivo(false);
        return paciente;
    }
}
