package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioStorageException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioDuplicadoException;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.content;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.jsonPath;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withNoContent;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withServerError;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withStatus;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

/**
 * Tests sin red de RF-03, RF-04 y RF-19: las llamadas de
 * {@link SupabaseAuthIntegration} (contraseñas y sesiones) y de
 * {@link SupabaseStorageIntegration} (imágenes), con Supabase reemplazado por
 * {@link MockRestServiceServer}.
 */
class SupabasePasswordYStorageSinRedTest {

    private static final String BASE_URL = "https://proyecto-prueba.supabase.co";
    private static final String AUTH = BASE_URL + "/auth/v1";
    private static final String AUTH_ID = "2b8e4c1a-9f3d-4a6b-8c7e-1d2f3a4b5c6d";
    /** Respuesta de /auth/v1/verify al canjear un código: una sesión con su usuario. */
    private static final String SESION_DE_CODIGO =
            "{\"access_token\":\"jwt-recuperacion\",\"user\":{\"id\":\"" + AUTH_ID + "\"}}";

    private MockRestServiceServer supabase;
    private SupabaseAuthIntegration auth;
    private SupabaseStorageIntegration storage;

    @BeforeEach
    void crearIntegraciones() {
        RestClient.Builder builder = RestClient.builder();
        supabase = MockRestServiceServer.bindTo(builder).build();
        auth = new SupabaseAuthIntegration(builder, BASE_URL, "anon-key", "sb_secret_prueba");
        storage = new SupabaseStorageIntegration(builder, BASE_URL + "/", "sb_secret_prueba");
    }

    // --- actualizarPassword (RF-03 y RF-04) ----------------------------------

    @Test
    void actualizarPasswordUsaElTokenDeLaSesion() {
        supabase.expect(requestTo(AUTH + "/user"))
                .andExpect(method(HttpMethod.PUT))
                .andExpect(header("apikey", "anon-key"))
                .andExpect(header("Authorization", "Bearer jwt"))
                .andExpect(jsonPath("$.password").value("nueva-456"))
                .andRespond(withSuccess("{}", MediaType.APPLICATION_JSON));

        auth.actualizarPassword("jwt", "nueva-456");

        supabase.verify();
    }

    @Test
    void actualizarPasswordTraduceLosRechazosDeSupabase() {
        supabase.expect(requestTo(AUTH + "/user")).andRespond(withStatus(HttpStatus.UNPROCESSABLE_CONTENT)
                .contentType(MediaType.APPLICATION_JSON).body("{\"error_code\":\"same_password\"}"));
        supabase.expect(requestTo(AUTH + "/user")).andRespond(withStatus(HttpStatus.UNPROCESSABLE_CONTENT)
                .contentType(MediaType.APPLICATION_JSON).body("{\"error_code\":\"weak_password\"}"));
        supabase.expect(requestTo(AUTH + "/user")).andRespond(withStatus(HttpStatus.BAD_REQUEST)
                .contentType(MediaType.APPLICATION_JSON).body("{\"error_code\":\"reauthentication_needed\"}"));
        supabase.expect(requestTo(AUTH + "/user")).andRespond(withStatus(HttpStatus.UNAUTHORIZED));
        supabase.expect(requestTo(AUTH + "/user")).andRespond(withServerError());

        assertThrows(DatosInvalidosException.class, () -> auth.actualizarPassword("jwt", "nueva-456"));
        assertThrows(DatosInvalidosException.class, () -> auth.actualizarPassword("jwt", "nueva-456"));
        DatosInvalidosException reautenticar =
                assertThrows(DatosInvalidosException.class, () -> auth.actualizarPassword("jwt", "nueva-456"));
        assertThat(reautenticar.getMessage()).contains("vuelve a ingresar");
        assertThrows(TokenInvalidoException.class, () -> auth.actualizarPassword("jwt", "nueva-456"));
        assertThrows(FallaServicioAuthException.class, () -> auth.actualizarPassword("jwt", "nueva-456"));
    }

    // --- cierre de sesiones por alcance --------------------------------------

    @Test
    void cerrarTodasLasSesionesUsaElAlcanceGlobal() {
        supabase.expect(requestTo(AUTH + "/logout?scope=global"))
                .andExpect(header("Authorization", "Bearer jwt"))
                .andRespond(withNoContent());

        auth.cerrarTodasLasSesiones("jwt");

        supabase.verify();
    }

    // --- generarTokenRecuperacion (RF-04 paso 1) -----------------------------

    @Test
    void generarTokenRecuperacionUsaLaSecretKeyYDevuelveElHashedToken() {
        supabase.expect(requestTo(AUTH + "/admin/generate_link"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("apikey", "sb_secret_prueba"))
                .andExpect(jsonPath("$.type").value("recovery"))
                .andExpect(jsonPath("$.email").value("ana@example.uy"))
                .andRespond(withSuccess("{\"action_link\":\"https://x\",\"hashed_token\":\"hash-123\"}",
                        MediaType.APPLICATION_JSON));

        assertThat(auth.generarTokenRecuperacion("ana@example.uy")).contains("hash-123");
    }

    @Test
    void generarTokenRecuperacionAceptaElTokenDentroDeProperties() {
        supabase.expect(requestTo(AUTH + "/admin/generate_link"))
                .andRespond(withSuccess("{\"properties\":{\"hashed_token\":\"hash-123\"}}", MediaType.APPLICATION_JSON));

        assertThat(auth.generarTokenRecuperacion("ana@example.uy")).contains("hash-123");
    }

    @Test
    void generarTokenRecuperacionDeUnCorreoSinCuentaDevuelveVacio() {
        supabase.expect(requestTo(AUTH + "/admin/generate_link")).andRespond(withStatus(HttpStatus.NOT_FOUND)
                .contentType(MediaType.APPLICATION_JSON).body("{\"error_code\":\"user_not_found\"}"));

        assertThat(auth.generarTokenRecuperacion("nadie@example.uy")).isEqualTo(Optional.empty());
    }

    @Test
    void generarTokenRecuperacionSinSecretKeyOConErrorDeSupabaseLanzaFalla() {
        SupabaseAuthIntegration sinSecretKey = new SupabaseAuthIntegration(RestClient.builder(), BASE_URL, "anon-key", "");
        assertThrows(FallaServicioAuthException.class, () -> sinSecretKey.generarTokenRecuperacion("ana@example.uy"));

        supabase.expect(requestTo(AUTH + "/admin/generate_link")).andRespond(withServerError());
        assertThrows(FallaServicioAuthException.class, () -> auth.generarTokenRecuperacion("ana@example.uy"));
    }

    // --- verificarTokenRecuperacion (RF-04 paso 2) ---------------------------

    @Test
    void verificarTokenRecuperacionDevuelveElAccessTokenDeLaSesion() {
        supabase.expect(requestTo(AUTH + "/verify"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("apikey", "anon-key"))
                .andExpect(jsonPath("$.type").value("recovery"))
                .andExpect(jsonPath("$.token_hash").value("hash-123"))
                .andRespond(withSuccess(SESION_DE_CODIGO, MediaType.APPLICATION_JSON));

        assertThat(auth.verificarTokenRecuperacion("hash-123")).isEqualTo("jwt-recuperacion");
    }

    @Test
    void verificarTokenRecuperacionVencidoOUsadoLanzaTokenInvalido() {
        supabase.expect(requestTo(AUTH + "/verify")).andRespond(withStatus(HttpStatus.FORBIDDEN)
                .contentType(MediaType.APPLICATION_JSON).body("{\"error_code\":\"otp_expired\"}"));

        TokenInvalidoException error = assertThrows(TokenInvalidoException.class,
                () -> auth.verificarTokenRecuperacion("hash-123"));
        assertThat(error.getMessage()).contains("1 hora");
    }

    // --- cuentas internas (RF-27) --------------------------------------------

    @Test
    void crearCuentaSinPasswordInvitaConLaSecretKeyYDevuelveIdYCodigo() {
        supabase.expect(requestTo(AUTH + "/admin/generate_link"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("apikey", "sb_secret_prueba"))
                .andExpect(jsonPath("$.type").value("invite"))
                .andExpect(jsonPath("$.email").value("func@medisync.uy"))
                .andRespond(withSuccess("{\"id\":\"" + AUTH_ID + "\",\"email\":\"func@medisync.uy\","
                        + "\"action_link\":\"https://x\",\"hashed_token\":\"hash-invite\"}", MediaType.APPLICATION_JSON));

        SupabaseAuthIntegration.CuentaPendiente cuenta = auth.crearCuentaSinPassword("func@medisync.uy");

        assertThat(cuenta.authId()).hasToString(AUTH_ID);
        assertThat(cuenta.tokenActivacion()).isEqualTo("hash-invite");
    }

    @Test
    void crearCuentaSinPasswordConCorreoExistenteOFallaTraduceElError() {
        supabase.expect(requestTo(AUTH + "/admin/generate_link")).andRespond(withStatus(HttpStatus.UNPROCESSABLE_CONTENT)
                .contentType(MediaType.APPLICATION_JSON).body("{\"error_code\":\"email_exists\"}"));
        supabase.expect(requestTo(AUTH + "/admin/generate_link"))
                .andRespond(withSuccess("{\"hashed_token\":\"sin-id\"}", MediaType.APPLICATION_JSON));
        supabase.expect(requestTo(AUTH + "/admin/generate_link")).andRespond(withServerError());

        assertThrows(UsuarioDuplicadoException.class, () -> auth.crearCuentaSinPassword("func@medisync.uy"));
        assertThrows(FallaServicioAuthException.class, () -> auth.crearCuentaSinPassword("func@medisync.uy"));
        assertThrows(FallaServicioAuthException.class, () -> auth.crearCuentaSinPassword("func@medisync.uy"));
    }

    @Test
    void regenerarTokenActivacionReinvitaLaCuentaPendienteYDevuelveElCodigoNuevo() {
        supabase.expect(requestTo(AUTH + "/admin/generate_link"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("apikey", "sb_secret_prueba"))
                .andExpect(jsonPath("$.type").value("invite"))
                .andExpect(jsonPath("$.email").value("func@medisync.uy"))
                .andRespond(withSuccess("{\"id\":\"" + AUTH_ID + "\",\"hashed_token\":\"hash-nuevo\"}",
                        MediaType.APPLICATION_JSON));

        assertThat(auth.regenerarTokenActivacion("func@medisync.uy")).isEqualTo("hash-nuevo");
        supabase.verify();
    }

    @Test
    void regenerarTokenActivacionDeCuentaConfirmadaOFallaTraduceElError() {
        supabase.expect(requestTo(AUTH + "/admin/generate_link")).andRespond(withStatus(HttpStatus.UNPROCESSABLE_CONTENT)
                .contentType(MediaType.APPLICATION_JSON).body("{\"error_code\":\"email_exists\"}"));
        supabase.expect(requestTo(AUTH + "/admin/generate_link"))
                .andRespond(withSuccess("{\"id\":\"" + AUTH_ID + "\"}", MediaType.APPLICATION_JSON));
        supabase.expect(requestTo(AUTH + "/admin/generate_link")).andRespond(withServerError());

        assertThrows(CuentaYaRegistradaException.class, () -> auth.regenerarTokenActivacion("func@medisync.uy"));
        assertThrows(FallaServicioAuthException.class, () -> auth.regenerarTokenActivacion("func@medisync.uy"));
        assertThrows(FallaServicioAuthException.class, () -> auth.regenerarTokenActivacion("func@medisync.uy"));

        SupabaseAuthIntegration sinSecretKey = new SupabaseAuthIntegration(RestClient.builder(), BASE_URL, "anon-key", "");
        assertThrows(FallaServicioAuthException.class, () -> sinSecretKey.regenerarTokenActivacion("func@medisync.uy"));
    }

    @Test
    void eliminarCuentaBorraConLaSecretKeyYNoLanzaSiFalla() {
        supabase.expect(requestTo(AUTH + "/admin/users/" + AUTH_ID))
                .andExpect(method(HttpMethod.DELETE))
                .andExpect(header("apikey", "sb_secret_prueba"))
                .andRespond(withServerError());

        assertDoesNotThrow(() -> auth.eliminarCuenta(java.util.UUID.fromString(AUTH_ID)));
        supabase.verify();
    }

    @Test
    void verificarTokenActivacionCanjeaUnInviteYDevuelveSesionYCuenta() {
        supabase.expect(requestTo(AUTH + "/verify"))
                .andExpect(jsonPath("$.type").value("invite"))
                .andExpect(jsonPath("$.token_hash").value("hash-invite"))
                .andRespond(withSuccess(SESION_DE_CODIGO, MediaType.APPLICATION_JSON));
        supabase.expect(requestTo(AUTH + "/verify")).andRespond(withStatus(HttpStatus.FORBIDDEN)
                .contentType(MediaType.APPLICATION_JSON).body("{\"error_code\":\"otp_expired\"}"));

        SupabaseAuthIntegration.SesionDeCodigo sesion = auth.verificarTokenActivacion("hash-invite");

        assertThat(sesion.accessToken()).isEqualTo("jwt-recuperacion");
        assertThat(sesion.authId()).hasToString(AUTH_ID);
        TokenInvalidoException error = assertThrows(TokenInvalidoException.class,
                () -> auth.verificarTokenActivacion("hash-usado"));
        assertThat(error.getMessage()).contains("activación");
    }

    // --- Storage (RF-19) ------------------------------------------------------

    @Test
    void subirArchivoAnuncioMandaLosBytesAlBucketConLaSecretKey() {
        byte[] contenido = {1, 2, 3};
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/anuncios/carpeta/0.png"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("apikey", "sb_secret_prueba"))
                .andExpect(header("x-upsert", "false"))
                .andExpect(content().contentType(MediaType.IMAGE_PNG))
                .andExpect(content().bytes(contenido))
                .andRespond(withSuccess("{\"Key\":\"anuncios/carpeta/0.png\"}", MediaType.APPLICATION_JSON));

        storage.subirArchivoAnuncio("carpeta/0.png", new ByteArrayResource(contenido), MediaType.IMAGE_PNG);

        supabase.verify();
        assertThat(storage.urlPublica("carpeta/0.png"))
                .isEqualTo(BASE_URL + "/storage/v1/object/public/anuncios/carpeta/0.png");
    }

    @Test
    void subirArchivoAnuncioRechazadaOSinConfiguracionLanzaFalla() {
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/anuncios/carpeta/0.png"))
                .andRespond(withStatus(HttpStatus.BAD_REQUEST));
        assertThrows(FallaServicioStorageException.class,
                () -> storage.subirArchivoAnuncio("carpeta/0.png", new ByteArrayResource(new byte[]{1}), MediaType.IMAGE_PNG));

        SupabaseStorageIntegration sinSecretKey = new SupabaseStorageIntegration(RestClient.builder(), BASE_URL, "");
        assertThrows(FallaServicioStorageException.class,
                () -> sinSecretKey.subirArchivoAnuncio("carpeta/0.png", new ByteArrayResource(new byte[]{1}), MediaType.IMAGE_PNG));
    }

    @Test
    void borrarImagenesAnuncioPideBorrarLasRutasYNoLanzaSiFalla() {
        supabase.expect(requestTo(BASE_URL + "/storage/v1/object/anuncios"))
                .andExpect(method(HttpMethod.DELETE))
                .andExpect(header("apikey", "sb_secret_prueba"))
                .andExpect(jsonPath("$.prefixes[0]").value("carpeta/0.png"))
                .andExpect(jsonPath("$.prefixes[1]").value("carpeta/1.jpg"))
                .andRespond(withServerError());

        assertDoesNotThrow(() -> storage.borrarImagenesAnuncio(List.of("carpeta/0.png", "carpeta/1.jpg")));
        supabase.verify();
    }
}
