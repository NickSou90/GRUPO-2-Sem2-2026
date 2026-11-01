-- =============================================================================
-- MediSync · V4 · Número de orden único solo entre reservas no canceladas
-- La restricción 16 de V1 hacía único (id_turno, fecha, numero) incluyendo las
-- reservas canceladas: el número de una cancelación quedaba ocupado para siempre y
-- el turno terminaba entregando números mayores que su cupo (con cupo 2, tras una
-- cancelación se entregaba el 3). El cupo (RN-04) cuenta solo las reservas activas,
-- así que el número también debe poder reutilizarse al cancelar.
-- La unicidad pasa a ser parcial: dos reservas activas del mismo turno y fecha no
-- pueden compartir número; una cancelada no cuenta.
-- =============================================================================

alter table public.reserva_orden
    drop constraint reserva_turno_fecha_numero_uk;

create unique index reserva_turno_fecha_numero_uk
    on public.reserva_orden (id_turno, fecha, numero)
    where estado <> 'CANCELADO';
