package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.EstadoPrivacidadDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.access.AccessDeniedException;

import java.time.Clock;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/** V20 — Aceptación de la política de privacidad por pacientes con cuenta previa. */
@ExtendWith(MockitoExtension.class)
class PrivacidadPacienteServiceTest {

    private static final SesionDTO SESION =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    private static final OffsetDateTime AHORA = OffsetDateTime.parse("2026-12-04T13:00:00Z");

    @Mock
    private UsuarioRepository usuarioRepository;

    @InjectMocks
    private PrivacidadPacienteService service;

    private Paciente paciente;

    @BeforeEach
    void preparar() {
        service.setReloj(Clock.fixed(Instant.parse("2026-12-04T13:00:00Z"), ZoneOffset.UTC));
        paciente = new Paciente();
        paciente.setId(42L);
        paciente.setRegistrado(true);
        paciente.setActivo(true);
    }

    @Test
    void unPacienteQueNuncaAceptoTieneLaPoliticaPendiente() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));

        EstadoPrivacidadDTO estado = service.estado(SESION);

        assertEquals(PoliticaPrivacidad.VERSION_VIGENTE, estado.versionVigente());
        assertNull(estado.versionAceptada());
        assertNull(estado.aceptadaEn());
        assertTrue(estado.pendiente());
    }

    @Test
    void aceptarGuardaLaVersionVigenteYLaFecha() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));

        EstadoPrivacidadDTO estado = service.aceptar(SESION);

        assertFalse(estado.pendiente());
        assertEquals(PoliticaPrivacidad.VERSION_VIGENTE, paciente.getPrivacidadVersion());
        assertEquals(AHORA, paciente.getPrivacidadAceptadaEn());
        verify(usuarioRepository).save(paciente);
    }

    @Test
    void aceptarDosVecesConservaLaFechaOriginal() {
        OffsetDateTime antes = AHORA.minusDays(3);
        paciente.aceptarPoliticaPrivacidad(PoliticaPrivacidad.VERSION_VIGENTE, antes);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));

        EstadoPrivacidadDTO estado = service.aceptar(SESION);

        assertEquals(antes, estado.aceptadaEn());
        verify(usuarioRepository, never()).save(any());
    }

    @Test
    void unaVersionAnteriorQuedaPendienteHastaAceptarLaVigente() {
        paciente.aceptarPoliticaPrivacidad("2026-01-01", AHORA.minusMonths(11));
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));

        assertTrue(service.estado(SESION).pendiente());
        assertFalse(service.aceptar(SESION).pendiente());
        assertEquals(AHORA, paciente.getPrivacidadAceptadaEn());
    }

    @Test
    void otroPerfilNoPuedeAceptarPorUnPaciente() {
        SesionDTO medico = new SesionDTO("jwt", null, "9", "m@medisync.uy", "Marta", Perfil.MEDICO);

        assertThrows(AccessDeniedException.class, () -> service.aceptar(medico));
    }
}
