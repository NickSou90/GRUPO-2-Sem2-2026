package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.config.ActorSistema;
import com.grupo2_sem2_2026.medisync.model.CanalAcceso;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Registra desde qué canal (web o app móvil) inicia sesión cada paciente, para la
 * estadística de uso de canales del administrador.
 */
@Service
public class UsoCanalService {

    private final UsuarioRepository usuarioRepository;

    public UsoCanalService(UsuarioRepository usuarioRepository) {
        this.usuarioRepository = usuarioRepository;
    }

    /**
     * Marca que el paciente usó el canal. La solicitud de login llega sin sesión, así
     * que escribe como proceso del sistema; si ya estaba marcado no escribe nada.
     */
    @ActorSistema("LOGIN_CANAL")
    @Transactional
    public void registrarAcceso(Long pacienteId, CanalAcceso canal) {
        if (pacienteId == null || canal == null) {
            return;
        }
        if (canal == CanalAcceso.MOVIL) {
            usuarioRepository.marcarUsoMovil(pacienteId);
        } else {
            usuarioRepository.marcarUsoWeb(pacienteId);
        }
    }
}
