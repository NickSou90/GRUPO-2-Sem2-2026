package com.grupo2_sem2_2026.medisync.controller;

import org.springframework.web.bind.annotation.RestController;

/**
 * API REST de catálogos administrativos (especialidades y consultorios,
 * individual y masivo, pase previo, listados). Los mappings de rutas se
 * diseñan junto con la API completa. Rutas ya documentadas en secuencia:
 * POST /api/especialidades · POST /api/consultorios ·
 * PATCH /api/especialidades/{id}/pase-previo · POST /api/altaMasiva/*.
 */
@RestController
public class CatalogoController {
}
