package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.FotoPerfilDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.service.FotoPerfilService;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

/**
 * API REST de la foto de perfil propia. Ninguna ruta recibe un id de usuario: siempre se
 * opera sobre el usuario autenticado. Los errores los traduce el GlobalExceptionHandler.
 */
@RestController
@RequestMapping("/api/usuarios/perfil/foto")
public class FotoPerfilController {

    private final FotoPerfilService fotoPerfilService;

    public FotoPerfilController(FotoPerfilService fotoPerfilService) {
        this.fotoPerfilService = fotoPerfilService;
    }

    /**
     * GET /api/usuarios/perfil/foto — URL firmada y de corta duración de la foto propia
     * ({@code url} nula si no tiene).
     */
    @GetMapping
    public ResponseEntity<FotoPerfilDTO> obtener(@AuthenticationPrincipal SesionDTO sesion) {
        return ResponseEntity.ok(fotoPerfilService.obtener(sesion));
    }

    /** PUT /api/usuarios/perfil/foto — carga o reemplaza la foto (multipart, parte {@code foto}). */
    @PutMapping(consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<FotoPerfilDTO> cargar(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestPart(value = "foto", required = false) MultipartFile foto
    ) {
        return ResponseEntity.ok(fotoPerfilService.cargar(sesion, foto));
    }

    /** DELETE /api/usuarios/perfil/foto — elimina la foto propia (idempotente). */
    @DeleteMapping
    public ResponseEntity<Void> eliminar(@AuthenticationPrincipal SesionDTO sesion) {
        fotoPerfilService.eliminar(sesion);
        return ResponseEntity.noContent().build();
    }
}
