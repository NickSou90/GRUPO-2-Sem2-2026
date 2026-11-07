package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.exception.FallaServicioStorageException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;

import java.net.URI;
import java.util.List;
import java.util.Map;

/**
 * Puente con Supabase Storage para las imágenes de la cartelera (RF-06, RF-19).
 *
 * <p>Las imágenes viven en el bucket público {@value #BUCKET_ANUNCIOS}: los
 * anuncios son institucionales y no tienen datos personales, así que se sirven
 * por URL directa sin token. La base guarda solo la ruta dentro del bucket
 * ({@code anuncio_imagen.ruta_imagen}); la URL se arma al leer.</p>
 *
 * <p>Subir y borrar usan SUPABASE_SECRET_KEY: el bucket no acepta escrituras
 * anónimas.</p>
 */
@Component
public class SupabaseStorageIntegration {

    private static final Logger log = LoggerFactory.getLogger(SupabaseStorageIntegration.class);

    static final String BUCKET_ANUNCIOS = "anuncios";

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
     * Soporte RF-19 — Sube una imagen al bucket de anuncios. No pisa archivos
     * existentes: las rutas las genera el backend y son únicas.
     *
     * @throws FallaServicioStorageException Storage no responde, rechaza el archivo o falta configuración
     */
    public void subirImagenAnuncio(String ruta, byte[] contenido, MediaType tipo) {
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
            log.warn("Supabase Storage rechazó la imagen {}: HTTP {} {}", ruta,
                    exception.getStatusCode().value(), exception.getResponseBodyAsString());
            throw new FallaServicioStorageException(
                    "No fue posible guardar la imagen (HTTP " + exception.getStatusCode().value() + ")."
            );
        } catch (RestClientException exception) {
            throw new FallaServicioStorageException("No fue posible comunicarse con Supabase Storage.");
        }
    }

    /**
     * Soporte RF-19 — Borra imágenes ya subidas cuando la publicación no llega a
     * guardarse. Es la compensación de un error previo: si falla, se registra y
     * no se lanza, para no tapar el error original (quedan archivos huérfanos).
     */
    public void borrarImagenesAnuncio(List<String> rutas) {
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
