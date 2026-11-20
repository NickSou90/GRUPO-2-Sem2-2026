package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AltaUsuarioRequest;
import com.grupo2_sem2_2026.medisync.dto.ReporteImportacionDTO;
import com.grupo2_sem2_2026.medisync.dto.EditarPerfilRequest;
import com.grupo2_sem2_2026.medisync.dto.PerfilDTO;
import com.grupo2_sem2_2026.medisync.dto.UsuarioDTO;
import com.grupo2_sem2_2026.medisync.dto.UsuarioFiltro;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.CorreoFueraDeDominioException;
import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioDuplicadoException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioInexistenteException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoCuenta;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Genero;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.TipoBaja;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class UsuarioServiceTest {

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private EspecialidadRepository especialidadRepository;

    @Mock
    private SupabaseAuthIntegration supabaseAuthIntegration;

    @Mock
    private SupabaseStorageIntegration storage;

    @Mock
    private NotificacionService notificacionService;

    @Mock
    private CsvImportService csvImportService;

    @Mock
    private ProcesadorUsuariosCsv procesadorUsuariosCsv;

    @Mock
    private EnlacesFront enlacesFront;

    @InjectMocks
    private UsuarioService usuarioService;

    private static final UUID AUTH_ID = UUID.fromString("2b8e4c1a-9f3d-4a6b-8c7e-1d2f3a4b5c6d");

    @Test
    void darAltaUsuario_medicoValido_persisteYEnviaCorreo() {
        AltaUsuarioRequest request = new AltaUsuarioRequest(
                Perfil.MEDICO, "45678901", "Lucía", "Pérez", "lucia.perez@matute.uk", 12L
        );

        Especialidad esp = new Especialidad();
        esp.setId(12L);
        esp.setNombre("Cardiología");

        when(usuarioRepository.existsByCiAndTipo("45678901", Perfil.MEDICO)).thenReturn(false);
        when(usuarioRepository.existsByEmail("lucia.perez@matute.uk")).thenReturn(false);
        when(especialidadRepository.findById(12L)).thenReturn(Optional.of(esp));
        when(supabaseAuthIntegration.crearCuentaSinPassword("lucia.perez@matute.uk"))
                .thenReturn(new SupabaseAuthIntegration.CuentaPendiente(AUTH_ID, "tok123"));
        when(enlacesFront.activacion("tok123")).thenReturn("https://front.medisync.uy/activar-cuenta?token=tok123");

        Medico guardado = new Medico();
        guardado.setId(41L);
        guardado.setDni("45678901");
        guardado.setNombre("Lucía");
        guardado.setApellido("Pérez");
        guardado.setCorreo("lucia.perez@matute.uk");
        guardado.setTipo(Perfil.MEDICO);
        guardado.setActivo(false);
        guardado.getEspecialidades().add(esp);

        when(usuarioRepository.saveAndFlush(any(Usuario.class))).thenReturn(guardado);

        UsuarioDTO response = usuarioService.darAltaUsuario(request);

        assertNotNull(response);
        assertEquals(41L, response.id());
        assertEquals("45678901", response.cedula());
        assertEquals("Lucía", response.nombre());
        assertEquals("Pérez", response.apellido());
        assertEquals("lucia.perez@matute.uk", response.email());
        assertEquals(Perfil.MEDICO, response.perfil());
        assertEquals(EstadoCuenta.PENDIENTE_ACTIVACION, response.estado());
        assertEquals(12L, response.especialidadId());

        ArgumentCaptor<Usuario> userCaptor = ArgumentCaptor.forClass(Usuario.class);
        verify(usuarioRepository).saveAndFlush(userCaptor.capture());
        assertFalse(userCaptor.getValue().isActivo());
        assertTrue(userCaptor.getValue() instanceof Medico);
        // sin el auth_id el usuario no podría iniciar sesión después de activar la cuenta
        assertEquals(AUTH_ID, userCaptor.getValue().getAuthId());

        verify(notificacionService).enviarCorreoActivacion(
                "lucia.perez@matute.uk",
                "https://front.medisync.uy/activar-cuenta?token=tok123"
        );
    }

    @Test
    void darAltaUsuario_conDominioConfiguradoAceptaSoloEseDominio() {
        UsuarioService conOtroDominio = new UsuarioService(usuarioRepository, especialidadRepository,
                supabaseAuthIntegration, storage, notificacionService, csvImportService, procesadorUsuariosCsv,
                enlacesFront, "Hospital.UY");

        assertThrows(CorreoFueraDeDominioException.class, () -> conOtroDominio.darAltaUsuario(new AltaUsuarioRequest(
                Perfil.FUNCIONARIO, "45678901", "Func", "Demo", "func@matute.uk", null)));
        verifyNoInteractions(supabaseAuthIntegration);
    }

    @Test
    void darAltaUsuario_siFallaElGuardadoBorraLaCuentaDeAuthYNoEnviaCorreo() {
        AltaUsuarioRequest request = new AltaUsuarioRequest(
                Perfil.FUNCIONARIO, "45678901", "Func", "Demo", "func@matute.uk", null
        );
        when(usuarioRepository.existsByCiAndTipo("45678901", Perfil.FUNCIONARIO)).thenReturn(false);
        when(usuarioRepository.existsByEmail("func@matute.uk")).thenReturn(false);
        when(supabaseAuthIntegration.crearCuentaSinPassword("func@matute.uk"))
                .thenReturn(new SupabaseAuthIntegration.CuentaPendiente(AUTH_ID, "tok123"));
        when(usuarioRepository.saveAndFlush(any(Usuario.class)))
                .thenThrow(new DataIntegrityViolationException("usuario_ci_tipo_uk"));

        assertThrows(DataIntegrityViolationException.class, () -> usuarioService.darAltaUsuario(request));
        verify(supabaseAuthIntegration).eliminarCuenta(AUTH_ID);
        verifyNoInteractions(notificacionService);
    }

    @Test
    void darAltaUsuario_correoFueraDeDominio_lanzaCorreoFueraDeDominioException() {
        AltaUsuarioRequest request = new AltaUsuarioRequest(
                Perfil.ADMINISTRADOR, "45678901", "Admin", "Demo", "admin@gmail.com", null
        );

        assertThrows(CorreoFueraDeDominioException.class, () -> usuarioService.darAltaUsuario(request));
        verify(usuarioRepository, never()).save(any());
        verifyNoInteractions(notificacionService);
    }

    @Test
    void darAltaUsuario_cedulaDuplicada_lanzaUsuarioDuplicadoException() {
        AltaUsuarioRequest request = new AltaUsuarioRequest(
                Perfil.FUNCIONARIO, "45678901", "Func", "Demo", "func@matute.uk", null
        );
        when(usuarioRepository.existsByCiAndTipo("45678901", Perfil.FUNCIONARIO)).thenReturn(true);

        assertThrows(UsuarioDuplicadoException.class, () -> usuarioService.darAltaUsuario(request));
        verify(usuarioRepository, never()).save(any());
        verifyNoInteractions(notificacionService);
    }

    @Test
    void darAltaUsuario_emailDuplicado_lanzaUsuarioDuplicadoException() {
        AltaUsuarioRequest request = new AltaUsuarioRequest(
                Perfil.FUNCIONARIO, "45678901", "Func", "Demo", "func@matute.uk", null
        );
        when(usuarioRepository.existsByCiAndTipo("45678901", Perfil.FUNCIONARIO)).thenReturn(false);
        when(usuarioRepository.existsByEmail("func@matute.uk")).thenReturn(true);

        assertThrows(UsuarioDuplicadoException.class, () -> usuarioService.darAltaUsuario(request));
        verify(usuarioRepository, never()).save(any());
        verifyNoInteractions(notificacionService);
    }

    @Test
    void darAltaUsuario_medicoSinEspecialidad_lanzaDatosInvalidosException() {
        AltaUsuarioRequest request = new AltaUsuarioRequest(
                Perfil.MEDICO, "45678901", "Lucía", "Pérez", "lucia.perez@matute.uk", null
        );

        assertThrows(DatosInvalidosException.class, () -> usuarioService.darAltaUsuario(request));
        verify(usuarioRepository, never()).save(any());
        verifyNoInteractions(notificacionService);
    }

    @Test
    void darAltaUsuario_fallaSupabase_lanzaFallaServicioAuthExceptionYSinPersistir() {
        AltaUsuarioRequest request = new AltaUsuarioRequest(
                Perfil.FUNCIONARIO, "45678901", "Func", "Demo", "func@matute.uk", null
        );

        when(usuarioRepository.existsByCiAndTipo("45678901", Perfil.FUNCIONARIO)).thenReturn(false);
        when(usuarioRepository.existsByEmail("func@matute.uk")).thenReturn(false);
        when(supabaseAuthIntegration.crearCuentaSinPassword("func@matute.uk"))
                .thenThrow(new FallaServicioAuthException("Falla en Supabase"));

        assertThrows(FallaServicioAuthException.class, () -> usuarioService.darAltaUsuario(request));
        verify(usuarioRepository, never()).save(any());
        verifyNoInteractions(notificacionService);
    }

    @Test
    void importarUsuariosCsv_delegaEnElEsquemaYProcesadorDeUsuarios() {
        MockMultipartFile archivo = new MockMultipartFile(
                "archivo", "usuarios.csv", "text/csv",
                "perfil,cedula,nombre,apellido,email,especialidad".getBytes()
        );
        ReporteImportacionDTO reporte = new ReporteImportacionDTO(1, 1, List.of());
        when(csvImportService.importar(archivo, EsquemasImportacionCsv.USUARIOS, procesadorUsuariosCsv))
                .thenReturn(reporte);

        assertEquals(reporte, usuarioService.importarUsuariosCsv(archivo));
        verify(csvImportService).importar(archivo, EsquemasImportacionCsv.USUARIOS, procesadorUsuariosCsv);
    }

    @Test
    void darBajaUsuario_funcionarioSinDependencias_eliminaElRegistro() {
        Funcionario f = new Funcionario();
        f.setId(10L);
        f.setTipo(Perfil.FUNCIONARIO);
        when(usuarioRepository.findById(10L)).thenReturn(Optional.of(f));

        assertEquals(TipoBaja.FISICA, usuarioService.darBajaUsuario(10L));

        var orden = org.mockito.Mockito.inOrder(usuarioRepository);
        orden.verify(usuarioRepository).eliminarNotificacionesDelUsuario(10L);
        orden.verify(usuarioRepository).delete(f);
        verify(usuarioRepository).eliminarAnunciosDelFuncionario(10L);
        verify(supabaseAuthIntegration, never()).eliminarCuenta(any());
    }

    @Test
    void darBajaUsuario_conCuentaAuth_laEliminaTambienDeSupabase() {
        java.util.UUID authId = java.util.UUID.randomUUID();
        Funcionario f = new Funcionario();
        f.setId(10L);
        f.setTipo(Perfil.ADMINISTRADOR);
        f.setAuthId(authId);
        when(usuarioRepository.findById(10L)).thenReturn(Optional.of(f));

        usuarioService.darBajaUsuario(10L);

        verify(usuarioRepository).delete(f);
        verify(supabaseAuthIntegration).eliminarCuenta(authId);
    }

    @Test
    void darBajaUsuario_pacienteSinReservas_eliminaSusNotificacionesYLuegoElRegistro() {
        Paciente p = new Paciente();
        p.setId(20L);
        p.setTipo(Perfil.PACIENTE);
        when(usuarioRepository.findById(20L)).thenReturn(Optional.of(p));

        assertEquals(TipoBaja.FISICA, usuarioService.darBajaUsuario(20L));

        var orden = org.mockito.Mockito.inOrder(usuarioRepository);
        orden.verify(usuarioRepository).eliminarNotificacionesDelUsuario(20L);
        orden.verify(usuarioRepository).delete(p);
    }

    @Test
    void darBajaUsuario_pacienteConReservas_esLogicaYConservaSuHistoria() {
        Paciente p = new Paciente();
        p.setId(21L);
        p.setTipo(Perfil.PACIENTE);
        p.setActivo(true);
        when(usuarioRepository.findById(21L)).thenReturn(Optional.of(p));
        when(usuarioRepository.contarReservasDelPaciente(21L)).thenReturn(3L);

        assertEquals(TipoBaja.LOGICA, usuarioService.darBajaUsuario(21L));

        assertFalse(p.isActivo());
        verify(usuarioRepository).save(p);
        verify(usuarioRepository, never()).eliminarNotificacionesDelUsuario(any());
        verify(usuarioRepository, never()).delete(any(Usuario.class));
        verifyNoInteractions(supabaseAuthIntegration);
    }

    @Test
    void darBajaUsuario_medicoConReservas_esLogicaSinEliminarNada() {
        Medico m = new Medico();
        m.setId(30L);
        m.setTipo(Perfil.MEDICO);
        m.setActivo(true);
        when(usuarioRepository.findById(30L)).thenReturn(Optional.of(m));
        when(usuarioRepository.contarReservasEnTurnosDelMedico(30L)).thenReturn(2L);

        assertEquals(TipoBaja.LOGICA, usuarioService.darBajaUsuario(30L));

        assertFalse(m.isActivo());
        verify(usuarioRepository, never()).eliminarTurnosDelMedico(any());
        verify(usuarioRepository, never()).delete(any(Usuario.class));
    }

    @Test
    void darBajaUsuario_medicoSinReservas_eliminaSusNotificacionesYTurnosYElRegistro() {
        Medico m = new Medico();
        m.setId(31L);
        m.setTipo(Perfil.MEDICO);
        when(usuarioRepository.findById(31L)).thenReturn(Optional.of(m));

        TipoBaja resultado = usuarioService.darBajaUsuario(31L);

        assertEquals(TipoBaja.FISICA, resultado);
        // las notificaciones del médico cuelgan de id_usuario (V7): se borran antes del delete
        var orden = org.mockito.Mockito.inOrder(usuarioRepository);
        orden.verify(usuarioRepository).eliminarNotificacionesDelUsuario(31L);
        orden.verify(usuarioRepository).eliminarTurnosDelMedico(31L);
        orden.verify(usuarioRepository).delete(m);
    }

    @Test
    void darBajaUsuario_administradorSinHistorial_eliminaSusNotificacionesYElRegistro() {
        Funcionario admin = new Funcionario();
        admin.setId(50L);
        admin.setTipo(Perfil.ADMINISTRADOR);
        when(usuarioRepository.findById(50L)).thenReturn(Optional.of(admin));

        TipoBaja resultado = usuarioService.darBajaUsuario(50L);

        assertEquals(TipoBaja.FISICA, resultado);
        // el administrador también recibe avisos con id_usuario (V7): RF-34 los borra en toda baja física
        var orden = org.mockito.Mockito.inOrder(usuarioRepository);
        orden.verify(usuarioRepository).eliminarNotificacionesDelUsuario(50L);
        orden.verify(usuarioRepository).delete(admin);
        verify(usuarioRepository, never()).eliminarTurnosDelMedico(any());
        verify(usuarioRepository, never()).eliminarAnunciosDelFuncionario(any());
    }

    @Test
    void darBajaUsuario_funcionarioConTurnosOOrdenes_esLogica() {
        Funcionario f = new Funcionario();
        f.setId(40L);
        f.setTipo(Perfil.FUNCIONARIO);
        f.setActivo(true);
        when(usuarioRepository.findById(40L)).thenReturn(Optional.of(f));
        when(usuarioRepository.contarTurnosDelFuncionario(40L)).thenReturn(1L);

        assertEquals(TipoBaja.LOGICA, usuarioService.darBajaUsuario(40L));

        assertFalse(f.isActivo());
        verify(usuarioRepository, never()).eliminarAnunciosDelFuncionario(any());
        verify(usuarioRepository, never()).delete(any(Usuario.class));
    }

    @Test
    void darBajaUsuario_autobaja_seRechazaSinTocarLaBase() {
        SesionDTO admin = new SesionDTO(null, null, "10", null, null, Perfil.ADMINISTRADOR);

        assertThrows(DatosInvalidosException.class, () -> usuarioService.darBajaUsuario(admin, 10L));
        verify(usuarioRepository, never()).findById(any());
        verify(usuarioRepository, never()).delete(any(Usuario.class));
    }

    @Test
    void darBajaUsuario_idNulo_seRechaza() {
        assertThrows(DatosInvalidosException.class, () -> usuarioService.darBajaUsuario((Long) null));
    }

    @Test
    void darBajaUsuario_usuarioInexistente_lanzaUsuarioInexistenteException() {
        when(usuarioRepository.findById(999L)).thenReturn(Optional.empty());

        assertThrows(UsuarioInexistenteException.class, () -> usuarioService.darBajaUsuario(999L));
        verify(usuarioRepository, never()).delete(any(Usuario.class));
    }

    @Test
    void listarUsuarios_retornaPaginaMapeada() {
        UsuarioFiltro filtro = new UsuarioFiltro("Perez", "45678901", null, Genero.FEMENINO, Perfil.MEDICO, DireccionOrden.ASC);
        Pageable pageable = PageRequest.of(0, 10);

        Medico m = new Medico();
        m.setId(41L);
        m.setDni("45678901");
        m.setNombre("Lucía");
        m.setApellido("Pérez");
        m.setCorreo("lucia.perez@matute.uk");
        m.setGenero("FEMENINO");
        m.setTipo(Perfil.MEDICO);
        m.setActivo(true);

        Page<Usuario> pagina = new PageImpl<>(List.of(m), pageable, 1);
        when(usuarioRepository.findAll(any(Specification.class), any(Pageable.class))).thenReturn(pagina);

        Page<UsuarioDTO> resultado = usuarioService.listarUsuarios(filtro, pageable);

        assertNotNull(resultado);
        assertEquals(1, resultado.getTotalElements());
        assertEquals("Lucía", resultado.getContent().get(0).nombre());
        assertEquals(EstadoCuenta.ACTIVA, resultado.getContent().get(0).estado());
    }

    private Medico medicoConFoto(long id, String ruta) {
        Medico m = new Medico();
        m.setId(id);
        m.setDni("4567890" + id);
        m.setNombre("Med" + id);
        m.setApellido("Ico");
        m.setCorreo("m" + id + "@matute.uk");
        m.setTipo(Perfil.MEDICO);
        m.setActivo(true);
        m.setRutaFotoPerfil(ruta);
        return m;
    }

    @Test
    void listarUsuarios_firmaEnLoteUnaSolaVezConLasRutasNoNulas() {
        Pageable pageable = PageRequest.of(0, 10);
        Page<Usuario> pagina = new PageImpl<>(List.of(
                medicoConFoto(1, "usuarios/1/a.png"), medicoConFoto(2, null),
                medicoConFoto(3, "usuarios/3/c.png")), pageable, 3);
        when(usuarioRepository.findAll(any(Specification.class), any(Pageable.class))).thenReturn(pagina);
        when(storage.urlsFirmadasFotoPerfil(List.of("usuarios/1/a.png", "usuarios/3/c.png"), 300))
                .thenReturn(java.util.Map.of("usuarios/1/a.png", "https://s/a?t=1", "usuarios/3/c.png", "https://s/c?t=3"));

        List<UsuarioDTO> contenido = usuarioService.listarUsuarios(null, pageable).getContent();

        verify(storage, times(1)).urlsFirmadasFotoPerfil(anyList(), anyInt());
        assertEquals("https://s/a?t=1", contenido.get(0).urlFotoPerfil());
        assertNull(contenido.get(1).urlFotoPerfil());
        assertEquals("https://s/c?t=3", contenido.get(2).urlFotoPerfil());
    }

    @Test
    void listarUsuarios_conStorageCaidoResuelveConNulls() {
        Pageable pageable = PageRequest.of(0, 10);
        Page<Usuario> pagina = new PageImpl<>(List.of(medicoConFoto(1, "usuarios/1/a.png")), pageable, 1);
        when(usuarioRepository.findAll(any(Specification.class), any(Pageable.class))).thenReturn(pagina);
        when(storage.urlsFirmadasFotoPerfil(anyList(), anyInt())).thenReturn(java.util.Map.of());

        List<UsuarioDTO> contenido = usuarioService.listarUsuarios(null, pageable).getContent();

        assertEquals(1, contenido.size());
        assertNull(contenido.get(0).urlFotoPerfil());
    }

    @Test
    void listarUsuarios_sinFotosDevuelveNullEnElCampoNuevo() {
        Pageable pageable = PageRequest.of(0, 10);
        Page<Usuario> pagina = new PageImpl<>(List.of(medicoConFoto(1, null)), pageable, 1);
        when(usuarioRepository.findAll(any(Specification.class), any(Pageable.class))).thenReturn(pagina);

        assertNull(usuarioService.listarUsuarios(null, pageable).getContent().get(0).urlFotoPerfil());
    }

    @Test
    void editarPerfil_actualizaLosDatosDelUsuarioDeLaSesion() {
        Funcionario f = funcionarioDeLaSesion();
        when(usuarioRepository.findById(1L)).thenReturn(Optional.of(f));
        when(usuarioRepository.save(f)).thenReturn(f);

        PerfilDTO perfil = usuarioService.editarPerfil(
                sesionFuncionario(), 1L, new EditarPerfilRequest(" 099123456 ", "Av. Brasil", Genero.FEMENINO, null));

        assertNotNull(perfil);
        assertEquals("099123456", perfil.telefono());
        assertEquals("Av. Brasil", perfil.domicilio());
        assertEquals(Genero.FEMENINO, perfil.genero());
        verify(usuarioRepository).save(f);
    }

    @Test
    void editarPerfil_deOtroUsuarioLanzaAccesoNoAutorizadoSinGuardar() {
        when(usuarioRepository.findById(1L)).thenReturn(Optional.of(funcionarioDeLaSesion()));

        assertThrows(AccesoNoAutorizadoException.class, () -> usuarioService.editarPerfil(
                sesionFuncionario(), 2L, new EditarPerfilRequest("099123456", "Av. Brasil", Genero.FEMENINO, false)));
        verify(usuarioRepository, never()).save(any(Usuario.class));
    }

    @Test
    void editarPerfil_conTelefonoODomicilioMasLargosQueLaColumnaLanzaDatosInvalidosSinGuardar() {
        when(usuarioRepository.findById(1L)).thenReturn(Optional.of(funcionarioDeLaSesion()));

        assertThrows(DatosInvalidosException.class, () -> usuarioService.editarPerfil(
                sesionFuncionario(), 1L, new EditarPerfilRequest("0".repeat(31), null, null, null)));
        assertThrows(DatosInvalidosException.class, () -> usuarioService.editarPerfil(
                sesionFuncionario(), 1L, new EditarPerfilRequest(null, "a".repeat(256), null, null)));
        verify(usuarioRepository, never()).save(any(Usuario.class));
    }

    @Test
    void obtenerPerfil_devuelveLosDatosDelUsuarioDeLaSesion() {
        when(usuarioRepository.findById(1L)).thenReturn(Optional.of(funcionarioDeLaSesion()));

        PerfilDTO perfil = usuarioService.obtenerPerfil(sesionFuncionario());

        assertEquals("Lucía", perfil.nombre());
        assertEquals("lucia.perez@matute.uk", perfil.email());
        assertNull(perfil.notificacionesEmail());
    }

    @ParameterizedTest
    @ValueSource(booleans = {false, true})
    void editarPerfil_actualizaLaPreferenciaDelPaciente(boolean habilitada) {
        Paciente paciente = pacienteDeLaSesion();
        paciente.setNotificacionesEmail(!habilitada);
        when(usuarioRepository.findById(1L)).thenReturn(Optional.of(paciente));
        when(usuarioRepository.save(paciente)).thenReturn(paciente);

        PerfilDTO perfil = usuarioService.editarPerfil(sesionPaciente(), 1L,
                new EditarPerfilRequest(null, null, null, habilitada));

        assertEquals(habilitada, paciente.isNotificacionesEmail());
        assertEquals(habilitada, perfil.notificacionesEmail());
        verify(usuarioRepository).save(paciente);
    }

    @Test
    void editarPerfil_sinPreferenciaConservaLosCorreosDesactivados() {
        Paciente paciente = pacienteDeLaSesion();
        paciente.setNotificacionesEmail(false);
        when(usuarioRepository.findById(1L)).thenReturn(Optional.of(paciente));
        when(usuarioRepository.save(paciente)).thenReturn(paciente);

        PerfilDTO perfil = usuarioService.editarPerfil(sesionPaciente(), 1L,
                new EditarPerfilRequest("099123456", "Nueva dirección", null, null));

        assertFalse(paciente.isNotificacionesEmail());
        assertFalse(perfil.notificacionesEmail());
        assertEquals("099123456", paciente.getTelefono());
    }

    @Test
    void editarPerfil_rechazaPreferenciaDeOtroRolSinModificarSusDatos() {
        Funcionario funcionario = funcionarioDeLaSesion();
        when(usuarioRepository.findById(1L)).thenReturn(Optional.of(funcionario));

        assertThrows(DatosInvalidosException.class, () -> usuarioService.editarPerfil(
                sesionFuncionario(), 1L, new EditarPerfilRequest("999", null, null, false)));

        assertEquals("123", funcionario.getTelefono());
        verify(usuarioRepository, never()).save(any());
    }

    // --- reenvío de la activación (RF-27, D-024) -----------------------------

    @Test
    void reenviarActivacion_cuentaPendienteGeneraCodigoNuevoYMandaElCorreo() {
        Funcionario pendiente = funcionarioPendiente();
        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(pendiente));
        when(supabaseAuthIntegration.regenerarTokenActivacion("func@matute.uk")).thenReturn("tok-nuevo");
        when(enlacesFront.activacion("tok-nuevo")).thenReturn("https://front/activar-cuenta?token=tok-nuevo");

        usuarioService.reenviarActivacion(7L);

        verify(notificacionService).enviarCorreoActivacion("func@matute.uk", "https://front/activar-cuenta?token=tok-nuevo");
        verify(usuarioRepository, never()).save(any());
    }

    @Test
    void reenviarActivacion_correSinTransaccionParaQueElCorreoSalga() throws NoSuchMethodException {
        // Dentro de una transacción (y más si es de solo lectura) el aviso que guarda
        // enviarCorreoActivacion falla y el correo no sale: dio 500 en Render.
        assertNull(UsuarioService.class.getMethod("reenviarActivacion", Long.class)
                .getAnnotation(Transactional.class));
    }

    @Test
    void reenviarActivacion_usuarioInexistenteLanza404() {
        when(usuarioRepository.findById(7L)).thenReturn(Optional.empty());

        assertThrows(UsuarioInexistenteException.class, () -> usuarioService.reenviarActivacion(7L));
        verifyNoInteractions(supabaseAuthIntegration, notificacionService);
    }

    @Test
    void reenviarActivacion_cuentaActivaLanzaConflictoSinLlamarASupabase() {
        Funcionario activo = funcionarioPendiente();
        activo.setActivo(true);
        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(activo));

        assertThrows(CuentaYaRegistradaException.class, () -> usuarioService.reenviarActivacion(7L));
        verifyNoInteractions(supabaseAuthIntegration, notificacionService);
    }

    @Test
    void reenviarActivacion_pacienteOSinCuentaAuthLanzaDatosInvalidos() {
        Paciente paciente = new Paciente();
        paciente.setId(8L);
        paciente.setTipo(Perfil.PACIENTE);
        Funcionario sinAuth = funcionarioPendiente();
        sinAuth.setAuthId(null);
        when(usuarioRepository.findById(8L)).thenReturn(Optional.of(paciente));
        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(sinAuth));

        assertThrows(DatosInvalidosException.class, () -> usuarioService.reenviarActivacion(8L));
        assertThrows(DatosInvalidosException.class, () -> usuarioService.reenviarActivacion(7L));
        assertThrows(DatosInvalidosException.class, () -> usuarioService.reenviarActivacion(null));
        verifyNoInteractions(supabaseAuthIntegration, notificacionService);
    }

    @Test
    void reenviarActivacion_cuentaYaConfirmadaEnAuthNoMandaCorreo() {
        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(funcionarioPendiente()));
        when(supabaseAuthIntegration.regenerarTokenActivacion("func@matute.uk"))
                .thenThrow(new CuentaYaRegistradaException("La cuenta ya fue activada."));

        assertThrows(CuentaYaRegistradaException.class, () -> usuarioService.reenviarActivacion(7L));
        verifyNoInteractions(notificacionService);
    }

    private Funcionario funcionarioPendiente() {
        Funcionario f = new Funcionario();
        f.setId(7L);
        f.setTipo(Perfil.FUNCIONARIO);
        f.setCorreo("func@matute.uk");
        f.setActivo(false);
        f.setAuthId(AUTH_ID);
        return f;
    }

    @Test
    void obtenerPerfil_devuelveLaPreferenciaPersistidaDelPaciente() {
        Paciente paciente = pacienteDeLaSesion();
        paciente.setNotificacionesEmail(false);
        when(usuarioRepository.findById(1L)).thenReturn(Optional.of(paciente));

        assertFalse(usuarioService.obtenerPerfil(sesionPaciente()).notificacionesEmail());
    }

    private SesionDTO sesionPaciente() {
        return new SesionDTO("jwt", null, "1", "paciente@pruebas.medisync.uy", "Paciente", Perfil.PACIENTE);
    }

    private Paciente pacienteDeLaSesion() {
        Paciente paciente = new Paciente();
        paciente.setId(1L);
        return paciente;
    }

    private SesionDTO sesionFuncionario() {
        return new SesionDTO("access-jwt", null, "1", "lucia.perez@matute.uk", "Lucía Pérez", Perfil.FUNCIONARIO);
    }

    private Funcionario funcionarioDeLaSesion() {
        Funcionario f = new Funcionario();
        f.setId(1L);
        f.setNombre("Lucía");
        f.setApellido("Pérez");
        f.setCorreo("lucia.perez@matute.uk");
        f.setTelefono("123");
        f.setDomicilio("Calle 1");
        f.setActivo(true);
        return f;
    }
}
