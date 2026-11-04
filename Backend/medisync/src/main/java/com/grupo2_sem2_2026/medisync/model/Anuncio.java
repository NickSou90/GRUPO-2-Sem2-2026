package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import jakarta.persistence.CollectionTable;
import jakarta.persistence.Column;
import jakarta.persistence.ElementCollection;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;
import org.hibernate.annotations.BatchSize;
import org.hibernate.annotations.CreationTimestamp;

import java.time.OffsetDateTime;
import java.util.HashSet;
import java.util.Set;

/**
 * Anuncio de la cartelera (Modelo de Dominio Final.drawio.xml · tabla anuncio).
 *
 * <p>Es publicado por un Funcionario (Modelo de Datos §3.2).</p>
 *
 */
@Entity
@Table(name = "anuncio", schema = "public")
@Getter
@Setter
public class Anuncio {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, columnDefinition = "character varying")
    private String titulo;

    @Column(columnDefinition = "text")
    private String texto;

    /** Rutas dentro del bucket de Storage; en el listado se cargan de a una página por consulta. */
    @ElementCollection
    @BatchSize(size = 100)
    @CollectionTable(
            name = "anuncio_imagen",
            schema = "public",
            joinColumns = @JoinColumn(name = "id_anuncio")
    )
    @Column(name = "ruta_imagen", nullable = false, columnDefinition = "character varying")
    private Set<String> rutasImagen = new HashSet<>();

    @CreationTimestamp
    @Column(name = "fecha_publicacion", nullable = false)
    private OffsetDateTime fechaPublicacion;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_funcionario", nullable = false)
    private Funcionario funcionario;
}
