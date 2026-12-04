package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteResponse;
import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.dao.DataAccessResourceFailureException;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.hibernate.exception.ConstraintViolationException;

import java.time.Clock;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.Optional;
import java.util.UUID;
import java.sql.SQLException;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.mockito.Mockito.inOrder;

@ExtendWith(MockitoExtension.class)
class RegistroPacienteTest {

    private static final UUID SUPABASE_USER_ID = UUID.fromString("550e8400-e29b-41d4-a716-446655440000");

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private SupabaseAuthIntegration supabaseAuthIntegration;

    @InjectMocks
    private UsuarioService usuarioService;

    @Test
    void registraPacienteDelPadronYDevuelveSusDatos() {
        Paciente paciente = pacienteEnPadron();
        when(usuarioRepository.bloquearPacientePorCiParaRegistro("11111111")).thenReturn(Optional.of(paciente));
        when(usuarioRepository.existsByEmailEnOtroUsuario("ana.perez@example.uy", 42L)).thenReturn(false);
        when(supabaseAuthIntegration.registrarCuenta("ana.perez@example.uy", "Passw0rd!"))
                .thenReturn(SUPABASE_USER_ID);
        when(usuarioRepository.saveAndFlush(any(Paciente.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));

        RegistroPacienteResponse response = usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!", true)
        );

        ArgumentCaptor<Paciente> pacienteGuardado = ArgumentCaptor.forClass(Paciente.class);
        verify(usuarioRepository).saveAndFlush(pacienteGuardado.capture());
        verify(supabaseAuthIntegration).registrarCuenta("ana.perez@example.uy", "Passw0rd!");
        assertTrue(pacienteGuardado.getValue().isActivo());
        assertTrue(pacienteGuardado.getValue().isRegistrado());
        assertEquals(SUPABASE_USER_ID, pacienteGuardado.getValue().getAuthId());
        assertEquals("ana.perez@example.uy", pacienteGuardado.getValue().getCorreo());
        assertEquals(42L, response.usuarioId());
        assertEquals("Ana", response.nombre());
        assertEquals("Pérez", response.apellido());
        assertEquals("ana.perez@example.uy", response.email());
        var orden = inOrder(usuarioRepository, supabaseAuthIntegration);
        orden.verify(usuarioRepository).bloquearPacientePorCiParaRegistro("11111111");
        orden.verify(usuarioRepository).existsByEmailEnOtroUsuario("ana.perez@example.uy", 42L);
        orden.verify(supabaseAuthIntegration).registrarCuenta("ana.perez@example.uy", "Passw0rd!");
        orden.verify(usuarioRepository).saveAndFlush(paciente);
        verify(supabaseAuthIntegration, never()).eliminarCuenta(any());
    }

    @Test
    void rechazaCiQueNoEstaEnElPadronAntesDeLlamarSupabase() {
        when(usuarioRepository.bloquearPacientePorCiParaRegistro("11111111")).thenReturn(Optional.empty());

        assertThrows(PacienteInexistenteException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!", true)
        ));

        verifyNoInteractions(supabaseAuthIntegration);
        verify(usuarioRepository, never()).save(any(Paciente.class));
    }

    @Test
    void rechazaCorreoConCuentaExistente() {
        when(usuarioRepository.bloquearPacientePorCiParaRegistro("11111111")).thenReturn(Optional.of(pacienteEnPadron()));
        when(usuarioRepository.existsByEmailEnOtroUsuario("ana.perez@example.uy", 42L)).thenReturn(true);

        assertThrows(CuentaYaRegistradaException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!", true)
        ));

        verifyNoInteractions(supabaseAuthIntegration);
        verify(usuarioRepository, never()).save(any(Paciente.class));
    }

    @Test
    void rechazaPacienteQueYaCompletoElRegistro() {
        Paciente paciente = pacienteEnPadron();
        paciente.setRegistrado(true);
        when(usuarioRepository.bloquearPacientePorCiParaRegistro("11111111")).thenReturn(Optional.of(paciente));

        assertThrows(CuentaYaRegistradaException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!", true)
        ));

        verifyNoInteractions(supabaseAuthIntegration);
        verify(usuarioRepository, never()).save(any(Paciente.class));
    }

    @Test
    void noPersisteElRegistroLocalSiFallaSupabase() {
        when(usuarioRepository.bloquearPacientePorCiParaRegistro("11111111")).thenReturn(Optional.of(pacienteEnPadron()));
        when(usuarioRepository.existsByEmailEnOtroUsuario("ana.perez@example.uy", 42L)).thenReturn(false);
        doThrow(new FallaServicioAuthException("Falla de proveedor"))
                .when(supabaseAuthIntegration)
                .registrarCuenta("ana.perez@example.uy", "Passw0rd!");

        assertThrows(FallaServicioAuthException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!", true)
        ));

        verify(usuarioRepository, never()).save(any(Paciente.class));
    }

    @Test
    void rechazaDatosInvalidosAntesDeConsultarElPadron() {
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("ci-invalida", "email-invalido", "", true)
        ));

        verifyNoInteractions(supabaseAuthIntegration);
    }

    @Test
    void rechazaRequestNuloAntesDeConsultarDependencias() {
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(null));

        verifyNoInteractions(usuarioRepository, supabaseAuthIntegration);
    }

    @Test
    void rechazaCadaCampoObligatorioSiFalta() {
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest(null, "ana.perez@example.uy", "Passw0rd!", true)
        ));
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", null, "Passw0rd!", true)
        ));
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", null, true)
        ));
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "   ", true)
        ));

        verifyNoInteractions(usuarioRepository, supabaseAuthIntegration);
    }

    @Test
    void rechazaCedulasFueraDeLongitudPermitida() {
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("123456", "ana.perez@example.uy", "Passw0rd!", true)
        ));
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("123456789", "ana.perez@example.uy", "Passw0rd!", true)
        ));

        verifyNoInteractions(usuarioRepository, supabaseAuthIntegration);
    }

    @Test
    void rechazaEmailMayorAlMaximoPermitido() {
        String emailDemasiadoLargo = "a".repeat(244) + "@example.uy";

        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", emailDemasiadoLargo, "Passw0rd!", true)
        ));

        verifyNoInteractions(usuarioRepository, supabaseAuthIntegration);
    }

    @Test
    void normalizaCiYEmailAntesDeConsultarYGuardar() {
        Paciente paciente = pacienteEnPadron();
        when(usuarioRepository.bloquearPacientePorCiParaRegistro("11111111")).thenReturn(Optional.of(paciente));
        when(usuarioRepository.existsByEmailEnOtroUsuario("ana.perez@example.uy", 42L)).thenReturn(false);
        when(supabaseAuthIntegration.registrarCuenta("ana.perez@example.uy", "Passw0rd!"))
                .thenReturn(SUPABASE_USER_ID);
        when(usuarioRepository.saveAndFlush(paciente)).thenReturn(paciente);

        RegistroPacienteResponse response = usuarioService.registrarPaciente(
                new RegistroPacienteRequest(" 11111111 ", " Ana.Perez@Example.UY ", "Passw0rd!", true)
        );

        verify(usuarioRepository).bloquearPacientePorCiParaRegistro("11111111");
        verify(usuarioRepository).existsByEmailEnOtroUsuario("ana.perez@example.uy", 42L);
        verify(supabaseAuthIntegration).registrarCuenta("ana.perez@example.uy", "Passw0rd!");
        assertEquals("ana.perez@example.uy", response.email());
    }

    @Test
    void noGuardaSiElRepositorioNoDevuelvePacientePersistido() {
        Paciente paciente = pacienteEnPadron();
        when(usuarioRepository.bloquearPacientePorCiParaRegistro("11111111")).thenReturn(Optional.of(paciente));
        when(usuarioRepository.existsByEmailEnOtroUsuario("ana.perez@example.uy", 42L)).thenReturn(false);
        when(supabaseAuthIntegration.registrarCuenta("ana.perez@example.uy", "Passw0rd!"))
                .thenReturn(SUPABASE_USER_ID);
        when(usuarioRepository.saveAndFlush(paciente)).thenReturn(null);

        assertThrows(IllegalStateException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!", true)
        ));
        verify(supabaseAuthIntegration).eliminarCuenta(SUPABASE_USER_ID);
    }

    @Test
    void registraConElMismoCorreoCargadoEnElPadronExcluyendoSuPropiaFila() {
        Paciente paciente = pacienteEnPadron();
        paciente.setCorreo("ana.perez@example.uy");
        paciente.setActivo(true);
        when(usuarioRepository.bloquearPacientePorCiParaRegistro("11111111")).thenReturn(Optional.of(paciente));
        when(usuarioRepository.existsByEmailEnOtroUsuario("ana.perez@example.uy", 42L)).thenReturn(false);
        when(supabaseAuthIntegration.registrarCuenta("ana.perez@example.uy", "Passw0rd!"))
                .thenReturn(SUPABASE_USER_ID);
        when(usuarioRepository.saveAndFlush(paciente)).thenReturn(paciente);

        RegistroPacienteResponse response = usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!", true)
        );

        assertEquals(42L, response.usuarioId());
        verify(usuarioRepository, never()).existsByEmail(any());
    }

    @Test
    void rechazaPacienteVinculadoAAuthAunqueElFlagRegistradoSeaFalso() {
        Paciente paciente = pacienteEnPadron();
        paciente.setAuthId(SUPABASE_USER_ID);
        when(usuarioRepository.bloquearPacientePorCiParaRegistro("11111111")).thenReturn(Optional.of(paciente));
        assertThrows(CuentaYaRegistradaException.class, () -> usuarioService.registrarPaciente(solicitud()));
        verifyNoInteractions(supabaseAuthIntegration);
    }

    @Test
    void rechazaContrasenaCortaAntesDeConsultarDependencias() {
        assertThrows(DatosInvalidosException.class, () -> usuarioService.registrarPaciente(
                new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "corta", true)));
        verifyNoInteractions(usuarioRepository, supabaseAuthIntegration);
    }

    @Test
    void sinAceptarLaPoliticaDePrivacidadNoSeRegistraNiSeConsultanDependencias() {
        for (Boolean acepta : new Boolean[]{false, null}) {
            DatosInvalidosException error = assertThrows(DatosInvalidosException.class, () ->
                    usuarioService.registrarPaciente(
                            new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!", acepta)));
            assertEquals("Para registrarte debes aceptar la política de privacidad.", error.getMessage());
        }
        verifyNoInteractions(usuarioRepository, supabaseAuthIntegration);
    }

    @Test
    void elRegistroGuardaLaVersionAceptadaDeLaPoliticaYCuando() {
        Paciente paciente = prepararAlta();
        when(usuarioRepository.saveAndFlush(paciente)).thenReturn(paciente);
        usuarioService.setReloj(Clock.fixed(Instant.parse("2026-12-04T13:00:00Z"), ZoneOffset.UTC));

        usuarioService.registrarPaciente(solicitud());

        assertEquals(PoliticaPrivacidad.VERSION_VIGENTE, paciente.getPrivacidadVersion());
        assertEquals(OffsetDateTime.parse("2026-12-04T13:00:00Z"), paciente.getPrivacidadAceptadaEn());
    }

    @Test
    void noMarcaRegistradoSiAuthNoDevuelveUnId() {
        Paciente paciente = prepararAlta();
        when(supabaseAuthIntegration.registrarCuenta(any(), any())).thenReturn(null);
        assertThrows(FallaServicioAuthException.class, () -> usuarioService.registrarPaciente(solicitud()));
        assertFalse(paciente.isRegistrado());
        verify(usuarioRepository, never()).saveAndFlush(any());
        verify(supabaseAuthIntegration, never()).eliminarCuenta(any());
    }

    @Test
    void eliminaLaCuentaAuthCreadaSiFallaLaBaseDeDatos() {
        Paciente paciente = prepararAlta();
        var falla = new DataAccessResourceFailureException("Base no disponible");
        when(usuarioRepository.saveAndFlush(paciente)).thenThrow(falla);
        assertSame(falla, assertThrows(DataAccessResourceFailureException.class,
                () -> usuarioService.registrarPaciente(solicitud())));
        verify(supabaseAuthIntegration).eliminarCuenta(SUPABASE_USER_ID);
    }

    @Test
    void colisionConcurrenteDeCorreoDevuelveConflictoYCompensaAuth() {
        Paciente paciente = prepararAlta();
        var duplicado = new ConstraintViolationException("Duplicado",
                new SQLException("Duplicado", "23505"), "usuario_email_uk");
        when(usuarioRepository.saveAndFlush(paciente)).thenThrow(new DataIntegrityViolationException("Duplicado", duplicado));
        assertThrows(CuentaYaRegistradaException.class, () -> usuarioService.registrarPaciente(solicitud()));
        verify(supabaseAuthIntegration).eliminarCuenta(SUPABASE_USER_ID);
    }

    @Test
    void unaRestriccionQueNoEsUnDuplicadoNoSeDisfrazaDeConflicto() {
        Paciente paciente = prepararAlta();
        var falla = new DataIntegrityViolationException("Otra restricción");
        when(usuarioRepository.saveAndFlush(paciente)).thenThrow(falla);
        assertSame(falla, assertThrows(DataIntegrityViolationException.class,
                () -> usuarioService.registrarPaciente(solicitud())));
        verify(supabaseAuthIntegration).eliminarCuenta(SUPABASE_USER_ID);
    }

    @Test
    void conservaElErrorOriginalAunqueLaCompensacionFalle() {
        Paciente paciente = prepararAlta();
        var falla = new DataAccessResourceFailureException("Base no disponible");
        when(usuarioRepository.saveAndFlush(paciente)).thenThrow(falla);
        doThrow(new IllegalStateException("Auth no disponible")).when(supabaseAuthIntegration).eliminarCuenta(any());
        assertSame(falla, assertThrows(DataAccessResourceFailureException.class,
                () -> usuarioService.registrarPaciente(solicitud())));
    }

    @Test
    void rollbackPosteriorAlFlushCompensaLaCuentaAuth() {
        verificarFinalDeTransaccion(TransactionSynchronization.STATUS_ROLLED_BACK, true);
    }

    @Test
    void commitConfirmadoConservaLaCuentaAuth() {
        verificarFinalDeTransaccion(TransactionSynchronization.STATUS_COMMITTED, false);
    }

    private void verificarFinalDeTransaccion(int estado, boolean compensar) {
        Paciente paciente = prepararAlta();
        when(usuarioRepository.saveAndFlush(paciente)).thenReturn(paciente);
        TransactionSynchronizationManager.initSynchronization();
        TransactionSynchronizationManager.setActualTransactionActive(true);
        try {
            usuarioService.registrarPaciente(solicitud());
            verify(supabaseAuthIntegration, never()).eliminarCuenta(any());
            for (var sincronizacion : TransactionSynchronizationManager.getSynchronizations()) {
                sincronizacion.afterCompletion(estado);
            }
            if (compensar) verify(supabaseAuthIntegration).eliminarCuenta(SUPABASE_USER_ID);
            else verify(supabaseAuthIntegration, never()).eliminarCuenta(any());
        } finally {
            TransactionSynchronizationManager.clear();
        }
    }

    private RegistroPacienteRequest solicitud() {
        return new RegistroPacienteRequest("11111111", "ana.perez@example.uy", "Passw0rd!", true);
    }

    private Paciente prepararAlta() {
        Paciente paciente = pacienteEnPadron();
        when(usuarioRepository.bloquearPacientePorCiParaRegistro("11111111")).thenReturn(Optional.of(paciente));
        when(supabaseAuthIntegration.registrarCuenta(any(), any())).thenReturn(SUPABASE_USER_ID);
        return paciente;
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
