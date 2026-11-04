package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AltaConsultorioRequest;
import com.grupo2_sem2_2026.medisync.dto.AltaEspecialidadRequest;
import com.grupo2_sem2_2026.medisync.dto.AltaPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioFiltro;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadFiltro;
import com.grupo2_sem2_2026.medisync.dto.PacienteDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ConsultorioDuplicadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadDuplicadaException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.PacienteDuplicadoException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioDuplicadoException;
import com.grupo2_sem2_2026.medisync.model.Consultorio;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.repository.ConsultorioRepository;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class CatalogoServiceTest {

    @Mock
    private EspecialidadRepository especialidadRepository;

    @Mock
    private ConsultorioRepository consultorioRepository;

    @Mock
    private UsuarioRepository usuarioRepository;

    @InjectMocks
    private CatalogoService catalogoService;

    @Test
    void darAltaEspecialidad_conDatosValidos_guardaYRetornaDTO() {
        AltaEspecialidadRequest request = new AltaEspecialidadRequest("Cardiología", "Atención cardiovascular", true);
        when(especialidadRepository.existsByNombre("Cardiología")).thenReturn(false);

        Especialidad entidadGuardada = new Especialidad();
        entidadGuardada.setId(12L);
        entidadGuardada.setNombre("Cardiología");
        entidadGuardada.setDescripcion("Atención cardiovascular");
        entidadGuardada.setRequierePase(true);

        when(especialidadRepository.save(any(Especialidad.class))).thenReturn(entidadGuardada);

        EspecialidadDTO response = catalogoService.darAltaEspecialidad(request);

        assertNotNull(response);
        assertEquals(12L, response.id());
        assertEquals("Cardiología", response.nombre());
        assertEquals("Atención cardiovascular", response.descripcion());
        assertTrue(response.requierePase());

        ArgumentCaptor<Especialidad> captor = ArgumentCaptor.forClass(Especialidad.class);
        verify(especialidadRepository).save(captor.capture());
        assertEquals("Cardiología", captor.getValue().getNombre());
        assertEquals("Atención cardiovascular", captor.getValue().getDescripcion());
        assertTrue(captor.getValue().isRequierePase());
    }

    @Test
    void darAltaEspecialidad_conNombreDuplicado_lanzaEspecialidadDuplicadaException() {
        AltaEspecialidadRequest request = new AltaEspecialidadRequest("Cardiología", "Atención cardiovascular", true);
        when(especialidadRepository.existsByNombre("Cardiología")).thenReturn(true);

        assertThrows(EspecialidadDuplicadaException.class, () -> catalogoService.darAltaEspecialidad(request));
        verify(especialidadRepository, never()).save(any(Especialidad.class));
    }

    @Test
    void darAltaEspecialidad_conRequestNulo_lanzaDatosInvalidosException() {
        assertThrows(DatosInvalidosException.class, () -> catalogoService.darAltaEspecialidad(null));
        verifyNoInteractions(especialidadRepository);
    }

    @Test
    void darAltaEspecialidad_conNombreVacio_lanzaDatosInvalidosException() {
        AltaEspecialidadRequest request = new AltaEspecialidadRequest("   ", "Atención cardiovascular", true);

        assertThrows(DatosInvalidosException.class, () -> catalogoService.darAltaEspecialidad(request));
        verifyNoInteractions(especialidadRepository);
    }

    @Test
    void darAltaEspecialidad_conNombreDemasiadoLargo_lanzaDatosInvalidosException() {
        String nombreLargo = "A".repeat(101);
        AltaEspecialidadRequest request = new AltaEspecialidadRequest(nombreLargo, "Desc", false);

        assertThrows(DatosInvalidosException.class, () -> catalogoService.darAltaEspecialidad(request));
        verifyNoInteractions(especialidadRepository);
    }

    @Test
    void listarEspecialidades_retornaPaginaMapeada() {
        EspecialidadFiltro filtro = new EspecialidadFiltro("Cardio", true, DireccionOrden.ASC);
        Pageable pageable = PageRequest.of(0, 10);

        Especialidad esp = new Especialidad();
        esp.setId(1L);
        esp.setNombre("Cardiología");
        esp.setDescripcion("Cardio desc");
        esp.setRequierePase(true);

        Page<Especialidad> paginaRetornada = new PageImpl<>(List.of(esp), pageable, 1);
        when(especialidadRepository.findAll(any(Specification.class), any(Pageable.class)))
                .thenReturn(paginaRetornada);

        Page<EspecialidadDTO> resultado = catalogoService.listarEspecialidades(filtro, pageable);

        assertNotNull(resultado);
        assertEquals(1, resultado.getTotalElements());
        assertEquals("Cardiología", resultado.getContent().get(0).nombre());
        assertTrue(resultado.getContent().get(0).requierePase());
    }

    @Test
    void darAltaPaciente_conDatosValidos_guardaEnPadronSinRegistrarYRetornaDTO() {
        AltaPacienteRequest request = new AltaPacienteRequest(" 12345678 ", " Ana ", " Pérez ", " ana@correo.com ");
        when(usuarioRepository.existsByCiAndTipo("12345678", Perfil.PACIENTE)).thenReturn(false);
        when(usuarioRepository.existsByEmail("ana@correo.com")).thenReturn(false);
        when(usuarioRepository.saveAndFlush(any(Paciente.class))).thenAnswer(invocacion -> {
            Paciente paciente = invocacion.getArgument(0);
            paciente.setId(21L);
            return paciente;
        });

        PacienteDTO response = catalogoService.darAltaPaciente(request);

        assertEquals(new PacienteDTO(21L, "12345678", "Ana", "Pérez", "ana@correo.com"), response);

        ArgumentCaptor<Paciente> captor = ArgumentCaptor.forClass(Paciente.class);
        verify(usuarioRepository).saveAndFlush(captor.capture());
        assertTrue(captor.getValue().isActivo());
        assertFalse(captor.getValue().isRegistrado());
        assertNull(captor.getValue().getAuthId());
    }

    @Test
    void darAltaPaciente_conCedulaYaEnPadron_lanzaPacienteDuplicadoException() {
        AltaPacienteRequest request = new AltaPacienteRequest("12345678", "Ana", "Pérez", "ana@correo.com");
        when(usuarioRepository.existsByCiAndTipo("12345678", Perfil.PACIENTE)).thenReturn(true);

        assertThrows(PacienteDuplicadoException.class, () -> catalogoService.darAltaPaciente(request));

        verify(usuarioRepository, never()).saveAndFlush(any());
    }

    @Test
    void darAltaPaciente_conCorreoDeOtroUsuario_lanzaUsuarioDuplicadoException() {
        AltaPacienteRequest request = new AltaPacienteRequest("12345678", "Ana", "Pérez", "ana@correo.com");
        when(usuarioRepository.existsByCiAndTipo("12345678", Perfil.PACIENTE)).thenReturn(false);
        when(usuarioRepository.existsByEmail("ana@correo.com")).thenReturn(true);

        assertThrows(UsuarioDuplicadoException.class, () -> catalogoService.darAltaPaciente(request));

        verify(usuarioRepository, never()).saveAndFlush(any());
    }

    @Test
    void darAltaPaciente_siLaBaseRechazaPorUnicidad_lanzaPacienteDuplicadoException() {
        AltaPacienteRequest request = new AltaPacienteRequest("12345678", "Ana", "Pérez", "ana@correo.com");
        when(usuarioRepository.saveAndFlush(any(Paciente.class)))
                .thenThrow(new DataIntegrityViolationException("usuario_ci_tipo_uk"));

        assertThrows(PacienteDuplicadoException.class, () -> catalogoService.darAltaPaciente(request));
    }

    @Test
    void darAltaPaciente_conRequestNulo_lanzaDatosInvalidosException() {
        assertThrows(DatosInvalidosException.class, () -> catalogoService.darAltaPaciente(null));
        verifyNoInteractions(usuarioRepository);
    }

    @Test
    void darAltaPaciente_conDatosIncompletosOInvalidos_lanzaDatosInvalidosException() {
        List<AltaPacienteRequest> invalidos = List.of(
                new AltaPacienteRequest(null, "Ana", "Pérez", "ana@correo.com"),
                new AltaPacienteRequest("123456", "Ana", "Pérez", "ana@correo.com"),
                new AltaPacienteRequest("1234567A", "Ana", "Pérez", "ana@correo.com"),
                new AltaPacienteRequest("12345678", " ", "Pérez", "ana@correo.com"),
                new AltaPacienteRequest("12345678", "Ana", null, "ana@correo.com"),
                new AltaPacienteRequest("12345678", "A".repeat(101), "Pérez", "ana@correo.com"),
                new AltaPacienteRequest("12345678", "Ana", "Pérez", null),
                new AltaPacienteRequest("12345678", "Ana", "Pérez", "ana-sin-arroba.com")
        );

        for (AltaPacienteRequest request : invalidos) {
            assertThrows(DatosInvalidosException.class, () -> catalogoService.darAltaPaciente(request),
                    request.toString());
        }
        verifyNoInteractions(usuarioRepository);
    }

    @Test
    void darAltaConsultorio_conDatosValidos_guardaYRetornaDTO() {
        AltaConsultorioRequest request = new AltaConsultorioRequest(4, 2, "Ala norte");
        when(consultorioRepository.existsByNumeroAndPiso(4, 2)).thenReturn(false);

        Consultorio entidadGuardada = new Consultorio();
        entidadGuardada.setId(8L);
        entidadGuardada.setNumero(4);
        entidadGuardada.setPiso(2);
        entidadGuardada.setUbicacion("Ala norte");

        when(consultorioRepository.save(any(Consultorio.class))).thenReturn(entidadGuardada);

        ConsultorioDTO response = catalogoService.darAltaConsultorio(request);

        assertNotNull(response);
        assertEquals(8L, response.id());
        assertEquals(4, response.numero());
        assertEquals(2, response.piso());
        assertEquals("Ala norte", response.ubicacion());

        ArgumentCaptor<Consultorio> captor = ArgumentCaptor.forClass(Consultorio.class);
        verify(consultorioRepository).save(captor.capture());
        assertEquals(4, captor.getValue().getNumero());
        assertEquals(2, captor.getValue().getPiso());
        assertEquals("Ala norte", captor.getValue().getUbicacion());
    }

    @Test
    void darAltaConsultorio_conNumeroYPisoDuplicado_lanzaConsultorioDuplicadoException() {
        AltaConsultorioRequest request = new AltaConsultorioRequest(4, 2, "Ala norte");
        when(consultorioRepository.existsByNumeroAndPiso(4, 2)).thenReturn(true);

        assertThrows(ConsultorioDuplicadoException.class, () -> catalogoService.darAltaConsultorio(request));
        verify(consultorioRepository, never()).save(any(Consultorio.class));
    }

    @Test
    void darAltaConsultorio_conRequestNulo_lanzaDatosInvalidosException() {
        assertThrows(DatosInvalidosException.class, () -> catalogoService.darAltaConsultorio(null));
        verifyNoInteractions(consultorioRepository);
    }

    @Test
    void darAltaConsultorio_conNumeroInvalido_lanzaDatosInvalidosException() {
        AltaConsultorioRequest request = new AltaConsultorioRequest(0, 1, "Ala sur");

        assertThrows(DatosInvalidosException.class, () -> catalogoService.darAltaConsultorio(request));
        verifyNoInteractions(consultorioRepository);
    }

    @Test
    void darAltaConsultorio_conPisoNegativo_lanzaDatosInvalidosException() {
        AltaConsultorioRequest request = new AltaConsultorioRequest(10, -1, "Subsuelo");

        assertThrows(DatosInvalidosException.class, () -> catalogoService.darAltaConsultorio(request));
        verifyNoInteractions(consultorioRepository);
    }

    @Test
    void listarConsultorios_retornaPaginaMapeada() {
        ConsultorioFiltro filtro = new ConsultorioFiltro(2, 4, null, DireccionOrden.ASC);
        Pageable pageable = PageRequest.of(0, 10);

        Consultorio consultorio = new Consultorio();
        consultorio.setId(8L);
        consultorio.setNumero(4);
        consultorio.setPiso(2);
        consultorio.setUbicacion("Ala norte");

        Page<Consultorio> paginaRetornada = new PageImpl<>(List.of(consultorio), pageable, 1);
        when(consultorioRepository.findAll(any(Specification.class), any(Pageable.class)))
                .thenReturn(paginaRetornada);

        Page<ConsultorioDTO> resultado = catalogoService.listarConsultorios(filtro, pageable);

        assertNotNull(resultado);
        assertEquals(1, resultado.getTotalElements());
        assertEquals(4, resultado.getContent().get(0).numero());
        assertEquals(2, resultado.getContent().get(0).piso());
        assertEquals("Ala norte", resultado.getContent().get(0).ubicacion());
    }

    @Test
    void configuraPasePrevioYDevuelveLaEspecialidadActualizada() {
        Especialidad especialidad = especialidad();
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(especialidad));
        when(especialidadRepository.save(especialidad)).thenReturn(especialidad);

        EspecialidadDTO response = catalogoService.configurarPasePrevio(sesionAdministrador(), 3L, true);

        assertEquals(new EspecialidadDTO(3L, "Cardiología", "Descripción", true), response);
        assertEquals(true, especialidad.isRequierePase());
        verify(especialidadRepository).save(especialidad);
    }

    @Test
    void rechazaCambiosDeUsuariosQueNoSonAdministradores() {
        SesionDTO sesion = new SesionDTO("token", null, "42", null, null, Perfil.FUNCIONARIO);

        assertThrows(AccesoNoAutorizadoException.class,
                () -> catalogoService.configurarPasePrevio(sesion, 3L, true));

        verify(especialidadRepository, never()).bloquearPorId(3L);
        verify(especialidadRepository, never()).save(any(Especialidad.class));
    }

    @Test
    void rechazaUnValorDePasePrevioAusenteSinModificarLaEspecialidad() {

        assertThrows(DatosInvalidosException.class,
                () -> catalogoService.configurarPasePrevio(sesionAdministrador(), 3L, null));

        verify(especialidadRepository, never()).bloquearPorId(3L);
        verify(especialidadRepository, never()).save(any(Especialidad.class));
    }

    @Test
    void informaCuandoLaEspecialidadNoExiste() {
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.empty());

        assertThrows(EspecialidadInexistenteException.class,
                () -> catalogoService.configurarPasePrevio(sesionAdministrador(), 3L, true));

        verify(especialidadRepository, never()).save(any(Especialidad.class));
    }

    @Test
    void listaEspecialidadesConSuIndicadorDePaseSinExigirPerfilAdministrador() {
        Especialidad especialidad = especialidad();
        when(especialidadRepository.findAll(any(Specification.class), eq(Pageable.unpaged(
                Sort.by(Sort.Direction.ASC, "nombre")
        ))))
                .thenReturn(new PageImpl<>(List.of(especialidad)));

        var response = catalogoService.listarEspecialidades(
                new EspecialidadFiltro(null, null, DireccionOrden.ASC), Pageable.unpaged()
        );

        assertEquals(1, response.getTotalElements());
        assertEquals(new EspecialidadDTO(3L, "Cardiología", "Descripción", false), response.getContent().getFirst());
    }

    private Especialidad especialidad() {
        Especialidad especialidad = new Especialidad();
        especialidad.setId(3L);
        especialidad.setNombre("Cardiología");
        especialidad.setDescripcion("Descripción");
        especialidad.setRequierePase(false);
        return especialidad;
    }

    private SesionDTO sesionAdministrador() {
        return new SesionDTO("token", null, "1", null, null, Perfil.ADMINISTRADOR);
    }
}
