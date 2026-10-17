/**
 * API REST de MediSync (capa de controllers).
 *
 * <p>Cada controller se corresponde 1:1 con su servicio de diseño y adopta su
 * misma grafía (por eso es AutentificacionController, igual que AutentificacionService):
 * mantener el nombre del servicio evita ambigüedad al mapear los endpoints.</p>
 * <p>En el esqueleto no llevan mappings de rutas; el manejo global de errores
 * (GlobalExceptionHandler) se agrega más adelante, cuando se diseñe la API.</p>
 */
package com.grupo2_sem2_2026.medisync.controller;
