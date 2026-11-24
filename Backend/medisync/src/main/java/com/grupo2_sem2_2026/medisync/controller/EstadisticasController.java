package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.OcupacionCuposDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservasCanceladasDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservasMesDTO;
import com.grupo2_sem2_2026.medisync.dto.UsoCanalesDTO;
import com.grupo2_sem2_2026.medisync.service.EstadisticasService;
import org.springframework.format.annotation.DateTimeFormat;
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

    /** GET /api/estadisticas/reservas-canceladas?desde=2026-01-01&hasta=2026-12-31 — canceladas frente al total. */
    @GetMapping("/reservas-canceladas")
    public ReservasCanceladasDTO reservasCanceladas(
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate desde,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate hasta
    ) {
        return estadisticasService.reservasCanceladas(desde, hasta);
    }

    /** GET /api/estadisticas/ocupacion-cupos?desde=2026-01-01&hasta=2026-12-31 — cupos reservados frente a ofrecidos. */
    @GetMapping("/ocupacion-cupos")
    public OcupacionCuposDTO ocupacionCupos(
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate desde,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate hasta
    ) {
        return estadisticasService.ocupacionCupos(desde, hasta);
    }

    /** GET /api/estadisticas/uso-canales — pacientes que usan la web, la app móvil, las dos o ninguna. */
    @GetMapping("/uso-canales")
    public UsoCanalesDTO usoCanales() {
        return estadisticasService.usoCanales();
    }
}
