package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.TurnoDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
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
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;

import static com.grupo2_sem2_2026.medisync.service.FotosEnListadosTest.medico;
import static com.grupo2_sem2_2026.medisync.service.FotosEnListadosTest.paciente;
import static com.grupo2_sem2_2026.medisync.service.FotosEnListadosTest.reserva;
import static com.grupo2_sem2_2026.medisync.service.FotosEnListadosTest.turno;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/**
 * Listado general de turnos del funcionario (pantallas «Suspender turno» y «Habilitar turno»):
 * un único pedido para todos los consultorios y las reservas de la página en UNA consulta.
 */
@ExtendWith(MockitoExtension.class)
class ListadoGeneralDeTurnosTest {

    private static final LocalDate FECHA = LocalDate.of(2026, 11, 16);
    private static final PageRequest PAGINA = PageRequest.of(0, 100);

    @Mock CatalogoService catalogoService;
    @Mock UsuarioRepository usuarioRepository;
    @Mock ConsultorioRepository consultorioRepository;
    @Mock EspecialidadRepository especialidadRepository;
    @Mock TurnoRepository turnoRepository;
    @Mock ReservaRepository reservaRepository;
    @Mock SupabaseStorageIntegration storage;
    @InjectMocks TurnoService turnoService;

    private static SesionDTO sesion(Perfil perfil) {
        return new SesionDTO(null, null, "1", null, null, perfil);
    }

    @Test
    void sinEstadoListaTodosYResuelveLasReservasEnUnaSolaConsulta() {
        TurnoSemanal conReserva = turno(51L, medico(17L, null));
        TurnoSemanal sinReserva = turno(52L, medico(18L, null));
        when(turnoRepository.buscarTodos(PAGINA))
                .thenReturn(new PageImpl<>(List.of(conReserva, sinReserva), PAGINA, 2));
        ReservaOrden reservada = reserva(1L, paciente(90L, null), conReserva); // 09:30 del 16/11
        when(reservaRepository.buscarActivasPorTurnosEntreFechas(List.of(51L, 52L), FECHA, FECHA))
                .thenReturn(List.of(reservada));

        List<TurnoDTO> turnos = turnoService
                .listarTodosLosTurnos(sesion(Perfil.FUNCIONARIO), null, FECHA, PAGINA).getContent();

        assertEquals(2, turnos.size());
        assertFalse(turnos.get(0).horasDisponibles().contains(LocalTime.of(9, 30)));
        assertTrue(turnos.get(1).horasDisponibles().contains(LocalTime.of(9, 30)));
        assertEquals("Marta Suárez17", turnos.get(0).nombreMedico());
        verify(reservaRepository, times(1)).buscarActivasPorTurnosEntreFechas(any(), any(), any());
        verify(reservaRepository, never()).buscarActivasPorTurnoYFecha(anyLong(), any());
    }

    @Test
    void sinFechaBuscaLasReservasDeLosProximosSieteDias() {
        TurnoSemanal turno = turno(51L, medico(17L, null));
        when(turnoRepository.buscarTodos(PAGINA)).thenReturn(new PageImpl<>(List.of(turno), PAGINA, 1));

        turnoService.listarTodosLosTurnos(sesion(Perfil.FUNCIONARIO), null, null, PAGINA);

        LocalDate hoy = LocalDate.now(java.time.ZoneId.of("America/Montevideo"));
        verify(reservaRepository).buscarActivasPorTurnosEntreFechas(List.of(51L), hoy, hoy.plusDays(6));
    }

    @Test
    void conEstadoFiltraPorEseEstado() {
        TurnoSemanal turno = turno(51L, medico(17L, null));
        turno.setEstadoTurno(EstadoTurno.SUSPENDIDO_TEMPORAL);
        when(turnoRepository.buscarPorEstado(EstadoTurno.SUSPENDIDO_TEMPORAL, PAGINA))
                .thenReturn(new PageImpl<>(List.of(turno), PAGINA, 1));

        List<TurnoDTO> turnos = turnoService.listarTodosLosTurnos(
                sesion(Perfil.FUNCIONARIO), EstadoTurno.SUSPENDIDO_TEMPORAL, FECHA, PAGINA).getContent();

        assertEquals(EstadoTurno.SUSPENDIDO_TEMPORAL, turnos.get(0).estado());
        verify(turnoRepository, never()).buscarTodos(any());
    }

    @Test
    void soloElFuncionarioPuedeVerElListadoGeneral() {
        assertThrows(AccesoNoAutorizadoException.class, () ->
                turnoService.listarTodosLosTurnos(sesion(Perfil.PACIENTE), null, FECHA, PAGINA));
        verify(turnoRepository, never()).buscarTodos(any());
    }
}
