package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.exception.FallaServicioStorageException;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

import java.util.List;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.content;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.jsonPath;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withServerError;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withStatus;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

/**
 * Fotos de perfil en {@link SupabaseStorageIntegration} con Supabase simulado (sin red): usa el
 * bucket privado "perfiles", firma las lecturas, no expone la clave y deja intacto el bucket
 * público "anuncios".
 */
@ExtendWith(OutputCaptureExtension.class)
class SupabaseStorageFotoPerfilSinRedTest {

    private static final String BASE_URL = "https://proyecto-prueba.supabase.co";
    private static final String CLAVE = "sb_secret_clave-ultra-secreta";

    private MockRestServiceServer supabase;
    private SupabaseStorageIntegration storage;

    @BeforeEach
    void crear() {
        RestClient.Builder builder = RestClient.builder();
        supabase = MockRestServiceServer.bindTo(builder).build();
        storage = new SupabaseStorageIntegration(builder, BASE_URL, CLAVE);
    }

    @Test
    void subeAlBucketPrivadoPerfilesConLaClaveSecretaYSinPisarObjetos() {
        byte[] bytes = {1, 2, 3};
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/perfiles/usuarios/42/a.png"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("apikey", CLAVE))
                .andExpect(header("x-upsert", "false"))
                .andExpect(header("Content-Type", "image/png"))
                .andExpect(content().bytes(bytes))
                .andRespond(withSuccess("{}", MediaType.APPLICATION_JSON));

        storage.subirFotoPerfil("usuarios/42/a.png", bytes, MediaType.IMAGE_PNG);

        supabase.verify();
    }

    @Test
    void siStorageRechazaLaSubidaLanzaFallaSinFiltrarLaClave(CapturedOutput salida) {
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/perfiles/usuarios/42/a.png"))
                .andRespond(withStatus(HttpStatus.UNAUTHORIZED).contentType(MediaType.APPLICATION_JSON)
                        .body("{\"error\":\"Unauthorized\",\"echo\":\"" + CLAVE + "\"}"));

        FallaServicioStorageException error = assertThrows(FallaServicioStorageException.class,
                () -> storage.subirFotoPerfil("usuarios/42/a.png", new byte[]{1}, MediaType.IMAGE_PNG));

        assertThat(error.getMessage()).contains("401").doesNotContain(CLAVE);
        assertThat(salida.getAll()).doesNotContain(CLAVE);
    }

    @Test
    void sinConfiguracionLanzaFalla() {
        SupabaseStorageIntegration sinClave = new SupabaseStorageIntegration(RestClient.builder(), BASE_URL, "");
        assertThrows(FallaServicioStorageException.class,
                () -> sinClave.subirFotoPerfil("usuarios/42/a.png", new byte[]{1}, MediaType.IMAGE_PNG));
        assertThrows(FallaServicioStorageException.class, () -> sinClave.urlFirmadaFotoPerfil("x", 60));
    }

    @Test
    void firmaLaUrlConVigenciaCortaYLaArmaSobreStorageNoComoUrlPublica() {
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/sign/perfiles/usuarios/42/a.png"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("apikey", CLAVE))
                .andExpect(jsonPath("$.expiresIn").value(300))
                .andRespond(withSuccess("{\"signedURL\":\"/object/sign/perfiles/usuarios/42/a.png?token=abc\"}",
                        MediaType.APPLICATION_JSON));

        String url = storage.urlFirmadaFotoPerfil("usuarios/42/a.png", 300);

        assertThat(url).isEqualTo(BASE_URL + "/storage/v1/object/sign/perfiles/usuarios/42/a.png?token=abc")
                .doesNotContain("/object/public/").doesNotContain(CLAVE);
    }

    @Test
    void firmaAceptaUnaRutaYaPrefijadaConStorageV1() {
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/sign/perfiles/a.png"))
                .andRespond(withSuccess("{\"signedURL\":\"/storage/v1/object/sign/perfiles/a.png?token=abc\"}",
                        MediaType.APPLICATION_JSON));

        assertThat(storage.urlFirmadaFotoPerfil("a.png", 300))
                .isEqualTo(BASE_URL + "/storage/v1/object/sign/perfiles/a.png?token=abc");
    }

    @Test
    void siNoSePuedeFirmarLanzaFalla() {
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/sign/perfiles/a.png")).andRespond(withServerError());
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/sign/perfiles/a.png"))
                .andRespond(withSuccess("{}", MediaType.APPLICATION_JSON));

        assertThrows(FallaServicioStorageException.class, () -> storage.urlFirmadaFotoPerfil("a.png", 300));
        assertThrows(FallaServicioStorageException.class, () -> storage.urlFirmadaFotoPerfil("a.png", 300));
    }

    @Test
    void borraSoloEseObjetoDelBucketPerfiles() {
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/perfiles"))
                .andExpect(method(HttpMethod.DELETE))
                .andExpect(header("apikey", CLAVE))
                .andExpect(jsonPath("$.prefixes[0]").value("usuarios/42/a.png"))
                .andExpect(jsonPath("$.prefixes.length()").value(1))
                .andRespond(withSuccess("[]", MediaType.APPLICATION_JSON));

        assertThat(storage.borrarFotoPerfil("usuarios/42/a.png")).isTrue();
        supabase.verify();
    }

    @Test
    void siFallaElBorradoNoLanzaPeroRegistraElHuerfanoSinLaClave(CapturedOutput salida) {
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/perfiles")).andRespond(withServerError());

        boolean borrada = assertDoesNotThrow(() -> storage.borrarFotoPerfil("usuarios/42/a.png"));

        assertThat(borrada).isFalse();
        assertThat(salida.getAll()).contains("OBJETO HUÉRFANO").contains("usuarios/42/a.png").doesNotContain(CLAVE);
    }

    @Test
    void firmaEnLoteConUnaSolaLlamadaYMapeaRutaAUrlAbsoluta() {
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/sign/perfiles"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("apikey", CLAVE))
                .andExpect(jsonPath("$.expiresIn").value(300))
                .andExpect(jsonPath("$.paths.length()").value(2))
                .andExpect(jsonPath("$.paths[0]").value("usuarios/1/a.png"))
                .andRespond(withSuccess("[{\"path\":\"usuarios/1/a.png\",\"signedURL\":\"/object/sign/perfiles/usuarios/1/a.png?token=a\"},"
                        + "{\"path\":\"usuarios/2/b.png\",\"signedURL\":\"/storage/v1/object/sign/perfiles/usuarios/2/b.png?token=b\"}]",
                        MediaType.APPLICATION_JSON));

        Map<String, String> firmadas = storage.urlsFirmadasFotoPerfil(List.of("usuarios/1/a.png", "usuarios/2/b.png"), 300);

        assertThat(firmadas)
                .containsEntry("usuarios/1/a.png", BASE_URL + "/storage/v1/object/sign/perfiles/usuarios/1/a.png?token=a")
                .containsEntry("usuarios/2/b.png", BASE_URL + "/storage/v1/object/sign/perfiles/usuarios/2/b.png?token=b");
        supabase.verify();
    }

    @Test
    void firmaEnLoteConListaNulaOVaciaNoContactaASupabase() {
        assertThat(storage.urlsFirmadasFotoPerfil(List.of(), 300)).isEmpty();
        assertThat(storage.urlsFirmadasFotoPerfil(null, 300)).isEmpty();
        supabase.verify();
    }

    @Test
    void firmaEnLoteIgnoraEntradasInvalidasYDevuelveLoParcial(CapturedOutput salida) {
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/sign/perfiles"))
                .andRespond(withSuccess("[{\"path\":\"a.png\",\"signedURL\":\"/object/sign/perfiles/a.png?token=a\"},"
                        + "{\"path\":\"b.png\",\"signedURL\":null,\"error\":\"Not found\"},{\"x\":1}]",
                        MediaType.APPLICATION_JSON));

        Map<String, String> firmadas = storage.urlsFirmadasFotoPerfil(List.of("a.png", "b.png"), 300);

        assertThat(firmadas).containsOnlyKeys("a.png");
        assertThat(salida.getAll()).contains("1 de 2");
    }

    @Test
    void firmaEnLoteConRespuestaInvalidaORechazadaNoLanzaYRegistraAdvertenciaSinLaClave(CapturedOutput salida) {
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/sign/perfiles"))
                .andRespond(withSuccess("{}", MediaType.APPLICATION_JSON));
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/sign/perfiles"))
                .andRespond(withStatus(HttpStatus.UNAUTHORIZED).contentType(MediaType.APPLICATION_JSON)
                        .body("{\"echo\":\"" + CLAVE + "\"}"));
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/sign/perfiles")).andRespond(withServerError());

        assertThat(assertDoesNotThrow(() -> storage.urlsFirmadasFotoPerfil(List.of("a.png"), 300))).isEmpty();
        assertThat(assertDoesNotThrow(() -> storage.urlsFirmadasFotoPerfil(List.of("a.png"), 300))).isEmpty();
        assertThat(assertDoesNotThrow(() -> storage.urlsFirmadasFotoPerfil(List.of("a.png"), 300))).isEmpty();

        assertThat(salida.getAll()).contains("no firmó el lote").doesNotContain(CLAVE);
    }

    @Test
    void firmaEnLoteSinConfiguracionDevuelveMapaVacioSinLanzar() {
        SupabaseStorageIntegration sinClave = new SupabaseStorageIntegration(RestClient.builder(), BASE_URL, "");
        assertThat(assertDoesNotThrow(() -> sinClave.urlsFirmadasFotoPerfil(List.of("a.png"), 300))).isEmpty();
    }

    @Test
    void elFlujoDeAnunciosSigueUsandoSuBucketPublico() {
        assertThat(storage.urlPublica("x/0.jpg"))
                .isEqualTo(BASE_URL + "/storage/v1/object/public/anuncios/x/0.jpg");

        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/anuncios/x/0.jpg"))
                .andRespond(withSuccess("{}", MediaType.APPLICATION_JSON));
        storage.subirArchivoAnuncio("x/0.jpg", new ByteArrayResource(new byte[]{1}), MediaType.IMAGE_JPEG);
        supabase.verify();
    }
}
