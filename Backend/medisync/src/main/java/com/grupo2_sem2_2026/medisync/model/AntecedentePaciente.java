package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;
import org.hibernate.annotations.CreationTimestamp;

import java.time.OffsetDateTime;

/**
 * Una enfermedad o una alergia del paciente (V14 · tabla antecedente_paciente).
 * El médico las agrega o quita al registrar una consulta; el nombre no se repite
 * para el mismo paciente y tipo (sin distinguir mayúsculas).
 */
@Entity
@Table(name = "antecedente_paciente", schema = "public")
@Getter
@Setter
public class AntecedentePaciente {

    /** Largo máximo del nombre (columna varchar(200)). */
    public static final int LARGO_MAXIMO_NOMBRE = 200;

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_paciente", nullable = false)
    private Paciente paciente;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 12)
    private TipoAntecedente tipo;

    @Column(nullable = false, length = LARGO_MAXIMO_NOMBRE)
    private String nombre;

    @CreationTimestamp
    @Column(name = "fecha_registro", nullable = false, updatable = false)
    private OffsetDateTime fechaRegistro;
}
