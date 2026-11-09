package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.FotoPerfilDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioInexistenteException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.util.UUID;

/**
 * Foto de perfil del usuario autenticado, en el bucket privado "perfiles" de Supabase Storage.
 *
 * <p>Toda operación actúa sobre el usuario de la sesión: ninguna recibe un id del cliente, así
 * que nadie puede cambiar, borrar ni leer la foto de otro. La base guarda solo la ruta del
 * objeto; la lectura devuelve una URL firmada de corta duración generada en cada consulta.</p>
 *
 * <p>No es transaccional a propósito (no retiene una conexión durante las llamadas a Storage);
 * el guardado en base lo hace {@link GuardadorDeFotoPerfil}. La consistencia entre Storage y la
 * base se logra por orden: se sube el objeto nuevo, se guarda su ruta y recién entonces se
 * borra el anterior. Si falla el guardado se borra el objeto recién subido; si falla algún
 * borrado de limpieza el objeto huérfano queda registrado en el log.</p>
 */
@Service
public class FotoPerfilService {

    private static final Logger log = LoggerFactory.getLogger(FotoPerfilService.class);

    /** Vigencia de la URL firmada, en segundos. */
    static final int VIGENCIA_URL_SEGUNDOS = 300;

    private final UsuarioRepository usuarioRepository;
    private final GuardadorDeFotoPerfil guardador;
    private final SupabaseStorageIntegration storage;

    public FotoPerfilService(UsuarioRepository usuarioRepository, GuardadorDeFotoPerfil guardador,
                             SupabaseStorageIntegration storage) {
        this.usuarioRepository = usuarioRepository;
        this.guardador = guardador;
        this.storage = storage;
    }

    /**
     * Carga o reemplaza la foto del usuario autenticado.
     *
     * @throws com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException archivo vacío, de más
     *         de 2 MB, de tipo no permitido o cuyo contenido no es la imagen que declara
     * @throws com.grupo2_sem2_2026.medisync.exception.FallaServicioStorageException Storage falló;
     *         la foto anterior se conserva
     */
    public FotoPerfilDTO cargar(SesionDTO sesion, MultipartFile archivo) {
        Long usuarioId = idDeLaSesion(sesion);
        ValidacionFotoPerfil.FotoValidada foto = ValidacionFotoPerfil.validar(archivo);

        // ruta única por carga: la foto anterior no se pisa hasta confirmar el guardado
        String ruta = "usuarios/" + usuarioId + "/" + UUID.randomUUID() + "." + foto.extension();
        storage.subirFotoPerfil(ruta, foto.contenido(), foto.tipo());

        String anterior;
        try {
            anterior = guardador.asignarRuta(usuarioId, ruta).orElse(null);
        } catch (RuntimeException falloElGuardado) {
            storage.borrarFotoPerfil(ruta);
            throw falloElGuardado;
        }
        if (anterior != null && !anterior.equals(ruta)) {
            storage.borrarFotoPerfil(anterior);
        }
        // la foto ya quedó guardada: si no se puede firmar ahora, no se la presenta como fallida
        return new FotoPerfilDTO(firmarSinFallar(ruta));
    }

    /** Devuelve la URL firmada de la foto del usuario autenticado; {@code url} nula si no tiene. */
    public FotoPerfilDTO obtener(SesionDTO sesion) {
        String ruta = usuarioRepository.findById(idDeLaSesion(sesion))
                .orElseThrow(() -> new UsuarioInexistenteException("El usuario de la sesión no existe."))
                .getRutaFotoPerfil();
        if (ruta == null) {
            return new FotoPerfilDTO(null);
        }
        return new FotoPerfilDTO(storage.urlFirmadaFotoPerfil(ruta, VIGENCIA_URL_SEGUNDOS));
    }

    /** Elimina la foto del usuario autenticado. Es idempotente: sin foto no hace nada. */
    public void eliminar(SesionDTO sesion) {
        // primero la base: si falla, la foto sigue intacta y el error llega al cliente
        guardador.asignarRuta(idDeLaSesion(sesion), null).ifPresent(storage::borrarFotoPerfil);
    }

    private String firmarSinFallar(String ruta) {
        try {
            return storage.urlFirmadaFotoPerfil(ruta, VIGENCIA_URL_SEGUNDOS);
        } catch (RuntimeException e) {
            log.warn("La foto de perfil se guardó pero no se pudo firmar su URL: {}", e.getMessage());
            return null;
        }
    }

    private static Long idDeLaSesion(SesionDTO sesion) {
        try {
            return Long.valueOf(sesion.usuarioId());
        } catch (NumberFormatException | NullPointerException sinId) {
            throw new AccesoNoAutorizadoException("La sesión no identifica un usuario válido.");
        }
    }
}
