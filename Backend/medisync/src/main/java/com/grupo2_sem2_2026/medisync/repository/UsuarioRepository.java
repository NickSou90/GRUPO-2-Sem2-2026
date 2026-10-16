package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import org.springframework.data.jpa.repository.JpaRepository;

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

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 2.1 (P4) y CU 3.3 (P2) —
     * unicidad de CI al registrar paciente / dar de alta usuario (restricción MER).
     */
    boolean existsByCi(String ci);

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 2.1 (P4) y CU 3.3 (P2) —
     * unicidad de correo en registro y altas (restricción MER).
     */
    boolean existsByEmail(String email);

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 2.1 (P4), CU 4.3 (P1,
     * paciente/médico) y CU 5.2 (P4) — identifica al usuario por su CI.
     */
    Optional<Usuario> buscarPorCi(String ci);

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 4.1 (P3) — usuarios de un
     * perfil; reemplaza buscarMedicos() del formulario de alta de turno.
     */
    List<Usuario> buscarPorPerfil(Perfil perfil);
}
