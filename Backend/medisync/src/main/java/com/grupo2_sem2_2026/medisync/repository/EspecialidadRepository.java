package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Especialidad;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.util.Optional;

/**
 * Acceso a datos de la Especialidad (tabla especialidad).
 * Método a método se completa en la pasada de firmas.
 */
public interface EspecialidadRepository extends JpaRepository<Especialidad, Long> {

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 3.1 (P2), CU 4.1 (P3),
     * CU 3.5 (P1) y CU 5.2 (P4) — unicidad de nombre de especialidad (restricción MER).
     */
    boolean existsByNombre(String nombre);

    Optional<Especialidad> findByNombre(String nombre);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select e from Especialidad e where e.id = :especialidadId")
    Optional<Especialidad> bloquearPorId(@Param("especialidadId") Long especialidadId);

    /** Los parámetros nulos llevan cast: PostgreSQL no infiere su tipo y fallaría con lower(bytea). */
    @Query("""
            select e
            from Especialidad e
            where (cast(:nombre as string) is null
                   or lower(e.nombre) like lower(concat('%', cast(:nombre as string), '%')))
              and (cast(:requierePase as boolean) is null or e.requierePase = :requierePase)
            """)
    Page<Especialidad> buscar(
            @Param("nombre") String nombre,
            @Param("requierePase") Boolean requierePase,
            Pageable pageable
    );
}
