package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

/**
 * Acceso a datos de la ReservaOrden (tabla reserva_orden).
 * Método a método se completa en la pasada de firmas.
 */
public interface ReservaRepository extends JpaRepository<ReservaOrden, Long> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select t from TurnoSemanal t where t.id = :turnoId")
    Optional<TurnoSemanal> bloquearTurnoParaReserva(@Param("turnoId") Long turnoId);

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 2.2 (P4) y CU 5.2 (P4) —
     * cupo disponible: reservas activas (estado RESERVADO) del turno en la fecha.
     */
    @Query("""
            select count(r)
            from ReservaOrden r
            where r.turno.id = :turnoId
              and r.fecha = :fecha
              and r.estado = com.grupo2_sem2_2026.medisync.model.EstadoReserva.RESERVADO
            """)
    long contarReservasActivas(
            @Param("turnoId") Long turnoId,
            @Param("fecha") LocalDate fecha
    );

    @Query("""
            select coalesce(max(r.numero), 0)
            from ReservaOrden r
            where r.turno.id = :turnoId and r.fecha = :fecha
            """)
    int obtenerUltimoNumero(@Param("turnoId") Long turnoId, @Param("fecha") LocalDate fecha);

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 4.3 (P1) y CU 5.2 (P4) —
     * recupera la orden por su identificador para avanzar su ciclo de vida.
     */
    Optional<ReservaOrden> buscarPorIdentificadorOrden(String identificadorOrden);

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 4.2 (P3) y CU 4.3 (P1) —
     * reservas confirmadas del turno (preview + confirm de la suspensión).
     */
    List<ReservaOrden> buscarReservasConfirmadasPorTurno(Long turnoId);
}
