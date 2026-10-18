package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Column;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

/**
 * Consultorio físico (Modelo de Dominio Final.drawio.xml · tabla consultorio).
 */
@Entity
@Table(name = "consultorio", schema = "public")
@Getter
@Setter
public class Consultorio {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private int piso;

    @Column(nullable = false)
    private int numero;

    @Column(columnDefinition = "character varying")
    private String ubicacion;
}
