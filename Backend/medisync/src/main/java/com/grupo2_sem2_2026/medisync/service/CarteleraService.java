package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AnuncioDTO;
import com.grupo2_sem2_2026.medisync.dto.PublicarAnuncioRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.model.Anuncio;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.repository.AnuncioRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.UUID;

/**
 * Novedades institucionales (RF-06, RF-19): publicación y visualización de
 * anuncios en la cartelera.
 */
@Service
public class CarteleraService {

    private static final ZoneId ZONA_MONTEVIDEO = ZoneId.of("America/Montevideo");

    /** Largo de la columna anuncio.titulo (V1). */
    private static final int LARGO_MAXIMO_TITULO = 200;
    private static final int CANTIDAD_MAXIMA_IMAGENES = 5;
    /** Mismo límite que el bucket de Storage y que spring.servlet.multipart.max-file-size. */
    private static final long TAMANO_MAXIMO_IMAGEN = 5L * 1024 * 1024;

    private final AnuncioRepository anuncioRepository;
    private final GuardadorDeAnuncios guardadorDeAnuncios;
    private final UsuarioRepository usuarioRepository;
    private final SupabaseStorageIntegration supabaseStorageIntegration;

    public CarteleraService(AnuncioRepository anuncioRepository, GuardadorDeAnuncios guardadorDeAnuncios,
                            UsuarioRepository usuarioRepository,
                            SupabaseStorageIntegration supabaseStorageIntegration) {
        this.anuncioRepository = anuncioRepository;
        this.guardadorDeAnuncios = guardadorDeAnuncios;
        this.usuarioRepository = usuarioRepository;
        this.supabaseStorageIntegration = supabaseStorageIntegration;
    }

    /**
     * RF-19 — Publicar anuncio en la cartelera (funcionario), en formato de
     * texto y/o imágenes.
     *
     * <p>Primero se validan todas las imágenes, después se suben a Storage y
     * recién al final se guarda el anuncio. Sin transacción alrededor: las
     * subidas son llamadas HTTP y no deben retener una conexión del pool (que
     * tiene 5). Si algo falla después de subir, se borran las imágenes ya
     * subidas para no dejar archivos sin anuncio.</p>
     *
     * @throws AccesoNoAutorizadoException la sesión no es de un funcionario
     * @throws DatosInvalidosException     título, texto o imágenes inválidos
     */
    public AnuncioDTO publicarAnuncio(SesionDTO sesion, PublicarAnuncioRequest request)
            throws DatosInvalidosException {
        Funcionario autor = funcionarioDeLaSesion(sesion);
        if (request == null) {
            throw new DatosInvalidosException("Los datos del anuncio son obligatorios.");
        }
        String titulo = request.titulo() == null ? "" : request.titulo().trim();
        if (titulo.isEmpty()) {
            throw new DatosInvalidosException("El título del anuncio es obligatorio.");
        }
        if (titulo.length() > LARGO_MAXIMO_TITULO) {
            throw new DatosInvalidosException(
                    "El título no puede superar los " + LARGO_MAXIMO_TITULO + " caracteres.");
        }
        String texto = request.texto() == null || request.texto().isBlank() ? null : request.texto().trim();
        // un formulario sin archivos puede mandar una parte vacía: no cuenta como imagen
        List<MultipartFile> archivos = request.imagenes() == null ? List.of()
                : request.imagenes().stream().filter(archivo -> archivo != null && !archivo.isEmpty()).toList();
        if (texto == null && archivos.isEmpty()) {
            throw new DatosInvalidosException("El anuncio debe tener texto o al menos una imagen.");
        }
        if (archivos.size() > CANTIDAD_MAXIMA_IMAGENES) {
            throw new DatosInvalidosException(
                    "El anuncio admite hasta " + CANTIDAD_MAXIMA_IMAGENES + " imágenes.");
        }
        List<ImagenValidada> imagenes = archivos.stream().map(CarteleraService::validarImagen).toList();

        // una carpeta por publicación; el índice en el nombre conserva el orden de carga
        String carpeta = UUID.randomUUID().toString();
        List<String> rutasSubidas = new ArrayList<>();
        try {
            for (int indice = 0; indice < imagenes.size(); indice++) {
                ImagenValidada imagen = imagenes.get(indice);
                String ruta = carpeta + "/" + indice + "." + imagen.extension();
                supabaseStorageIntegration.subirImagenAnuncio(ruta, imagen.contenido(), imagen.tipo());
                rutasSubidas.add(ruta);
            }

            Anuncio anuncio = new Anuncio();
            anuncio.setTitulo(titulo);
            anuncio.setTexto(texto);
            anuncio.setRutasImagen(new HashSet<>(rutasSubidas));
            anuncio.setFuncionario(autor);
            return aDTO(guardadorDeAnuncios.guardar(anuncio));
        } catch (RuntimeException error) {
            if (!rutasSubidas.isEmpty()) {
                supabaseStorageIntegration.borrarImagenesAnuncio(rutasSubidas);
            }
            throw error;
        }
    }

    private Funcionario funcionarioDeLaSesion(SesionDTO sesion) {
        Long id;
        try {
            id = Long.valueOf(sesion.usuarioId());
        } catch (NumberFormatException | NullPointerException sinId) {
            throw new AccesoNoAutorizadoException("La sesión no identifica un usuario válido.");
        }
        return usuarioRepository.findById(id)
                .filter(Funcionario.class::isInstance)
                .map(Funcionario.class::cast)
                .orElseThrow(() -> new AccesoNoAutorizadoException("Solo un funcionario puede publicar anuncios."));
    }

    /**
     * El tipo se decide por los primeros bytes del archivo y no por el
     * Content-Type que manda el cliente, que puede no coincidir con el contenido.
     */
    private static ImagenValidada validarImagen(MultipartFile archivo) {
        if (archivo.getSize() > TAMANO_MAXIMO_IMAGEN) {
            throw new DatosInvalidosException("Cada imagen puede pesar hasta 5 MB.");
        }
        byte[] contenido;
        try {
            contenido = archivo.getBytes();
        } catch (IOException ilegible) {
            throw new DatosInvalidosException("No se pudo leer una de las imágenes.");
        }
        if (empiezaCon(contenido, 0, 0xFF, 0xD8, 0xFF)) {
            return new ImagenValidada(contenido, MediaType.IMAGE_JPEG, "jpg");
        }
        if (empiezaCon(contenido, 0, 0x89, 'P', 'N', 'G')) {
            return new ImagenValidada(contenido, MediaType.IMAGE_PNG, "png");
        }
        if (empiezaCon(contenido, 0, 'R', 'I', 'F', 'F') && empiezaCon(contenido, 8, 'W', 'E', 'B', 'P')) {
            return new ImagenValidada(contenido, MediaType.parseMediaType("image/webp"), "webp");
        }
        throw new DatosInvalidosException("Las imágenes deben ser JPG, PNG o WEBP.");
    }

    private static boolean empiezaCon(byte[] contenido, int desde, int... firma) {
        if (contenido.length < desde + firma.length) {
            return false;
        }
        for (int i = 0; i < firma.length; i++) {
            if ((contenido[desde + i] & 0xFF) != firma[i]) {
                return false;
            }
        }
        return true;
    }

    private record ImagenValidada(byte[] contenido, MediaType tipo, String extension) {
    }

    /**
     * RF-06 — Cartelera pública, con los anuncios más recientes primero.
     *
     * <p>El modelo de datos no define vencimiento de anuncios, así que
     * "vigentes" son todos los publicados.</p>
     */
    @Transactional(readOnly = true)
    public Page<AnuncioDTO> listarAnuncios(Pageable pageable) {
        return anuncioRepository.findAllByOrderByFechaPublicacionDescIdDesc(pageable).map(this::aDTO);
    }

    private AnuncioDTO aDTO(Anuncio anuncio) {
        // el Set no conserva orden: se ordenan las rutas para que la respuesta sea estable
        List<String> urlsImagenes = anuncio.getRutasImagen().stream()
                .sorted()
                .map(supabaseStorageIntegration::urlPublica)
                .toList();
        Funcionario autor = anuncio.getFuncionario();
        return new AnuncioDTO(
                anuncio.getId(),
                anuncio.getTitulo(),
                anuncio.getTexto(),
                urlsImagenes,
                anuncio.getFechaPublicacion().atZoneSameInstant(ZONA_MONTEVIDEO).toLocalDateTime(),
                (autor.getNombre() + " " + autor.getApellido()).trim()
        );
    }
}
