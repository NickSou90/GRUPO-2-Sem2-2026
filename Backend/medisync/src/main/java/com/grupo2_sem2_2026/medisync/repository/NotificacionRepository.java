package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Notificacion;
import org.springframework.data.jpa.repository.JpaRepository;

/**
 * Acceso a datos de la Notificacion in-app (tabla notificacion): el único
 * canal de notificaciones que se persiste localmente; el correo y el push
 * viajan por servicios externos sin registro.
 */
public interface NotificacionRepository extends JpaRepository<Notificacion, Long> {
}
