package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.model.Consultorio;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.repository.ConsultorioRepository;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import com.grupo2_sem2_2026.medisync.dto.AltaUsuarioRequest;
import com.grupo2_sem2_2026.medisync.exception.UsuarioDuplicadoException;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ProcesadoresCsvTest {

    @Mock
    private EspecialidadRepository especialidadRepository;

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private ConsultorioRepository consultorioRepository;

    @Mock
    private UsuarioService usuarioService;

    @InjectMocks
    private ProcesadorEspecialidadesCsv procesadorEspecialidadesCsv;

    @InjectMocks
    private ProcesadorPacientesCsv procesadorPacientesCsv;

    @InjectMocks
    private ProcesadorConsultoriosCsv procesadorConsultoriosCsv;

    @InjectMocks
    private ProcesadorUsuariosCsv procesadorUsuariosCsv;

    @Test
    void especialidadRechazaDuplicadosYGuardaDatosNormalizados() {
        when(especialidadRepository.existsByNombre("Cardiología")).thenReturn(false, true);

        var resultado = procesadorEspecialidadesCsv.procesar(
                2, new String[]{" Cardiología ", " Descripción ", "true"}
        );

        assertTrue(resultado.aceptada());
        ArgumentCaptor<Especialidad> captor = ArgumentCaptor.forClass(Especialidad.class);
        verify(especialidadRepository).saveAndFlush(captor.capture());
        assertEquals("Cardiología", captor.getValue().getNombre());
        assertEquals("Descripción", captor.getValue().getDescripcion());
        assertTrue(captor.getValue().isRequierePase());

        var duplicada = procesadorEspecialidadesCsv.procesar(
                3, new String[]{"Cardiología", "", "false"}
        );
        assertFalse(duplicada.aceptada());
        verify(especialidadRepository, times(2)).existsByNombre("Cardiología");
    }

    @Test
    void pacienteValidaDuplicadosYConservaCerosInicialesDeCedula() {
        when(usuarioRepository.existsByCiAndTipo("01234567", Perfil.PACIENTE)).thenReturn(false);
        when(usuarioRepository.existsByEmail("ana@example.uy")).thenReturn(false);

        var resultado = procesadorPacientesCsv.procesar(
                2, new String[]{"01234567", "Ana", "Pérez", "ana@example.uy"}
        );

        assertTrue(resultado.aceptada());
        ArgumentCaptor<Paciente> captor = ArgumentCaptor.forClass(Paciente.class);
        verify(usuarioRepository).saveAndFlush(captor.capture());
        assertEquals("01234567", captor.getValue().getDni());
        assertFalse(captor.getValue().isRegistrado());

        when(usuarioRepository.existsByCiAndTipo("01234567", Perfil.PACIENTE)).thenReturn(true);
        var duplicado = procesadorPacientesCsv.procesar(
                3, new String[]{"01234567", "Ana", "Pérez", "ana@example.uy"}
        );
        assertFalse(duplicado.aceptada());
    }

    @Test
    void pacienteConNombreDeMasDe100CaracteresSeRechazaSinLlegarALaBase() {
        var resultado = procesadorPacientesCsv.procesar(
                2, new String[]{"01234567", "A".repeat(101), "Pérez", "ana@example.uy"}
        );

        assertFalse(resultado.aceptada());
        assertEquals("El nombre y el apellido no pueden superar los 100 caracteres.", resultado.motivoRechazo());
        verifyNoInteractions(usuarioRepository);
    }

    @Test
    void consultorioValidaDuplicadosYCamposPositivos() {
        when(consultorioRepository.existsByNumeroAndPiso(10, 2)).thenReturn(false);

        var resultado = procesadorConsultoriosCsv.procesar(2, new String[]{"10", "2"});

        assertTrue(resultado.aceptada());
        ArgumentCaptor<Consultorio> captor = ArgumentCaptor.forClass(Consultorio.class);
        verify(consultorioRepository).saveAndFlush(captor.capture());
        assertEquals(10, captor.getValue().getNumero());
        assertEquals(2, captor.getValue().getPiso());

        assertFalse(procesadorConsultoriosCsv.procesar(3, new String[]{"0", "2"}).aceptada());
        verify(consultorioRepository, times(1)).saveAndFlush(any(Consultorio.class));
    }

    @Test
    void usuarioMedicoResuelveEspecialidadYDelegaEnAltaIndividual() {
        Especialidad especialidad = new Especialidad();
        especialidad.setId(12L);
        especialidad.setNombre("Neurología");
        when(especialidadRepository.findByNombre("Neurología")).thenReturn(java.util.Optional.of(especialidad));

        var resultado = procesadorUsuariosCsv.procesar(2, new String[]{
                "medico", "01234567", "Ana", "Pérez", "ana@institucion.uy", "Neurología"
        });

        assertTrue(resultado.aceptada());
        ArgumentCaptor<AltaUsuarioRequest> captor = ArgumentCaptor.forClass(AltaUsuarioRequest.class);
        verify(usuarioService).darAltaUsuario(captor.capture());
        assertEquals(Perfil.MEDICO, captor.getValue().perfil());
        assertEquals("01234567", captor.getValue().cedula());
        assertEquals(12L, captor.getValue().especialidadId());
    }

    @Test
    void usuarioRechazaPerfilPacienteYEspecialidadNoEncontrada() {
        var paciente = procesadorUsuariosCsv.procesar(2, new String[]{
                "PACIENTE", "01234567", "Ana", "Pérez", "ana@institucion.uy", ""
        });
        assertFalse(paciente.aceptada());

        when(especialidadRepository.findByNombre("Inexistente")).thenReturn(java.util.Optional.empty());
        var sinEspecialidad = procesadorUsuariosCsv.procesar(3, new String[]{
                "MEDICO", "01234567", "Ana", "Pérez", "ana@institucion.uy", "Inexistente"
        });
        assertFalse(sinEspecialidad.aceptada());
        verifyNoInteractions(usuarioService);
    }

    @Test
    void usuarioReportaErrorDelAltaIndividualComoRechazoDeFila() {
        when(usuarioService.darAltaUsuario(any(AltaUsuarioRequest.class)))
                .thenThrow(new UsuarioDuplicadoException("Ya existe un usuario con la cédula indicada."));

        var resultado = procesadorUsuariosCsv.procesar(2, new String[]{
                "FUNCIONARIO", "01234567", "Ana", "Pérez", "ana@institucion.uy", ""
        });

        assertFalse(resultado.aceptada());
        assertEquals("Ya existe un usuario con la cédula indicada.", resultado.motivoRechazo());
    }
}
