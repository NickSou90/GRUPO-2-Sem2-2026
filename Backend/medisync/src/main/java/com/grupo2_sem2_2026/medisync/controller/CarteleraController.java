package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.AnuncioDTO;
import com.grupo2_sem2_2026.medisync.dto.PagedResponse;
import com.grupo2_sem2_2026.medisync.dto.PublicarAnuncioRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.service.CarteleraService;
import org.springframework.data.domain.Page;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

/**
 * API REST de la cartelera de anuncios (publicación y listado). Los errores
 * de negocio los traduce el GlobalExceptionHandler.
 */
@RestController
public class CarteleraController {

    private final CarteleraService carteleraService;

    public CarteleraController(CarteleraService carteleraService) {
        this.carteleraService = carteleraService;
    }

    /**
     * POST /api/anuncios — RF-19: el funcionario publica un anuncio con texto
     * y/o imágenes ({@code multipart/form-data}: {@code titulo}, {@code texto}
     * y una parte {@code imagenes} por archivo).
     */
    @PostMapping(path = "/api/anuncios", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<AnuncioDTO> publicarAnuncio(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestParam(required = false) String titulo,
            @RequestParam(required = false) String texto,
            @RequestPart(value = "imagenes", required = false) List<MultipartFile> imagenes
    ) {
        AnuncioDTO publicado = carteleraService.publicarAnuncio(
                sesion, new PublicarAnuncioRequest(titulo, texto, imagenes));
        return ResponseEntity.status(HttpStatus.CREATED).body(publicado);
    }

    /**
     * GET /api/anuncios — RF-06: novedades de la cartelera para cualquier
     * usuario autenticado, las más recientes primero.
     */
    @GetMapping("/api/anuncios")
    public PagedResponse<AnuncioDTO> listarAnuncios(
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano
    ) {
        Page<AnuncioDTO> resultado = carteleraService.listarAnuncios(ParametrosListado.paginacion(pagina, tamano));
        return new PagedResponse<>(
                resultado.getContent(), resultado.getNumber(), resultado.getSize(), resultado.getTotalElements()
        );
    }
}
