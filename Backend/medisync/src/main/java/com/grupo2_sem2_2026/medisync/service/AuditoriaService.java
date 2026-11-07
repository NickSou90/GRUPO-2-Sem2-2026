package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AuditoriaDTO;
import com.grupo2_sem2_2026.medisync.dto.AuditoriaFiltro;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.repository.AuditoriaRepository;
import java.util.Locale;
import java.util.regex.Pattern;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Consulta del registro de auditoría (V5) por el administrador: quién hizo cada INSERT, UPDATE
 * y DELETE sobre las tablas de negocio. Solo lectura: el registro lo escribe el trigger de la
 * base y esta consulta no establece actor.
 */
@Service
public class AuditoriaService {

    /** Nombre de tabla de PostgreSQL en minúsculas (los de V1 a V5 lo cumplen). */
    private static final Pattern NOMBRE_TABLA = Pattern.compile("[a-z_][a-z0-9_]{0,62}");

    private final AuditoriaRepository auditoriaRepository;

    public AuditoriaService(AuditoriaRepository auditoriaRepository) {
        this.auditoriaRepository = auditoriaRepository;
    }

    /**
     * Registros de auditoría que cumplen el filtro, paginados.
     *
     * @throws DatosInvalidosException tabla con formato inválido, {@code filaId} sin tabla,
     *                                 {@code usuarioId} o {@code filaId} no positivos, o
     *                                 {@code desde} posterior a {@code hasta}
     */
    @Transactional(readOnly = true)
    public Page<AuditoriaDTO> listarAuditoria(AuditoriaFiltro filtro, Pageable pageable) {
        AuditoriaFiltro consulta = validar(filtro == null
                ? new AuditoriaFiltro(null, null, null, null, null, null, null, null) : filtro);
        return auditoriaRepository.buscar(consulta, pageable != null ? pageable : PageRequest.of(0, 20));
    }

    private static AuditoriaFiltro validar(AuditoriaFiltro filtro) {
        String tabla = filtro.tabla() == null || filtro.tabla().isBlank()
                ? null : filtro.tabla().trim().toLowerCase(Locale.ROOT);
        if (tabla != null && !NOMBRE_TABLA.matcher(tabla).matches()) {
            throw new DatosInvalidosException("La tabla debe ser un nombre en minúsculas, como usuario o reserva_orden.");
        }
        if (filtro.filaId() != null && tabla == null) {
            throw new DatosInvalidosException("Para filtrar por fila hay que indicar la tabla.");
        }
        if (filtro.usuarioId() != null && filtro.usuarioId() <= 0) {
            throw new DatosInvalidosException("El usuario debe ser un id positivo.");
        }
        if (filtro.filaId() != null && filtro.filaId() <= 0) {
            throw new DatosInvalidosException("La fila debe ser un id positivo.");
        }
        if (filtro.desde() != null && filtro.hasta() != null && filtro.desde().isAfter(filtro.hasta())) {
            throw new DatosInvalidosException("La fecha desde no puede ser posterior a la fecha hasta.");
        }
        return new AuditoriaFiltro(tabla, filtro.operacion(), filtro.usuarioId(), filtro.tipoActor(),
                filtro.filaId(), filtro.desde(), filtro.hasta(), filtro.orden());
    }
}
