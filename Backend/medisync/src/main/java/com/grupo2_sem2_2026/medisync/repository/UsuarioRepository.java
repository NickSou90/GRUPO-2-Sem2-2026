package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Acceso a datos de Usuario y de sus subclases (Paciente, Medico,
 * Funcionario, Administrador) por discriminador de tipo.
 *
 * <p>Las subclases no tienen repositorio propio: no agregan atributos propios
 * y un repositorio por subclase duplicaría el acceso a datos sin agregar
 * trazabilidad. Método a método se completa en la pasada de firmas.</p>
 */
public interface UsuarioRepository extends JpaRepository<Usuario, Long>, JpaSpecificationExecutor<Usuario> {

    /**
     * Unicidad de la cédula dentro de un mismo tipo de usuario. La misma cédula puede existir
     * en tipos distintos (una persona puede ser médico y además paciente, RN-08); lo que no
     * puede repetirse es el par (cédula, tipo), como exige {@code usuario_ci_tipo_uk}.
     */
    @Query("""
            select case when count(u) > 0 then true else false end
            from Usuario u
            where u.dni = :ci and u.tipo = :tipo
            """)
    boolean existsByCiAndTipo(@Param("ci") String ci, @Param("tipo") Perfil tipo);

    /**
     * Unicidad de correo, igual que el índice {@code usuario_email_uk} de la base: cuenta a
     * todos los usuarios (activos o no, p. ej. un interno pendiente de activación) y no
     * distingue mayúsculas.
     */
    @Query("""
            select case when count(u) > 0 then true else false end
            from Usuario u
            where lower(u.correo) = lower(:email)
            """)
    boolean existsByEmail(@Param("email") String email);

    /**
     * CU 2.1: el correo ya pertenece a otro usuario (activo o dado de baja).
     * Compara en minúsculas, igual que el índice único {@code usuario_email_uk},
     * y excluye la propia fila del padrón, que ya puede traer ese correo.
     */
    @Query("""
            select case when count(u) > 0 then true else false end
            from Usuario u
            where lower(u.correo) = lower(:email) and u.id <> :usuarioId
            """)
    boolean existsByEmailEnOtroUsuario(@Param("email") String email, @Param("usuarioId") Long usuarioId);

    /** Usuario con ese correo, sin distinguir mayúsculas (índice único {@code usuario_email_uk}). */
    @Query("select u from Usuario u where lower(u.correo) = lower(:email)")
    Optional<Usuario> buscarPorCorreo(@Param("email") String email);

    /** Identifica al usuario por su cuenta de Supabase Auth (claim {@code sub} del JWT, CU 1.1). */
    @Query("select u from Usuario u where u.authId = :authId")
    Optional<Usuario> buscarPorAuthId(@Param("authId") UUID authId);

    /** Busca un paciente del padrón por su CI (migrado de PacienteRepository). */
    @Query("select p from Paciente p where p.dni = :ci")
    Optional<Paciente> buscarPacientePorCi(@Param("ci") String ci);

    /**
     * CU 2.1: igual que {@link #buscarPacientePorCi} pero bloquea la fila hasta el
     * fin de la transacción, para que dos registros simultáneos de la misma cédula
     * no creen dos cuentas en Supabase Auth: el segundo espera y ve registrado=true.
     */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select p from Paciente p where p.dni = :ci")
    Optional<Paciente> bloquearPacientePorCiParaRegistro(@Param("ci") String ci);

    /**
     * CU 5.2: busca un paciente por CI bloqueando su fila hasta el fin de la
     * transacción, para serializar otorgamientos simultáneos de pase al mismo paciente.
     */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select p from Paciente p where p.dni = :ci")
    Optional<Paciente> bloquearPacientePorCi(@Param("ci") String ci);

    /** Recupera los usuarios por el tipo de usuario definido en la tabla. */
    @Query("select u from Usuario u where u.tipo = :perfil")
    List<Usuario> buscarPorPerfil(@Param("perfil") Perfil perfil);

    // ---- RF-34 / RN-09: los conteos deciden si la baja es lógica (hay historial que conservar)
    // o física; en la física el servicio elimina antes lo que cuelga solo del usuario.

    @Query(value = "select count(*) from turno_semanal where id_medico = :id", nativeQuery = true)
    long contarTurnosDelMedico(@Param("id") Long medicoId);

    @Query(value = """
            select count(*) from reserva_orden r
            join turno_semanal t on t.id = r.id_turno
            where t.id_medico = :id
            """, nativeQuery = true)
    long contarReservasEnTurnosDelMedico(@Param("id") Long medicoId);

    @Modifying(flushAutomatically = true, clearAutomatically = true)
    @Query(value = "delete from turno_semanal where id_medico = :id", nativeQuery = true)
    void eliminarTurnosDelMedico(@Param("id") Long medicoId);

    @Query(value = "select count(*) from turno_semanal where id_funcionario = :id", nativeQuery = true)
    long contarTurnosDelFuncionario(@Param("id") Long funcionarioId);

    @Query(value = "select count(*) from reserva_orden where id_funcionario = :id", nativeQuery = true)
    long contarReservasEmitidasPor(@Param("id") Long funcionarioId);

    /** Los anuncios del funcionario se eliminan con él (sus imágenes caen en cascada). */
    @Modifying(flushAutomatically = true, clearAutomatically = true)
    @Query(value = "delete from anuncio where id_funcionario = :id", nativeQuery = true)
    void eliminarAnunciosDelFuncionario(@Param("id") Long funcionarioId);

    /** Reservas del paciente en cualquier estado: son su historial (consultas y pases cuelgan de ellas). */
    @Query(value = "select count(*) from reserva_orden where id_paciente = :id", nativeQuery = true)
    long contarReservasDelPaciente(@Param("id") Long pacienteId);

    /**
     * Notificaciones del usuario en cualquier perfil (RF-34): desde V7 el destinatario de una
     * notificación es {@code coalesce(id_usuario, id_paciente)} y el servicio siempre setea
     * {@code id_usuario} (médicos, funcionarios y administradores reciben avisos que cuelgan
     * solo de esa columna), así que hay que borrar por ambas columnas para que la FK
     * {@code notificacion_id_usuario_fkey} no bloquee el {@code delete from usuario}.
     */
    @Modifying(flushAutomatically = true, clearAutomatically = true)
    @Query(value = "delete from notificacion where id_paciente = :id or id_usuario = :id", nativeQuery = true)
    void eliminarNotificacionesDelUsuario(@Param("id") Long usuarioId);

    /**
     * Carga el usuario bloqueando su fila: serializa los cambios concurrentes de su
     * foto de perfil, para que dos cargas simultáneas no dejen un objeto huérfano.
     */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select u from Usuario u where u.id = :id")
    Optional<Usuario> findByIdParaActualizar(@Param("id") Long id);

    /**
     * Marca que el paciente usó la web. Solo escribe la primera vez (false → true): los
     * logins siguientes no tocan la fila ni generan auditoría. Devuelve las filas cambiadas.
     */
    @Modifying
    @Query(value = "update public.paciente set usa_web = true where id = :id and not usa_web", nativeQuery = true)
    int marcarUsoWeb(@Param("id") Long pacienteId);

    /** Igual que {@link #marcarUsoWeb(Long)}, para la app móvil. */
    @Modifying
    @Query(value = "update public.paciente set usa_movil = true where id = :id and not usa_movil", nativeQuery = true)
    int marcarUsoMovil(@Param("id") Long pacienteId);

    /**
     * Estadística de uso de canales: todos los pacientes (también los que no activaron su
     * cuenta o están inactivos, igual que el listado de usuarios) en una sola fila
     * {@code [total, soloWeb, soloMovil, ambas]} (los que no usan ninguna son el resto).
     */
    @Query("""
            select count(p),
                   coalesce(sum(case when p.usaWeb = true and p.usaMovil = false then 1 else 0 end), 0),
                   coalesce(sum(case when p.usaWeb = false and p.usaMovil = true then 1 else 0 end), 0),
                   coalesce(sum(case when p.usaWeb = true and p.usaMovil = true then 1 else 0 end), 0)
            from Paciente p
            """)
    List<Object[]> contarUsoDeCanales();
}
