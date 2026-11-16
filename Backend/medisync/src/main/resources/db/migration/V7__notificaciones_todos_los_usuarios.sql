-- =============================================================================
-- MediSync · V7 · Notificaciones de la interfaz para todos los usuarios
--
-- Antes solo los pacientes tenían notificaciones en la interfaz. Ahora todos
-- los perfiles las ven en la campana de la barra superior, con título y estado
-- de leída.
--
-- Cambios solo ADITIVOS, para no romper el código que todavía no conoce estas
-- columnas (otras ramas contra la misma base): id_paciente se conserva y solo
-- deja de ser obligatoria; las columnas nuevas son opcionales o tienen valor
-- por defecto.
--
-- Completa filas existentes (destinatario y título): el trigger de auditoría
-- (V5) exige un actor, por eso se declara el de la migración.
-- =============================================================================
select set_config('app.actor_sistema', 'MIGRACION_V7', true);

-- Destinatario de la notificación (cualquier perfil). Las filas viejas, y las
-- que cree código anterior a esta versión, solo traen id_paciente: las
-- consultas toman coalesce(id_usuario, id_paciente).
alter table public.notificacion
    add column id_usuario bigint references public.usuario (id);

update public.notificacion set id_usuario = id_paciente where id_usuario is null;

create index notificacion_usuario_idx on public.notificacion (id_usuario);

-- Avisos que no son de un paciente (p. ej. «te enviamos un enlace a tu correo»)
alter table public.notificacion alter column id_paciente drop not null;

-- Título (el mismo asunto del correo) y estado de leída en la interfaz.
alter table public.notificacion add column titulo text;
alter table public.notificacion add column leida boolean not null default false;

-- Títulos de las notificaciones ya existentes, según su origen.
update public.notificacion set titulo = 'Recordatorio de consulta'
    where titulo is null and id_reserva is not null;
update public.notificacion set titulo = 'Nuevo pase otorgado'
    where titulo is null and id_consulta is not null and mensaje like 'Se le otorgó un pase%';
update public.notificacion set titulo = 'Nueva consulta en su historia clínica'
    where titulo is null and id_consulta is not null;

-- Restricción 26: se origina en una reserva o en una consulta, nunca en ambas.
-- Los avisos de cuenta (activación, recuperación de contraseña) no tienen
-- ninguna de las dos.
alter table public.notificacion drop constraint notificacion_origen_ck;
alter table public.notificacion
    add constraint notificacion_origen_ck check (num_nonnulls(id_reserva, id_consulta) <= 1);

-- Toda notificación tiene destinatario.
alter table public.notificacion
    add constraint notificacion_destinatario_ck check (num_nonnulls(id_usuario, id_paciente) >= 1);
