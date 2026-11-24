package com.grupo2_sem2_2026.medisync.dto;

import java.util.List;

/**
 * Datos de la consulta médica a registrar en la historia clínica
 * (RF-16, CU 5.1 — HistoriaClinicaService.registrarConsulta);
 * la consulta se ancla a la reserva indicada (idReserva).
 *
 * @param pases        pases que se otorgan junto con la consulta (opcional; {@code null} = ninguno)
 * @param enfermedades enfermedades del paciente a agregar o quitar (opcional; {@code null} = sin cambios)
 * @param alergias     alergias del paciente a agregar o quitar (opcional; {@code null} = sin cambios)
 */
public record RegistrarConsultaRequest(String cedulaPaciente, Long idReserva, String motivoConsulta,
                                        String diagnostico, String tratamientoIndicado,
                                        String instruccionesSeguimiento, String otrosDatos,
                                        List<PaseSolicitadoRequest> pases,
                                        CambiosAntecedentesRequest enfermedades,
                                        CambiosAntecedentesRequest alergias) {

    /** Consulta con pases, sin cambios en enfermedades ni alergias. */
    public RegistrarConsultaRequest(String cedulaPaciente, Long idReserva, String motivoConsulta,
                                    String diagnostico, String tratamientoIndicado,
                                    String instruccionesSeguimiento, String otrosDatos,
                                    List<PaseSolicitadoRequest> pases) {
        this(cedulaPaciente, idReserva, motivoConsulta, diagnostico, tratamientoIndicado,
                instruccionesSeguimiento, otrosDatos, pases, null, null);
    }

    /** Consulta sin pases. */
    public RegistrarConsultaRequest(String cedulaPaciente, Long idReserva, String motivoConsulta,
                                    String diagnostico, String tratamientoIndicado,
                                    String instruccionesSeguimiento, String otrosDatos) {
        this(cedulaPaciente, idReserva, motivoConsulta, diagnostico, tratamientoIndicado,
                instruccionesSeguimiento, otrosDatos, null);
    }
}
