package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.AuditoriaDTO;
import com.grupo2_sem2_2026.medisync.dto.AuditoriaFiltro;
import com.grupo2_sem2_2026.medisync.dto.PagedResponse;
import com.grupo2_sem2_2026.medisync.model.OperacionAuditoria;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.TipoActor;
import com.grupo2_sem2_2026.medisync.service.AuditoriaService;
import java.time.LocalDate;
import org.springframework.data.domain.Page;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * API REST del listado de auditoría del administrador (el acceso por rol lo exige
 * {@code WebSecurityConfig} sobre {@code /api/auditoria/**}).
 */
@RestController
@RequestMapping("/api/auditoria")
public class AuditoriaController {

    private final AuditoriaService auditoriaService;

    public AuditoriaController(AuditoriaService auditoriaService) {
        this.auditoriaService = auditoriaService;
    }

    /**
     * GET /api/auditoria — registros de auditoría paginados, lo más reciente primero. Filtros
     * opcionales: tabla, operacion (INSERT/UPDATE/DELETE), usuarioId (actor), tipoActor
     * (USUARIO/SISTEMA), filaId (requiere tabla), desde y hasta (fechas ISO inclusivas), orden
     * (ASC/DESC) por fecha de registro, usuario (texto: nombre, apellido o cédula del actor) y
     * perfil (tipo de usuario del actor).
     */
    @GetMapping
    public PagedResponse<AuditoriaDTO> listarAuditoria(
            @RequestParam(required = false) String tabla,
            @RequestParam(required = false) OperacionAuditoria operacion,
            @RequestParam(required = false) Long usuarioId,
            @RequestParam(required = false) String usuario,
            @RequestParam(required = false) Perfil perfil,
            @RequestParam(required = false) TipoActor tipoActor,
            @RequestParam(required = false) Long filaId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate desde,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate hasta,
            @RequestParam(required = false) String orden,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano
    ) {
        Page<AuditoriaDTO> resultado = auditoriaService.listarAuditoria(
                new AuditoriaFiltro(tabla, operacion, usuarioId, tipoActor, filaId, desde, hasta,
                        ParametrosListado.direccion(orden), usuario, perfil),
                ParametrosListado.paginacion(pagina, tamano)
        );
        return new PagedResponse<>(
                resultado.getContent(), resultado.getNumber(), resultado.getSize(), resultado.getTotalElements()
        );
    }
}
