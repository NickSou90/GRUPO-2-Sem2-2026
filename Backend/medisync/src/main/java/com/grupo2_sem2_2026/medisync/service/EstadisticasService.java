package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ConteoDTO;
import com.grupo2_sem2_2026.medisync.dto.OcupacionCuposDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservasCanceladasDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservasMesDTO;
import com.grupo2_sem2_2026.medisync.dto.UsoCanalesDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.TurnoRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.Month;
import java.time.temporal.ChronoUnit;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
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
    private final TurnoRepository turnoRepository;
    private final UsuarioRepository usuarioRepository;

    public EstadisticasService(ReservaRepository reservaRepository, TurnoRepository turnoRepository,
                               UsuarioRepository usuarioRepository) {
        this.reservaRepository = reservaRepository;
        this.turnoRepository = turnoRepository;
        this.usuarioRepository = usuarioRepository;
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

    /**
     * Reservas canceladas frente al total de reservas (todos los estados) con fecha en
     * el período, ambos extremos incluidos.
     */
    @Transactional(readOnly = true)
    public ReservasCanceladasDTO reservasCanceladas(LocalDate desde, LocalDate hasta) {
        validarPeriodo(desde, hasta);
        Object[] fila = primeraFila(reservaRepository.contarReservasYCanceladas(desde, hasta), 2);
        return new ReservasCanceladasDTO(numero(fila[0]), numero(fila[1]));
    }

    /**
     * Cupos reservados frente a los cupos que ofrecieron los turnos en el período (ambos
     * extremos incluidos). Un turno ofrece sus cupos cada fecha de su día de la semana
     * en la que está disponible (mismo criterio que la reserva: un turno suspendido deja
     * de ofrecerlos desde su fecha de suspensión). Los reservados son las reservas no
     * canceladas, sin superar lo que ofreció cada turno.
     *
     * <p>El turno no guarda su fecha de alta: en un período pasado se cuentan sus cupos
     * aunque el turno se haya creado después.</p>
     */
    @Transactional(readOnly = true)
    public OcupacionCuposDTO ocupacionCupos(LocalDate desde, LocalDate hasta) {
        validarPeriodo(desde, hasta);
        Map<Long, Long> reservasPorTurno = new HashMap<>();
        for (Object[] fila : reservaRepository.contarActivasPorTurnoEntreFechas(desde, hasta)) {
            reservasPorTurno.put(numero(fila[0]), numero(fila[1]));
        }
        long ofrecidos = 0;
        long reservados = 0;
        for (TurnoSemanal turno : turnoRepository.findAll()) {
            long cuposDelTurno = ocurrenciasDisponibles(turno, desde, hasta) * Math.max(0, turno.getCantidadCupos());
            ofrecidos += cuposDelTurno;
            reservados += Math.min(cuposDelTurno, reservasPorTurno.getOrDefault(turno.getId(), 0L));
        }
        return new OcupacionCuposDTO(ofrecidos, reservados);
    }

    /**
     * Todos los pacientes (incluidos los que no activaron la cuenta) según el canal desde el que iniciaron sesión alguna vez: solo
     * web, solo app móvil, los dos o ninguno.
     */
    @Transactional(readOnly = true)
    public UsoCanalesDTO usoCanales() {
        Object[] fila = primeraFila(usuarioRepository.contarUsoDeCanales(), 4);
        long total = numero(fila[0]);
        long soloWeb = numero(fila[1]);
        long soloMovil = numero(fila[2]);
        long ambas = numero(fila[3]);
        return new UsoCanalesDTO(total, soloWeb, soloMovil, ambas, total - soloWeb - soloMovil - ambas);
    }

    /** Fechas del período en que el turno estuvo disponible (las de su día de la semana). */
    static long ocurrenciasDisponibles(TurnoSemanal turno, LocalDate desde, LocalDate hasta) {
        if (turno.getDia() == null) {
            return 0;
        }
        LocalDate fin = hasta;
        if (turno.getEstadoTurno() != EstadoTurno.HABILITADO) {
            if (turno.getFechaSuspension() == null) {
                return 0;
            }
            LocalDate ultimoDiaDisponible = turno.getFechaSuspension().minusDays(1);
            if (ultimoDiaDisponible.isBefore(fin)) {
                fin = ultimoDiaDisponible;
            }
        }
        // DiaSemana va de LUNES a DOMINGO, igual que DayOfWeek
        return ocurrencias(DayOfWeek.of(turno.getDia().ordinal() + 1), desde, fin);
    }

    /** Cuántas veces cae el día de la semana entre dos fechas, ambas incluidas. */
    static long ocurrencias(DayOfWeek dia, LocalDate desde, LocalDate hasta) {
        if (hasta.isBefore(desde)) {
            return 0;
        }
        int hastaPrimera = (dia.getValue() - desde.getDayOfWeek().getValue() + 7) % 7;
        LocalDate primera = desde.plusDays(hastaPrimera);
        if (primera.isAfter(hasta)) {
            return 0;
        }
        return ChronoUnit.DAYS.between(primera, hasta) / 7 + 1;
    }

    private static void validarPeriodo(LocalDate desde, LocalDate hasta) {
        if (desde == null || hasta == null) {
            throw new DatosInvalidosException("Las fechas desde y hasta son obligatorias.");
        }
        if (desde.isAfter(hasta)) {
            throw new DatosInvalidosException("La fecha desde debe ser anterior o igual a la fecha hasta.");
        }
        if (desde.getYear() < ANIO_MINIMO || hasta.getYear() > ANIO_MAXIMO) {
            throw new DatosInvalidosException("El período debe estar entre los años " + ANIO_MINIMO
                    + " y " + ANIO_MAXIMO + ".");
        }
    }

    /** Las consultas de agregación sin group by devuelven siempre una fila. */
    private static Object[] primeraFila(List<Object[]> filas, int columnas) {
        return filas == null || filas.isEmpty() ? new Object[columnas] : filas.get(0);
    }

    private static long numero(Object valor) {
        return valor == null ? 0 : ((Number) valor).longValue();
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
