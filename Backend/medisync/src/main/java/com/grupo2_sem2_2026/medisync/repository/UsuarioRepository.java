package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

/**
 * Acceso a datos de Usuario y de sus subclases (Paciente, Medico,
 * Funcionario, Administrador) por discriminador de tipo.
 *
 * <p>Las subclases no tienen repositorio propio: no agregan atributos propios
 * y un repositorio por subclase duplicaría el acceso a datos sin agregar
 * trazabilidad. Método a método se completa en la pasada de firmas.</p>
 */
public interface UsuarioRepository extends JpaRepository<Usuario, Long> {

    /** Unicidad de CI entre cuentas de usuario. */
    @Query("""
            select case when count(u) > 0 then true else false end
            from Usuario u
            where u.dni = cast(:ci as integer)
            """)
    boolean existsByCi(@Param("ci") String ci);

    /** Unicidad de correo entre cuentas activas, excluyendo filas del padrón sin registro. */
    @Query("""
            select case when count(u) > 0 then true else false end
            from Usuario u
            where u.correo = :email and u.activo = true
            """)
    boolean existsByEmail(@Param("email") String email);

    /** Identifica al usuario por su CI. */
    @Query("select u from Usuario u where u.dni = cast(:ci as integer)")
    Optional<Usuario> buscarPorCi(@Param("ci") String ci);

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 4.1 (P3) — usuarios de un
     * perfil; reemplaza buscarMedicos() del formulario de alta de turno.
     */
    List<Usuario> buscarPorPerfil(Perfil perfil);
}
