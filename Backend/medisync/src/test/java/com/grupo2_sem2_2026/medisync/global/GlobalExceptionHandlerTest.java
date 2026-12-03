package com.grupo2_sem2_2026.medisync.global;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

/**
 * Tests del manejo transversal de errores (día 0) — sin BD y en segundos
 * (patrón POC §4.9.4: @WebMvcTest + MockMvc). Los endpoints de test viven en
 * {@link HandlerTestController} (solo src/test).
 *
 * <p>{@code addFilters = false}: la cadena de seguridad de la Parte 1 no está
 * importada acá — el objeto de estos tests es el advice, no la seguridad
 * (que tiene sus propios tests en {@code config/SecurityConfigTest}).</p>
 */
@WebMvcTest(controllers = HandlerTestController.class)
@AutoConfigureMockMvc(addFilters = false)
@Import(GlobalExceptionHandler.class)
class GlobalExceptionHandlerTest {

    private static final String PREFIJO_TYPE = "https://medisync.com/errors/";

    @Autowired
    private MockMvc mockMvc;

    @Test
    void reservaInexistenteDa404ConDetailOriginalTypePorClaseEInstanceDelRequest() throws Exception {
        mockMvc.perform(get("/api/test/reserva-inexistente"))
            .andExpect(status().isNotFound())
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.type").value(PREFIJO_TYPE + "reserva-inexistente"))
            .andExpect(jsonPath("$.title").value("Recurso no encontrado"))
            .andExpect(jsonPath("$.detail").value("La reserva no existe"))
            .andExpect(jsonPath("$.instance").value("/api/test/reserva-inexistente"));
    }

    @Test
    void capacidadAgotadaDa409() throws Exception {
        mockMvc.perform(get("/api/test/capacidad-turno-agotada"))
            .andExpect(status().isConflict())
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.type").value(PREFIJO_TYPE + "capacidad-turno-agotada"))
            .andExpect(jsonPath("$.title").value("Conflicto de negocio"))
            .andExpect(jsonPath("$.detail").value("El turno elegido no tiene cupos disponibles"));
    }

    @Test
    void datosInvalidosDa400() throws Exception {
        mockMvc.perform(get("/api/test/datos-invalidos"))
            .andExpect(status().isBadRequest())
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.type").value(PREFIJO_TYPE + "datos-invalidos"))
            .andExpect(jsonPath("$.title").value("Solicitud inválida"))
            .andExpect(jsonPath("$.detail").value("El email no tiene un formato válido."))
            .andExpect(jsonPath("$.codigo").value("DATOS_INVALIDOS"));
    }

    @Test
    void validacionFallidaDa400ConElDetalleDelCampo() throws Exception {
        mockMvc.perform(post("/api/test/validacion")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"email\": \"\"}"))
            .andExpect(status().isBadRequest())
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.detail").value("El campo 'email': no debe estar vacío"))
            .andExpect(jsonPath("$.campo").value("email"))
            .andExpect(jsonPath("$.errores[0]").value("email: no debe estar vacío"))
            .andExpect(jsonPath("$.codigo").value("CAMPO_INVALIDO"))
            .andExpect(jsonPath("$.parametros.campo").value("email"));
    }

    @Test
    void bodyMalformadoDa400ConTextoFijo() throws Exception {
        mockMvc.perform(post("/api/test/validacion")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"email\": "))
            .andExpect(status().isBadRequest())
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.detail").value("El cuerpo de la solicitud no es un JSON válido."))
            .andExpect(jsonPath("$.codigo").value("JSON_INVALIDO"));
    }

    @Test
    void errorNoMapeadoDa500SinMensajeInternoNiStack() throws Exception {
        mockMvc.perform(get("/api/test/error-interno"))
            .andExpect(status().isInternalServerError())
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.type").value(PREFIJO_TYPE + "error-interno"))
            .andExpect(jsonPath("$.title").value("Error interno"))
            .andExpect(jsonPath("$.detail").value("Error interno del servidor."));
    }

    @Test
    void accesoNoAutorizadoDa401ConDetailOriginal() throws Exception {
        mockMvc.perform(get("/api/test/acceso-no-autorizado"))
            .andExpect(status().isUnauthorized())
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.type").value(PREFIJO_TYPE + "acceso-no-autorizado"))
            .andExpect(jsonPath("$.title").value("No autorizado"))
            .andExpect(jsonPath("$.detail").value("Solo el médico que atendió la consulta puede verla."));
    }

    @Test
    void fallaServicioAuthDa502() throws Exception {
        mockMvc.perform(get("/api/test/falla-servicio-auth"))
            .andExpect(status().is(502))
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.type").value(PREFIJO_TYPE + "falla-servicio-auth"))
            .andExpect(jsonPath("$.title").value("Error en servicio externo"));
    }

    @Test
    void accesoDenegadoDa403ElCatchAllNoSeLoTraga() throws Exception {
        mockMvc.perform(get("/api/test/acceso-denegado"))
            .andExpect(status().isForbidden())
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.type").value(PREFIJO_TYPE + "acceso-prohibido"))
            .andExpect(jsonPath("$.title").value("Acceso prohibido"))
            .andExpect(jsonPath("$.detail").value("Se requiere el rol ADMINISTRADOR"));
    }

    @Test
    void rutaInexistenteDa404No500() throws Exception {
        mockMvc.perform(get("/api/test/ruta-que-no-existe"))
            .andExpect(status().isNotFound())
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.type").value(PREFIJO_TYPE + "no-resource-found"))
            .andExpect(jsonPath("$.title").value("Recurso no encontrado"));
    }

    @Test
    void verboNoPermitidoDa405No500() throws Exception {
        // /api/test/validacion solo acepta POST
        mockMvc.perform(get("/api/test/validacion"))
            .andExpect(status().isMethodNotAllowed())
            .andExpect(header().string("Allow", "POST"))
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.type").value(PREFIJO_TYPE + "http-request-method-not-supported"))
            .andExpect(jsonPath("$.title").value("Método no permitido"));
    }
}
