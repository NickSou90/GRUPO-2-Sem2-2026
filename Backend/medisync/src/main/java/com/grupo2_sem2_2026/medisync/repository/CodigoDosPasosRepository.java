package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.CodigoDosPasos;
import com.grupo2_sem2_2026.medisync.model.PropositoCodigo;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.OffsetDateTime;
import java.util.Optional;

/** Acceso a los códigos de verificación en dos pasos (V13 · tabla codigo_dos_pasos). */
public interface CodigoDosPasosRepository extends JpaRepository<CodigoDosPasos, Long> {

    /** Último código enviado al usuario para ese propósito: es el único que puede valer. */
    Optional<CodigoDosPasos> findFirstByUsuarioIdAndPropositoOrderByIdDesc(Long usuarioId, PropositoCodigo proposito);

    /** Códigos enviados al usuario desde un momento dado (límite de envíos por hora). */
    long countByUsuarioIdAndCreadoEnAfter(Long usuarioId, OffsetDateTime desde);

    /** Borra los códigos viejos del usuario; ya no sirven ni cuentan para el límite. */
    @Modifying
    @Query("delete from CodigoDosPasos c where c.usuarioId = :usuarioId and c.creadoEn < :antesDe")
    int borrarAnteriores(@Param("usuarioId") Long usuarioId, @Param("antesDe") OffsetDateTime antesDe);
}
