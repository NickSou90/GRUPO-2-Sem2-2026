-- =============================================================================
-- MediSync · V15 · Canales que usa cada paciente (estadísticas del administrador)
--
-- usa_web / usa_movil: el paciente inició sesión al menos una vez desde la web /
-- la app móvil (header X-Canal del login). Se marcan una sola vez (false → true),
-- así un login repetido no vuelve a escribir la fila ni genera auditoría.
--
-- Datos previos: no había registro del canal. Se toma como uso de la app móvil
-- tener un token FCM registrado (solo la app móvil lo registra). El uso de la web
-- anterior a esta versión no se puede reconstruir: se irá marcando en los logins.
-- =============================================================================
alter table public.paciente
    add column usa_web   boolean not null default false,
    add column usa_movil boolean not null default false;

-- El UPDATE pasa por trg_auditoria (V5): necesita actor.
select set_config('app.actor_sistema', 'MIGRACION_V15', true);

update public.paciente p
set usa_movil = true
where exists (select 1 from public.token_fcm t where t.id_paciente = p.id);
