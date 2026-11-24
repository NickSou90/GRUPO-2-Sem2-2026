package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Notificacion;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

/**
 * Acceso a datos de la Notificacion in-app (tabla notificacion): el único
 * canal de notificaciones que se persiste localmente; el correo y el push
 * viajan por servicios externos sin registro.
 *
 * <p>El destinatario es {@code coalesce(id_usuario, id_paciente)}: las filas
 * anteriores a V7 (y las que cree código anterior) solo traen id_paciente.
 * La bandeja solo muestra las que el usuario no borró ({@code not oculta}, V8).</p>
 */
public interface NotificacionRepository extends JpaRepository<Notificacion, Long> {

    /**
     * RF-35: una reserva con notificación ya tiene su recordatorio (restricción 26).
     * Cuenta también las borradas de la bandeja: el recordatorio no se repite.
     */
    boolean existsByReservaId(Long reservaId);

    /**
     * Aviso de pase por vencer ya enviado: misma consulta de origen del pase, mismo
     * título y mismo mensaje (el mensaje incluye la fecha de vencimiento, así que un
     * pase renovado vuelve a avisarse con su nueva fecha).
     */
    boolean existsByConsultaIdAndTituloAndMensaje(Long consultaId, String titulo, String mensaje);

    /** Notificaciones visibles del usuario (cualquier perfil), primero las más recientes. */
    @Query(value = """
            select * from public.notificacion
            where coalesce(id_usuario, id_paciente) = :usuarioId and not oculta
            order by fecha_envio desc, id desc
            """,
            countQuery = """
            select count(*) from public.notificacion
            where coalesce(id_usuario, id_paciente) = :usuarioId and not oculta
            """,
            nativeQuery = true)
    Page<Notificacion> listarDelUsuario(@Param("usuarioId") Long usuarioId, Pageable pageable);

    /** Cantidad de notificaciones visibles del usuario que todavía no vio. */
    @Query(value = """
            select count(*) from public.notificacion
            where coalesce(id_usuario, id_paciente) = :usuarioId and not leida and not oculta
            """,
            nativeQuery = true)
    long contarNoLeidas(@Param("usuarioId") Long usuarioId);

    /** Marca como leídas todas las notificaciones visibles del usuario; devuelve cuántas cambió. */
    @Modifying
    @Query(value = """
            update public.notificacion set leida = true
            where coalesce(id_usuario, id_paciente) = :usuarioId and not leida and not oculta
            """,
            nativeQuery = true)
    int marcarLeidas(@Param("usuarioId") Long usuarioId);

    /**
     * Borra de la bandeja una notificación visible del usuario (queda leída y oculta);
     * devuelve 0 si no existe, es ajena o ya estaba borrada.
     */
    @Modifying
    @Query(value = """
            update public.notificacion set oculta = true, leida = true
            where id = :id and coalesce(id_usuario, id_paciente) = :usuarioId and not oculta
            """,
            nativeQuery = true)
    int ocultar(@Param("id") Long id, @Param("usuarioId") Long usuarioId);

    /** Borra de la bandeja todas las notificaciones visibles del usuario; devuelve cuántas. */
    @Modifying
    @Query(value = """
            update public.notificacion set oculta = true, leida = true
            where coalesce(id_usuario, id_paciente) = :usuarioId and not oculta
            """,
            nativeQuery = true)
    int ocultarTodas(@Param("usuarioId") Long usuarioId);
}
