package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDateTime;

/**
 * Notificacion persistida (Modelo de Dominio Final.drawio.xml · tabla notificacion).
 *
 * <p>Solo el canal de notificaciones in-app persiste aquí: el correo y el push
 * viajan por servicios externos (Resend / FCM) sin registro local, porque son
 * canales entregados por terceros sin sustituto. Las referencias (paciente,
 * reserva, consulta) son FKs en tabla notificacion — mapeo pendiente.</p>
 */
@Entity
@Getter
@Setter
public class Notificacion {

    private Long id;

    private String mensaje;

    private LocalDateTime fechaEnvio;
}
