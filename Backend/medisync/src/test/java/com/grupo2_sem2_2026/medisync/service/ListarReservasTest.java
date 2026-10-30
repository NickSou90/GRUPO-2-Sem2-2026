package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.FiltroReservasPaciente;
import com.grupo2_sem2_2026.medisync.dto.ReservaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.integration.PdfGenerator;
import com.grupo2_sem2_2026.medisync.model.Consultorio;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.security.access.AccessDeniedException;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** RF-10 — Historial de reservas del paciente. */
@ExtendWith(MockitoExtension.class)
class ListarReservasTest {

    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private ReservaRepository reservaRepository;
    @Mock
    private PaseRepository paseRepository;
    @Mock
    private EspecialidadRepository especialidadRepository;
    @Mock
    private ConsultaRepository consultaRepository;
    @Mock
    private NotificacionService notificacionService;
    @Mock
    private PdfGenerator pdfGenerator;

    @InjectMocks
    private ReservaService reservaService;

    @Test
    void listaSoloLasReservasDelPacienteDeLaSesionConSusFiltros() {
        prepararPaciente();
        LocalDate desde = LocalDate.of(2026, 11, 1);
        LocalDate hasta = LocalDate.of(2026, 11, 30);
        when(reservaRepository.buscarReservasDelPaciente(any(), any(), any(), any(), any()))
                .thenReturn(new PageImpl<>(List.of(reserva(73L)), PageRequest.of(0, 20), 1));

        Page<ReservaDetalleDTO> pagina = reservaService.listarReservas(
                sesionPaciente(),
                new FiltroReservasPaciente(3L, desde, hasta, DireccionOrden.ASC),
                PageRequest.of(0, 20));

        verify(reservaRepository).buscarReservasDelPaciente(
                eq42(), eq(3L), eq(desde), eq(hasta), any(Pageable.class));
        assertEquals(1, pagina.getTotalElements());
        ReservaDetalleDTO item = pagina.getContent().get(0);
        assertEquals(73L, item.id());
        assertEquals("Cardiología", item.especialidad().nombre());
        assertEquals("Marta", item.medico().nombre());
    }

    @Test
    void ordenaPorFechaHoraEIdSegunLaDireccionPedida() {
        prepararPaciente();
        when(reservaRepository.buscarReservasDelPaciente(any(), any(), any(), any(), any()))
                .thenReturn(Page.empty());

        reservaService.listarReservas(sesionPaciente(),
                new FiltroReservasPaciente(null, null, null, DireccionOrden.ASC), PageRequest.of(2, 10));
        reservaService.listarReservas(sesionPaciente(),
                new FiltroReservasPaciente(null, null, null, DireccionOrden.DESC), PageRequest.of(0, 5));

        ArgumentCaptor<Pageable> captor = ArgumentCaptor.forClass(Pageable.class);
        verify(reservaRepository, org.mockito.Mockito.times(2))
                .buscarReservasDelPaciente(any(), isNull(), isNull(), isNull(), captor.capture());
        Pageable asc = captor.getAllValues().get(0);
        Pageable desc = captor.getAllValues().get(1);
        assertEquals(2, asc.getPageNumber());
        assertEquals(10, asc.getPageSize());
        assertEquals(Sort.by(Sort.Direction.ASC, "fecha", "hora", "id"), asc.getSort());
        assertEquals(Sort.by(Sort.Direction.DESC, "fecha", "hora", "id"), desc.getSort());
    }

    @Test
    void sinFiltroNiOrdenListaTodoConLasMasRecientesPrimero() {
        prepararPaciente();
        when(reservaRepository.buscarReservasDelPaciente(any(), any(), any(), any(), any()))
                .thenReturn(Page.empty());

        reservaService.listarReservas(sesionPaciente(), null, null);

        ArgumentCaptor<Pageable> captor = ArgumentCaptor.forClass(Pageable.class);
        verify(reservaRepository).buscarReservasDelPaciente(
                eq42(), isNull(), isNull(), isNull(), captor.capture());
        assertEquals(0, captor.getValue().getPageNumber());
        assertEquals(20, captor.getValue().getPageSize());
        assertEquals(Sort.by(Sort.Direction.DESC, "fecha", "hora", "id"), captor.getValue().getSort());
    }

    @Test
    void aceptaUnSoloLimiteDeFechaOUnRangoDeUnDia() {
        prepararPaciente();
        when(reservaRepository.buscarReservasDelPaciente(any(), any(), any(), any(), any()))
                .thenReturn(Page.empty());
        LocalDate dia = LocalDate.of(2026, 11, 4);

        reservaService.listarReservas(sesionPaciente(),
                new FiltroReservasPaciente(null, dia, null, null), PageRequest.of(0, 20));
        reservaService.listarReservas(sesionPaciente(),
                new FiltroReservasPaciente(null, dia, dia, null), PageRequest.of(0, 20));

        verify(reservaRepository, org.mockito.Mockito.times(2))
                .buscarReservasDelPaciente(any(), any(), any(), any(), any());
    }

    @Test
    void rechazaUnRangoDeFechasInvertido() {
        prepararPaciente();

        assertThrows(DatosInvalidosException.class, () -> reservaService.listarReservas(
                sesionPaciente(),
                new FiltroReservasPaciente(null, LocalDate.of(2026, 11, 30), LocalDate.of(2026, 11, 1), null),
                PageRequest.of(0, 20)));

        verify(reservaRepository, never()).buscarReservasDelPaciente(any(), any(), any(), any(), any());
    }

    @Test
    void rechazaSesionNulaODeOtroPerfil() {
        assertThrows(AccessDeniedException.class, () -> reservaService.listarReservas(null, null, null));
        assertThrows(AccessDeniedException.class, () -> reservaService.listarReservas(
                new SesionDTO("t", null, "7", "f@x.uy", "F", Perfil.FUNCIONARIO), null, null));

        verifyNoInteractions(reservaRepository);
    }

    private static Long eq42() {
        return org.mockito.ArgumentMatchers.eq(42L);
    }

    private static Long eq(Long valor) {
        return org.mockito.ArgumentMatchers.eq(valor);
    }

    private static LocalDate eq(LocalDate valor) {
        return org.mockito.ArgumentMatchers.eq(valor);
    }

    private void prepararPaciente() {
        Paciente paciente = new Paciente();
        paciente.setId(42L);
        paciente.setRegistrado(true);
        paciente.setActivo(true);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));
    }

    private SesionDTO sesionPaciente() {
        return new SesionDTO("token", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    }

    private ReservaOrden reserva(Long id) {
        Medico medico = new Medico();
        medico.setId(9L);
        medico.setNombre("Marta");
        medico.setApellido("Suárez");
        Especialidad especialidad = new Especialidad();
        especialidad.setId(3L);
        especialidad.setNombre("Cardiología");
        Consultorio consultorio = new Consultorio();
        consultorio.setId(5L);
        TurnoSemanal turno = new TurnoSemanal();
        turno.setId(18L);
        turno.setMedico(medico);
        turno.setEspecialidad(especialidad);
        turno.setConsultorio(consultorio);
        ReservaOrden reserva = new ReservaOrden();
        reserva.setId(id);
        reserva.setEstado(EstadoReserva.RESERVADO);
        reserva.setFecha(LocalDate.of(2026, 11, 4));
        reserva.setHora(LocalTime.of(14, 0));
        reserva.setTurno(turno);
        return reserva;
    }
}
