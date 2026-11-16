package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.ContactoRequest;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.DemasiadosMensajesException;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.ContactoService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** POST /api/contacto — formulario público «Contacto». */
@WebMvcTest(ContactoController.class)
@Import(WebSecurityConfig.class)
class ContactoControllerTest {

    private static final String CUERPO = "{\"nombre\":\"Ana\",\"email\":\"ana@mail.uy\",\"mensaje\":\"Hola\"}";

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private ContactoService contactoService;
    @MockitoBean
    private AuthService authService;
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;

    @Test
    void esPublicoYResponde204AunqueVengaUnTokenVencido() throws Exception {
        mockMvc.perform(post("/api/contacto")
                        .contentType(MediaType.APPLICATION_JSON)
                        .header("Authorization", "Bearer vencido")
                        .content(CUERPO))
                .andExpect(status().isNoContent());

        verify(contactoService).enviarMensaje(new ContactoRequest("Ana", "ana@mail.uy", "Hola"));
    }

    @Test
    void datosInvalidosResponde400ConElMensaje() throws Exception {
        doThrow(new DatosInvalidosException("Ingrese un correo electrónico válido."))
                .when(contactoService).enviarMensaje(any());

        mockMvc.perform(post("/api/contacto").contentType(MediaType.APPLICATION_JSON).content(CUERPO))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("Ingrese un correo electrónico válido."));
    }

    @Test
    void superarElLimiteResponde429() throws Exception {
        doThrow(new DemasiadosMensajesException("Se enviaron demasiados mensajes. Inténtelo de nuevo más tarde."))
                .when(contactoService).enviarMensaje(any());

        mockMvc.perform(post("/api/contacto").contentType(MediaType.APPLICATION_JSON).content(CUERPO))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.detail").value("Se enviaron demasiados mensajes. Inténtelo de nuevo más tarde."));
    }
}
