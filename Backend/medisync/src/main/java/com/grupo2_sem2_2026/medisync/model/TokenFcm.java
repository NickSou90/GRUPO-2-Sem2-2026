package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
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
 * Token de registro de Firebase Cloud Messaging de un dispositivo del paciente
 * (V7 · tabla token_fcm): es lo que permite que el push salga de verdad por FCM
 * (RNF-10) cuando notificarConsultaDisponible (RF-16), notificarRecordatorio
 * (RF-35) o notificarPaseOtorgado (RF-17) disparan el envío post-commit.
 *
 * <p>Relación 1 paciente → N tokens (un teléfono y una tablet, por ejemplo).
 * El token es único y reasignable: si llega registrado a nombre de otro
 * paciente (reinstalación de la app con otra cuenta), el service lo reasigna
 * (upsert) en lugar de fallar. La FK técnica apunta a usuario (raíz de la
 * herencia JOINED); el alcance sigue siendo solo pacientes.</p>
 */
@Entity
@Table(name = "token_fcm", schema = "public")
@Getter
@Setter
public class TokenFcm {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** Token de registro de FCM; único y reasignable (D2 del brief FCM). */
    @Column(nullable = false, unique = true)
    private String token;

    @CreationTimestamp
    @Column(name = "fecha_registro", nullable = false)
    private OffsetDateTime fechaRegistro;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_paciente", nullable = false)
    private Paciente paciente;
}
