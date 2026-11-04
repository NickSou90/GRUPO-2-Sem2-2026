package com.grupo2_sem2_2026.medisync.service;

import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class ValidacionCorreoTest {

    @ParameterizedTest
    @ValueSource(strings = {
            "ana@gmail.com",
            "medico@medisync.uy",
            "micorreo+prueba@gmail.com",
            "delivered+qa.pac01@resend.dev",
            "alguien@ejemplo.com",          // parecido a example, pero es un dominio real
            "alguien@example.com.uy"         // example.com.uy no está reservado
    })
    void aceptaCorreosQuePuedenRecibir(String correo) {
        assertTrue(ValidacionCorreo.esValido(correo));
    }

    @ParameterizedTest
    @ValueSource(strings = {
            "qa.pac01@example.com",
            "x@EXAMPLE.ORG",
            "x@sub.example.net",
            "ana.csv@example.invalid",
            "x@algo.test",
            "x@maquina.localhost",
            "x@prueba.example"
    })
    void rechazaDominiosReservadosParaPruebas(String correo) {
        assertFalse(ValidacionCorreo.esValido(correo));
    }

    @ParameterizedTest
    @ValueSource(strings = {"", "sin-arroba", "a@b", "a @b.com", "@gmail.com"})
    void rechazaFormatosInvalidos(String correo) {
        assertFalse(ValidacionCorreo.esValido(correo));
    }
}
