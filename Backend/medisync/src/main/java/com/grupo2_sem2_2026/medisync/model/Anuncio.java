package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDateTime;

/**
 * Anuncio de la cartelera (Modelo de Dominio Final.drawio.xml · tabla anuncio).
 *
 * <p>Es publicado por un Funcionario (Modelo de Datos §3.2).</p>
 *
 * <p><b>⚠ Divergencia documental (TODO de revisión):</b> el dominio modela
 * {@code rutaImagen} como atributo simple, pero el Modelo de Datos lo hace
 * multivaluado (tabla {@code anuncio_imagen}). En el esqueleto se respeta el
 * dominio; al mapear JPA se decidirá la normalización.</p>
 */
@Entity
@Getter
@Setter
public class Anuncio {

    private Long id;

    private String titulo;

    private String texto;

    /** Ruta de imagen — ⚠ multivaluado en Modelo de Datos (ver javadoc de clase). */
    private String rutaImagen;

    private LocalDateTime fechaPublicacion;
}
