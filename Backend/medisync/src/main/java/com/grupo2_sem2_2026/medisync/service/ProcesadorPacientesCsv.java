package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ResultadoFila;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.repository.PacienteRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.util.regex.Pattern;

/**
 * Procesador de las filas del CSV de alta masiva de pacientes del padrón
 * (CU 3.6 — CatalogoService.importarPacientesCsv, RF-26).
 */
@Component
public class ProcesadorPacientesCsv implements ProcesadorFilaCsv {

    private static final Pattern CI_PATTERN = Pattern.compile("\\d{7,8}");
    private static final Pattern EMAIL_PATTERN = Pattern.compile("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$");

    private final PacienteRepository pacienteRepository;
    private final UsuarioRepository usuarioRepository;

    public ProcesadorPacientesCsv(PacienteRepository pacienteRepository, UsuarioRepository usuarioRepository) {
        this.pacienteRepository = pacienteRepository;
        this.usuarioRepository = usuarioRepository;
    }

    @Override
    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public ResultadoFila procesar(int numeroFila, String[] valores) {
        String cedula = valor(valores, 0);
        String nombre = valor(valores, 1);
        String apellido = valor(valores, 2);
        String email = valor(valores, 3);
        if (cedula == null || !CI_PATTERN.matcher(cedula).matches()) {
            return rechazar("La cédula debe contener 7 u 8 dígitos.");
        }
        if (nombre == null || nombre.isBlank() || apellido == null || apellido.isBlank()) {
            return rechazar("El nombre y el apellido son obligatorios.");
        }
        if (email == null || email.length() > 254 || !EMAIL_PATTERN.matcher(email).matches()) {
            return rechazar("El correo electrónico no es válido.");
        }
        if (usuarioRepository.existsByCi(cedula)) {
            return rechazar("Ya existe un usuario del padrón con esa cédula.");
        }
        if (usuarioRepository.existsByEmail(email)) {
            return rechazar("El correo ya está asociado a un usuario activo.");
        }

        Paciente paciente = new Paciente();
        paciente.setDni(cedula);
        paciente.setNombre(nombre);
        paciente.setApellido(apellido);
        paciente.setCorreo(email);
        paciente.setActivo(true);
        paciente.setRegistrado(false);
        pacienteRepository.saveAndFlush(paciente);
        return new ResultadoFila(true, null);
    }

    private String valor(String[] valores, int indice) {
        return valores[indice] == null ? null : valores[indice].trim();
    }

    private ResultadoFila rechazar(String motivo) {
        return new ResultadoFila(false, motivo);
    }
}
