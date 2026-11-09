package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.exception.UsuarioInexistenteException;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;

/**
 * Guarda la ruta de la foto de perfil en su propia transacción corta.
 * {@link FotoPerfilService} no puede ser transaccional (retendría una conexión del pool durante
 * las llamadas a Storage), pero la auditoría exige que toda escritura corra en una transacción
 * de servicio con actor (UsuarioAuditoriaAspect): por eso vive en otro bean, como
 * {@link GuardadorDeAnuncios}.
 */
@Component
public class GuardadorDeFotoPerfil {

    private final UsuarioRepository usuarioRepository;

    public GuardadorDeFotoPerfil(UsuarioRepository usuarioRepository) {
        this.usuarioRepository = usuarioRepository;
    }

    /**
     * Fija la ruta de la foto del usuario (nula para quitarla) y devuelve la ruta anterior,
     * si la había, para que quien llama la borre de Storage una vez confirmado el guardado.
     */
    @Transactional
    public Optional<String> asignarRuta(Long usuarioId, String rutaNueva) {
        Usuario usuario = usuarioRepository.findByIdParaActualizar(usuarioId)
                .orElseThrow(() -> new UsuarioInexistenteException("El usuario de la sesión no existe."));
        String anterior = usuario.getRutaFotoPerfil();
        usuario.setRutaFotoPerfil(rutaNueva);
        usuarioRepository.saveAndFlush(usuario);
        return Optional.ofNullable(anterior);
    }
}
