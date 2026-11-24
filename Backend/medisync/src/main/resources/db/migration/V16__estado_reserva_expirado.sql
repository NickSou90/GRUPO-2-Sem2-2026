-- Estado EXPIRADO de la reserva: la reserva RESERVADO cuyo plazo de presentación en
-- ventanilla (15 min antes de la consulta, RN-06) venció sin emitirse pasa a EXPIRADO.
-- V1 definió un CHECK anónimo sobre estado (nombre por defecto de PostgreSQL).
alter table public.reserva_orden drop constraint reserva_orden_estado_check;

alter table public.reserva_orden
    add constraint reserva_orden_estado_check
    check (estado in ('RESERVADO', 'EMITIDO', 'CANCELADO', 'EXPIRADO'));
