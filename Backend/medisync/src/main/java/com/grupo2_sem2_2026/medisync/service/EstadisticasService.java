package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ConteoDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservasMesDTO;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.util.List;

/**
 * Estadísticas para el administrador (RF-32; RNF-03: respuestas complejas
 * ≤ 10 s): al menos 3 estadísticas distintas (por mes, especialidad y turno).
 */
@Service
public class EstadisticasService {

    /** RF-32 — Cantidad de reservas por mes (año calendario). */
    public List<ReservasMesDTO> reservasPorMes(int anio) {
        throw new UnsupportedOperationException("Sprint 1 — RF-32");
    }

    /** Estadística 2 — Especialidades más demandadas en el período. */
    public List<ConteoDTO> reservasPorEspecialidad(LocalDate desde, LocalDate hasta) {
        throw new UnsupportedOperationException("Sprint 1 — RF-32");
    }

    /** Estadística 3 — Turnos de atención más demandados en el período. */
    public List<ConteoDTO> reservasPorTurno(LocalDate desde, LocalDate hasta) {
        throw new UnsupportedOperationException("Sprint 1 — RF-32");
    }
}
