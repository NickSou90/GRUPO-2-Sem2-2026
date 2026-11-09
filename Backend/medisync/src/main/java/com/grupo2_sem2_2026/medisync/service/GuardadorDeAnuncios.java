package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.exception.AnuncioInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.Anuncio;
import com.grupo2_sem2_2026.medisync.repository.AnuncioRepository;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.util.Collection;
import java.util.HashSet;
import java.util.Set;

/**
 * Escrituras de anuncios, cada una en su propia transacción corta. {@link CarteleraService} no
 * puede ser transaccional (retendría una conexión del pool durante las subidas a Storage), pero
 * la auditoría exige que toda escritura corra en una transacción de servicio con actor
 * (UsuarioAuditoriaAspect): por eso las escrituras viven en otro bean, para que la llamada pase
 * por el proxy.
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

    /**
     * RF-19 — Aplica una edición ya validada por {@link CarteleraService#editarAnuncio}.
     *
     * <p>Vuelve a comprobar las reglas sobre el estado actual, por si otro funcionario
     * editó el mismo anuncio entre la validación y este guardado.</p>
     *
     * @return el anuncio editado, con autor y archivos cargados
     * @throws AnuncioInexistenteException el anuncio ya no existe
     * @throws DatosInvalidosException     la edición dejaría el anuncio inválido
     */
    @Transactional
    public Anuncio aplicarEdicion(Long id, String titulo, String texto, Set<String> rutasAEliminar,
                                  Collection<String> rutasNuevas) {
        Anuncio anuncio = buscar(id);
        if (!anuncio.getRutasImagen().containsAll(rutasAEliminar)) {
            throw new DatosInvalidosException("Alguno de los archivos a eliminar ya no está en el anuncio.");
        }
        Set<String> rutas = new HashSet<>(anuncio.getRutasImagen());
        rutas.removeAll(rutasAEliminar);
        rutas.addAll(rutasNuevas);
        CarteleraService.validarContenido(texto, rutas.size());

        anuncio.setTitulo(titulo);
        anuncio.setTexto(texto);
        anuncio.getRutasImagen().removeAll(rutasAEliminar);
        anuncio.getRutasImagen().addAll(rutasNuevas);
        return anuncio;
    }

    /**
     * RF-19 — Elimina el anuncio y sus filas de archivos.
     *
     * @return las rutas de los archivos que tenía, para borrarlos de Storage
     * @throws AnuncioInexistenteException el anuncio no existe
     */
    @Transactional
    public Set<String> eliminar(Long id) {
        Anuncio anuncio = buscar(id);
        Set<String> rutas = new HashSet<>(anuncio.getRutasImagen());
        anuncioRepository.delete(anuncio);
        return rutas;
    }

    private Anuncio buscar(Long id) {
        return anuncioRepository.findConDetalleById(id)
                .orElseThrow(() -> new AnuncioInexistenteException("No existe el anuncio " + id + "."));
    }
}
