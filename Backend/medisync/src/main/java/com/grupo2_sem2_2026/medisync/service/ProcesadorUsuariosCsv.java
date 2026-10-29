package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AltaUsuarioRequest;
import com.grupo2_sem2_2026.medisync.dto.ResultadoFila;
import com.grupo2_sem2_2026.medisync.exception.CorreoFueraDeDominioException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioDuplicadoException;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Component;

import java.util.Locale;

/**
 * Procesador de las filas del CSV de alta masiva de usuarios internos
 * (CU 3.6 — UsuarioService.importarUsuariosCsv, RF-27).
 */
@Component
public class ProcesadorUsuariosCsv implements ProcesadorFilaCsv {

    private final EspecialidadRepository especialidadRepository;
    private final UsuarioService usuarioService;

    public ProcesadorUsuariosCsv(
            EspecialidadRepository especialidadRepository,
            @Lazy UsuarioService usuarioService
    ) {
        this.especialidadRepository = especialidadRepository;
        this.usuarioService = usuarioService;
    }

    @Override
    public ResultadoFila procesar(int numeroFila, String[] valores) {
        Perfil perfil;
        try {
            perfil = Perfil.valueOf(valor(valores, 0).toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException | NullPointerException exception) {
            return rechazar("El perfil debe ser MEDICO, FUNCIONARIO o ADMINISTRADOR.");
        }
        if (perfil == Perfil.PACIENTE) {
            return rechazar("La importación de usuarios internos no admite el perfil PACIENTE.");
        }

        String especialidadCsv = valor(valores, 5);
        Long especialidadId = null;
        if (perfil == Perfil.MEDICO) {
            if (especialidadCsv == null || especialidadCsv.isBlank()) {
                return rechazar("La especialidad es obligatoria para el perfil MEDICO.");
            }
            Especialidad especialidad = especialidadRepository.findByNombre(especialidadCsv)
                    .orElse(null);
            if (especialidad == null) {
                return rechazar("No existe una especialidad con el nombre indicado.");
            }
            especialidadId = especialidad.getId();
        } else if (especialidadCsv != null && !especialidadCsv.isBlank()) {
            return rechazar("La columna especialidad solo debe completarse para el perfil MEDICO.");
        }

        AltaUsuarioRequest request = new AltaUsuarioRequest(
                perfil,
                valor(valores, 1),
                valor(valores, 2),
                valor(valores, 3),
                valor(valores, 4),
                especialidadId
        );
        try {
            usuarioService.darAltaUsuario(request);
            return new ResultadoFila(true, null);
        } catch (DatosInvalidosException | CorreoFueraDeDominioException
                 | EspecialidadInexistenteException | UsuarioDuplicadoException
                 | FallaServicioAuthException exception) {
            return rechazar(exception.getMessage());
        }
    }

    private String valor(String[] valores, int indice) {
        return valores[indice] == null ? null : valores[indice].trim();
    }

    private ResultadoFila rechazar(String motivo) {
        return new ResultadoFila(false, motivo);
    }
}
