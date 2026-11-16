package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.ContactoRequest;
import com.grupo2_sem2_2026.medisync.service.ContactoService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** API REST del formulario público «Contacto». */
@RestController
@RequestMapping("/api/contacto")
public class ContactoController {

    private final ContactoService contactoService;

    public ContactoController(ContactoService contactoService) {
        this.contactoService = contactoService;
    }

    /**
     * POST /api/contacto (público): manda el mensaje a la casilla del centro y
     * una copia a quien escribió. Responde 204; los correos salen en segundo plano.
     */
    @PostMapping
    public ResponseEntity<Void> enviarMensaje(@RequestBody ContactoRequest request) {
        contactoService.enviarMensaje(request);
        return ResponseEntity.noContent().build();
    }
}
