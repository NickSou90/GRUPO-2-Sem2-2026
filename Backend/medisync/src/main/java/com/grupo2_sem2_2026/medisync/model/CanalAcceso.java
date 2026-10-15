package com.grupo2_sem2_2026.medisync.model;

/**
 * Canal desde el que se inicia sesión (Diagrama de Clases de Diseño
 * (Servicios) — AutentificacionService.inicioSesion(canal)).
 *
 * <p>Valores documentados en el Documento de Casos de Uso (actor Paciente):
 * "Es el único actor que accede por la interfaz web y por la aplicación móvil
 * instalada en su dispositivo, con acceso a la totalidad de sus funcionalidades
 * desde cualquiera de los dos canales."</p>
 */
public enum CanalAcceso {
    WEB,
    MOVIL
}
