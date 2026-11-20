-- V9 a V11 ya están aplicadas; la preferencia se agrega en una versión nueva.
-- Conserva los correos para pacientes existentes y nuevas altas del padrón.
-- Solo afecta avisos automáticos; activación y recuperación siguen disponibles.
alter table public.paciente
    add column notificaciones_email boolean not null default true;
