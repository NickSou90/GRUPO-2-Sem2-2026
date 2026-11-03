package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ConteoDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservasMesDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.Month;
import java.util.List;
import java.util.stream.IntStream;

/**
 * Estadísticas para el administrador (RF-32; RNF-03: respuestas complejas
 * ≤ 10 s): al menos 3 estadísticas distintas (por mes, especialidad y turno).
 */
@Service
public class EstadisticasService {

    private static final int ANIO_MINIMO = 2000;
    private static final int ANIO_MAXIMO = 2100;

    private final ReservaRepository reservaRepository;

    public EstadisticasService(ReservaRepository reservaRepository) {
        this.reservaRepository = reservaRepository;
    }

    /**
     * RF-32 — Cantidad de reservas por mes (año calendario). Cuenta las reservas no
     * canceladas; siempre devuelve los 12 meses, con 0 en los que no tienen reservas.
     */
    @Transactional(readOnly = true)
    public List<ReservasMesDTO> reservasPorMes(int anio) {
        if (anio < ANIO_MINIMO || anio > ANIO_MAXIMO) {
            throw new DatosInvalidosException("El año debe estar entre " + ANIO_MINIMO + " y " + ANIO_MAXIMO + ".");
        }
        long[] porMes = new long[12];
        // la agrupación la hace la base; aquí solo se ubica cada mes en su posición
        for (Object[] fila : reservaRepository.contarReservasPorMes(
                LocalDate.of(anio, 1, 1), LocalDate.of(anio + 1, 1, 1))) {
            porMes[((Number) fila[0]).intValue() - 1] = ((Number) fila[1]).longValue();
        }
        return IntStream.range(0, 12)
                .mapToObj(i -> new ReservasMesDTO(Month.of(i + 1), porMes[i]))
                .toList();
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
