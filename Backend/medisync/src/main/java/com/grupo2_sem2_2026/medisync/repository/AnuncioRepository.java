package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Anuncio;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

/**
 * Acceso a datos del Anuncio (tabla anuncio) para la cartelera.
 */
public interface AnuncioRepository extends JpaRepository<Anuncio, Long> {

    /**
     * RF-06 — Página de la cartelera: los más recientes primero (usa el índice
     * {@code anuncio_fecha_idx}); el id desempata publicaciones del mismo instante
     * para que las páginas no repitan ni salteen anuncios.
     *
     * <p>Trae el funcionario autor en la misma consulta. Las imágenes no: un fetch
     * de colección con paginación obliga a Hibernate a paginar en memoria; se
     * cargan por lotes (ver {@code Anuncio.rutasImagen}).</p>
     */
    @EntityGraph(attributePaths = "funcionario")
    Page<Anuncio> findAllByOrderByFechaPublicacionDescIdDesc(Pageable pageable);
}
