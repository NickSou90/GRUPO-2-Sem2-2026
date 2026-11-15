package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.TokenFcm;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

/**
 * Acceso a datos de los tokens FCM de los dispositivos de los pacientes
 * (V7 · tabla token_fcm, RNF-10 · canal push).
 */
public interface TokenFcmRepository extends JpaRepository<TokenFcm, Long> {

    /** Busca si un token ya está registrado (idempotencia del alta y reasignación, D2). */
    Optional<TokenFcm> findByToken(String token);

    /** Tokens de los dispositivos registrados de un paciente (un push por token, D9). */
    List<TokenFcm> findByPacienteId(Long pacienteId);
}
