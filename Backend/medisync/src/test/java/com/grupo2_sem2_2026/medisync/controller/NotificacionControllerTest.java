package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.NotificacionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.NotificacionInexistenteException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.NotificacionService;
import com.grupo2_sem2_2026.medisync.service.TokenFcmService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.MediaType;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.OffsetDateTime;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Contrato HTTP de notificaciones: GET /api/notificaciones (RF-35) y los
 * endpoints FCM del dispositivo POST/DELETE /api/notificaciones/dispositivos
 * (RNF-10 · canal push), solo perfil PACIENTE. El paciente sale de la sesión,
 * nunca del body.
 */
/** Notificaciones de la interfaz (campana): listado, no leídas y marcar leídas. */
@WebMvcTest(NotificacionController.class)
@Import(WebSecurityConfig.class)
class NotificacionControllerTest {

    private static final SesionDTO PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    private static final SesionDTO MEDICO =
            new SesionDTO("jwt", null, "9", "marta@medisync.uy", "Marta Suárez", Perfil.MEDICO);
    private static final String BODY_FCM = """
            {"token":"dKj8x2Aa-token-del-dispositivo"}""";

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private NotificacionService notificacionService;
    @MockitoBean
    private TokenFcmService tokenFcmService;
    // dependencias de la cadena real de seguridad
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    // ---------------------------------------------------------------
    // RF-35 — listado de notificaciones in-app
    // ---------------------------------------------------------------

    @Test
    void devuelveLasNotificacionesDelPacienteConElFormatoDelProyecto() throws Exception {
        when(notificacionService.listarNotificaciones(eq(PACIENTE), any())).thenReturn(new PageImpl<>(
                List.of(new NotificacionDTO(3L, "Recordatorio de consulta", "Le recordamos su consulta",
                        OffsetDateTime.parse("2026-11-02T10:00:00-03:00"), false)),
                PageRequest.of(0, 20), 1));

        mockMvc.perform(get("/api/notificaciones").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].id").value(3))
                .andExpect(jsonPath("$.contenido[0].titulo").value("Recordatorio de consulta"))
                .andExpect(jsonPath("$.contenido[0].mensaje").value("Le recordamos su consulta"))
                .andExpect(jsonPath("$.contenido[0].leida").value(false))
                .andExpect(jsonPath("$.totalElementos").value(1));
    }

    @Test
    void cualquierPerfilVeSusNotificaciones() throws Exception {
        when(notificacionService.listarNotificaciones(eq(MEDICO), any()))
                .thenReturn(new PageImpl<>(List.of(), PageRequest.of(0, 20), 0));

        mockMvc.perform(get("/api/notificaciones").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalElementos").value(0));
    }

    @Test
    void devuelveLaCantidadDeNoLeidas() throws Exception {
        when(notificacionService.contarNoLeidas(MEDICO)).thenReturn(2L);

        mockMvc.perform(get("/api/notificaciones/no-leidas").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.cantidad").value(2));
    }

    @Test
    void marcarLeidasResponde204() throws Exception {
        mockMvc.perform(post("/api/notificaciones/leidas").with(csrf())
                        .with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isNoContent());

        verify(notificacionService).marcarLeidas(MEDICO);
    }

    @Test
    void borrarUnaResponde204() throws Exception {
        mockMvc.perform(delete("/api/notificaciones/5").with(csrf())
                        .with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isNoContent());

        verify(notificacionService).ocultar(MEDICO, 5L);
    }

    @Test
    void borrarUnaInexistenteOAjenaResponde404() throws Exception {
        doThrow(new NotificacionInexistenteException("La notificación no existe."))
                .when(notificacionService).ocultar(MEDICO, 99L);

        mockMvc.perform(delete("/api/notificaciones/99").with(csrf())
                        .with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isNotFound());
    }

    @Test
    void borrarTodasResponde204() throws Exception {
        mockMvc.perform(delete("/api/notificaciones").with(csrf())
                        .with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isNoContent());

        verify(notificacionService).ocultarTodas(PACIENTE);
    }

    @Test
    void paginacionInvalidaResponde400() throws Exception {
        mockMvc.perform(get("/api/notificaciones").param("tamano", "0")
                        .with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isBadRequest());

        verifyNoInteractions(notificacionService);
    }

    @Test
    void sinTokenResponde401() throws Exception {
        mockMvc.perform(get("/api/notificaciones")).andExpect(status().isUnauthorized());
        mockMvc.perform(get("/api/notificaciones/no-leidas")).andExpect(status().isUnauthorized());
        mockMvc.perform(post("/api/notificaciones/leidas").with(csrf())).andExpect(status().isUnauthorized());
        mockMvc.perform(delete("/api/notificaciones/5").with(csrf())).andExpect(status().isUnauthorized());
        mockMvc.perform(delete("/api/notificaciones").with(csrf())).andExpect(status().isUnauthorized());

        verifyNoInteractions(notificacionService);
    }

    // ---------------------------------------------------------------
    // RNF-10 · canal push (FCM) — registro/baja del token del dispositivo
    // ---------------------------------------------------------------

    @Test
    void postFcmConPerfilPacienteRegistraElTokenYResponde204() throws Exception {
        mockMvc.perform(post("/api/notificaciones/dispositivos").with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON).content(BODY_FCM))
                .andExpect(status().isNoContent());

        verify(tokenFcmService).registrar(eq(PACIENTE), eq("dKj8x2Aa-token-del-dispositivo"));
    }

    @Test
    void postFcmRepetidoSigueSiendo204YElServiceDecideLaIdempotencia() throws Exception {
        mockMvc.perform(post("/api/notificaciones/dispositivos").with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON).content(BODY_FCM))
                .andExpect(status().isNoContent());
        mockMvc.perform(post("/api/notificaciones/dispositivos").with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON).content(BODY_FCM))
                .andExpect(status().isNoContent());

        verify(tokenFcmService, times(2)).registrar(any(), any());
    }

    @Test
    void postFcmConTokenVacíoResponde400ProblemDetail() throws Exception {
        mockMvc.perform(post("/api/notificaciones/dispositivos").with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"token\":\"  \"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.title").value("Solicitud inválida"))
                .andExpect(jsonPath("$.detail").value("El campo 'token': El token del dispositivo es obligatorio."))
                .andExpect(jsonPath("$.campo").value("token"));

        verifyNoInteractions(tokenFcmService);
    }

    @Test
    void unaCarreraDeConcurrenciaSeReintentaUnaVezYSigueRespondiendo204() throws Exception {
        // dos registros concurrentes del mismo token nuevo: el segundo insert choca con el
        // unique de V7; el controller reintenta una vez y el alta cae en no-op o reasignación
        doThrow(new DataIntegrityViolationException("duplicate key value violates unique constraint"))
                .doNothing()
                .when(tokenFcmService).registrar(any(), any());

        mockMvc.perform(post("/api/notificaciones/dispositivos").with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON).content(BODY_FCM))
                .andExpect(status().isNoContent());

        verify(tokenFcmService, times(2)).registrar(eq(PACIENTE), eq("dKj8x2Aa-token-del-dispositivo"));
    }

    @Test
    void deleteFcmResponde204AunqueElServiceNoBorreNada() throws Exception {
        // la baja es best-effort: token inexistente o ajeno termina sin error y siempre 204
        mockMvc.perform(delete("/api/notificaciones/dispositivos").with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON).content(BODY_FCM))
                .andExpect(status().isNoContent());

        verify(tokenFcmService).eliminar(eq(PACIENTE), eq("dKj8x2Aa-token-del-dispositivo"));
    }

    @Test
    void deleteFcmConTokenVacíoTambiénResponde400ProblemDetail() throws Exception {
        mockMvc.perform(delete("/api/notificaciones/dispositivos").with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"token\":\"  \"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.title").value("Solicitud inválida"))
                .andExpect(jsonPath("$.detail").value("El campo 'token': El token del dispositivo es obligatorio."));

        verifyNoInteractions(tokenFcmService);
    }

    @Test
    void fcmSinTokenResponde401YOtroPerfilResponde403() throws Exception {
        mockMvc.perform(post("/api/notificaciones/dispositivos")
                        .contentType(MediaType.APPLICATION_JSON).content(BODY_FCM))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(post("/api/notificaciones/dispositivos").with(authentication(sesion(MEDICO, "MEDICO")))
                        .contentType(MediaType.APPLICATION_JSON).content(BODY_FCM))
                .andExpect(status().isForbidden());
        mockMvc.perform(delete("/api/notificaciones/dispositivos").with(authentication(sesion(MEDICO, "MEDICO")))
                        .contentType(MediaType.APPLICATION_JSON).content(BODY_FCM))
                .andExpect(status().isForbidden());

        verifyNoInteractions(tokenFcmService);
    }

    private static Authentication sesion(SesionDTO sesion, String rol) {
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + rol)));
    }
}
