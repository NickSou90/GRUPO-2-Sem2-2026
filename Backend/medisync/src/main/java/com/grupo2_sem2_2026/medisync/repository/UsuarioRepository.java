package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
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

    /** Identifica al usuario por su cuenta de Supabase Auth (claim {@code sub} del JWT, CU 1.1). */
    @Query("select u from Usuario u where u.authId = :authId")
    Optional<Usuario> buscarPorAuthId(@Param("authId") UUID authId);

    /** Identifica al usuario por su CI. */
    @Query("select u from Usuario u where u.dni = :ci")
    Optional<Usuario> buscarPorCi(@Param("ci") String ci);

    /** Busca un paciente del padrón por su CI (migrado de PacienteRepository). */
    @Query("select p from Paciente p where p.dni = :ci")
    Optional<Paciente> buscarPacientePorCi(@Param("ci") String ci);

    /** Recupera los usuarios por el tipo de usuario definido en la tabla. */
    @Query("select u from Usuario u where u.tipo = :perfil")
    List<Usuario> buscarPorPerfil(@Param("perfil") Perfil perfil);
}
