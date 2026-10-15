package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import org.springframework.data.jpa.repository.JpaRepository;

/**
 * Acceso a datos de la ReservaOrden (tabla reserva_orden).
 * Método a método se completa en la pasada de firmas.
 */
public interface ReservaRepository extends JpaRepository<ReservaOrden, Long> {
}
