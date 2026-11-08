package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AnuncioDTO;
import com.grupo2_sem2_2026.medisync.dto.EditarAnuncioRequest;
import com.grupo2_sem2_2026.medisync.dto.MedioAnuncioDTO;
import com.grupo2_sem2_2026.medisync.dto.MedioAnuncioDTO.TipoMedio;
import com.grupo2_sem2_2026.medisync.dto.PublicarAnuncioRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.AnuncioInexistenteException;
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
import java.io.InputStream;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

/**
 * Novedades institucionales (RF-06, RF-19): publicación, edición, eliminación y
 * visualización de anuncios en la cartelera, con imágenes y videos.
 */
@Service
public class CarteleraService {

    private static final ZoneId ZONA_MONTEVIDEO = ZoneId.of("America/Montevideo");

    /** Largo de la columna anuncio.titulo (V1). */
    private static final int LARGO_MAXIMO_TITULO = 200;
    /** Imágenes y videos sumados. */
    static final int CANTIDAD_MAXIMA_ARCHIVOS = 5;
    private static final long TAMANO_MAXIMO_IMAGEN = 5L * 1024 * 1024;
    /** Mismo límite que el bucket de Storage y que spring.servlet.multipart.max-file-size. */
    private static final long TAMANO_MAXIMO_VIDEO = 50L * 1024 * 1024;
    /** Bytes del principio del archivo que alcanzan para reconocer todos los formatos admitidos. */
    private static final int LARGO_FIRMA = 12;
    private static final Set<String> EXTENSIONES_VIDEO = Set.of("mp4", "webm");

    /**
     * Orden de carga de los archivos: las rutas son {@code carpeta/indice.extension}
     * y el índice se compara como número (para que 10 vaya después de 9).
     */
    private static final Comparator<String> ORDEN_DE_CARGA =
            Comparator.comparing(CarteleraService::carpeta)
                    .thenComparingLong(CarteleraService::indice)
                    .thenComparing(Comparator.naturalOrder());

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
     * RF-19 — Publicar anuncio en la cartelera (funcionario), con texto y/o
     * imágenes y videos.
     *
     * <p>Primero se validan todos los archivos, después se suben a Storage y
     * recién al final se guarda el anuncio. Sin transacción alrededor: las
     * subidas son llamadas HTTP y no deben retener una conexión del pool (que
     * tiene 5). Si algo falla después de subir, se borran los archivos ya
     * subidos para no dejar archivos sin anuncio.</p>
     *
     * @throws AccesoNoAutorizadoException la sesión no es de un funcionario
     * @throws DatosInvalidosException     título, texto o archivos inválidos
     */
    public AnuncioDTO publicarAnuncio(SesionDTO sesion, PublicarAnuncioRequest request)
            throws DatosInvalidosException {
        Funcionario autor = funcionarioDeLaSesion(sesion);
        if (request == null) {
            throw new DatosInvalidosException("Los datos del anuncio son obligatorios.");
        }
        String titulo = validarTitulo(request.titulo());
        String texto = normalizarTexto(request.texto());
        List<ArchivoValidado> archivos = validarArchivos(request.imagenes());
        validarContenido(texto, archivos.size());

        // una carpeta por publicación; el índice en el nombre conserva el orden de carga
        List<String> rutasSubidas = subirArchivos(archivos, UUID.randomUUID().toString(), 0);
        try {
            Anuncio anuncio = new Anuncio();
            anuncio.setTitulo(titulo);
            anuncio.setTexto(texto);
            anuncio.setRutasImagen(new HashSet<>(rutasSubidas));
            anuncio.setFuncionario(autor);
            return aDTO(guardadorDeAnuncios.guardar(anuncio));
        } catch (RuntimeException error) {
            supabaseStorageIntegration.borrarImagenesAnuncio(rutasSubidas);
            throw error;
        }
    }

    /**
     * RF-19 — Editar un anuncio (cualquier funcionario): reemplaza título y
     * texto, quita los archivos indicados y agrega los nuevos.
     *
     * <p>Mismo esquema que la publicación: validar, subir los archivos nuevos y
     * guardar en una transacción corta. Los archivos quitados se borran de
     * Storage solo después de guardar, así un error no deja al anuncio
     * apuntando a archivos inexistentes.</p>
     *
     * @throws AccesoNoAutorizadoException la sesión no es de un funcionario
     * @throws AnuncioInexistenteException no existe el anuncio
     * @throws DatosInvalidosException     datos inválidos, archivos ajenos al anuncio
     *                                     o el anuncio quedaría sin contenido
     */
    public AnuncioDTO editarAnuncio(SesionDTO sesion, Long id, EditarAnuncioRequest request) {
        funcionarioDeLaSesion(sesion);
        if (request == null) {
            throw new DatosInvalidosException("Los datos del anuncio son obligatorios.");
        }
        String titulo = validarTitulo(request.titulo());
        String texto = normalizarTexto(request.texto());
        Set<String> rutasAEliminar = request.rutasAEliminar() == null ? Set.of()
                : request.rutasAEliminar().stream()
                        .filter(Objects::nonNull).map(String::trim).filter(ruta -> !ruta.isEmpty())
                        .collect(Collectors.toSet());
        List<ArchivoValidado> archivos = validarArchivos(request.archivosNuevos());

        Set<String> rutasActuales = anuncioRepository.findConDetalleById(id)
                .map(anuncio -> Set.copyOf(anuncio.getRutasImagen()))
                .orElseThrow(() -> new AnuncioInexistenteException("No existe el anuncio " + id + "."));
        if (!rutasActuales.containsAll(rutasAEliminar)) {
            throw new DatosInvalidosException("Alguno de los archivos a eliminar no pertenece al anuncio.");
        }
        validarContenido(texto, rutasActuales.size() - rutasAEliminar.size() + archivos.size());

        // los nuevos van a la carpeta del anuncio, después del último índice usado (aunque
        // se esté quitando: su archivo sigue en Storage hasta que se guarde la edición)
        String carpeta = rutasActuales.stream().map(CarteleraService::carpeta)
                .filter(nombre -> !nombre.isEmpty()).findFirst()
                .orElseGet(() -> UUID.randomUUID().toString());
        long siguienteIndice = rutasActuales.stream().mapToLong(CarteleraService::indice)
                .filter(indice -> indice != Long.MAX_VALUE).max().orElse(-1) + 1;
        List<String> rutasSubidas = subirArchivos(archivos, carpeta, siguienteIndice);

        Anuncio editado;
        try {
            editado = guardadorDeAnuncios.aplicarEdicion(id, titulo, texto, rutasAEliminar, rutasSubidas);
        } catch (RuntimeException error) {
            supabaseStorageIntegration.borrarImagenesAnuncio(rutasSubidas);
            throw error;
        }
        supabaseStorageIntegration.borrarImagenesAnuncio(List.copyOf(rutasAEliminar));
        return aDTO(editado);
    }

    /**
     * RF-19 — Eliminar un anuncio completo (cualquier funcionario), con sus
     * archivos. Primero se borra de la base y después de Storage: si falla
     * Storage, el anuncio igual desaparece de la cartelera y los archivos
     * quedan huérfanos registrados en el log.
     *
     * @throws AccesoNoAutorizadoException la sesión no es de un funcionario
     * @throws AnuncioInexistenteException no existe el anuncio
     */
    public void eliminarAnuncio(SesionDTO sesion, Long id) {
        funcionarioDeLaSesion(sesion);
        Set<String> rutas = guardadorDeAnuncios.eliminar(id);
        supabaseStorageIntegration.borrarImagenesAnuncio(List.copyOf(rutas));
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
                .orElseThrow(() -> new AccesoNoAutorizadoException(
                        "Solo un funcionario puede publicar, editar o eliminar anuncios."));
    }

    private static String validarTitulo(String valor) {
        String titulo = valor == null ? "" : valor.trim();
        if (titulo.isEmpty()) {
            throw new DatosInvalidosException("El título del anuncio es obligatorio.");
        }
        if (titulo.length() > LARGO_MAXIMO_TITULO) {
            throw new DatosInvalidosException(
                    "El título no puede superar los " + LARGO_MAXIMO_TITULO + " caracteres.");
        }
        return titulo;
    }

    private static String normalizarTexto(String texto) {
        return texto == null || texto.isBlank() ? null : texto.trim();
    }

    /** El anuncio tiene que tener texto o algún archivo, y no más archivos que el máximo. */
    static void validarContenido(String texto, int cantidadArchivos) {
        if (texto == null && cantidadArchivos == 0) {
            throw new DatosInvalidosException("El anuncio debe tener texto o al menos una imagen o video.");
        }
        if (cantidadArchivos > CANTIDAD_MAXIMA_ARCHIVOS) {
            throw new DatosInvalidosException(
                    "El anuncio admite hasta " + CANTIDAD_MAXIMA_ARCHIVOS + " archivos entre imágenes y videos.");
        }
    }

    private static List<ArchivoValidado> validarArchivos(List<MultipartFile> partes) {
        // un formulario sin archivos puede mandar una parte vacía: no cuenta como archivo
        List<MultipartFile> archivos = partes == null ? List.of()
                : partes.stream().filter(archivo -> archivo != null && !archivo.isEmpty()).toList();
        if (archivos.size() > CANTIDAD_MAXIMA_ARCHIVOS) {
            throw new DatosInvalidosException(
                    "El anuncio admite hasta " + CANTIDAD_MAXIMA_ARCHIVOS + " archivos entre imágenes y videos.");
        }
        return archivos.stream().map(CarteleraService::validarArchivo).toList();
    }

    /**
     * El tipo se decide por los primeros bytes del archivo y no por el
     * Content-Type que manda el cliente, que puede no coincidir con el contenido.
     * Solo se leen esos bytes: el archivo completo se manda a Storage después,
     * sin cargarlo en memoria.
     */
    private static ArchivoValidado validarArchivo(MultipartFile archivo) {
        byte[] firma;
        try (InputStream entrada = archivo.getInputStream()) {
            firma = entrada.readNBytes(LARGO_FIRMA);
        } catch (IOException ilegible) {
            throw new DatosInvalidosException("No se pudo leer uno de los archivos.");
        }
        ArchivoValidado validado = reconocerFormato(archivo, firma);
        boolean esVideo = EXTENSIONES_VIDEO.contains(validado.extension());
        if (!esVideo && archivo.getSize() > TAMANO_MAXIMO_IMAGEN) {
            throw new DatosInvalidosException("Cada imagen puede pesar hasta 5 MB.");
        }
        if (esVideo && archivo.getSize() > TAMANO_MAXIMO_VIDEO) {
            throw new DatosInvalidosException("Cada video puede pesar hasta 50 MB.");
        }
        return validado;
    }

    private static ArchivoValidado reconocerFormato(MultipartFile archivo, byte[] firma) {
        if (empiezaCon(firma, 0, 0xFF, 0xD8, 0xFF)) {
            return new ArchivoValidado(archivo, MediaType.IMAGE_JPEG, "jpg");
        }
        if (empiezaCon(firma, 0, 0x89, 'P', 'N', 'G')) {
            return new ArchivoValidado(archivo, MediaType.IMAGE_PNG, "png");
        }
        if (empiezaCon(firma, 0, 'R', 'I', 'F', 'F') && empiezaCon(firma, 8, 'W', 'E', 'B', 'P')) {
            return new ArchivoValidado(archivo, MediaType.parseMediaType("image/webp"), "webp");
        }
        if (empiezaCon(firma, 4, 'f', 't', 'y', 'p') && !empiezaCon(firma, 8, 'q', 't', ' ', ' ')) {
            // contenedor ISO (MP4); se excluye QuickTime (.mov), que los navegadores no reproducen bien
            return new ArchivoValidado(archivo, MediaType.parseMediaType("video/mp4"), "mp4");
        }
        if (empiezaCon(firma, 0, 0x1A, 0x45, 0xDF, 0xA3)) {
            return new ArchivoValidado(archivo, MediaType.parseMediaType("video/webm"), "webm");
        }
        throw new DatosInvalidosException("Las imágenes deben ser JPG, PNG o WEBP, y los videos MP4 o WEBM.");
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

    /**
     * Sube los archivos como {@code carpeta/indice.extension} desde {@code primerIndice}.
     * Si una subida falla, borra las anteriores de esta misma tanda y relanza.
     *
     * @return las rutas subidas, en orden
     */
    private List<String> subirArchivos(List<ArchivoValidado> archivos, String carpeta, long primerIndice) {
        List<String> rutasSubidas = new ArrayList<>();
        try {
            for (int i = 0; i < archivos.size(); i++) {
                ArchivoValidado archivo = archivos.get(i);
                String ruta = carpeta + "/" + (primerIndice + i) + "." + archivo.extension();
                supabaseStorageIntegration.subirArchivoAnuncio(ruta, archivo.archivo().getResource(), archivo.tipo());
                rutasSubidas.add(ruta);
            }
            return rutasSubidas;
        } catch (RuntimeException error) {
            supabaseStorageIntegration.borrarImagenesAnuncio(rutasSubidas);
            throw error;
        }
    }

    private record ArchivoValidado(MultipartFile archivo, MediaType tipo, String extension) {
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
        List<MedioAnuncioDTO> medios = anuncio.getRutasImagen().stream()
                .sorted(ORDEN_DE_CARGA)
                .map(ruta -> new MedioAnuncioDTO(ruta, supabaseStorageIntegration.urlPublica(ruta), tipoDe(ruta)))
                .toList();
        Funcionario autor = anuncio.getFuncionario();
        return new AnuncioDTO(
                anuncio.getId(),
                anuncio.getTitulo(),
                anuncio.getTexto(),
                medios.stream().map(MedioAnuncioDTO::url).toList(),
                anuncio.getFechaPublicacion().atZoneSameInstant(ZONA_MONTEVIDEO).toLocalDateTime(),
                (autor.getNombre() + " " + autor.getApellido()).trim(),
                medios
        );
    }

    private static TipoMedio tipoDe(String ruta) {
        int punto = ruta.lastIndexOf('.');
        String extension = punto < 0 ? "" : ruta.substring(punto + 1).toLowerCase();
        return EXTENSIONES_VIDEO.contains(extension) ? TipoMedio.VIDEO : TipoMedio.IMAGEN;
    }

    private static String carpeta(String ruta) {
        int barra = ruta.lastIndexOf('/');
        return barra < 0 ? "" : ruta.substring(0, barra);
    }

    /** Índice numérico del nombre del archivo; {@link Long#MAX_VALUE} si no tiene uno. */
    private static long indice(String ruta) {
        String nombre = ruta.substring(ruta.lastIndexOf('/') + 1);
        int punto = nombre.indexOf('.');
        try {
            return Long.parseLong(punto < 0 ? nombre : nombre.substring(0, punto));
        } catch (NumberFormatException sinIndice) {
            return Long.MAX_VALUE;
        }
    }
}
