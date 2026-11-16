package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.exception.FallaServicioStorageException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;

import java.net.URI;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Puente con Supabase Storage para las imágenes y videos de la cartelera (RF-06, RF-19).
 *
 * <p>Las imágenes viven en el bucket público {@value #BUCKET_ANUNCIOS}: los
 * anuncios son institucionales y no tienen datos personales, así que se sirven
 * por URL directa sin token. La base guarda solo la ruta dentro del bucket
 * ({@code anuncio_imagen.ruta_imagen}); la URL se arma al leer.</p>
 *
 * <p>Las fotos de perfil viven en el bucket <b>privado</b> {@value #BUCKET_PERFILES}:
 * la base guarda solo la ruta ({@code usuario.ruta_foto_perfil}) y la lectura se
 * resuelve con URLs firmadas de corta duración, nunca públicas.</p>
 *
 * <p>Subir, borrar y firmar usan SUPABASE_SECRET_KEY: los buckets no aceptan
 * escrituras anónimas. La clave nunca se devuelve ni se registra.</p>
 */
@Component
public class SupabaseStorageIntegration {

    private static final Logger log = LoggerFactory.getLogger(SupabaseStorageIntegration.class);

    static final String BUCKET_ANUNCIOS = "anuncios";
    /** Bucket privado de fotos de perfil: nunca se sirve por URL pública, solo firmada. */
    static final String BUCKET_PERFILES = "perfiles";

    private final RestClient restClient;
    private final String supabaseUrl;
    private final String supabaseSecretKey;

    public SupabaseStorageIntegration(
            RestClient.Builder restClientBuilder,
            @Value("${SUPABASE_URL:}") String supabaseUrl,
            @Value("${SUPABASE_SECRET_KEY:}") String supabaseSecretKey
    ) {
        this.restClient = restClientBuilder.build();
        this.supabaseUrl = supabaseUrl.endsWith("/")
                ? supabaseUrl.substring(0, supabaseUrl.length() - 1)
                : supabaseUrl;
        this.supabaseSecretKey = supabaseSecretKey;
    }

    /** Soporte RF-06 — URL pública de una imagen del bucket de anuncios. */
    public String urlPublica(String ruta) {
        return supabaseUrl + "/storage/v1/object/public/" + BUCKET_ANUNCIOS + "/" + ruta;
    }

    /**
     * Soporte RF-19 — Sube una imagen o un video al bucket de anuncios. No pisa
     * archivos existentes: las rutas las genera el backend y son únicas. El
     * contenido va como {@link Resource} para que un video no tenga que
     * cargarse entero en memoria.
     *
     * @throws FallaServicioStorageException Storage no responde, rechaza el archivo o falta configuración
     */
    public void subirArchivoAnuncio(String ruta, Resource contenido, MediaType tipo) {
        verificarConfiguracion();
        try {
            restClient.post()
                    .uri(storageUri("/storage/v1/object/" + BUCKET_ANUNCIOS + "/" + ruta))
                    .header("apikey", supabaseSecretKey)
                    .header("x-upsert", "false")
                    .contentType(tipo)
                    .body(contenido)
                    .retrieve()
                    .toBodilessEntity();
        } catch (RestClientResponseException exception) {
            log.warn("Supabase Storage rechazó el archivo {}: HTTP {} {}", ruta,
                    exception.getStatusCode().value(), exception.getResponseBodyAsString());
            throw new FallaServicioStorageException(
                    "No fue posible guardar el archivo (HTTP " + exception.getStatusCode().value() + ")."
            );
        } catch (RestClientException exception) {
            throw new FallaServicioStorageException("No fue posible comunicarse con Supabase Storage.");
        }
    }

    /**
     * Soporte RF-19 — Borra archivos del bucket de anuncios: los ya subidos de una
     * publicación o edición que no llegó a guardarse, o los que quedaron sin uso
     * después de editar o eliminar un anuncio. Siempre es una limpieza posterior:
     * si falla, se registra y no se lanza, para no tapar el resultado real
     * (quedan archivos huérfanos).
     */
    public void borrarImagenesAnuncio(List<String> rutas) {
        if (rutas.isEmpty()) {
            return;
        }
        try {
            verificarConfiguracion();
            restClient.method(HttpMethod.DELETE)
                    .uri(storageUri("/storage/v1/object/" + BUCKET_ANUNCIOS))
                    .header("apikey", supabaseSecretKey)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(Map.of("prefixes", rutas))
                    .retrieve()
                    .toBodilessEntity();
        } catch (RuntimeException exception) {
            log.error("No se pudieron borrar las imágenes huérfanas {} del bucket {}: {}",
                    rutas, BUCKET_ANUNCIOS, exception.getMessage());
        }
    }

    /**
     * Sube una foto al bucket privado de perfiles. No pisa objetos existentes: la ruta
     * la genera el backend y es única, así la foto anterior sigue intacta si algo falla.
     *
     * @throws FallaServicioStorageException Storage no responde, rechaza el archivo o falta configuración
     */
    public void subirFotoPerfil(String ruta, byte[] contenido, MediaType tipo) {
        verificarConfiguracion();
        try {
            restClient.post()
                    .uri(storageUri("/storage/v1/object/" + BUCKET_PERFILES + "/" + ruta))
                    .header("apikey", supabaseSecretKey)
                    .header("x-upsert", "false")
                    .contentType(tipo)
                    .body(contenido)
                    .retrieve()
                    .toBodilessEntity();
        } catch (RestClientResponseException exception) {
            log.warn("Supabase Storage rechazó la foto de perfil {}: HTTP {}", ruta,
                    exception.getStatusCode().value());
            throw new FallaServicioStorageException(
                    "No fue posible guardar la foto de perfil (HTTP " + exception.getStatusCode().value() + ")."
            );
        } catch (RestClientException exception) {
            throw new FallaServicioStorageException("No fue posible comunicarse con Supabase Storage.");
        }
    }

    /**
     * Borra una foto del bucket de perfiles. Siempre es una limpieza posterior a algo que
     * ya quedó resuelto en la base (compensación o reemplazo): si falla, deja el objeto
     * huérfano registrado en el log y no lanza, para no tapar el resultado real.
     *
     * @return {@code true} si se borró; {@code false} si quedó huérfano
     */
    public boolean borrarFotoPerfil(String ruta) {
        try {
            verificarConfiguracion();
            restClient.method(HttpMethod.DELETE)
                    .uri(storageUri("/storage/v1/object/" + BUCKET_PERFILES))
                    .header("apikey", supabaseSecretKey)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(Map.of("prefixes", List.of(ruta)))
                    .retrieve()
                    .toBodilessEntity();
            return true;
        } catch (RuntimeException exception) {
            log.error("OBJETO HUÉRFANO: no se pudo borrar {} del bucket {}: {}",
                    ruta, BUCKET_PERFILES, exception.getMessage());
            return false;
        }
    }

    /**
     * URL firmada de corta duración para leer una foto del bucket privado. Se genera en
     * cada consulta; no debe guardarse.
     *
     * @throws FallaServicioStorageException Storage no responde o no firmó la URL
     */
    public String urlFirmadaFotoPerfil(String ruta, int segundosDeVigencia) {
        verificarConfiguracion();
        try {
            Map<?, ?> respuesta = restClient.post()
                    .uri(storageUri("/storage/v1/object/sign/" + BUCKET_PERFILES + "/" + ruta))
                    .header("apikey", supabaseSecretKey)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(Map.of("expiresIn", segundosDeVigencia))
                    .retrieve()
                    .body(Map.class);
            Object firmada = respuesta == null ? null : respuesta.get("signedURL");
            if (!(firmada instanceof String relativa) || relativa.isBlank()) {
                throw new FallaServicioStorageException("Supabase Storage no devolvió la URL firmada.");
            }
            return urlAbsolutaFirmada(relativa);
        } catch (RestClientResponseException exception) {
            log.warn("Supabase Storage no firmó la foto {}: HTTP {}", ruta, exception.getStatusCode().value());
            throw new FallaServicioStorageException(
                    "No fue posible obtener la foto de perfil (HTTP " + exception.getStatusCode().value() + ")."
            );
        } catch (RestClientException exception) {
            throw new FallaServicioStorageException("No fue posible comunicarse con Supabase Storage.");
        }
    }

    /**
     * Firma en lote, con una sola llamada HTTP, las URLs de lectura de varias fotos del bucket
     * privado. Es el camino de los listados: nunca firma de a una ruta.
     *
     * <p>Degrada con elegancia: si falta configuración, Storage no responde o rechaza la
     * firma, registra una advertencia (sin la clave) y devuelve un mapa vacío o parcial; jamás
     * lanza, para que un problema de firmas no haga fallar un listado.</p>
     *
     * @param rutas             rutas dentro del bucket de perfiles; nula o vacía devuelve un mapa vacío
     * @param segundosDeVigencia vigencia de cada URL firmada
     * @return mapa ruta → URL firmada absoluta, solo con las rutas que se pudieron firmar
     */
    public Map<String, String> urlsFirmadasFotoPerfil(List<String> rutas, int segundosDeVigencia) {
        if (rutas == null || rutas.isEmpty()) {
            return Map.of();
        }
        try {
            verificarConfiguracion();
            List<?> respuesta = restClient.post()
                    .uri(storageUri("/storage/v1/object/sign/" + BUCKET_PERFILES))
                    .header("apikey", supabaseSecretKey)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(Map.of("expiresIn", segundosDeVigencia, "paths", rutas))
                    .retrieve()
                    .body(List.class);
            Map<String, String> firmadas = new HashMap<>();
            if (respuesta != null) {
                for (Object elemento : respuesta) {
                    if (elemento instanceof Map<?, ?> entrada
                            && entrada.get("path") instanceof String ruta
                            && entrada.get("signedURL") instanceof String relativa
                            && !relativa.isBlank()) {
                        firmadas.put(ruta, urlAbsolutaFirmada(relativa));
                    }
                }
            }
            if (firmadas.size() < rutas.size()) {
                log.warn("Supabase Storage firmó {} de {} fotos de perfil del lote.",
                        firmadas.size(), rutas.size());
            }
            return firmadas;
        } catch (RestClientResponseException exception) {
            log.warn("Supabase Storage no firmó el lote de {} fotos: HTTP {}",
                    rutas.size(), exception.getStatusCode().value());
        } catch (RuntimeException exception) {
            log.warn("No se pudo firmar el lote de {} fotos de perfil: {}",
                    rutas.size(), exception.getMessage());
        }
        return Map.of();
    }

    /** signedURL viene relativa a /storage/v1 (p. ej. /object/sign/perfiles/..?token=..). */
    private String urlAbsolutaFirmada(String relativa) {
        return relativa.startsWith("/storage/v1")
                ? supabaseUrl + relativa
                : supabaseUrl + "/storage/v1" + (relativa.startsWith("/") ? "" : "/") + relativa;
    }

    private void verificarConfiguracion() {
        if (supabaseUrl.isBlank() || supabaseSecretKey.isBlank()) {
            throw new FallaServicioStorageException("La integración con Supabase Storage no está configurada.");
        }
    }

    private URI storageUri(String ruta) {
        try {
            URI uri = URI.create(supabaseUrl + ruta);
            if (!"https".equalsIgnoreCase(uri.getScheme()) || uri.getHost() == null) {
                throw new IllegalArgumentException("URL inválida");
            }
            return uri;
        } catch (IllegalArgumentException exception) {
            throw new FallaServicioStorageException("La URL de Supabase Storage no es válida.");
        }
    }
}
