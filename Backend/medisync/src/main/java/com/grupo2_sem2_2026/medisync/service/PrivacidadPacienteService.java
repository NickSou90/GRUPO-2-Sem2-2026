package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.EstadoPrivacidadDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.OffsetDateTime;

/**
 * Aceptación de la política de privacidad por pacientes que ya tenían cuenta (V20). Los
 * pacientes nuevos la aceptan al registrarse ({@link UsuarioService#registrarPaciente}); el
 * front consulta {@link #estado} al entrar y, si está pendiente, la pide antes de seguir.
 */
@Service
public class PrivacidadPacienteService {

    private final UsuarioRepository usuarioRepository;
    private Clock reloj = Clock.systemUTC();

    public PrivacidadPacienteService(UsuarioRepository usuarioRepository) {
        this.usuarioRepository = usuarioRepository;
    }

    /** Solo para pruebas. */
    void setReloj(Clock reloj) {
        this.reloj = reloj;
    }

    /** Qué versión aceptó el paciente autenticado y si le falta aceptar la vigente. */
    @Transactional(readOnly = true)
    public EstadoPrivacidadDTO estado(SesionDTO sesion) {
        return estadoDe(PacienteDeSesion.resolver(sesion, usuarioRepository, "consultar la política de privacidad"));
    }

    /**
     * El paciente autenticado acepta la versión vigente. Si ya la había aceptado no cambia nada
     * (se conserva la fecha original).
     */
    @Transactional
    public EstadoPrivacidadDTO aceptar(SesionDTO sesion) {
        Paciente paciente = PacienteDeSesion.resolver(sesion, usuarioRepository, "aceptar la política de privacidad");
        if (!PoliticaPrivacidad.VERSION_VIGENTE.equals(paciente.getPrivacidadVersion())) {
            paciente.aceptarPoliticaPrivacidad(PoliticaPrivacidad.VERSION_VIGENTE, OffsetDateTime.now(reloj));
            usuarioRepository.save(paciente);
        }
        return estadoDe(paciente);
    }

    private static EstadoPrivacidadDTO estadoDe(Paciente paciente) {
        return new EstadoPrivacidadDTO(
                PoliticaPrivacidad.VERSION_VIGENTE,
                paciente.getPrivacidadVersion(),
                paciente.getPrivacidadAceptadaEn(),
                !PoliticaPrivacidad.VERSION_VIGENTE.equals(paciente.getPrivacidadVersion()));
    }
}
