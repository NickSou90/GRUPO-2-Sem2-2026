package com.grupo2_sem2_2026.medisync.config;

import java.util.Map;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Controller mínimo de test (solo {@code src/test}) con las rutas REALES del
 * contrato — no se registran rutas de test en la config de main: así las
 * reglas de seguridad (permitAll de registro, hasRole ADMINISTRADOR de
 * especialidades) se prueban exactamente como las declara
 * {@link WebSecurityConfig}.
 */
@RestController
public class RutaProtegidaController {

    @PostMapping("/api/pacientes/registro")
    Map<String, Boolean> registro() {
        return Map.of("ok", true);
    }

    @PostMapping("/api/especialidades")
    Map<String, Boolean> especialidades() {
        return Map.of("ok", true);
    }
}
