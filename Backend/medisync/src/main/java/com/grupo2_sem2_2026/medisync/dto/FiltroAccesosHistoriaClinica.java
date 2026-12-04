package com.grupo2_sem2_2026.medisync.dto;

import java.time.LocalDate;

/**
 * Filtros del registro de accesos a historias clínicas (V19). Los campos en {@code null}
 * no se aplican.
 *
 * @param pacienteId dueño de la historia
 * @param usuarioId  quién la leyó
 * @param permitido  {@code true} accesos concedidos, {@code false} intentos denegados
 * @param desde      día inicial (inclusive, hora de Uruguay)
 * @param hasta      día final (inclusive, hora de Uruguay)
 */
public record FiltroAccesosHistoriaClinica(Long pacienteId, Long usuarioId, Boolean permitido,
                                           LocalDate desde, LocalDate hasta) {
}
