package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.TokenFcm;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

/**
 * Acceso a datos de los tokens FCM de los dispositivos de los pacientes
 * (V9 · tabla token_fcm, RNF-10 · canal push).
 */
public interface TokenFcmRepository extends JpaRepository<TokenFcm, Long> {

    /** Busca si un token ya está registrado */
    Optional<TokenFcm> findByToken(String token);

    /** Tokens de los dispositivos registrados de un paciente */
    List<TokenFcm> findByPacienteId(Long pacienteId);
}
