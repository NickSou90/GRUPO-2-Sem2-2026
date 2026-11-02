package com.grupo2_sem2_2026.medisync.model;

import org.junit.jupiter.api.Test;

import java.time.LocalTime;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class TurnoSemanalTest {

    @Test
    void getHorasCalculaGrillaDe30Minutos() {
        TurnoSemanal turno = new TurnoSemanal();
        turno.setHoraInicio(LocalTime.of(9, 0));
        turno.setHoraFin(LocalTime.of(12, 0));

        List<LocalTime> horas = turno.getHoras();

        assertEquals(6, horas.size());
        assertEquals(List.of(
                LocalTime.of(9, 0),
                LocalTime.of(9, 30),
                LocalTime.of(10, 0),
                LocalTime.of(10, 30),
                LocalTime.of(11, 0),
                LocalTime.of(11, 30)
        ), horas);
    }

    @Test
    void getHorasConInicioYFinIntermedios() {
        TurnoSemanal turno = new TurnoSemanal();
        turno.setHoraInicio(LocalTime.of(9, 30));
        turno.setHoraFin(LocalTime.of(11, 0));

        List<LocalTime> horas = turno.getHoras();

        assertEquals(3, horas.size());
        assertEquals(List.of(
                LocalTime.of(9, 30),
                LocalTime.of(10, 0),
                LocalTime.of(10, 30)
        ), horas);
    }

    @Test
    void getHorasConFranjaVaciaODesordenadaDevuelveListaVacia() {
        TurnoSemanal turno = new TurnoSemanal();
        turno.setHoraInicio(LocalTime.of(12, 0));
        turno.setHoraFin(LocalTime.of(12, 0));
        assertTrue(turno.getHoras().isEmpty());

        turno.setHoraInicio(LocalTime.of(13, 0));
        turno.setHoraFin(LocalTime.of(12, 0));
        assertTrue(turno.getHoras().isEmpty());

        turno.setHoraInicio(null);
        assertTrue(turno.getHoras().isEmpty());
    }

    @Test
    void getHorasDisponiblesDescuentaReservasActivasYExactas() {
        TurnoSemanal turno = new TurnoSemanal();
        turno.setHoraInicio(LocalTime.of(9, 0));
        turno.setHoraFin(LocalTime.of(11, 0)); // 09:00, 09:30, 10:00, 10:30

        ReservaOrden reservada = new ReservaOrden();
        reservada.setHora(LocalTime.of(9, 0));
        reservada.setEstado(EstadoReserva.RESERVADO);

        ReservaOrden cancelada = new ReservaOrden();
        cancelada.setHora(LocalTime.of(9, 30));
        cancelada.setEstado(EstadoReserva.CANCELADO);

        ReservaOrden emitida = new ReservaOrden();
        emitida.setHora(LocalTime.of(10, 0));
        emitida.setEstado(EstadoReserva.EMITIDO);

        ReservaOrden fueraDeGrilla = new ReservaOrden();
        fueraDeGrilla.setHora(LocalTime.of(8, 30));
        fueraDeGrilla.setEstado(EstadoReserva.RESERVADO);

        List<LocalTime> disponibles = turno.getHorasDisponibles(List.of(
                reservada, cancelada, emitida, fueraDeGrilla
        ));

        // 09:00 (ocupada) y 10:00 (emitida) se descuentan.
        // 09:30 (cancelada) y 10:30 (libre) quedan disponibles.
        assertEquals(List.of(
                LocalTime.of(9, 30),
                LocalTime.of(10, 30)
        ), disponibles);
    }
}
