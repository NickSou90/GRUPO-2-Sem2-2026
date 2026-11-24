package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.SesionDosPasos;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.UUID;

/** Sesiones que completaron la verificación en dos pasos (V13 · tabla sesion_dos_pasos). */
public interface SesionDosPasosRepository extends JpaRepository<SesionDosPasos, UUID> {

    /** Al desactivar la verificación sus sesiones registradas dejan de hacer falta. */
    @Modifying
    @Query("delete from SesionDosPasos s where s.usuarioId = :usuarioId")
    int borrarDelUsuario(@Param("usuarioId") Long usuarioId);

    /**
     * Borra las filas del usuario cuya sesión ya no existe en Supabase (cerrada o
     * vencida). {@code auth.sessions} lo administra Supabase: por eso no hay FK.
     */
    @Modifying
    @Query(value = "delete from public.sesion_dos_pasos v where v.id_usuario = :usuarioId "
            + "and not exists (select 1 from auth.sessions s where s.id = v.id_sesion)", nativeQuery = true)
    int borrarSesionesCerradas(@Param("usuarioId") Long usuarioId);
}
