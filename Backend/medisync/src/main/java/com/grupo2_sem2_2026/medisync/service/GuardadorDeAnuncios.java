package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.model.Anuncio;
import com.grupo2_sem2_2026.medisync.repository.AnuncioRepository;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * Guarda un anuncio en su propia transacción corta. {@link CarteleraService#publicarAnuncio} no
 * puede ser transaccional (retendría una conexión del pool durante las subidas a Storage), pero
 * la auditoría exige que toda escritura corra en una transacción de servicio con actor
 * (UsuarioAuditoriaAspect): por eso el guardado vive en otro bean, para que la llamada pase por
 * el proxy.
 */
@Component
public class GuardadorDeAnuncios {

    private final AnuncioRepository anuncioRepository;

    public GuardadorDeAnuncios(AnuncioRepository anuncioRepository) {
        this.anuncioRepository = anuncioRepository;
    }

    @Transactional
    public Anuncio guardar(Anuncio anuncio) {
        return anuncioRepository.save(anuncio);
    }
}
