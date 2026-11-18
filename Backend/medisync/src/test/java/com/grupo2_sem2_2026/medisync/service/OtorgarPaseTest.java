package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.OtorgarPaseRequest;
import com.grupo2_sem2_2026.medisync.dto.PaseDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.PaseFueraDePlazoException;
import com.grupo2_sem2_2026.medisync.exception.VigenciaPaseInvalidaException;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoPase;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Pase;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.Mockito;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.Pageable;

import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/** CU 5.2 — ReservaService.otorgarPase (RF-17, RN-01). */
@ExtendWith(MockitoExtension.class)
class OtorgarPaseTest {

    private static final LocalDate HOY = LocalDate.now(ZoneId.of("America/Montevideo"));

    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private PaseRepository paseRepository;
    @Mock
    private EspecialidadRepository especialidadRepository;
    @Mock
    private ConsultaRepository consultaRepository;
    @Mock
    private NotificacionService notificacionService;

    @InjectMocks
    private ReservaService service;

    private Paciente paciente;
    private Especialidad especialidad;

    @BeforeEach
    void preparar() {
        Medico medico = new Medico();
        medico.setId(9L);
        medico.setActivo(true);
        paciente = new Paciente();
        paciente.setId(42L);
        paciente.setActivo(true);
        especialidad = new Especialidad();
        especialidad.setId(3L);
        Mockito.lenient().when(usuarioRepository.findById(9L)).thenReturn(Optional.of(medico));
    }

    @Test
    void creaPaseAncladoALaUltimaConsultaYNotifica() {
        Consulta consulta = consultaDel(HOY.minusDays(2));
        LocalDate vence = HOY.plusDays(30);
        when(usuarioRepository.bloquearPacientePorCi("12345678")).thenReturn(Optional.of(paciente));
        when(especialidadRepository.findById(3L)).thenReturn(Optional.of(especialidad));
        when(paseRepository.buscarPaseHabilitado(42L, 3L, HOY)).thenReturn(Optional.empty());
        when(consultaRepository.buscarSinPaseDelMedico(eq(42L), eq(9L), any(Pageable.class)))
                .thenReturn(List.of(consulta));
        when(paseRepository.save(any(Pase.class))).thenAnswer(inv -> {
            Pase pase = inv.getArgument(0);
            pase.setId(88L);
            return pase;
        });

        PaseDTO dto = service.otorgarPase(sesion(), new OtorgarPaseRequest("12345678", 3L, vence));

        ArgumentCaptor<Pase> captor = ArgumentCaptor.forClass(Pase.class);
        verify(paseRepository).save(captor.capture());
        assertSame(consulta, captor.getValue().getConsulta());
        assertEquals(new PaseDTO(88L, 42L, 3L, vence, EstadoPase.HABILITADO), dto);
        verify(notificacionService).notificarPaseOtorgado(42L, 88L);
    }

    @Test
    void renuevaElPaseVigenteEnLugarDeCrearOtro() {
        Pase existente = new Pase();
        existente.setId(60L);
        existente.setEstado(EstadoPase.HABILITADO);
        existente.setFechaValidez(HOY.plusDays(5));
        LocalDate vence = HOY.plusDays(200);
        when(usuarioRepository.bloquearPacientePorCi("12345678")).thenReturn(Optional.of(paciente));
        when(especialidadRepository.findById(3L)).thenReturn(Optional.of(especialidad));
        when(paseRepository.buscarPaseHabilitado(42L, 3L, HOY)).thenReturn(Optional.of(existente));
        when(paseRepository.save(existente)).thenReturn(existente);

        PaseDTO dto = service.otorgarPase(sesion(), new OtorgarPaseRequest("12345678", 3L, vence));

        assertEquals(60L, dto.id());
        assertEquals(vence, dto.fechaVencimiento());
        verify(consultaRepository, never()).buscarSinPaseDelMedico(any(), any(), any());
        verify(notificacionService).notificarPaseOtorgado(42L, 60L);
    }

    @Test
    void pacienteInexistenteDevuelveError() {
        when(usuarioRepository.bloquearPacientePorCi("999")).thenReturn(Optional.empty());

        assertThrows(PacienteInexistenteException.class, () -> service.otorgarPase(
                sesion(), new OtorgarPaseRequest("999", 3L, HOY.plusDays(10))));
        verify(paseRepository, never()).save(any());
    }

    @Test
    void especialidadInexistenteEsDatoInvalido() {
        when(usuarioRepository.bloquearPacientePorCi("12345678")).thenReturn(Optional.of(paciente));
        when(especialidadRepository.findById(3L)).thenReturn(Optional.empty());

        assertThrows(DatosInvalidosException.class, () -> service.otorgarPase(
                sesion(), new OtorgarPaseRequest("12345678", 3L, HOY.plusDays(10))));
    }

    @Test
    void aplicaLaReglaDeVigenciaDe365Dias() {
        when(usuarioRepository.bloquearPacientePorCi("12345678")).thenReturn(Optional.of(paciente));
        when(especialidadRepository.findById(3L)).thenReturn(Optional.of(especialidad));

        assertThrows(VigenciaPaseInvalidaException.class, () -> service.otorgarPase(
                sesion(), new OtorgarPaseRequest("12345678", 3L, HOY.plusDays(366))));
        assertThrows(VigenciaPaseInvalidaException.class, () -> service.otorgarPase(
                sesion(), new OtorgarPaseRequest("12345678", 3L, HOY.minusDays(1))));
        assertThrows(VigenciaPaseInvalidaException.class, () -> service.otorgarPase(
                sesion(), new OtorgarPaseRequest("12345678", 3L, null)));
        verify(paseRepository, never()).save(any());
    }

    @Test
    void aceptaElLimiteExactoDe365Dias() {
        Consulta consulta = consultaDel(HOY.minusDays(2));
        when(usuarioRepository.bloquearPacientePorCi("12345678")).thenReturn(Optional.of(paciente));
        when(especialidadRepository.findById(3L)).thenReturn(Optional.of(especialidad));
        when(paseRepository.buscarPaseHabilitado(42L, 3L, HOY)).thenReturn(Optional.empty());
        when(consultaRepository.buscarSinPaseDelMedico(eq(42L), eq(9L), any(Pageable.class)))
                .thenReturn(List.of(consulta));
        when(paseRepository.save(any(Pase.class))).thenAnswer(inv -> inv.getArgument(0));

        PaseDTO dto = service.otorgarPase(sesion(), new OtorgarPaseRequest("12345678", 3L, HOY.plusDays(365)));

        assertEquals(HOY.plusDays(365), dto.fechaVencimiento());
    }

    @Test
    void sinConsultaConElMedicoNoSePuedeAnclarElPase() {
        when(usuarioRepository.bloquearPacientePorCi("12345678")).thenReturn(Optional.of(paciente));
        when(especialidadRepository.findById(3L)).thenReturn(Optional.of(especialidad));
        when(paseRepository.buscarPaseHabilitado(42L, 3L, HOY)).thenReturn(Optional.empty());
        when(consultaRepository.buscarSinPaseDelMedico(eq(42L), eq(9L), any(Pageable.class)))
                .thenReturn(List.of());

        assertThrows(ConsultaInexistenteException.class, () -> service.otorgarPase(
                sesion(), new OtorgarPaseRequest("12345678", 3L, HOY.plusDays(10))));
        verify(paseRepository, never()).save(any());
    }

    @Test
    void noAnclaPasesAUnaConsultaDeHaceMasDeSieteDias() {
        when(usuarioRepository.bloquearPacientePorCi("12345678")).thenReturn(Optional.of(paciente));
        when(especialidadRepository.findById(3L)).thenReturn(Optional.of(especialidad));
        when(paseRepository.buscarPaseHabilitado(42L, 3L, HOY)).thenReturn(Optional.empty());
        when(consultaRepository.buscarSinPaseDelMedico(eq(42L), eq(9L), any(Pageable.class)))
                .thenReturn(List.of(consultaDel(HOY.minusDays(8))));

        assertThrows(PaseFueraDePlazoException.class, () -> service.otorgarPase(
                sesion(), new OtorgarPaseRequest("12345678", 3L, HOY.plusDays(10))));
        verify(paseRepository, never()).save(any());
    }

    private static Consulta consultaDel(LocalDate fecha) {
        ReservaOrden reserva = new ReservaOrden();
        reserva.setFecha(fecha);
        Consulta consulta = new Consulta();
        consulta.setId(500L);
        consulta.setReserva(reserva);
        return consulta;
    }

    @Test
    void rechazaDatosFaltantesYPerfilNoMedico() {
        assertThrows(DatosInvalidosException.class, () -> service.otorgarPase(
                sesion(), new OtorgarPaseRequest(" ", 3L, HOY.plusDays(10))));
        assertThrows(DatosInvalidosException.class, () -> service.otorgarPase(sesion(), null));
        SesionDTO paciente = new SesionDTO("t", "r", "42", "p@x.uy", "P", Perfil.PACIENTE);
        assertThrows(AccesoNoAutorizadoException.class, () -> service.otorgarPase(
                paciente, new OtorgarPaseRequest("12345678", 3L, HOY.plusDays(10))));
    }

    private static SesionDTO sesion() {
        return new SesionDTO("t", "r", "9", "m@institucion.uy", "Médico", Perfil.MEDICO);
    }
}
