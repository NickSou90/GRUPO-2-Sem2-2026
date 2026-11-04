package com.grupo2_sem2_2026.medisync.global;

import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.CapacidadTurnoAgotadaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.ReservaInexistenteException;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import java.util.Map;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

/**
 * Controller mínimo de test (solo {@code src/test}) que lanza una excepción
 * de cada familia para probar el mapping del
 * {@link com.grupo2_sem2_2026.medisync.global.GlobalExceptionHandler}. Las
 * rutas son de test, no del contrato; estos tests desactivan los filtros
 * ({@code @AutoConfigureMockMvc(addFilters = false)}) porque su objeto es
 * el advice — la cadena de seguridad tiene sus propios tests en
 * {@code config/SecurityConfigTest} (Parte 1).
 */
@RestController
public class HandlerTestController {

    /**
     * Record de test para el caso {@code @Valid}: el mensaje de campo en
     * español lo define el dueño del campo (RNF-09); el handler solo arma el
     * formato único "El campo 'x': mensaje".
     */
    public record SolicitudTest(@NotBlank(message = "no debe estar vacío") String email) {}

    @GetMapping("/api/test/reserva-inexistente")
    public Map<String, Boolean> reservaInexistente() {
        throw new ReservaInexistenteException("La reserva no existe");
    }

    @GetMapping("/api/test/capacidad-turno-agotada")
    public Map<String, Boolean> capacidadAgotada() {
        throw new CapacidadTurnoAgotadaException("El turno elegido no tiene cupos disponibles");
    }

    @GetMapping("/api/test/datos-invalidos")
    public Map<String, Boolean> datosInvalidos() {
        throw new DatosInvalidosException("El email no tiene un formato válido.");
    }

    @PostMapping("/api/test/validacion")
    public Map<String, Boolean> validacion(@Valid @RequestBody SolicitudTest solicitud) {
        return Map.of("ok", true);
    }

    @GetMapping("/api/test/error-interno")
    public Map<String, Boolean> errorInterno() {
        throw new RuntimeException("mensaje-interno");
    }

    @GetMapping("/api/test/acceso-no-autorizado")
    public Map<String, Boolean> accesoNoAutorizado() {
        throw new AccesoNoAutorizadoException("Solo el médico que atendió la consulta puede verla.");
    }

    @GetMapping("/api/test/falla-servicio-auth")
    public Map<String, Boolean> fallaServicioAuth() {
        throw new FallaServicioAuthException("No se pudo crear la cuenta en el servicio de autenticación.");
    }

    @GetMapping("/api/test/acceso-denegado")
    public Map<String, Boolean> accesoDenegado() {
        // Spring Security (rol insuficiente): el handler específico (403) debe ganarle al catch-all (500)
        throw new AccessDeniedException("Se requiere el rol ADMINISTRADOR");
    }
}
