package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Lock;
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

    /** Unicidad de CI entre cuentas de usuario. */
    @Query("""
            select case when count(u) > 0 then true else false end
            from Usuario u
            where u.dni = :ci
            """)
    boolean existsByCi(@Param("ci") String ci);

    /** Unicidad de correo entre cuentas activas, excluyendo filas del padrón sin registro. */
    @Query("""
            select case when count(u) > 0 then true else false end
            from Usuario u
            where u.correo = :email and u.activo = true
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

    /** Identifica al usuario por su cuenta de Supabase Auth (claim {@code sub} del JWT, CU 1.1). */
    @Query("select u from Usuario u where u.authId = :authId")
    Optional<Usuario> buscarPorAuthId(@Param("authId") UUID authId);

    /** Identifica al usuario por su CI. */
    @Query("select u from Usuario u where u.dni = :ci")
    Optional<Usuario> buscarPorCi(@Param("ci") String ci);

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
}
