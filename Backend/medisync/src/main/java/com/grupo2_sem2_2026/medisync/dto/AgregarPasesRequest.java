package com.grupo2_sem2_2026.medisync.dto;

import java.util.List;

/** Pases que el médico agrega a una consulta ya registrada (POST /api/consultas/{id}/pases). */
public record AgregarPasesRequest(List<PaseSolicitadoRequest> pases) {
}
