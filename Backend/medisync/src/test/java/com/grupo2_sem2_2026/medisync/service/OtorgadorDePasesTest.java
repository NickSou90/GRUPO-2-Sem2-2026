package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.PaseDeConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.PaseSolicitadoRequest;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.PaseFueraDePlazoException;
import com.grupo2_sem2_2026.medisync.exception.VigenciaPaseInvalidaException;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoPase;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Pase;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.concurrent.atomic.AtomicLong;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.Mockito.lenient;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** CU 5.1 / CU 5.2 — pases que el médico agrega a una consulta. */
@ExtendWith(MockitoExtension.class)
class OtorgadorDePasesTest {

    private static final LocalDate HOY = LocalDate.of(2026, 11, 18);
    private static final Long PACIENTE_ID = 42L;

    @Mock
    private PaseRepository paseRepository;
    @Mock
    private EspecialidadRepository especialidadRepository;
    @Mock
    private NotificacionService notificacionService;

    @InjectMocks
    private OtorgadorDePases otorgador;

    private final Especialidad cardiologia = especialidad(3L, "Cardiología", true);
    private final Especialidad neurologia = especialidad(4L, "Neurología", true);
    private final Especialidad general = especialidad(5L, "Medicina General", false);

    @Test
    void creaLosPasesAncladosALaConsultaYAvisaDeCadaUno() {
        conEspecialidades();
        guardarConId();
        Consulta consulta = consulta(cardiologia);

        List<Pase> pases = otorgador.otorgar(consulta, paciente(), List.of(
                new PaseSolicitadoRequest(3L, 1),
                new PaseSolicitadoRequest(4L, 2)), HOY);

        assertEquals(2, pases.size());
        assertSame(consulta, pases.get(0).getConsulta());
        assertSame(consulta, pases.get(1).getConsulta());
        assertEquals(HOY.plusMonths(2), pases.get(1).getFechaValidez());
        assertEquals(EstadoPase.HABILITADO, pases.get(1).getEstado());
        verify(notificacionService).notificarPaseOtorgado(PACIENTE_ID, pases.get(0).getId());
        verify(notificacionService).notificarPaseOtorgado(PACIENTE_ID, pases.get(1).getId());

        assertEquals(PaseDeConsultaDTO.Tipo.RENOVACION, OtorgadorDePases.convertir(pases.get(0), consulta).tipo());
        assertEquals(PaseDeConsultaDTO.Tipo.DERIVACION, OtorgadorDePases.convertir(pases.get(1), consulta).tipo());
    }

    @Test
    void siYaHayUnPaseVigenteLoRenuevaYLoPasaAEstaConsulta() {
        conEspecialidades();
        Pase vigente = new Pase();
        vigente.setId(8L);
        vigente.setEspecialidad(neurologia);
        vigente.setEstado(EstadoPase.HABILITADO);
        vigente.setFechaValidez(HOY.plusDays(2));
        vigente.setConsulta(consulta(neurologia));
        when(paseRepository.buscarPaseHabilitado(PACIENTE_ID, 4L, HOY)).thenReturn(Optional.of(vigente));
        when(paseRepository.save(any(Pase.class))).thenAnswer(invocacion -> invocacion.getArgument(0));
        Consulta nueva = consulta(cardiologia);

        List<Pase> pases = otorgador.otorgar(nueva, paciente(),
                List.of(new PaseSolicitadoRequest(4L, 3)), HOY);

        assertSame(vigente, pases.get(0));
        assertEquals(HOY.plusMonths(3), vigente.getFechaValidez());
        assertSame(nueva, vigente.getConsulta());
    }

    @Test
    void siUnPedidoEsInvalidoNoGuardaNinguno() {
        conEspecialidades();
        Consulta consulta = consulta(cardiologia);

        assertThrows(DatosInvalidosException.class, () -> otorgador.otorgar(consulta, paciente(), List.of(
                new PaseSolicitadoRequest(3L, 1),
                new PaseSolicitadoRequest(5L, 1)), HOY)); // no requiere pase
        assertThrows(DatosInvalidosException.class, () -> otorgador.otorgar(consulta, paciente(), List.of(
                new PaseSolicitadoRequest(3L, 1),
                new PaseSolicitadoRequest(3L, 2)), HOY)); // repetida
        assertThrows(DatosInvalidosException.class, () -> otorgador.otorgar(consulta, paciente(), List.of(
                new PaseSolicitadoRequest(null, 1)), HOY));
        assertThrows(DatosInvalidosException.class, () -> otorgador.otorgar(consulta, paciente(), List.of(
                new PaseSolicitadoRequest(99L, 1)), HOY)); // no existe
        assertThrows(VigenciaPaseInvalidaException.class, () -> otorgador.otorgar(consulta, paciente(), List.of(
                new PaseSolicitadoRequest(3L, 1),
                new PaseSolicitadoRequest(4L, 13)), HOY));
        assertThrows(VigenciaPaseInvalidaException.class, () -> otorgador.otorgar(consulta, paciente(), List.of(
                new PaseSolicitadoRequest(4L, 0)), HOY));

        verify(paseRepository, never()).save(any());
        verifyNoInteractions(notificacionService);
    }

    @Test
    void elVencimientoEsHoyMasLosMesesDeVigencia() {
        assertEquals(LocalDate.of(2026, 12, 18), OtorgadorDePases.calcularVencimiento(1, HOY));
        assertEquals(LocalDate.of(2027, 11, 18), OtorgadorDePases.calcularVencimiento(12, HOY));
        // el día no existe en el mes de destino → último día de ese mes
        assertEquals(LocalDate.of(2027, 2, 28), OtorgadorDePases.calcularVencimiento(1, LocalDate.of(2027, 1, 31)));
        assertThrows(VigenciaPaseInvalidaException.class, () -> OtorgadorDePases.calcularVencimiento(null, HOY));
        assertThrows(VigenciaPaseInvalidaException.class, () -> OtorgadorDePases.calcularVencimiento(0, HOY));
        assertThrows(VigenciaPaseInvalidaException.class, () -> OtorgadorDePases.calcularVencimiento(13, HOY));
    }

    @Test
    void soloHastaSieteDiasDespuesDeLaConsulta() {
        conEspecialidades();
        when(paseRepository.save(any(Pase.class))).thenAnswer(invocacion -> invocacion.getArgument(0));
        List<PaseSolicitadoRequest> pedido = List.of(new PaseSolicitadoRequest(4L, 1));

        // justo 7 días: todavía se puede
        otorgador.otorgar(consulta(cardiologia, HOY.minusDays(7)), paciente(), pedido, HOY);

        assertThrows(PaseFueraDePlazoException.class, () -> otorgador.otorgar(
                consulta(cardiologia, HOY.minusDays(8)), paciente(), pedido, HOY));
        verify(paseRepository).save(any(Pase.class)); // solo el primero
        assertTrue(OtorgadorDePases.admitePases(HOY, HOY));
        assertFalse(OtorgadorDePases.admitePases(HOY.minusDays(8), HOY));
        assertFalse(OtorgadorDePases.admitePases(null, HOY));
    }

    private void conEspecialidades() {
        lenient().when(especialidadRepository.findById(anyLong())).thenReturn(Optional.empty());
        lenient().when(especialidadRepository.findById(3L)).thenReturn(Optional.of(cardiologia));
        lenient().when(especialidadRepository.findById(4L)).thenReturn(Optional.of(neurologia));
        lenient().when(especialidadRepository.findById(5L)).thenReturn(Optional.of(general));
    }

    private void guardarConId() {
        AtomicLong ids = new AtomicLong(100);
        when(paseRepository.save(any(Pase.class))).thenAnswer(invocacion -> {
            Pase pase = invocacion.getArgument(0);
            pase.setId(ids.incrementAndGet());
            return pase;
        });
    }

    private static Especialidad especialidad(Long id, String nombre, boolean requierePase) {
        Especialidad especialidad = new Especialidad();
        especialidad.setId(id);
        especialidad.setNombre(nombre);
        especialidad.setRequierePase(requierePase);
        return especialidad;
    }

    private static Paciente paciente() {
        Paciente paciente = new Paciente();
        paciente.setId(PACIENTE_ID);
        return paciente;
    }

    private static Consulta consulta(Especialidad delTurno) {
        return consulta(delTurno, HOY);
    }

    private static Consulta consulta(Especialidad delTurno, LocalDate fecha) {
        TurnoSemanal turno = new TurnoSemanal();
        turno.setEspecialidad(delTurno);
        ReservaOrden reserva = new ReservaOrden();
        reserva.setTurno(turno);
        reserva.setFecha(fecha);
        Consulta consulta = new Consulta();
        consulta.setId(5L);
        consulta.setReserva(reserva);
        return consulta;
    }
}
