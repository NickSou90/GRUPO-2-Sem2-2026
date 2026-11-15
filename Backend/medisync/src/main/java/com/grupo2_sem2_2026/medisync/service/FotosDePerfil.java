package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.model.Usuario;

import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Objects;

/**
 * Fotos de perfil de los usuarios que aparecen en un listado (pacientes de un turno, médicos de
 * las reservas, etc.).
 *
 * <p>Firma todas las rutas del listado en UNA sola llamada a Storage (mismo patrón que el
 * listado de usuarios y el formulario de alta de turno). Nunca falla: si Storage no responde,
 * el listado sale igual, sin fotos.</p>
 */
final class FotosDePerfil {

    private final Map<String, String> urlsPorRuta;

    private FotosDePerfil(Map<String, String> urlsPorRuta) {
        this.urlsPorRuta = urlsPorRuta;
    }

    /** Firma las fotos de [usuarios]; los nulos y los que no tienen foto se ignoran. */
    static FotosDePerfil firmar(SupabaseStorageIntegration storage, Collection<? extends Usuario> usuarios) {
        List<String> rutas = usuarios.stream()
                .filter(Objects::nonNull)
                .map(Usuario::getRutaFotoPerfil)
                .filter(Objects::nonNull)
                .distinct()
                .toList();
        if (rutas.isEmpty()) {
            return new FotosDePerfil(Map.of());
        }
        Map<String, String> firmadas =
                storage.urlsFirmadasFotoPerfil(rutas, FotoPerfilService.VIGENCIA_URL_SEGUNDOS);
        return new FotosDePerfil(firmadas == null ? Map.of() : firmadas);
    }

    /** URL firmada de la foto de [usuario]; {@code null} si no tiene o no se pudo firmar. */
    String urlDe(Usuario usuario) {
        if (usuario == null || usuario.getRutaFotoPerfil() == null) {
            return null;
        }
        return urlsPorRuta.get(usuario.getRutaFotoPerfil());
    }
}
