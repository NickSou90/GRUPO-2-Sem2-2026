package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import lombok.Getter;
import lombok.Setter;

/**
 * Consulta médica registrada (Modelo de Dominio Final.drawio.xml · tabla consulta).
 *
 * <p><b>Historia clínica derivada:</b> la historia clínica de un paciente NO se
 * persiste como entidad ni tabla — es el conjunto de consultas originadas por
 * sus reservas (Documento de Modelo de Datos §2.2/2.3.8). HistoriaClinicaService
 * la consulta vía ConsultaRepository.</p>
 *
 * <p>Se vincula a una reserva en tabla consulta (id_reserva) — mapeo pendiente.</p>
 */
@Entity
@Getter
@Setter
public class Consulta {

    private Long id;

    private String motivo;

    private String tratamiento;

    private String diagnostico;

    private String instruccionesSeguimiento;
}
