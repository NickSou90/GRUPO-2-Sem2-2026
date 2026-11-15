package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.config.ActorSistema;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.TokenFcm;
import com.grupo2_sem2_2026.medisync.repository.TokenFcmRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Optional;

/**
 * Alta/baja/consulta de los tokens FCM de los dispositivos del paciente
 * autenticado (RNF-10 · canal push). El paciente sale siempre de la sesión
 * (RN-08, patrón {@link PacienteDeSesion}), nunca del body.
 *
 * <p>El alta es idempotente (D2): un token ya registrado por el mismo
 * paciente es un no-op y uno registrado a nombre de otro (reinstalación de la
 * app con otra cuenta) se reasigna al paciente autenticado. La baja es
 * best-effort: si el token no existe o es ajeno, termina en silencio sin
 * error, para no filtrar información de propiedad.</p>
 */
@Service
public class TokenFcmService {

    private static final Logger log = LoggerFactory.getLogger(TokenFcmService.class);

    private final TokenFcmRepository tokenFcmRepository;
    private final UsuarioRepository usuarioRepository;

    public TokenFcmService(TokenFcmRepository tokenFcmRepository, UsuarioRepository usuarioRepository) {
        this.tokenFcmRepository = tokenFcmRepository;
        this.usuarioRepository = usuarioRepository;
    }

    /**
     * Registra el token del dispositivo del paciente de la sesión (app móvil al
     * iniciar sesión). Idempotente (D2): token nuevo → alta; token de otro
     * dueño → reasignación (upsert); token ya suyo → no-op.
     */
    @Transactional
    public void registrar(SesionDTO sesion, String token) {
        Paciente paciente = PacienteDeSesion.resolver(sesion, usuarioRepository, "registrar su dispositivo");
        Optional<TokenFcm> existente = tokenFcmRepository.findByToken(token);
        if (existente.isEmpty()) {
            TokenFcm nuevo = new TokenFcm();
            nuevo.setToken(token);
            nuevo.setPaciente(paciente);
            tokenFcmRepository.save(nuevo);
            return;
        }
        TokenFcm tokenFcm = existente.get();
        if (tokenFcm.getPaciente().getId().equals(paciente.getId())) {
            return; // ya es suyo: repetir el alta no duplica
        }
        log.debug("Token FCM {} reasignado a otro paciente", tokenResumido(token));
        tokenFcm.setPaciente(paciente);
        tokenFcmRepository.save(tokenFcm);
    }

    /**
     * Da de baja el token del dispositivo del paciente de la sesión (app móvil
     * al cerrar sesión). Si el token no existe o es de otro paciente, termina
     * en silencio (baja best-effort, sin 404).
     */
    @Transactional
    public void eliminar(SesionDTO sesion, String token) {
        Paciente paciente = PacienteDeSesion.resolver(sesion, usuarioRepository, "dar de baja su dispositivo");
        tokenFcmRepository.findByToken(token)
                .filter(tokenFcm -> tokenFcm.getPaciente().getId().equals(paciente.getId()))
                .ifPresent(tokenFcmRepository::delete);
    }

    /** Tokens de los dispositivos registrados de un paciente (un push por token, D9). */
    @Transactional(readOnly = true)
    public List<String> tokensDe(Long pacienteId) {
        return tokenFcmRepository.findByPacienteId(pacienteId).stream()
                .map(TokenFcm::getToken)
                .toList();
    }

    /**
     * Da de baja un token SIN sesión: lo llama {@code EnvioNotificacionesExternas}
     * desde el hilo async cuando FCM reporta el token muerto (UNREGISTERED, D4);
     * no hay request HTTP de por medio. Si no existe, no-op.
     *
     * <p>{@code @ActorSistema}: el hilo async no hereda el contexto de seguridad,
     * así que sin esta marca el trigger de auditoría (V5) rechazaría la escritura
     * por actor ausente; la baja automática es una escritura legítima del sistema.</p>
     */
    @ActorSistema("BAJA_TOKEN_FCM")
    @Transactional
    public void eliminarToken(String token) {
        tokenFcmRepository.findByToken(token).ifPresent(tokenFcmRepository::delete);
    }

    /** Token truncado a los primeros 8 caracteres para el log (dato personal, Ley 18.331). */
    private static String tokenResumido(String token) {
        return token.length() <= 8 ? token : token.substring(0, 8) + "…";
    }
}
