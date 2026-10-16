package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AltaTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.DatosFormularioAltaDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroTurnosMedico;
import com.grupo2_sem2_2026.medisync.dto.ModificacionTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.PreviewSuspensionDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDeTurnoDTO;
import com.grupo2_sem2_2026.medisync.dto.SuspenderTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.TurnoDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.SolapamientoTurnoException;
import com.grupo2_sem2_2026.medisync.exception.TurnoInexistenteException;
import com.grupo2_sem2_2026.medisync.model.TipoSuspension;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.util.List;

/**
 * Turnos y agenda médica (RF-14, RF-18, RF-20 a RF-22, RF-24): alta, suspensión,
 * habilitación y listados. Reglas: RN-03 (solapamientos), RN-11 (suspensión
 * respeta reservas), RN-12 (rehabilitación de pases).
 */
@Service
public class TurnoService {

    /** RF-20 — CU 4.1 Alta de Turno, pasos 1-2 (crítico): reúne especialidades,
     *  consultorios y médicos para armar el formulario del alta. */
    public DatosFormularioAltaDTO obtenerDatosFormularioAlta(String token) {
        throw new UnsupportedOperationException("Sprint 1 — CU 4.1 Alta de Turno, pasos 1-2 (RF-20)");
    }

    /**
     * RF-20 — CU 4.1 Alta de Turno, pasos 3-7 (crítico): registra el turno
     * semanal y lo marca disponible para reservas.
     *
     * @throws SolapamientoTurnoException RN-03 — consultorio ocupado en la franja
     *                                    o médico con turno superpuesto (indica el conflicto)
     */
    public TurnoDTO darAltaTurno(String token, AltaTurnoRequest request)
            throws DatosInvalidosException, SolapamientoTurnoException {
        throw new UnsupportedOperationException("Sprint 1 — CU 4.1 Alta de Turno, pasos 3-7 (RF-20)");
    }

    /**
     * RF-21 — CU 4.2 Suspender Turno, pasos 4-5 (crítico): identifica las reservas
     * confirmadas afectadas y calcula la fecha de entrada en vigor respetándolas
     * (RN-11): sin reservas pendientes → inmediata.
     */
    public PreviewSuspensionDTO previsualizarSuspension(String token, Long turnoId, TipoSuspension tipo)
            throws TurnoInexistenteException {
        throw new UnsupportedOperationException("Sprint 1 — CU 4.2 Suspender Turno, pasos 4-5 (RF-21)");
    }

    /**
     * RF-21 — CU 4.2 Suspender Turno, pasos 6-7 (crítico): aplica la suspensión
     * desde la fecha calculada; valida que la fechaEnVigorConfirmada del request
     * no quede superada por el recálculo con RN-11. Si cancela reservas con pase,
     * se rehabilitan según RN-12 (sin retroceder la vigencia original).
     */
    public TurnoDTO suspenderTurno(String token, SuspenderTurnoRequest request)
            throws TurnoInexistenteException {
        throw new UnsupportedOperationException("Sprint 1 — CU 4.2 Suspender Turno, pasos 6-7 (RF-21)");
    }

    /**
     * RF-22 — Habilitar un turno previamente suspendido, pudiendo modificar día
     * y/o franja horaria (revalida solapamientos, RN-03).
     */
    public TurnoDTO habilitarTurno(String token, Long turnoId, ModificacionTurnoRequest cambios)
            throws TurnoInexistenteException, SolapamientoTurnoException {
        throw new UnsupportedOperationException("Sprint 1 — RF-22");
    }

    /** RF-24 — Listado de turnos filtrado por consultorio (uso de funcionario). */
    public Page<TurnoDTO> listarTurnosPorConsultorio(String token, Long consultorioId, Pageable pageable) {
        throw new UnsupportedOperationException("Sprint 1 — RF-24");
    }

    /** RF-18 (parte 1) — Turnos del médico autenticado, con filtro opcional por
     *  cantidad de reservas. (La parte de especialidades la resuelve
     *  CatalogoService.listarEspecialidades.) */
    public Page<TurnoDTO> listarTurnosDelMedico(String token, FiltroTurnosMedico filtro, Pageable pageable) {
        throw new UnsupportedOperationException("Sprint 1 — RF-18");
    }

    /**
     * RF-14 — Pacientes con reserva y/u orden emitida para un turno y fecha dados
     * (acceso a su historia clínica); solo el médico asignado al turno.
     *
     * @throws AccesoNoAutorizadoException el médico no es el asignado al turno
     */
    public List<ReservaDeTurnoDTO> listarPacientesDelTurno(String token, Long turnoId, LocalDate fecha)
            throws TurnoInexistenteException, AccesoNoAutorizadoException {
        throw new UnsupportedOperationException("Sprint 1 — RF-14");
    }
}
