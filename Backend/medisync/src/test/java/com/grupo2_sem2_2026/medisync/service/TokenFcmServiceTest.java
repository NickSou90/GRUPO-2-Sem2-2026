package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.TokenFcm;
import com.grupo2_sem2_2026.medisync.repository.TokenFcmRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.access.AccessDeniedException;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/**
 * Registro/baja/consulta de tokens FCM (RNF-10 · canal push) — sin BD.
 * Cubre el contrato de TokenFcmService: idempotencia del alta, reasignación
 * (D2), baja best-effort y tokensDe para el push por token (D9).
 */
@ExtendWith(MockitoExtension.class)
class TokenFcmServiceTest {

    private static final SesionDTO SESION_PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@mail.uy", "Ana Pérez", Perfil.PACIENTE);
    private static final SesionDTO SESION_MEDICO =
            new SesionDTO("jwt", null, "9", "marta@medisync.uy", "Marta Suárez", Perfil.MEDICO);
    private static final String TOKEN = "dKj8x2Aa-token-del-dispositivo";

    @Mock
    private TokenFcmRepository tokenFcmRepository;
    @Mock
    private UsuarioRepository usuarioRepository;

    private TokenFcmService tokenFcmService;

    @BeforeEach
    void crearServicio() {
        tokenFcmService = new TokenFcmService(tokenFcmRepository, usuarioRepository);
    }

    @Test
    void registrarTokenNuevoLoGuardaConElPacienteDeLaSesion() {
        Paciente paciente = paciente();
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));
        when(tokenFcmRepository.findByToken(TOKEN)).thenReturn(Optional.empty());

        tokenFcmService.registrar(SESION_PACIENTE, TOKEN);

        ArgumentCaptor<TokenFcm> captor = ArgumentCaptor.forClass(TokenFcm.class);
        verify(tokenFcmRepository).save(captor.capture());
        assertEquals(TOKEN, captor.getValue().getToken());
        assertSame(paciente, captor.getValue().getPaciente());
    }

    @Test
    void registrarUnTokenYaRegistradoPorElMismoPacienteEsUnNoOpSinGuardar() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente()));
        when(tokenFcmRepository.findByToken(TOKEN))
                .thenReturn(Optional.of(tokenDe(TOKEN, 42L)));

        tokenFcmService.registrar(SESION_PACIENTE, TOKEN);

        verify(tokenFcmRepository, never()).save(any());
        verify(tokenFcmRepository, never()).delete(any());
    }

    @Test
    void registrarUnTokenDeOtroPacienteLoReasignaAlAutenticadoSinError() {
        Paciente paciente = paciente();
        TokenFcm tokenAjeno = tokenDe(TOKEN, 99L);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));
        when(tokenFcmRepository.findByToken(TOKEN)).thenReturn(Optional.of(tokenAjeno));

        tokenFcmService.registrar(SESION_PACIENTE, TOKEN);

        verify(tokenFcmRepository).save(tokenAjeno);
        assertEquals(42L, tokenAjeno.getPaciente().getId());
        verify(tokenFcmRepository, never()).delete(any());
    }

    @Test
    void registrarRechazaUnaSesionQueNoEsDePaciente() {
        assertThrows(AccessDeniedException.class,
                () -> tokenFcmService.registrar(SESION_MEDICO, TOKEN));

        verifyNoInteractions(tokenFcmRepository);
    }

    @Test
    void eliminarUnTokenPropioLoBorra() {
        Paciente paciente = paciente();
        TokenFcm tokenPropio = tokenDe(TOKEN, 42L);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));
        when(tokenFcmRepository.findByToken(TOKEN)).thenReturn(Optional.of(tokenPropio));

        tokenFcmService.eliminar(SESION_PACIENTE, TOKEN);

        verify(tokenFcmRepository).delete(tokenPropio);
    }

    @Test
    void eliminarUnTokenAjenoOInexistenteEsUnNoOpSilencioso() {
        Paciente paciente = paciente();
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));
        when(tokenFcmRepository.findByToken(TOKEN))
                .thenReturn(Optional.of(tokenDe(TOKEN, 99L)))   // primer DELETE: token ajeno
                .thenReturn(Optional.empty());                   // segundo DELETE: inexistente

        tokenFcmService.eliminar(SESION_PACIENTE, TOKEN);
        tokenFcmService.eliminar(SESION_PACIENTE, TOKEN);

        verify(tokenFcmRepository, never()).delete(any());
    }

    @Test
    void eliminarRechazaUnaSesionQueNoEsDePaciente() {
        assertThrows(AccessDeniedException.class,
                () -> tokenFcmService.eliminar(SESION_MEDICO, TOKEN));

        verifyNoInteractions(tokenFcmRepository);
    }

    @Test
    void tokensDeDevuelveLosTokensDelPaciente() {
        when(tokenFcmRepository.findByPacienteId(42L)).thenReturn(List.of(
                tokenDe("token-uno", 42L), tokenDe("token-dos", 42L)));

        assertEquals(List.of("token-uno", "token-dos"), tokenFcmService.tokensDe(42L));
    }

    @Test
    void eliminarTokenSinSesionBorraSiExisteYNoOpSiNo() {
        TokenFcm tokenMuerto = tokenDe(TOKEN, 42L);
        when(tokenFcmRepository.findByToken(TOKEN))
                .thenReturn(Optional.of(tokenMuerto))   // primer llamado: UNREGISTERED
                .thenReturn(Optional.empty());           // segundo llamado: ya estaba fuera

        tokenFcmService.eliminarToken(TOKEN);
        tokenFcmService.eliminarToken(TOKEN);

        verify(tokenFcmRepository).delete(tokenMuerto);
    }

    private static Paciente paciente() {
        Paciente paciente = new Paciente();
        paciente.setId(42L);
        paciente.setCorreo("ana@mail.uy");
        paciente.setRegistrado(true);
        return paciente;
    }

    private static TokenFcm tokenDe(String token, Long pacienteId) {
        Paciente dueño = new Paciente();
        dueño.setId(pacienteId);
        TokenFcm tokenFcm = new TokenFcm();
        tokenFcm.setId(7L);
        tokenFcm.setToken(token);
        tokenFcm.setPaciente(dueño);
        return tokenFcm;
    }
}
