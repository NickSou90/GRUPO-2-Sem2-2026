package com.grupo2_sem2_2026.medisync.dto;

/**
 * Estadística de uso de canales del administrador: todos los pacientes según hayan
 * iniciado sesión solo desde la web, solo desde la app móvil, desde las dos o desde
 * ninguna. Las cuatro categorías suman {@code totalPacientes}.
 */
public record UsoCanalesDTO(long totalPacientes, long soloWeb, long soloMovil, long ambas, long ninguna) {
}
