package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Column;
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
 * Notificacion persistida (Modelo de Dominio Final.drawio.xml · tabla notificacion).
 *
 * <p>Solo el canal de notificaciones in-app persiste aquí: el correo y el push
 * viajan por servicios externos (Resend / FCM) sin registro local.</p>
 *
 * <p>V7: el destinatario es {@link #usuario} (cualquier perfil). {@link #paciente}
 * se conserva para las notificaciones de un paciente (recordatorios, consultas,
 * pases) y para las filas anteriores a V7, que no tienen usuario: el destinatario
 * es {@code coalesce(id_usuario, id_paciente)}.</p>
 */
@Entity
@Table(name = "notificacion", schema = "public")
@Getter
@Setter
public class Notificacion {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, columnDefinition = "text")
    private String mensaje;

    @CreationTimestamp
    @Column(name = "fecha_envio", nullable = false)
    private OffsetDateTime fechaEnvio;

    /** Título (el mismo asunto del correo); nulo en filas anteriores a V7. */
    @Column(columnDefinition = "text")
    private String titulo;

    /** Si el usuario ya la vio en la campana de la interfaz. */
    @Column(nullable = false)
    private boolean leida;

    /**
     * V8: el usuario la borró de la bandeja. La fila se conserva porque el
     * recordatorio (RF-35) la usa para no repetirse.
     */
    @Column(nullable = false)
    private boolean oculta;

    /** Destinatario (cualquier perfil). */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_usuario")
    private Usuario usuario;

    /** Solo en las notificaciones de un paciente. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_paciente")
    private Paciente paciente;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_reserva")
    private ReservaOrden reserva;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_consulta")
    private Consulta consulta;
}
