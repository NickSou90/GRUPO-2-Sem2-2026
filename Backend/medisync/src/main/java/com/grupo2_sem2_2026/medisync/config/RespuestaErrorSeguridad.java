package com.grupo2_sem2_2026.medisync.config;

import com.grupo2_sem2_2026.medisync.global.CatalogoErrores;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.net.URI;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.MediaType;
import org.springframework.http.ProblemDetail;
import org.springframework.http.converter.json.ProblemDetailJacksonMixin;
import tools.jackson.databind.ObjectMapper;
import tools.jackson.databind.json.JsonMapper;

/**
 * Única vía de serialización de los errores de la cadena de seguridad
 * (RFC 7807): el 401 del {@code AuthenticationEntryPoint} y el 403 del
 * {@code AccessDeniedHandler} de {@link WebSecurityConfig}. Las excepciones de
 * la cadena no pasan por el {@code @RestControllerAdvice}, por eso el
 * {@code ProblemDetail} se escribe acá con la misma forma que el resto de la API.
 */
final class RespuestaErrorSeguridad {

    /**
     * Jackson 3: el mapper es inmutable y thread-safe, por lo que es seguro
     * compartirlo. Aplica el {@code ProblemDetailJacksonMixin} de Spring (la
     * misma serialización que usa Spring MVC).
     */
    private static final ObjectMapper PROBLEM_MAPPER = JsonMapper.builder()
        .addMixIn(ProblemDetail.class, ProblemDetailJacksonMixin.class)
        .build();

    private RespuestaErrorSeguridad() {
    }

    /**
     * @param estado    código HTTP (401/403)
     * @param titulo    título por familia
     * @param tipoError slug del {@code type}: {@code https://medisync.com/errors/<slug>}
     * @param detalle   texto exacto del {@code detail} (mensaje de negocio, RNF-09)
     */
    static void escribir(HttpServletRequest request, HttpServletResponse response,
            int estado, String titulo, String tipoError, String detalle) throws IOException {
        ProblemDetail problema = ProblemDetail.forStatusAndDetail(HttpStatusCode.valueOf(estado), detalle);
        problema.setType(URI.create("https://medisync.com/errors/" + tipoError));
        problema.setTitle(titulo);
        problema.setInstance(URI.create(request.getRequestURI()));
        CatalogoErrores.agregarCodigo(problema, tipoError);
        response.setStatus(estado);
        response.setContentType(MediaType.APPLICATION_PROBLEM_JSON_VALUE);
        PROBLEM_MAPPER.writeValue(response.getOutputStream(), problema);
    }
}
