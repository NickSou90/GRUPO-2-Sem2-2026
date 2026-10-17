package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.FiltroReservasPaciente;
import com.grupo2_sem2_2026.medisync.dto.OrdenDTO;
import com.grupo2_sem2_2026.medisync.dto.OtorgarPaseRequest;
import com.grupo2_sem2_2026.medisync.dto.PaseDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaRequest;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.CancelacionFueraDePlazoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ReservaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.VigenciaPaseInvalidaException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;

/**
 * Ciclo de vida de la orden de consulta (RF-08 a RF-11, RF-17, RF-23): reserva,
 * cancelación, consulta, pases habilitantes y emisión de la orden en PDF.
 * Reglas concentradas: RN-01/02/04/05/06/08/13/14/15.
 */
@Service
public class ReservaService {

    /**
     * RF-08 — CU 2.2 Reservar Orden (crítico): registra la reserva en el turno,
     * asigna número e identificador único de orden. El paciente sale del token
     * (RN-08) y el médico queda implícito en el turno.
     *
     * @throws ReservaNoPermitidaException    RN-08 — cuenta Médico no puede reservar
     * @throws CapacidadTurnoAgotadaException RN-04 — máximo de números alcanzado
     * @throws PaseRequeridoException          RN-02 — especialidad exige pase y no hay vigente
     * @throws TurnoInexistenteException       turno o fecha no disponibles
     *
     * RN-14: al reservar, el pase pasa a estado EN_USO.
     */
    public ReservaDTO reservarOrden(String token, ReservaRequest request) {
        throw new UnsupportedOperationException("Sprint 1 — CU 2.2 Reservar Orden (RF-08)");
    }

    /**
     * RF-09 — Cancelar una reserva propia dentro del plazo.
     *
     * @throws CancelacionFueraDePlazoException RN-05 — menos de 48 hs de antelación
     *
     * RN-13: si la reserva usaba pase, se reactiva a HABILITADO sin modificar
     * su fecha de vigencia.
     */
    public void cancelarReserva(String token, Long reservaId)
            throws ReservaInexistenteException, CancelacionFueraDePlazoException {
        throw new UnsupportedOperationException("Sprint 1 — RF-09");
    }

    /** RF-10 — Historial de reservas del paciente: filtros por especialidad y fecha,
     *  ordenamiento y paginación. */
    public Page<ReservaDTO> listarReservas(String token, FiltroReservasPaciente filtro, Pageable pageable) {
        throw new UnsupportedOperationException("Sprint 1 — RF-10");
    }

    /**
     * RF-11 — Detalle de una reserva propia.
     *
     * @throws AccesoNoAutorizadoException la reserva no pertenece al paciente
     */
    public ReservaDTO obtenerReserva(String token, Long reservaId)
            throws ReservaInexistenteException, AccesoNoAutorizadoException {
        throw new UnsupportedOperationException("Sprint 1 — RF-11");
    }

    /**
     * RF-17 — CU 5.2 Otorgar Pase (crítico): otorga un pase a otra especialidad
     * o renueva el de la propia (sprint 2).
     *
     * @throws VigenciaPaseInvalidaException RN-01 — vencimiento obligatorio, máx. 365 días
     * @throws PacienteInexistenteException  Flujo Alt. 2 — cédula sin paciente asociado
     */
    public PaseDTO otorgarPase(String token, OtorgarPaseRequest request)
            throws DatosInvalidosException, PacienteInexistenteException,
                   EspecialidadInexistenteException, VigenciaPaseInvalidaException {
        throw new UnsupportedOperationException("Sprint 2 — CU 5.2 Otorgar Pase (RF-17)");
    }

    /**
     * RF-23 — CU 4.3 Emitir Orden en ventanilla (crítico): valida presentación
     * del paciente, genera el PDF on-demand y marca la reserva EMITIDA.
     *
     * @throws OrdenInexistenteException         Flujo Alt. 1 — identificador inválido
     * @throws OrdenFechaInvalidaException       Flujo Alt. 2 — la orden no corresponde al día actual
     * @throws PresentacionFueraDePlazoException Flujo Alt. 3 — RN-06, menos de 15 min de antelación
     *
     * RN-15: si la reserva usaba pase, queda CONSUMIDO definitivamente.
     */
    public OrdenDTO emitirOrden(String token, String identificadorOrden) {
        throw new UnsupportedOperationException("Sprint 1 — CU 4.3 Emitir Orden (RF-23)");
    }
}
