package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Column;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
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
@Table(name = "consulta", schema = "public")
@Getter
@Setter
public class Consulta {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, columnDefinition = "text")
    private String motivo;

    @Column(columnDefinition = "text")
    private String tratamiento;

    @Column(columnDefinition = "text")
    private String diagnostico;

    @Column(name = "instrucciones_seguimiento", columnDefinition = "text")
    private String instruccionesSeguimiento;

    @Column(name = "otros_datos", columnDefinition = "text")
    private String otrosDatos;

    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_reserva", nullable = false, unique = true)
    private ReservaOrden reserva;
}
