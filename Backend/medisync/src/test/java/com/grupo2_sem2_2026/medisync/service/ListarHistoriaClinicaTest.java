package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ConsultaResumenDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroHistoriaClinica;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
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
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** RF-12 — Historia clínica del paciente. */
@ExtendWith(MockitoExtension.class)
class ListarHistoriaClinicaTest {

    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private ReservaRepository reservaRepository;
    @Mock
    private ConsultaRepository consultaRepository;
    @Mock
    private NotificacionService notificacionService;

    @InjectMocks
    private HistoriaClinicaService historiaClinicaService;

    @Test
    void listaLasConsultasDelPacienteDeLaSesionConSusFiltros() {
        prepararPaciente();
        LocalDate desde = LocalDate.of(2026, 11, 1);
        LocalDate hasta = LocalDate.of(2026, 11, 30);
        when(consultaRepository.buscarHistoriaDelPaciente(any(), any(), any(), any(), any()))
                .thenReturn(new PageImpl<>(List.of(consulta(5L)), PageRequest.of(0, 20), 1));

        Page<ConsultaResumenDTO> pagina = historiaClinicaService.listarHistoriaClinica(
                sesionPaciente(),
                new FiltroHistoriaClinica(3L, desde, hasta, DireccionOrden.ASC, null),
                PageRequest.of(0, 20));

        verify(consultaRepository).buscarHistoriaDelPaciente(
                eq(42L), eq(3L), eq(desde), eq(hasta), any(Pageable.class));
        ConsultaResumenDTO item = pagina.getContent().get(0);
        assertEquals(5L, item.id());
        assertEquals(LocalDate.of(2026, 11, 4), item.fecha());
        assertEquals("Marta Suárez", item.nombreMedico());
        assertEquals("Cardiología", item.especialidad());
        assertEquals("Hipertensión leve", item.diagnostico());
    }

    @Test
    void elPacienteSiempreSaleDeLaSesionYNuncaDelFiltro() {
        prepararPaciente();
        when(consultaRepository.buscarHistoriaDelPaciente(any(), any(), any(), any(), any()))
                .thenReturn(Page.empty());

        historiaClinicaService.listarHistoriaClinica(
                sesionPaciente(),
                new FiltroHistoriaClinica(null, null, null, null, 99L),
                PageRequest.of(0, 20));

        verify(consultaRepository).buscarHistoriaDelPaciente(
                eq(42L), isNull(), isNull(), isNull(), any(Pageable.class));
        verify(consultaRepository, never()).buscarHistoriaDelPaciente(
                eq(99L), any(), any(), any(), any());
    }

    @Test
    void ordenaPorFechaHoraEIdDeLaReservaSegunLaDireccionPedida() {
        prepararPaciente();
        when(consultaRepository.buscarHistoriaDelPaciente(any(), any(), any(), any(), any()))
                .thenReturn(Page.empty());

        historiaClinicaService.listarHistoriaClinica(sesionPaciente(),
                new FiltroHistoriaClinica(null, null, null, DireccionOrden.ASC, null), PageRequest.of(2, 10));
        historiaClinicaService.listarHistoriaClinica(sesionPaciente(),
                new FiltroHistoriaClinica(null, null, null, DireccionOrden.DESC, null), PageRequest.of(0, 5));

        ArgumentCaptor<Pageable> captor = ArgumentCaptor.forClass(Pageable.class);
        verify(consultaRepository, times(2))
                .buscarHistoriaDelPaciente(any(), any(), any(), any(), captor.capture());
        Pageable asc = captor.getAllValues().get(0);
        Pageable desc = captor.getAllValues().get(1);
        assertEquals(2, asc.getPageNumber());
        assertEquals(10, asc.getPageSize());
        assertEquals(Sort.by(Sort.Direction.ASC, "reserva.fecha", "reserva.hora", "id"), asc.getSort());
        assertEquals(Sort.by(Sort.Direction.DESC, "reserva.fecha", "reserva.hora", "id"), desc.getSort());
    }

    @Test
    void sinFiltroNiOrdenListaTodoConLasMasRecientesPrimero() {
        prepararPaciente();
        when(consultaRepository.buscarHistoriaDelPaciente(any(), any(), any(), any(), any()))
                .thenReturn(Page.empty());

        historiaClinicaService.listarHistoriaClinica(sesionPaciente(), null, null);

        ArgumentCaptor<Pageable> captor = ArgumentCaptor.forClass(Pageable.class);
        verify(consultaRepository).buscarHistoriaDelPaciente(
                eq(42L), isNull(), isNull(), isNull(), captor.capture());
        assertEquals(20, captor.getValue().getPageSize());
        assertEquals(Sort.by(Sort.Direction.DESC, "reserva.fecha", "reserva.hora", "id"),
                captor.getValue().getSort());
    }

    @Test
    void rechazaUnRangoDeFechasInvertido() {
        prepararPaciente();

        assertThrows(DatosInvalidosException.class, () -> historiaClinicaService.listarHistoriaClinica(
                sesionPaciente(),
                new FiltroHistoriaClinica(null, LocalDate.of(2026, 11, 30), LocalDate.of(2026, 11, 1), null, null),
                PageRequest.of(0, 20)));

        verify(consultaRepository, never()).buscarHistoriaDelPaciente(any(), any(), any(), any(), any());
    }

    @Test
    void rechazaSesionNulaODeOtroPerfil() {
        assertThrows(AccessDeniedException.class,
                () -> historiaClinicaService.listarHistoriaClinica(null, null, null));
        assertThrows(AccessDeniedException.class, () -> historiaClinicaService.listarHistoriaClinica(
                new SesionDTO("t", null, "7", "m@x.uy", "M", Perfil.MEDICO), null, null));

        verifyNoInteractions(consultaRepository);
    }

    @Test
    void rechazaSesionConIdNoNumericoOUsuarioQueNoEsPacienteActivo() {
        assertThrows(AccesoNoAutorizadoException.class, () -> historiaClinicaService.listarHistoriaClinica(
                new SesionDTO("t", null, "no-numerico", "p@x.uy", "P", Perfil.PACIENTE), null, null));

        when(usuarioRepository.findById(5L)).thenReturn(Optional.of(new Funcionario()));
        assertThrows(AccesoNoAutorizadoException.class, () -> historiaClinicaService.listarHistoriaClinica(
                new SesionDTO("t", null, "5", "p@x.uy", "P", Perfil.PACIENTE), null, null));

        Paciente inactivo = paciente();
        inactivo.setActivo(false);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(inactivo));
        assertThrows(AccesoNoAutorizadoException.class,
                () -> historiaClinicaService.listarHistoriaClinica(sesionPaciente(), null, null));

        verifyNoInteractions(consultaRepository);
    }

    private void prepararPaciente() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente()));
    }

    private Paciente paciente() {
        Paciente paciente = new Paciente();
        paciente.setId(42L);
        paciente.setRegistrado(true);
        paciente.setActivo(true);
        return paciente;
    }

    private SesionDTO sesionPaciente() {
        return new SesionDTO("token", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    }

    private Consulta consulta(Long id) {
        Medico medico = new Medico();
        medico.setId(9L);
        medico.setNombre("Marta");
        medico.setApellido("Suárez");
        Especialidad especialidad = new Especialidad();
        especialidad.setId(3L);
        especialidad.setNombre("Cardiología");
        TurnoSemanal turno = new TurnoSemanal();
        turno.setMedico(medico);
        turno.setEspecialidad(especialidad);
        ReservaOrden reserva = new ReservaOrden();
        reserva.setFecha(LocalDate.of(2026, 11, 4));
        reserva.setTurno(turno);
        Consulta consulta = new Consulta();
        consulta.setId(id);
        consulta.setReserva(reserva);
        consulta.setMotivo("Control");
        consulta.setDiagnostico("Hipertensión leve");
        return consulta;
    }
}
