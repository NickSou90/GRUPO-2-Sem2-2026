package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ResultadoFila;
import com.grupo2_sem2_2026.medisync.model.Consultorio;
import com.grupo2_sem2_2026.medisync.repository.ConsultorioRepository;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

/**
 * Procesador de las filas del CSV de alta masiva de consultorios
 * (CU 3.6 — CatalogoService.importarConsultoriosCsv, RF-28).
 */
@Component
public class ProcesadorConsultoriosCsv implements ProcesadorFilaCsv {

    private final ConsultorioRepository consultorioRepository;

    public ProcesadorConsultoriosCsv(ConsultorioRepository consultorioRepository) {
        this.consultorioRepository = consultorioRepository;
    }

    @Override
    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public ResultadoFila procesar(int numeroFila, String[] valores) {
        int numero;
        int piso;
        try {
            numero = Integer.parseInt(valores[0].trim());
            piso = Integer.parseInt(valores[1].trim());
        } catch (NumberFormatException exception) {
            return new ResultadoFila(false, "El número y el piso deben ser enteros.");
        }
        if (numero <= 0 || piso <= 0) {
            return new ResultadoFila(false, "El número y el piso deben ser mayores que cero.");
        }
        if (consultorioRepository.existsByNumeroAndPiso(numero, piso)) {
            return new ResultadoFila(false, "Ya existe un consultorio con ese número y piso.");
        }

        Consultorio consultorio = new Consultorio();
        consultorio.setNumero(numero);
        consultorio.setPiso(piso);
        consultorioRepository.saveAndFlush(consultorio);
        return new ResultadoFila(true, null);
    }
}
