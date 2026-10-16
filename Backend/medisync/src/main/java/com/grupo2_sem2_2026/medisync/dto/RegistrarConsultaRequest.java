package com.grupo2_sem2_2026.medisync.dto;

/**
 * Datos de la consulta médica a registrar en la historia clínica
 * (RF-16, CU 5.1 — HistoriaClinicaService.registrarConsulta);
 * la consulta se ancla a la reserva indicada (idReserva).
 */
public record RegistrarConsultaRequest(String cedulaPaciente, Long idReserva, String motivoConsulta,
                                        String diagnostico, String tratamientoIndicado,
                                        String instruccionesSeguimiento, String otrosDatos) {
}
