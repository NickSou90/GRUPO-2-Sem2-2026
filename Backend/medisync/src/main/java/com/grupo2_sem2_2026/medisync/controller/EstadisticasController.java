package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.ReservasMesDTO;
import com.grupo2_sem2_2026.medisync.service.EstadisticasService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.util.List;

/**
 * API REST de estadísticas del administrador (el acceso por rol lo exige
 * {@code WebSecurityConfig} sobre {@code /api/estadisticas/**}).
 */
@RestController
@RequestMapping("/api/estadisticas")
public class EstadisticasController {

    private final EstadisticasService estadisticasService;

    public EstadisticasController(EstadisticasService estadisticasService) {
        this.estadisticasService = estadisticasService;
    }

    /** GET /api/estadisticas/reservas-por-mes?anio=2026 — RF-32 (año actual si se omite). */
    @GetMapping("/reservas-por-mes")
    public List<ReservasMesDTO> reservasPorMes(@RequestParam(required = false) Integer anio) {
        return estadisticasService.reservasPorMes(anio == null ? LocalDate.now().getYear() : anio);
    }
}
