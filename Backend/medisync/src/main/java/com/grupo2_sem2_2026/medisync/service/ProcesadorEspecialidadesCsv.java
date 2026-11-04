package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ResultadoFila;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

/**
 * Procesador de las filas del CSV de alta masiva de especialidades médicas
 * (CU 3.6 — CatalogoService.importarEspecialidadesCsv, RF-25).
 */
@Component
public class ProcesadorEspecialidadesCsv implements ProcesadorFilaCsv {

    private final EspecialidadRepository especialidadRepository;

    public ProcesadorEspecialidadesCsv(EspecialidadRepository especialidadRepository) {
        this.especialidadRepository = especialidadRepository;
    }

    @Override
    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public ResultadoFila procesar(int numeroFila, String[] valores) {
        String nombre = valor(valores, 0);
        String descripcion = valor(valores, 1);
        String requierePaseCsv = valor(valores, 2);
        if (nombre == null || nombre.isBlank()) {
            return rechazar("El nombre de la especialidad es obligatorio.");
        }
        if (especialidadRepository.existsByNombre(nombre)) {
            return rechazar("Ya existe una especialidad con ese nombre.");
        }
        Boolean requierePase = booleano(requierePaseCsv);
        if (requierePase == null) {
            return rechazar("requierePase debe ser true o false.");
        }

        Especialidad especialidad = new Especialidad();
        especialidad.setNombre(nombre);
        especialidad.setDescripcion(descripcion == null || descripcion.isBlank() ? null : descripcion);
        especialidad.setRequierePase(requierePase);
        especialidadRepository.saveAndFlush(especialidad);
        return new ResultadoFila(true, null);
    }

    private String valor(String[] valores, int indice) {
        return valores[indice] == null ? null : valores[indice].trim();
    }

    private Boolean booleano(String valor) {
        if ("true".equalsIgnoreCase(valor)) {
            return true;
        }
        if ("false".equalsIgnoreCase(valor)) {
            return false;
        }
        return null;
    }

    private ResultadoFila rechazar(String motivo) {
        return new ResultadoFila(false, motivo);
    }
}
