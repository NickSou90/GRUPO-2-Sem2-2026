package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.time.OffsetDateTime;

/**
 * Código de verificación en dos pasos enviado por correo (V13 · tabla
 * codigo_dos_pasos). Solo se guarda el hash del código; la validación (vencimiento,
 * intentos, uso único) la hace DosPasosService.
 */
@Entity
@Table(name = "codigo_dos_pasos", schema = "public")
@Getter
@Setter
public class CodigoDosPasos {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "id_usuario", nullable = false)
    private Long usuarioId;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 10)
    private PropositoCodigo proposito;

    /** SHA-256 en hexadecimal del id del usuario y el código; nunca el código en claro. */
    @Column(name = "codigo_hash", nullable = false, length = 64)
    private String codigoHash;

    @Column(name = "vence_en", nullable = false)
    private OffsetDateTime venceEn;

    @Column(nullable = false)
    private int intentos;

    @Column(nullable = false)
    private boolean usado;

    @Column(name = "creado_en", nullable = false)
    private OffsetDateTime creadoEn;
}
