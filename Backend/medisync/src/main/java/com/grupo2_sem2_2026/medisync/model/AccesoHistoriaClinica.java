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
import org.hibernate.annotations.CreationTimestamp;

import java.time.OffsetDateTime;

/**
 * Una lectura de la historia clínica de un paciente por alguien que no es el propio
 * paciente, o un intento denegado (V19 · tabla acceso_historia_clinica).
 *
 * <p>Guarda ids sueltos, sin relaciones: el registro se conserva aunque el usuario, el
 * paciente o la consulta se borren después.</p>
 */
@Entity
@Table(name = "acceso_historia_clinica", schema = "public")
@Getter
@Setter
public class AccesoHistoriaClinica {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @CreationTimestamp
    @Column(nullable = false, updatable = false)
    private OffsetDateTime fecha;

    /** Quién leyó (public.usuario.id). */
    @Column(name = "id_usuario", nullable = false, updatable = false)
    private Long usuarioId;

    /** Perfil con el que leyó. */
    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20, updatable = false)
    private Perfil perfil;

    /** Paciente dueño de la historia; nulo solo si se pidió una consulta inexistente. */
    @Column(name = "id_paciente", updatable = false)
    private Long pacienteId;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 15, updatable = false)
    private RecursoHistoriaClinica recurso;

    /** Consulta pedida; solo para {@link RecursoHistoriaClinica#CONSULTA}. */
    @Column(name = "id_consulta", updatable = false)
    private Long consultaId;

    /** {@code false} si el sistema negó el acceso. */
    @Column(nullable = false, updatable = false)
    private boolean permitido;
}
