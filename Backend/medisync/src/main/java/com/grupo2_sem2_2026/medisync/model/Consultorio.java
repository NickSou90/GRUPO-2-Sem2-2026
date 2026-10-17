package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import lombok.Getter;
import lombok.Setter;

/**
 * Consultorio físico (Modelo de Dominio Final.drawio.xml · tabla consultorio).
 */
@Entity
@Getter
@Setter
public class Consultorio {

    private Long id;

    private int piso;

    private int numero;
}
