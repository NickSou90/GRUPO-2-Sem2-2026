package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.security.access.AccessDeniedException;

/**
 * Resuelve el paciente al que pertenece la sesión autenticada. Lo usan las operaciones que
 * un paciente hace sobre sus propios datos (reservas e historia clínica): el paciente sale
 * siempre de la sesión, nunca del body ni de la ruta.
 *
 * <ul>
 *   <li>perfil distinto de paciente → {@link AccessDeniedException} (403)</li>
 *   <li>sesión que no identifica a un paciente activo y registrado → {@link AccesoNoAutorizadoException}</li>
 * </ul>
 */
final class PacienteDeSesion {

    private PacienteDeSesion() {
    }

    /**
     * @param accion lo que el paciente intenta hacer, para el mensaje de error
     *               (por ejemplo "operar sus reservas")
     */
    static Paciente resolver(SesionDTO sesion, UsuarioRepository usuarioRepository, String accion) {
        if (sesion == null || sesion.perfil() != Perfil.PACIENTE) {
            // rol equivocado: 403 (AccessDeniedException), no 401
            throw new AccessDeniedException("Solo un paciente autenticado puede " + accion + ".");
        }
        Long pacienteId;
        try {
            pacienteId = Long.valueOf(sesion.usuarioId());
        } catch (NumberFormatException | NullPointerException exception) {
            throw new AccesoNoAutorizadoException("La sesión no identifica un paciente válido.");
        }
        Usuario usuario = usuarioRepository.findById(pacienteId)
                .orElseThrow(() -> new AccesoNoAutorizadoException("La sesión no identifica un paciente válido."));
        if (!(usuario instanceof Paciente paciente) || !paciente.isRegistrado() || !paciente.isActivo()) {
            throw new AccesoNoAutorizadoException("Solo un paciente con cuenta activa puede " + accion + ".");
        }
        return paciente;
    }
}
