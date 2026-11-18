package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.DatosFormularioAltaDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroTurnosMedico;
import com.grupo2_sem2_2026.medisync.dto.PreviewSuspensionDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDeTurnoDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.SuspenderTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.TurnoDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.TurnoInexistenteException;
import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.TipoSuspension;
import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.TurnoService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.PageImpl;
import org.springframework.http.MediaType;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(TurnoController.class)
@Import(WebSecurityConfig.class)
class TurnoControllerTest {

    @Autowired
    private MockMvc mockMvc;

    /** Sesión que en producción arma la cadena de seguridad a partir del JWT. */
    private static final SesionDTO SESION =
            new SesionDTO("access-jwt", null, "1", "funcionario@medisync.uy", "Luis Gómez", Perfil.FUNCIONARIO);
    private static final Authentication AUTENTICACION = UsernamePasswordAuthenticationToken.authenticated(
            SESION, null, List.of(new SimpleGrantedAuthority("ROLE_FUNCIONARIO")));
    private static final SesionDTO MEDICO =
            new SesionDTO("access-jwt", null, "17", "marta@medisync.uy", "Marta Suárez", Perfil.MEDICO);
    private static final Authentication AUTENTICACION_MEDICO = UsernamePasswordAuthenticationToken.authenticated(
            MEDICO, null, List.of(new SimpleGrantedAuthority("ROLE_MEDICO")));

    @MockitoBean
    private TurnoService turnoService;

    // dependencias de la cadena real (WebSecurityConfig); los tests autentican con authentication(...)
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;

    @MockitoBean
    private AuthService authService;
    @Test
    void altaResponde201YDelegaEnElServicio() throws Exception {
        when(turnoService.darAltaTurno(any(), any())).thenReturn(turno(51L, EstadoTurno.HABILITADO));

        mockMvc.perform(post("/api/turnos")
                        .with(authentication(AUTENTICACION))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "diaSemana":"LUNES","horaInicio":"09:00:00","horaFin":"12:00:00",
                                  "medicoId":17,"especialidadId":4,"consultorioId":2
                                }
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(51))
                .andExpect(jsonPath("$.estado").value("HABILITADO"))
                .andExpect(jsonPath("$.capacidadMaxima").value(6))
                .andExpect(jsonPath("$.horasDisponibles[1]").value("09:30:00"));

        verify(turnoService).darAltaTurno(any(), any());
    }

    @Test
    void listadoPasaLaFechaAlServicioCuandoViaja() throws Exception {
        LocalDate fecha = LocalDate.of(2026, 11, 2);
        when(turnoService.listarTurnosPorConsultorio(any(), eq(2L), eq(fecha), any()))
                .thenReturn(new PageImpl<>(List.of(turno(51L, EstadoTurno.HABILITADO))));

        mockMvc.perform(get("/api/turnos")
                        .param("consultorioId", "2")
                        .param("fecha", "2026-11-02")
                        .with(authentication(AUTENTICACION)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].horasDisponibles[0]").value("09:00:00"));
    }

    @Test
    void listadoSinFechaDelegaConFechaNula() throws Exception {
        when(turnoService.listarTurnosPorConsultorio(any(), eq(2L), isNull(), any()))
                .thenReturn(new PageImpl<>(List.of(turno(51L, EstadoTurno.HABILITADO))));

        mockMvc.perform(get("/api/turnos")
                        .param("consultorioId", "2")
                        .with(authentication(AUTENTICACION)))
                .andExpect(status().isOk());

        verify(turnoService).listarTurnosPorConsultorio(any(), eq(2L), isNull(), any());
    }

    @Test
    void listadoGeneralDelegaConElEstado() throws Exception {
        when(turnoService.listarTodosLosTurnos(any(), eq(EstadoTurno.SUSPENDIDO_TEMPORAL), isNull(), any()))
                .thenReturn(new PageImpl<>(List.of(turno(51L, EstadoTurno.SUSPENDIDO_TEMPORAL))));

        mockMvc.perform(get("/api/turnos/todos")
                        .param("estado", "SUSPENDIDO_TEMPORAL")
                        .with(authentication(AUTENTICACION)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].estado").value("SUSPENDIDO_TEMPORAL"));

        verify(turnoService).listarTodosLosTurnos(any(), eq(EstadoTurno.SUSPENDIDO_TEMPORAL), isNull(), any());
    }

    @Test
    void listadoGeneralConEstadoInvalidoResponde400() throws Exception {
        mockMvc.perform(get("/api/turnos/todos")
                        .param("estado", "CUALQUIERA")
                        .with(authentication(AUTENTICACION)))
                .andExpect(status().isBadRequest());
    }

    @Test
    void habilitadosDevuelveLaPaginaDelServicio() throws Exception {
        when(turnoService.listarTurnosHabilitados(any(), any()))
                .thenReturn(new PageImpl<>(List.of(turno(51L, EstadoTurno.HABILITADO))));

        mockMvc.perform(get("/api/turnos/habilitados")
                        .param("pagina", "0").param("tamano", "100").param("orden", "id,asc")
                        .with(authentication(AUTENTICACION_MEDICO)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].id").value(51))
                .andExpect(jsonPath("$.contenido[0].estado").value("HABILITADO"));
    }

    @Test
    void agendaRecibeLosIdsEnCsvYLaVentana() throws Exception {
        when(turnoService.agendaDeLote(any(), eq(List.of(51L, 52L)),
                eq(LocalDate.of(2026, 11, 9)), eq(LocalDate.of(2026, 11, 16))))
                .thenReturn(List.of(new com.grupo2_sem2_2026.medisync.dto.AgendaTurnoDTO(51L, List.of(
                        new com.grupo2_sem2_2026.medisync.dto.DiaAgendaDTO(
                                LocalDate.of(2026, 11, 9), List.of(LocalTime.of(9, 0))),
                        new com.grupo2_sem2_2026.medisync.dto.DiaAgendaDTO(
                                LocalDate.of(2026, 11, 16), List.of())))));

        mockMvc.perform(get("/api/turnos/agenda")
                        .param("turnoIds", "51,52")
                        .param("desde", "2026-11-09")
                        .param("hasta", "2026-11-16")
                        .with(authentication(AUTENTICACION_MEDICO)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].turnoId").value(51))
                .andExpect(jsonPath("$[0].dias[0].fecha").value("2026-11-09"))
                .andExpect(jsonPath("$[0].dias[0].horasDisponibles[0]").value("09:00:00"))
                .andExpect(jsonPath("$[0].dias[1].horasDisponibles").isEmpty());
    }

    @Test
    void agendaConIdMalformadoResponde400() throws Exception {
        mockMvc.perform(get("/api/turnos/agenda")
                        .param("turnoIds", "51,abc")
                        .with(authentication(AUTENTICACION)))
                .andExpect(status().isBadRequest());
    }

    @Test
    void agendaConDatosInvalidosDelServicioResponde400() throws Exception {
        when(turnoService.agendaDeLote(any(), any(), any(), any()))
                .thenThrow(new com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException("Indique al menos un turno."));

        mockMvc.perform(get("/api/turnos/agenda").with(authentication(AUTENTICACION)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("Indique al menos un turno."));
    }

    @Test
    void listadoConFechaMalformadaResponde400() throws Exception {
        mockMvc.perform(get("/api/turnos")
                        .param("consultorioId", "2")
                        .param("fecha", "02/11/2026")
                        .with(authentication(AUTENTICACION)))
                .andExpect(status().isBadRequest());
    }

    @Test
    void turnosDelMedicoDevuelvenLaCantidadDeReservasYPasanElFiltro() throws Exception {
        LocalDate fecha = LocalDate.of(2026, 11, 2);
        TurnoDTO base = turno(51L, EstadoTurno.HABILITADO);
        when(turnoService.listarTurnosDelMedico(eq(MEDICO), eq(new FiltroTurnosMedico(2, 5)), eq(fecha), any()))
                .thenReturn(new PageImpl<>(List.of(new TurnoDTO(
                        base.id(), base.diaSemana(), base.horaInicio(), base.horaFin(), base.medicoId(),
                        base.especialidadId(), base.consultorioId(), base.capacidadMaxima(), base.estado(),
                        base.horasDisponibles(), 3L))));

        mockMvc.perform(get("/api/turnos/mios")
                        .param("minimoReservas", "2")
                        .param("maximoReservas", "5")
                        .param("fecha", "2026-11-02")
                        .with(authentication(AUTENTICACION_MEDICO)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].id").value(51))
                .andExpect(jsonPath("$.contenido[0].cantidadReservas").value(3));
    }

    @Test
    void laCantidadDeReservasNoViajaFueraDelListadoDelMedico() throws Exception {
        when(turnoService.listarTurnosPorConsultorio(any(), eq(2L), any(), any()))
                .thenReturn(new PageImpl<>(List.of(turno(51L, EstadoTurno.HABILITADO))));

        mockMvc.perform(get("/api/turnos").param("consultorioId", "2")
                        .with(authentication(AUTENTICACION)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].cantidadReservas").doesNotExist());
    }

    @Test
    void turnosDelMedicoSonSoloParaElPerfilMedico() throws Exception {
        mockMvc.perform(get("/api/turnos/mios").with(authentication(AUTENTICACION)))
                .andExpect(status().isForbidden());
    }

    @Test
    void pacientesDelTurnoAceptaLaFechaIsoYDevuelveElListado() throws Exception {
        LocalDate fecha = LocalDate.of(2026, 11, 2);
        when(turnoService.listarPacientesDelTurno(MEDICO, 51L, fecha)).thenReturn(List.of(new ReservaDeTurnoDTO(
                73L, 2, "Ana Pérez", "45678901", EstadoReserva.EMITIDO, 42L, LocalTime.of(9, 30))));

        mockMvc.perform(get("/api/turnos/51/pacientes")
                        .param("fecha", "2026-11-02")
                        .with(authentication(AUTENTICACION_MEDICO)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].reservaId").value(73))
                .andExpect(jsonPath("$[0].numeroEnTurno").value(2))
                .andExpect(jsonPath("$[0].nombrePaciente").value("Ana Pérez"))
                .andExpect(jsonPath("$[0].estado").value("EMITIDO"))
                .andExpect(jsonPath("$[0].pacienteId").value(42))
                .andExpect(jsonPath("$[0].hora").value("09:30:00"));
    }

    @Test
    void pacientesDelTurnoSinFechaOConFechaMalformadaResponde400() throws Exception {
        mockMvc.perform(get("/api/turnos/51/pacientes")
                        .with(authentication(AUTENTICACION_MEDICO)))
                .andExpect(status().isBadRequest());
        mockMvc.perform(get("/api/turnos/51/pacientes")
                        .param("fecha", "02/11/2026")
                        .with(authentication(AUTENTICACION_MEDICO)))
                .andExpect(status().isBadRequest());
    }

    @Test
    void pacientesDelTurnoAjenoResponde403() throws Exception {
        when(turnoService.listarPacientesDelTurno(any(), eq(51L), any()))
                .thenThrow(new AccesoNoAutorizadoException("Solo el médico asignado al turno puede consultar sus pacientes."));

        mockMvc.perform(get("/api/turnos/51/pacientes")
                        .param("fecha", "2026-11-02")
                        .with(authentication(AUTENTICACION_MEDICO)))
                .andExpect(status().isForbidden());
    }

    @Test
    void previewRespondeConLaFechaYElTipo() throws Exception {
        LocalDate fecha = LocalDate.of(2026, 10, 26);
        when(turnoService.previsualizarSuspension(SESION, 51L, TipoSuspension.TEMPORAL))
                .thenReturn(new PreviewSuspensionDTO(turno(51L, EstadoTurno.HABILITADO),
                        TipoSuspension.TEMPORAL, fecha, List.of(), "huella-prueba"));

        mockMvc.perform(post("/api/turnos/51/suspension/previsualizar")
                        .with(authentication(AUTENTICACION))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("\"TEMPORAL\""))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tipo").value("TEMPORAL"))
                .andExpect(jsonPath("$.fechaEntradaEnVigor").value("2026-10-26"))
                .andExpect(jsonPath("$.huellaReservasConfirmadas").value("huella-prueba"));

        verify(turnoService).previsualizarSuspension(SESION, 51L, TipoSuspension.TEMPORAL);
    }

    @Test
    void confirmacionDelegaLaFechaAceptada() throws Exception {
        when(turnoService.suspenderTurno(any(), any()))
                .thenReturn(turno(51L, EstadoTurno.SUSPENDIDO_TEMPORAL));

        mockMvc.perform(post("/api/turnos/51/suspension/confirmar")
                        .with(authentication(AUTENTICACION))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"turnoId":51,"tipo":"TEMPORAL","fechaEnVigorConfirmada":"2026-10-26",
                                 "huellaReservasConfirmadas":"huella-prueba"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.estado").value("SUSPENDIDO_TEMPORAL"));

        verify(turnoService).suspenderTurno(any(), any(SuspenderTurnoRequest.class));
    }

    @Test
    void formularioAltaTieneEndpointPropio() throws Exception {
        when(turnoService.obtenerDatosFormularioAlta(SESION))
                .thenReturn(new DatosFormularioAltaDTO(List.of(), List.of(), List.of()));

        mockMvc.perform(get("/api/turnos/formulario-alta")
                        .with(authentication(AUTENTICACION)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.especialidades").isArray())
                .andExpect(jsonPath("$.consultorios").isArray())
                .andExpect(jsonPath("$.medicos").isArray());

        verify(turnoService).obtenerDatosFormularioAlta(SESION);
    }

    @Test
    void turnoInexistenteResponde404() throws Exception {
        when(turnoService.previsualizarSuspension(SESION, 999L, TipoSuspension.TEMPORAL))
                .thenThrow(new TurnoInexistenteException("El turno solicitado no existe."));

        mockMvc.perform(post("/api/turnos/999/suspension/previsualizar")
                        .with(authentication(AUTENTICACION))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("\"TEMPORAL\""))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.detail").value("El turno solicitado no existe."));
    }

    private TurnoDTO turno(Long id, EstadoTurno estado) {
        return new TurnoDTO(
                id, DiaSemana.LUNES, LocalTime.of(9, 0), LocalTime.NOON,
                17L, 4L, 2L, 6, estado,
                List.of(LocalTime.of(9, 0), LocalTime.of(9, 30), LocalTime.of(10, 0),
                        LocalTime.of(10, 30), LocalTime.of(11, 0), LocalTime.of(11, 30))
        );
    }
}
