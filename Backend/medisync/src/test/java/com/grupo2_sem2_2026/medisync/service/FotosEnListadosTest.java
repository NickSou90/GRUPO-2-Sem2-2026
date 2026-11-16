package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ConsultaResumenDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroHistoriaClinica;
import com.grupo2_sem2_2026.medisync.dto.ReservaDeTurnoDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaParaEmisionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.TurnoDTO;
import com.grupo2_sem2_2026.medisync.integration.PdfGenerator;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.Consultorio;
import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.ConsultorioRepository;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.TurnoRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Nested;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/**
 * Fotos de perfil en los listados que muestran usuarios: se firman en UN lote por listado y,
 * si Storage no firma, el listado sale igual con la foto nula.
 */
class FotosEnListadosTest {

    private static final LocalDate FECHA = LocalDate.of(2026, 11, 16);
    private static final String URL_A = "https://s/a?t=1";

    // ─── fábricas ────────────────────────────────────────────────────────

    static Paciente paciente(long id, String ruta) {
        Paciente paciente = new Paciente();
        paciente.setId(id);
        paciente.setNombre("Ana");
        paciente.setApellido("Pérez" + id);
        paciente.setDni(10000000 + (int) id);
        paciente.setActivo(true);
        paciente.setRutaFotoPerfil(ruta);
        return paciente;
    }

    static Medico medico(long id, String ruta) {
        Medico medico = new Medico();
        medico.setId(id);
        medico.setNombre("Marta");
        medico.setApellido("Suárez" + id);
        medico.setActivo(true);
        medico.setEspecialidades(new HashSet<>());
        medico.setRutaFotoPerfil(ruta);
        return medico;
    }

    static TurnoSemanal turno(long id, Medico medico) {
        TurnoSemanal turno = new TurnoSemanal();
        turno.setId(id);
        turno.setDia(DiaSemana.LUNES);
        turno.setHoraInicio(LocalTime.of(9, 0));
        turno.setHoraFin(LocalTime.NOON);
        turno.setCantidadCupos(12);
        turno.setEstadoTurno(EstadoTurno.HABILITADO);
        turno.setMedico(medico);
        Especialidad especialidad = new Especialidad();
        especialidad.setId(4L);
        especialidad.setNombre("Cardiología");
        turno.setEspecialidad(especialidad);
        Consultorio consultorio = new Consultorio();
        consultorio.setId(2L);
        consultorio.setNumero(3);
        turno.setConsultorio(consultorio);
        return turno;
    }

    static ReservaOrden reserva(long id, Paciente paciente, TurnoSemanal turno) {
        ReservaOrden reserva = new ReservaOrden();
        reserva.setId(id);
        reserva.setNumero((int) id);
        reserva.setFecha(FECHA);
        reserva.setHora(LocalTime.of(9, 30));
        reserva.setEstado(EstadoReserva.RESERVADO);
        reserva.setPaciente(paciente);
        reserva.setTurno(turno);
        return reserva;
    }

    static SesionDTO sesion(Perfil perfil, long usuarioId) {
        return new SesionDTO(null, null, Long.toString(usuarioId), null, null, perfil);
    }

    // ─── TurnoService ────────────────────────────────────────────────────

    @Nested
    @ExtendWith(MockitoExtension.class)
    class Turnos {
        @Mock CatalogoService catalogoService;
        @Mock UsuarioRepository usuarioRepository;
        @Mock ConsultorioRepository consultorioRepository;
        @Mock EspecialidadRepository especialidadRepository;
        @Mock TurnoRepository turnoRepository;
        @Mock ReservaRepository reservaRepository;
        @Mock SupabaseStorageIntegration storage;
        @InjectMocks TurnoService turnoService;

        @Test
        void pacientesDelTurnoTraenSuFotoFirmadaEnUnSoloLote() {
            TurnoSemanal turno = turno(51L, medico(17L, null));
            when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno));
            when(reservaRepository.buscarActivasPorTurnoYFecha(51L, FECHA)).thenReturn(List.of(
                    reserva(1L, paciente(90L, "usuarios/90/a.png"), turno),
                    reserva(2L, paciente(91L, null), turno)));
            when(storage.urlsFirmadasFotoPerfil(List.of("usuarios/90/a.png"), 300))
                    .thenReturn(Map.of("usuarios/90/a.png", URL_A));

            List<ReservaDeTurnoDTO> pacientes =
                    turnoService.listarPacientesDelTurno(sesion(Perfil.MEDICO, 17L), 51L, FECHA);

            verify(storage, times(1)).urlsFirmadasFotoPerfil(any(), anyInt());
            assertEquals(URL_A, pacientes.get(0).urlFotoPaciente());
            assertNull(pacientes.get(1).urlFotoPaciente());
        }

        @Test
        void sinFotosNoSeLlamaAStorage() {
            TurnoSemanal turno = turno(51L, medico(17L, null));
            when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno));
            when(reservaRepository.buscarActivasPorTurnoYFecha(51L, FECHA))
                    .thenReturn(List.of(reserva(1L, paciente(90L, null), turno)));

            turnoService.listarPacientesDelTurno(sesion(Perfil.FUNCIONARIO, 1L), 51L, FECHA);

            verify(storage, never()).urlsFirmadasFotoPerfil(any(), anyInt());
        }

        @Test
        void listadoPorConsultorioTraeNombreYFotoDelMedico() {
            TurnoSemanal conFoto = turno(51L, medico(17L, "usuarios/17/a.png"));
            TurnoSemanal sinFoto = turno(52L, medico(18L, null));
            when(turnoRepository.buscarPorConsultorio(any(), any()))
                    .thenReturn(new PageImpl<>(List.of(conFoto, sinFoto), PageRequest.of(0, 20), 2));
            when(storage.urlsFirmadasFotoPerfil(List.of("usuarios/17/a.png"), 300))
                    .thenReturn(Map.of("usuarios/17/a.png", URL_A));

            List<TurnoDTO> turnos = turnoService.listarTurnosPorConsultorio(
                    sesion(Perfil.PACIENTE, 42L), 2L, FECHA, PageRequest.of(0, 20)).getContent();

            assertEquals("Marta Suárez17", turnos.get(0).nombreMedico());
            assertEquals(URL_A, turnos.get(0).urlFotoMedico());
            assertEquals("Marta Suárez18", turnos.get(1).nombreMedico());
            assertNull(turnos.get(1).urlFotoMedico());
        }

        @Test
        void storageCaidoDevuelveElListadoSinFotos() {
            TurnoSemanal turno = turno(51L, medico(17L, null));
            when(turnoRepository.findById(51L)).thenReturn(Optional.of(turno));
            when(reservaRepository.buscarActivasPorTurnoYFecha(51L, FECHA))
                    .thenReturn(List.of(reserva(1L, paciente(90L, "usuarios/90/a.png"), turno)));
            when(storage.urlsFirmadasFotoPerfil(any(), anyInt())).thenReturn(Map.of());

            List<ReservaDeTurnoDTO> pacientes =
                    turnoService.listarPacientesDelTurno(sesion(Perfil.MEDICO, 17L), 51L, FECHA);

            assertEquals(1, pacientes.size());
            assertNull(pacientes.get(0).urlFotoPaciente());
        }
    }

    // ─── ReservaService ──────────────────────────────────────────────────

    @Nested
    @ExtendWith(MockitoExtension.class)
    class Reservas {
        @Mock UsuarioRepository usuarioRepository;
        @Mock ReservaRepository reservaRepository;
        @Mock PaseRepository paseRepository;
        @Mock EspecialidadRepository especialidadRepository;
        @Mock ConsultaRepository consultaRepository;
        @Mock NotificacionService notificacionService;
        @Mock PdfGenerator pdfGenerator;
        @Mock SupabaseStorageIntegration storage;
        @InjectMocks ReservaService reservaService;

        @Test
        void pendientesDeEmisionTraenFotoDelPacienteYDelMedico() {
            Funcionario funcionario = new Funcionario();
            funcionario.setId(5L);
            funcionario.setActivo(true);
            when(usuarioRepository.findById(5L)).thenReturn(Optional.of(funcionario));
            TurnoSemanal turno = turno(51L, medico(17L, "usuarios/17/m.png"));
            when(reservaRepository.buscarPendientesDeEmision(any(), any(), any(), any(), any(), any()))
                    .thenReturn(new PageImpl<>(List.of(reserva(1L, paciente(90L, "usuarios/90/p.png"), turno))));
            when(storage.urlsFirmadasFotoPerfil(any(), anyInt())).thenReturn(Map.of(
                    "usuarios/90/p.png", "https://s/p", "usuarios/17/m.png", "https://s/m"));

            ReservaParaEmisionDTO fila = reservaService.buscarPendientesDeEmision(
                    sesion(Perfil.FUNCIONARIO, 5L), null, null, null, null, PageRequest.of(0, 20))
                    .getContent().get(0);

            verify(storage, times(1)).urlsFirmadasFotoPerfil(any(), anyInt());
            assertEquals("https://s/p", fila.urlFotoPaciente());
            assertEquals("https://s/m", fila.urlFotoMedico());
        }
    }

    // ─── HistoriaClinicaService ──────────────────────────────────────────

    @Nested
    @ExtendWith(MockitoExtension.class)
    class HistoriaClinica {
        @Mock UsuarioRepository usuarioRepository;
        @Mock ReservaRepository reservaRepository;
        @Mock ConsultaRepository consultaRepository;
        @Mock NotificacionService notificacionService;
        @Mock SupabaseStorageIntegration storage;
        @InjectMocks HistoriaClinicaService historiaClinicaService;

        @Test
        void historiaClinicaTraeLaFotoDelMedicoQueAtendio() {
            Paciente yo = paciente(42L, null);
            yo.setRegistrado(true);
            when(usuarioRepository.findById(42L)).thenReturn(Optional.of(yo));
            TurnoSemanal turno = turno(51L, medico(17L, "usuarios/17/m.png"));
            Consulta consulta = new Consulta();
            consulta.setId(5L);
            consulta.setReserva(reserva(1L, yo, turno));
            consulta.setDiagnostico("Control");
            when(consultaRepository.buscarHistoriaDelPaciente(any(), any(), any(), any(), any()))
                    .thenReturn(new PageImpl<>(List.of(consulta)));
            when(storage.urlsFirmadasFotoPerfil(List.of("usuarios/17/m.png"), 300))
                    .thenReturn(Map.of("usuarios/17/m.png", "https://s/m"));

            ConsultaResumenDTO fila = historiaClinicaService.listarHistoriaClinica(
                    new SesionDTO("t", null, "42", null, null, Perfil.PACIENTE),
                    new FiltroHistoriaClinica(null, null, null, null, null), PageRequest.of(0, 20))
                    .getContent().get(0);

            assertEquals("https://s/m", fila.urlFotoMedico());
        }
    }
}
