package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

/**
 * Acceso a datos de la ReservaOrden (tabla reserva_orden).
 * Método a método se completa en la pasada de firmas.
 */
public interface ReservaRepository extends JpaRepository<ReservaOrden, Long> {

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 2.2 (P4) y CU 5.2 (P4) —
     * cupo disponible: reservas activas (estado RESERVADA) del turno en la fecha.
     */
    long contarReservasActivas(Long turnoId, LocalDate fecha);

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
