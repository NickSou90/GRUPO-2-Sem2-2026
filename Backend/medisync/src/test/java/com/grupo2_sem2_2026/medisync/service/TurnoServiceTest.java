package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AltaTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.ModificacionTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.PreviewSuspensionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.SuspenderTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.TurnoDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.SolapamientoTurnoException;
import com.grupo2_sem2_2026.medisync.exception.TurnoNoSuspendidoException;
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

import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.temporal.TemporalAdjusters;
import java.time.DayOfWeek;
import java.util.HashSet;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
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

    @InjectMocks
    private TurnoService turnoService;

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
        when(reservaRepository.buscarReservasConfirmadasPorTurno(51L))
                .thenReturn(List.of(reserva(FECHA_BASE)));

        var pacientes = turnoService.listarPacientesDelTurno(sesion, 51L, FECHA_BASE);

        assertEquals(1, pacientes.size());
        assertEquals(90L, pacientes.getFirst().pacienteId());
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
        verify(turnoRepository).buscarSolapadosPorConsultorioExcluyendoTurno(
                2L, DiaSemana.MARTES, LocalTime.of(10, 0), LocalTime.of(13, 0), 51L
        );
        verify(turnoRepository).buscarSolapadosPorMedicoExcluyendoTurno(
                17L, DiaSemana.MARTES, LocalTime.of(10, 0), LocalTime.of(13, 0), 51L
        );
    }

    @Test
    void habilitacionSinCambiosConservaDiaYFranjaYReactivaElTurno() {
        TurnoSemanal turno = turno(51L);
        turno.setEstadoTurno(EstadoTurno.SUSPENDIDO_PERMANENTE);
        when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno));
        when(turnoRepository.save(turno)).thenReturn(turno);

        TurnoDTO response = turnoService.habilitarTurno(
                sesion(Perfil.FUNCIONARIO, 1L), 51L, new ModificacionTurnoRequest(null, null, null)
        );

        assertEquals(EstadoTurno.HABILITADO, response.estado());
        assertEquals(DiaSemana.LUNES, response.diaSemana());
        assertEquals(LocalTime.of(9, 0), turno.getHoraInicio());
    }

    @Test
    void habilitacionDeTurnoNoSuspendidoSeRechaza() {
        when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno(51L)));

        assertThrows(TurnoNoSuspendidoException.class, () -> turnoService.habilitarTurno(
                sesion(Perfil.FUNCIONARIO, 1L), 51L, new ModificacionTurnoRequest(DiaSemana.MARTES, null, null)
        ));
        verify(turnoRepository, never()).save(any());
    }

    @Test
    void habilitacionConSolapamientoSeRechazaYNoGuarda() {
        TurnoSemanal turno = turno(51L);
        turno.setEstadoTurno(EstadoTurno.SUSPENDIDO_TEMPORAL);
        when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno));
        when(turnoRepository.buscarSolapadosPorConsultorioExcluyendoTurno(
                2L, DiaSemana.MARTES, LocalTime.of(9, 0), LocalTime.NOON, 51L
        )).thenReturn(List.of(turno(60L)));

        assertThrows(SolapamientoTurnoException.class, () -> turnoService.habilitarTurno(
                sesion(Perfil.FUNCIONARIO, 1L), 51L, new ModificacionTurnoRequest(DiaSemana.MARTES, null, null)
        ));
        verify(turnoRepository, never()).save(any());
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
                DiaSemana.LUNES, LocalTime.of(9, 0), LocalTime.NOON, 17L, 4L, 2L, 12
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
