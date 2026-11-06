package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ResultadoFila;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;

/**
 * Procesador de las filas del CSV de alta masiva de pacientes del padrón
 * (CU 3.6 — CatalogoService.importarPacientesCsv, RF-26). Valida el formato
 * con las mismas reglas que el alta individual (ValidacionDatosPaciente).
 */
@Component
public class ProcesadorPacientesCsv implements ProcesadorFilaCsv {

    private final UsuarioRepository usuarioRepository;

    public ProcesadorPacientesCsv(UsuarioRepository usuarioRepository) {
        this.usuarioRepository = usuarioRepository;
    }

    @Override
    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public ResultadoFila procesar(int numeroFila, String[] valores) {
        String cedula = valor(valores, 0);
        String nombre = valor(valores, 1);
        String apellido = valor(valores, 2);
        String email = valor(valores, 3);
        Optional<String> motivoInvalido = ValidacionDatosPaciente.motivoInvalido(cedula, nombre, apellido, email);
        if (motivoInvalido.isPresent()) {
            return rechazar(motivoInvalido.get());
        }
        if (usuarioRepository.existsByCiAndTipo(cedula, Perfil.PACIENTE)) {
            return rechazar("Ya existe un paciente del padrón con esa cédula.");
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
        usuarioRepository.saveAndFlush(paciente);
        return new ResultadoFila(true, null);
    }

    private String valor(String[] valores, int indice) {
        return valores[indice] == null ? null : valores[indice].trim();
    }

    private ResultadoFila rechazar(String motivo) {
        return new ResultadoFila(false, motivo);
    }
}
