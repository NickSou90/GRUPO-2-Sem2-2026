package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AnuncioDTO;
import com.grupo2_sem2_2026.medisync.dto.PublicarAnuncioRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;

/**
 * Novedades institucionales (RF-06, RF-19): publicación y visualización de
 * anuncios en la cartelera.
 */
@Service
public class CarteleraService {

    /**
     * RF-19 — Publicar anuncio en la cartelera (funcionario), en formato de
     * texto y/o imágenes.
     */
    public AnuncioDTO publicarAnuncio(SesionDTO sesion, PublicarAnuncioRequest request)
            throws DatosInvalidosException {
        throw new UnsupportedOperationException("Sprint 1 — RF-19");
    }

    /** RF-06 — Listado de novedades vigentes visible a todo usuario autenticado. */
    public Page<AnuncioDTO> listarAnuncios(Pageable pageable) {
        throw new UnsupportedOperationException("Sprint 1 — RF-06");
    }
}
