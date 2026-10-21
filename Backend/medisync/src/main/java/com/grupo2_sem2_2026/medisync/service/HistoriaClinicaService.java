package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultaResumenDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroHistoriaClinica;
import com.grupo2_sem2_2026.medisync.dto.RegistrarConsultaRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaYaRealizadaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;

/**
 * Historia clínica y consultas médicas (RF-12, RF-13, RF-15, RF-16): registro y
 * consulta. Control de acceso por pertenencia del dato (no solo por rol): el
 * paciente accede a su propia historia; el médico, a los pacientes que atiende.
 */
@Service
public class HistoriaClinicaService {

    /**
     * RF-16 — CU 5.1 Registrar datos de consulta médica (crítico, sprint 2):
     * guarda la consulta anclada a la reserva del request (idReserva) y dispara
     * la notificación de disponibilidad (3 canales, vía NotificacionService).
     *
     * @throws AccesoNoAutorizadoException el médico del token no es el de la reserva
     * @throws PacienteInexistenteException Flujo Alt. 2 — cédula sin paciente asociado
     */
    public ConsultaDTO registrarConsulta(SesionDTO sesion, RegistrarConsultaRequest request)
            throws DatosInvalidosException, PacienteInexistenteException, AccesoNoAutorizadoException {
        throw new UnsupportedOperationException("Sprint 2 — CU 5.1 Registrar datos de Consulta (RF-16)");
    }

    /**
     * RF-15 — Marcar una consulta como realizada al finalizar la atención.
     *
     * @throws ConsultaYaRealizadaException si ya estaba marcada
     */
    public ConsultaDTO marcarConsultaRealizada(SesionDTO sesion, Long consultaId)
            throws ConsultaInexistenteException, AccesoNoAutorizadoException, ConsultaYaRealizadaException {
        throw new UnsupportedOperationException("Sprint 1 — RF-15");
    }

    /**
     * RF-12 — Historia clínica con filtros por especialidad y fecha, ordenamiento
     * y paginación; el alcance depende del perfil del token.
     *
     * @throws AccesoNoAutorizadoException si el perfil no tiene acceso al paciente consultado
     */
    public Page<ConsultaResumenDTO> listarHistoriaClinica(SesionDTO sesion, FiltroHistoriaClinica filtro,
                                                          Pageable pageable)
            throws AccesoNoAutorizadoException {
        throw new UnsupportedOperationException("Sprint 1 — RF-12");
    }

    /**
     * RF-13 — Detalle completo de una consulta de la historia clínica.
     */
    public ConsultaDTO obtenerDetalleConsulta(SesionDTO sesion, Long consultaId)
            throws ConsultaInexistenteException, AccesoNoAutorizadoException {
        throw new UnsupportedOperationException("Sprint 1 — RF-13");
    }
}
