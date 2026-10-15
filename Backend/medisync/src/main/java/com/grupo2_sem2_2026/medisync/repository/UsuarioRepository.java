package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Usuario;
import org.springframework.data.jpa.repository.JpaRepository;

/**
 * Acceso a datos de Usuario y de sus subclases (Paciente, Medico,
 * Funcionario, Administrador) por discriminador de tipo.
 *
 * <p>Las subclases no tienen repositorio propio: no agregan atributos propios
 * y un repositorio por subclase duplicaría el acceso a datos sin agregar
 * trazabilidad. Método a método se completa en la pasada de firmas.</p>
 */
public interface UsuarioRepository extends JpaRepository<Usuario, Long> {
}
