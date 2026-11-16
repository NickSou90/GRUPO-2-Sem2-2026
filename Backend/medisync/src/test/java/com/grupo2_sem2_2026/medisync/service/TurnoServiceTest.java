package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AltaTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.FiltroTurnosMedico;
import com.grupo2_sem2_2026.medisync.dto.ModificacionTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.PreviewSuspensionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.SuspenderTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.TurnoDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.SolapamientoTurnoException;
import com.grupo2_sem2_2026.medisync.exception.TurnoNoSuspendidoException;
import com.grupo2_sem2_2026.medisync.dto.UsuarioDTO;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.model.Consultorio;
import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TipoSuspension;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.repository.ConsultorioRepository;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.TurnoRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;

import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.temporal.TemporalAdjusters;
import java.time.DayOfWeek;
import java.util.HashSet;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class TurnoServiceTest {

    private static final LocalDate FECHA_BASE = LocalDate.now(ZoneId.of("America/Montevideo"))
            .with(TemporalAdjusters.next(DayOfWeek.MONDAY))
            .plusWeeks(2);

    @Mock
    private CatalogoService catalogoService;
    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private ConsultorioRepository consultorioRepository;
    @Mock
    private EspecialidadRepository especialidadRepository;
    @Mock
    private TurnoRepository turnoRepository;
    @Mock
    private ReservaRepository reservaRepository;
    @Mock
    private SupabaseStorageIntegration storage;

    @InjectMocks
    private TurnoService turnoService;

    private static final List<LocalTime> GRILLA = List.of(
            LocalTime.of(9, 0), LocalTime.of(9, 30), LocalTime.of(10, 0),
            LocalTime.of(10, 30), LocalTime.of(11, 0), LocalTime.of(11, 30)
    );

    private Medico medicoConFoto(long id, String ruta) {
        Medico m = new Medico();
        m.setId(id);
        m.setDni("4567890" + id);
        m.setNombre("Med" + id);
        m.setApellido("Ico");
        m.setCorreo("m" + id + "@medisync.uy");
        m.setTipo(Perfil.MEDICO);
        m.setActivo(true);
        m.setEspecialidades(new HashSet<>());
        m.setRutaFotoPerfil(ruta);
        return m;
    }

    private void prepararFormulario(List<Medico> medicos) {
        when(catalogoService.listarEspecialidades(any(), any())).thenReturn(Page.empty());
        when(catalogoService.listarConsultorios(any(), any())).thenReturn(Page.empty());
        when(usuarioRepository.buscarPorPerfil(Perfil.MEDICO)).thenReturn(new java.util.ArrayList<>(medicos));
    }

    @Test
    void formularioFirmaEnLoteUnaVezLasRutasDeLosMedicos() {
        prepararFormulario(List.of(medicoConFoto(1, "usuarios/1/a.png"), medicoConFoto(2, null)));
        when(storage.urlsFirmadasFotoPerfil(List.of("usuarios/1/a.png"), 300))
                .thenReturn(java.util.Map.of("usuarios/1/a.png", "https://s/a?t=1"));

        List<UsuarioDTO> medicos = turnoService.obtenerDatosFormularioAlta(sesion(Perfil.FUNCIONARIO, 1L)).medicos();

        verify(storage, org.mockito.Mockito.times(1)).urlsFirmadasFotoPerfil(any(), org.mockito.ArgumentMatchers.anyInt());
        assertEquals("https://s/a?t=1", medicos.get(0).urlFotoPerfil());
        org.junit.jupiter.api.Assertions.assertNull(medicos.get(1).urlFotoPerfil());
    }

    @Test
    void formularioConStorageCaidoDevuelveMedicosConNulls() {
        prepararFormulario(List.of(medicoConFoto(1, "usuarios/1/a.png")));
        when(storage.urlsFirmadasFotoPerfil(any(), org.mockito.ArgumentMatchers.anyInt()))
                .thenReturn(java.util.Map.of());

        List<UsuarioDTO> medicos = turnoService.obtenerDatosFormularioAlta(sesion(Perfil.FUNCIONARIO, 1L)).medicos();

        assertEquals(1, medicos.size());
        org.junit.jupiter.api.Assertions.assertNull(medicos.get(0).urlFotoPerfil());
    }

    @Test
    void formularioSinFotosDevuelveNullEnElCampoNuevo() {
        prepararFormulario(List.of(medicoConFoto(1, null)));

        List<UsuarioDTO> medicos = turnoService.obtenerDatosFormularioAlta(sesion(Perfil.FUNCIONARIO, 1L)).medicos();

        org.junit.jupiter.api.Assertions.assertNull(medicos.get(0).urlFotoPerfil());
    }

    @Test
    void altaValidaLosDosEjesYGuardaTurnoHabilitado() {
        prepararAlta();
        when(turnoRepository.buscarSolapadosPorConsultorio(2L, DiaSemana.LUNES,
                LocalTime.of(9, 0), LocalTime.NOON)).thenReturn(List.of());
        when(turnoRepository.buscarSolapadosPorMedico(17L, DiaSemana.LUNES,
                LocalTime.of(9, 0), LocalTime.NOON)).thenReturn(List.of());
        when(turnoRepository.save(any(TurnoSemanal.class))).thenAnswer(invocation -> {
            TurnoSemanal turno = invocation.getArgument(0);
            turno.setId(51L);
            return turno;
        });

        TurnoDTO response = turnoService.darAltaTurno(sesion(Perfil.FUNCIONARIO, 1L), requestAlta());

        assertEquals(51L, response.id());
        assertEquals(EstadoTurno.HABILITADO, response.estado());
        assertEquals(6, response.capacidadMaxima());
        assertEquals(GRILLA, response.horasDisponibles());
        verify(turnoRepository).buscarSolapadosPorConsultorio(
                2L, DiaSemana.LUNES, LocalTime.of(9, 0), LocalTime.NOON
        );
        verify(turnoRepository).buscarSolapadosPorMedico(
                17L, DiaSemana.LUNES, LocalTime.of(9, 0), LocalTime.NOON
        );
        verify(turnoRepository).save(any(TurnoSemanal.class));
    }

    @Test
    void altaNoGuardaCuandoElMedicoTieneUnTurnoSuperpuesto() {
        prepararAlta();
        when(turnoRepository.buscarSolapadosPorConsultorio(2L, DiaSemana.LUNES,
                LocalTime.of(9, 0), LocalTime.NOON)).thenReturn(List.of());
        when(turnoRepository.buscarSolapadosPorMedico(17L, DiaSemana.LUNES,
                LocalTime.of(9, 0), LocalTime.NOON)).thenReturn(List.of(new TurnoSemanal()));

        assertThrows(SolapamientoTurnoException.class,
                () -> turnoService.darAltaTurno(sesion(Perfil.FUNCIONARIO, 1L), requestAlta()));

        verify(turnoRepository).buscarSolapadosPorConsultorio(
                2L, DiaSemana.LUNES, LocalTime.of(9, 0), LocalTime.NOON
        );
        verify(turnoRepository).buscarSolapadosPorMedico(
                17L, DiaSemana.LUNES, LocalTime.of(9, 0), LocalTime.NOON
        );
        verify(turnoRepository, never()).save(any(TurnoSemanal.class));
    }

    @Test
    void previewIncluyeReservasYPrimeraFechaLibre() {
        TurnoSemanal turno = turno(51L);
        ReservaOrden reserva = reserva(FECHA_BASE);
        SesionDTO sesion = sesion(Perfil.FUNCIONARIO, 1L);
        when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno));
        when(reservaRepository.buscarReservasConfirmadasPorTurno(51L)).thenReturn(List.of(reserva));

        PreviewSuspensionDTO preview = turnoService.previsualizarSuspension(
                sesion, 51L, TipoSuspension.TEMPORAL
        );

        assertEquals(FECHA_BASE.plusWeeks(1), preview.fechaEntradaEnVigor());
        assertEquals(TipoSuspension.TEMPORAL, preview.tipo());
        assertEquals(1, preview.reservasAfectadas().size());
        assertEquals(90L, preview.reservasAfectadas().getFirst().pacienteId());
        verify(turnoRepository, never()).save(any(TurnoSemanal.class));
    }

    @Test
    void previewSinReservasProponeVigenciaInmediata() {
        TurnoSemanal turno = turno(51L);
        SesionDTO sesion = sesion(Perfil.FUNCIONARIO, 1L);
        when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno));
        when(reservaRepository.buscarReservasConfirmadasPorTurno(51L)).thenReturn(List.of());

        PreviewSuspensionDTO preview = turnoService.previsualizarSuspension(
                sesion, 51L, TipoSuspension.PERMANENTE
        );

        assertEquals(LocalDate.now(ZoneId.of("America/Montevideo")), preview.fechaEntradaEnVigor());
        assertEquals(List.of(), preview.reservasAfectadas());
    }

    @Test
    void confirmacionRecalculaLaFechaYGuardaSuspensionTemporal() {
        TurnoSemanal turno = turno(51L);
        SesionDTO sesion = sesion(Perfil.FUNCIONARIO, 1L);
        when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno));
        when(reservaRepository.buscarReservasConfirmadasPorTurno(51L))
                .thenReturn(List.of(reserva(FECHA_BASE)));
        when(reservaRepository.bloquearTurnoParaReserva(51L)).thenReturn(Optional.of(turno));
        when(turnoRepository.save(turno)).thenReturn(turno);

        PreviewSuspensionDTO preview = turnoService.previsualizarSuspension(
                sesion, 51L, TipoSuspension.TEMPORAL
        );
        TurnoDTO response = turnoService.suspenderTurno(
                sesion, new SuspenderTurnoRequest(
                        51L, TipoSuspension.TEMPORAL, preview.fechaEntradaEnVigor(),
                        preview.huellaReservasConfirmadas()
                )
        );

        assertEquals(EstadoTurno.SUSPENDIDO_TEMPORAL, response.estado());
        assertEquals(FECHA_BASE.plusWeeks(1), turno.getFechaSuspension());
        verify(turnoRepository).save(turno);
    }

    @Test
    void confirmacionRechazaFechaQueNoCoincideConLaRegla() {
        TurnoSemanal turno = turno(51L);
        SesionDTO sesion = sesion(Perfil.FUNCIONARIO, 1L);
        when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno));
        when(reservaRepository.buscarReservasConfirmadasPorTurno(51L))
                .thenReturn(List.of(reserva(FECHA_BASE)));
        when(reservaRepository.bloquearTurnoParaReserva(51L)).thenReturn(Optional.of(turno));
        PreviewSuspensionDTO preview = turnoService.previsualizarSuspension(
                sesion, 51L, TipoSuspension.PERMANENTE
        );

        assertThrows(DatosInvalidosException.class, () -> turnoService.suspenderTurno(
                sesion, new SuspenderTurnoRequest(
                        51L, TipoSuspension.PERMANENTE, FECHA_BASE, preview.huellaReservasConfirmadas()
                )
        ));

        verify(turnoRepository, never()).save(any(TurnoSemanal.class));
    }

    @Test
    void confirmacionAvisaSiLasReservasCambianDespuesDelPreview() {
        TurnoSemanal turno = turno(51L);
        ReservaOrden reservaPreview = reserva(FECHA_BASE);
        ReservaOrden reservaActualizada = reserva(FECHA_BASE);
        reservaActualizada.setId(74L);
        SesionDTO sesion = sesion(Perfil.FUNCIONARIO, 1L);
        when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno));
        when(reservaRepository.bloquearTurnoParaReserva(51L)).thenReturn(Optional.of(turno));
        when(reservaRepository.buscarReservasConfirmadasPorTurno(51L))
                .thenReturn(List.of(reservaPreview))
                .thenReturn(List.of(reservaActualizada));
        PreviewSuspensionDTO preview = turnoService.previsualizarSuspension(
                sesion, 51L, TipoSuspension.TEMPORAL
        );

        DatosInvalidosException exception = assertThrows(DatosInvalidosException.class,
                () -> turnoService.suspenderTurno(sesion, new SuspenderTurnoRequest(
                        51L, TipoSuspension.TEMPORAL, preview.fechaEntradaEnVigor(),
                        preview.huellaReservasConfirmadas()
                )));

        assertEquals(
                "Las reservas cambiaron desde la previsualización. Vuelva a previsualizar la suspensión.",
                exception.getMessage()
        );
        verify(turnoRepository, never()).save(any(TurnoSemanal.class));
    }

    @Test
    void funcionarioPuedeConsultarPacientesDelTurno() {
        TurnoSemanal turno = turno(51L);
        SesionDTO sesion = sesion(Perfil.FUNCIONARIO, 1L);
        when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno));
        when(reservaRepository.buscarActivasPorTurnoYFecha(51L, FECHA_BASE))
                .thenReturn(List.of(reserva(FECHA_BASE)));

        var pacientes = turnoService.listarPacientesDelTurno(sesion, 51L, FECHA_BASE);

        assertEquals(1, pacientes.size());
        assertEquals(90L, pacientes.getFirst().pacienteId());
    }

    @Test
    void medicoAsignadoVePacientesDelTurnoConLaHoraDeLaReserva() {
        ReservaOrden reserva = reserva(FECHA_BASE);
        reserva.setHora(LocalTime.of(9, 30));
        when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno(51L)));
        when(reservaRepository.buscarActivasPorTurnoYFecha(51L, FECHA_BASE)).thenReturn(List.of(reserva));

        var pacientes = turnoService.listarPacientesDelTurno(sesion(Perfil.MEDICO, 17L), 51L, FECHA_BASE);

        assertEquals("Ana Pérez", pacientes.getFirst().nombrePaciente());
        assertEquals(LocalTime.of(9, 30), pacientes.getFirst().hora());
    }

    @Test
    void medicoNoVePacientesDeUnTurnoAjeno() {
        when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno(51L)));

        assertThrows(AccesoNoAutorizadoException.class,
                () -> turnoService.listarPacientesDelTurno(sesion(Perfil.MEDICO, 18L), 51L, FECHA_BASE));

        verify(reservaRepository, never()).buscarActivasPorTurnoYFecha(any(), any());
    }

    @Test
    void pacientesDelTurnoEsSoloParaMedicosYFuncionarios() {
        assertThrows(AccesoNoAutorizadoException.class,
                () -> turnoService.listarPacientesDelTurno(sesion(Perfil.PACIENTE, 90L), 51L, FECHA_BASE));
    }

    @Test
    void habilitacionExcluyeElMismoTurnoDeLosDosChequeosDeConflicto() {
        TurnoSemanal turno = turno(51L);
        turno.setEstadoTurno(EstadoTurno.SUSPENDIDO_TEMPORAL);
        SesionDTO sesion = sesion(Perfil.FUNCIONARIO, 1L);
        when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno));
        when(turnoRepository.buscarSolapadosPorConsultorioExcluyendoTurno(
                2L, DiaSemana.MARTES, LocalTime.of(10, 0), LocalTime.of(13, 0), 51L
        )).thenReturn(List.of());
        when(turnoRepository.buscarSolapadosPorMedicoExcluyendoTurno(
                17L, DiaSemana.MARTES, LocalTime.of(10, 0), LocalTime.of(13, 0), 51L
        )).thenReturn(List.of());
        when(turnoRepository.save(turno)).thenReturn(turno);

        TurnoDTO response = turnoService.habilitarTurno(
                sesion, 51L, new ModificacionTurnoRequest(
                        DiaSemana.MARTES, LocalTime.of(10, 0), LocalTime.of(13, 0)
                )
        );

        assertEquals(EstadoTurno.HABILITADO, response.estado());
        assertEquals(DiaSemana.MARTES, response.diaSemana());
        assertEquals(6, response.capacidadMaxima());
        verify(turnoRepository).buscarSolapadosPorConsultorioExcluyendoTurno(
                2L, DiaSemana.MARTES, LocalTime.of(10, 0), LocalTime.of(13, 0), 51L
        );
        verify(turnoRepository).buscarSolapadosPorMedicoExcluyendoTurno(
                17L, DiaSemana.MARTES, LocalTime.of(10, 0), LocalTime.of(13, 0), 51L
        );
    }

    @Test
    void altaRechazaHorasQueNoCaenEnPuntoOYMedia() {
        SesionDTO sesion = sesion(Perfil.FUNCIONARIO, 1L);
        for (LocalTime[] franja : List.of(
                new LocalTime[]{LocalTime.of(9, 15), LocalTime.NOON},
                new LocalTime[]{LocalTime.of(9, 0), LocalTime.of(12, 15)},
                new LocalTime[]{LocalTime.of(9, 0, 30), LocalTime.NOON})) {
            assertThrows(DatosInvalidosException.class, () -> turnoService.darAltaTurno(sesion,
                    new AltaTurnoRequest(DiaSemana.LUNES, franja[0], franja[1], 17L, 4L, 2L)));
        }

        verify(turnoRepository, never()).save(any(TurnoSemanal.class));
    }

    @Test
    void habilitacionRecalculaLaCapacidadAlCambiarLaFranja() {
        TurnoSemanal turno = turno(51L);
        turno.setEstadoTurno(EstadoTurno.SUSPENDIDO_TEMPORAL);
        when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno));
        when(turnoRepository.save(turno)).thenReturn(turno);

        TurnoDTO response = turnoService.habilitarTurno(sesion(Perfil.FUNCIONARIO, 1L), 51L,
                new ModificacionTurnoRequest(null, LocalTime.of(10, 0), LocalTime.of(11, 30)));

        assertEquals(3, response.capacidadMaxima());
        assertEquals(3, turno.getCantidadCupos());
    }

    @Test
    void habilitacionRechazaUnaFranjaNuevaDesalineada() {
        TurnoSemanal turno = turno(51L);
        turno.setEstadoTurno(EstadoTurno.SUSPENDIDO_TEMPORAL);
        when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno));

        assertThrows(DatosInvalidosException.class, () -> turnoService.habilitarTurno(
                sesion(Perfil.FUNCIONARIO, 1L), 51L,
                new ModificacionTurnoRequest(null, null, LocalTime.of(12, 15))));

        verify(turnoRepository, never()).save(any(TurnoSemanal.class));
    }

    @Test
    void listadoRestaLasReservasActivasDeLaFechaPedida() {
        Pageable pagina = PageRequest.of(0, 20);
        TurnoSemanal turno = turno(51L);
        ReservaOrden reservada = reserva(FECHA_BASE);
        reservada.setHora(LocalTime.of(9, 30));
        reservada.setTurno(turno);
        when(turnoRepository.buscarPorConsultorio(2L, pagina))
                .thenReturn(new PageImpl<>(List.of(turno)));
        // las reservas de toda la página salen en una sola consulta
        when(reservaRepository.buscarActivasPorTurnosEntreFechas(List.of(51L), FECHA_BASE, FECHA_BASE))
                .thenReturn(List.of(reservada));

        Page<TurnoDTO> resultado = turnoService.listarTurnosPorConsultorio(
                sesion(Perfil.FUNCIONARIO, 1L), 2L, FECHA_BASE, pagina
        );

        assertEquals(List.of(LocalTime.of(9, 0), LocalTime.of(10, 0), LocalTime.of(10, 30),
                LocalTime.of(11, 0), LocalTime.of(11, 30)), resultado.getContent().getFirst().horasDisponibles());
    }

    @Test
    void listadoSinFechaUsaLaProximaOcurrenciaDelDiaDelTurno() {
        Pageable pagina = PageRequest.of(0, 20);
        LocalDate hoy = LocalDate.now(ZoneId.of("America/Montevideo"));
        when(turnoRepository.buscarPorConsultorio(2L, pagina))
                .thenReturn(new PageImpl<>(List.of(turno(51L))));

        LocalDate proximoLunes = hoy.with(TemporalAdjusters.nextOrSame(DayOfWeek.MONDAY));
        TurnoSemanal turno = turno(51L);
        ReservaOrden delProximoLunes = reserva(proximoLunes);
        delProximoLunes.setHora(LocalTime.of(9, 30));
        delProximoLunes.setTurno(turno);
        ReservaOrden deOtroDia = reserva(proximoLunes.equals(hoy) ? hoy.plusDays(1) : hoy);
        deOtroDia.setHora(LocalTime.of(10, 0));
        deOtroDia.setTurno(turno);
        when(turnoRepository.buscarPorConsultorio(2L, pagina))
                .thenReturn(new PageImpl<>(List.of(turno)));
        // la próxima ocurrencia siempre cae en los próximos 7 días: se piden todas juntas
        when(reservaRepository.buscarActivasPorTurnosEntreFechas(List.of(51L), hoy, hoy.plusDays(6)))
                .thenReturn(List.of(delProximoLunes, deOtroDia));

        List<LocalTime> horas = turnoService
                .listarTurnosPorConsultorio(sesion(Perfil.FUNCIONARIO, 1L), 2L, null, pagina)
                .getContent().getFirst().horasDisponibles();

        // solo descuenta la reserva de la próxima ocurrencia del día del turno
        assertFalse(horas.contains(LocalTime.of(9, 30)));
        assertTrue(horas.contains(LocalTime.of(10, 0)));
    }

    @Test
    void listadoDelMedicoCalculaLasHorasDeLaFechaPedida() {
        Pageable pagina = PageRequest.of(0, 20);
        when(turnoRepository.buscarPorMedico(
                eq(17L), any(), any(), eq(FECHA_BASE), eq(EstadoReserva.CANCELADO), eq(pagina)
        )).thenReturn(new PageImpl<>(List.of(turno(51L))));

        Page<TurnoDTO> resultado = turnoService.listarTurnosDelMedico(
                sesion(Perfil.MEDICO, 17L), new FiltroTurnosMedico(null, null), FECHA_BASE, pagina
        );

        assertEquals(GRILLA, resultado.getContent().getFirst().horasDisponibles());
        // las reservas de toda la página, en una sola consulta
        verify(reservaRepository).buscarActivasPorTurnosEntreFechas(List.of(51L), FECHA_BASE, FECHA_BASE);
        verify(reservaRepository, never()).buscarActivasPorTurnoYFecha(any(), any());
    }

    @Test
    void listadoDelMedicoFiltraYCuentaLasReservasDeLaFechaPedida() {
        Pageable pagina = PageRequest.of(0, 20);
        TurnoSemanal turno = turno(51L);
        when(turnoRepository.buscarPorMedico(17L, 2, 5, FECHA_BASE, EstadoReserva.CANCELADO, pagina))
                .thenReturn(new PageImpl<>(List.of(turno)));
        List<ReservaOrden> delDia = new java.util.ArrayList<>();
        for (int i = 0; i < 3; i++) {
            ReservaOrden reserva = reserva(FECHA_BASE);
            reserva.setHora(LocalTime.of(9 + i, 0));
            reserva.setTurno(turno);
            delDia.add(reserva);
        }
        when(reservaRepository.buscarActivasPorTurnosEntreFechas(List.of(51L), FECHA_BASE, FECHA_BASE))
                .thenReturn(delDia);

        Page<TurnoDTO> resultado = turnoService.listarTurnosDelMedico(
                sesion(Perfil.MEDICO, 17L), new FiltroTurnosMedico(2, 5), FECHA_BASE, pagina
        );

        // la cantidad del día sale de las mismas reservas: sin consulta de conteo aparte
        assertEquals(3L, resultado.getContent().getFirst().cantidadReservas());
        verify(reservaRepository, never()).contarReservasActivas(any(), any());
    }

    @Test
    void listadoDelMedicoSinFechaCuentaTodasLasFechas() {
        Pageable pagina = PageRequest.of(0, 20);
        when(turnoRepository.buscarPorMedico(17L, null, null, null, EstadoReserva.CANCELADO, pagina))
                .thenReturn(new PageImpl<>(List.of(turno(51L), turno(52L))));
        when(reservaRepository.contarReservasActivasPorTurno(List.of(51L, 52L)))
                .thenReturn(List.<Object[]>of(new Object[]{51L, 8L}));

        Page<TurnoDTO> resultado = turnoService.listarTurnosDelMedico(
                sesion(Perfil.MEDICO, 17L), null, null, pagina
        );

        // un solo conteo agrupado para la página; el turno sin reservas queda en 0
        assertEquals(8L, resultado.getContent().get(0).cantidadReservas());
        assertEquals(0L, resultado.getContent().get(1).cantidadReservas());
        verify(reservaRepository, never()).contarReservasActivasDelTurno(any());
    }

    @Test
    void listadoDelMedicoRechazaUnRangoInvalidoDeReservas() {
        for (FiltroTurnosMedico filtro : List.of(
                new FiltroTurnosMedico(-1, null), new FiltroTurnosMedico(null, -1), new FiltroTurnosMedico(5, 2))) {
            assertThrows(DatosInvalidosException.class, () -> turnoService.listarTurnosDelMedico(
                    sesion(Perfil.MEDICO, 17L), filtro, null, PageRequest.of(0, 20)
            ));
        }
    }

    @Test
    void listadoDelMedicoEsSoloParaMedicos() {
        assertThrows(AccesoNoAutorizadoException.class, () -> turnoService.listarTurnosDelMedico(
                sesion(Perfil.FUNCIONARIO, 1L), null, null, PageRequest.of(0, 20)
        ));
    }

    @Test
    void turnoSuspendidoCalculaSusHorasIgualQueUnoHabilitado() {
        TurnoSemanal turno = turno(51L);
        turno.setEstadoTurno(EstadoTurno.SUSPENDIDO_TEMPORAL);
        Pageable pagina = PageRequest.of(0, 20);
        when(turnoRepository.buscarPorConsultorio(2L, pagina)).thenReturn(new PageImpl<>(List.of(turno)));

        Page<TurnoDTO> resultado = turnoService.listarTurnosPorConsultorio(
                sesion(Perfil.FUNCIONARIO, 1L), 2L, FECHA_BASE, pagina
        );

        assertEquals(GRILLA, resultado.getContent().getFirst().horasDisponibles());
    }

    private void prepararAlta() {
        SesionDTO sesion = sesion(Perfil.FUNCIONARIO, 1L);
        when(usuarioRepository.findById(1L)).thenReturn(Optional.of(funcionario(1L)));
        when(usuarioRepository.findById(17L)).thenReturn(Optional.of(medico(17L)));
        Especialidad especialidad = new Especialidad();
        especialidad.setId(4L);
        Consultorio consultorio = new Consultorio();
        consultorio.setId(2L);
        when(especialidadRepository.findById(4L)).thenReturn(Optional.of(especialidad));
        when(consultorioRepository.findById(2L)).thenReturn(Optional.of(consultorio));
    }

    private AltaTurnoRequest requestAlta() {
        return new AltaTurnoRequest(
                DiaSemana.LUNES, LocalTime.of(9, 0), LocalTime.NOON, 17L, 4L, 2L
        );
    }

    private SesionDTO sesion(Perfil perfil, Long usuarioId) {
        return new SesionDTO(null, null, usuarioId.toString(), null, null, perfil);
    }

    private Funcionario funcionario(Long id) {
        Funcionario funcionario = new Funcionario();
        funcionario.setId(id);
        funcionario.setActivo(true);
        return funcionario;
    }

    private Medico medico(Long id) {
        Medico medico = new Medico();
        medico.setId(id);
        medico.setActivo(true);
        Especialidad especialidad = new Especialidad();
        especialidad.setId(4L);
        medico.setEspecialidades(new HashSet<>(List.of(especialidad)));
        return medico;
    }

    private TurnoSemanal turno(Long id) {
        TurnoSemanal turno = new TurnoSemanal();
        turno.setId(id);
        turno.setDia(DiaSemana.LUNES);
        turno.setHoraInicio(LocalTime.of(9, 0));
        turno.setHoraFin(LocalTime.NOON);
        turno.setCantidadCupos(12);
        turno.setEstadoTurno(EstadoTurno.HABILITADO);
        turno.setMedico(medico(17L));
        Especialidad especialidad = new Especialidad();
        especialidad.setId(4L);
        turno.setEspecialidad(especialidad);
        Consultorio consultorio = new Consultorio();
        consultorio.setId(2L);
        turno.setConsultorio(consultorio);
        return turno;
    }

    private ReservaOrden reserva(LocalDate fecha) {
        Paciente paciente = new Paciente();
        paciente.setId(90L);
        paciente.setNombre("Ana");
        paciente.setApellido("Pérez");
        paciente.setDni(12345678);
        ReservaOrden reserva = new ReservaOrden();
        reserva.setId(73L);
        reserva.setNumero(1);
        reserva.setFecha(fecha);
        reserva.setEstado(EstadoReserva.RESERVADO);
        reserva.setPaciente(paciente);
        return reserva;
    }
}
