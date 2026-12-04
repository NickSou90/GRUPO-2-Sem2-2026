package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.dto.FiltroAccesosHistoriaClinica;
import com.grupo2_sem2_2026.medisync.model.AccesoHistoriaClinica;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.stereotype.Repository;

import java.time.OffsetDateTime;
import java.time.ZoneId;

/** Registro de lecturas de historias clínicas (V19). */
@Repository
public interface AccesoHistoriaClinicaRepository
        extends JpaRepository<AccesoHistoriaClinica, Long>, JpaSpecificationExecutor<AccesoHistoriaClinica> {

    /** Las fechas del filtro son días de Uruguay. */
    ZoneId ZONA_MONTEVIDEO = ZoneId.of("America/Montevideo");

    /**
     * Accesos que cumplen el filtro. Los campos en {@code null} no se aplican; {@code desde} y
     * {@code hasta} incluyen el día completo. El orden lo define el {@link Pageable}.
     */
    default Page<AccesoHistoriaClinica> buscar(FiltroAccesosHistoriaClinica filtro, Pageable pageable) {
        Specification<AccesoHistoriaClinica> condiciones = Specification.unrestricted();
        if (filtro.pacienteId() != null) {
            condiciones = condiciones.and((acceso, query, cb) -> cb.equal(acceso.get("pacienteId"), filtro.pacienteId()));
        }
        if (filtro.usuarioId() != null) {
            condiciones = condiciones.and((acceso, query, cb) -> cb.equal(acceso.get("usuarioId"), filtro.usuarioId()));
        }
        if (filtro.permitido() != null) {
            condiciones = condiciones.and((acceso, query, cb) -> cb.equal(acceso.get("permitido"), filtro.permitido()));
        }
        if (filtro.desde() != null) {
            OffsetDateTime desde = filtro.desde().atStartOfDay(ZONA_MONTEVIDEO).toOffsetDateTime();
            condiciones = condiciones.and((acceso, query, cb) ->
                    cb.greaterThanOrEqualTo(acceso.<OffsetDateTime>get("fecha"), desde));
        }
        if (filtro.hasta() != null) {
            OffsetDateTime hastaExclusivo = filtro.hasta().plusDays(1).atStartOfDay(ZONA_MONTEVIDEO).toOffsetDateTime();
            condiciones = condiciones.and((acceso, query, cb) ->
                    cb.lessThan(acceso.<OffsetDateTime>get("fecha"), hastaExclusivo));
        }
        return findAll(condiciones, pageable);
    }
}
