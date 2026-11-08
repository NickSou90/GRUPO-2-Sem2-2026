package com.grupo2_sem2_2026.medisync.exception;

/**
 * No existe el anuncio de la cartelera que se quiere editar o eliminar
 * (RF-19 — CarteleraService).
 */
public class AnuncioInexistenteException extends RuntimeException {
    public AnuncioInexistenteException(String message) {
        super(message);
    }
}
