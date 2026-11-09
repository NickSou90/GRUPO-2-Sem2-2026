-- =============================================================================
-- MediSync · V5 · Auditoría de cambios (INSERT / UPDATE / DELETE)
--
-- Quién cambió qué: cada escritura sobre una tabla de negocio de public queda
-- registrada en public.auditoria con el actor que la originó.
--
-- CÓMO SE CONOCE EL ACTOR
--   El backend (UsuarioAuditoriaAspect) ejecuta, dentro de la misma transacción y
--   conexión que hará la escritura y antes de ella, con is_local = true:
--     * usuario autenticado:  set_config('app.usuario_id',    '<public.usuario.id>', true)
--     * proceso del sistema:  set_config('app.actor_sistema', '<NOMBRE_PROCESO>',    true)
--   El valor muere al terminar la transacción (no queda en la conexión del pool).
--   app.usuario_id es contexto de aplicación, NO una identidad autenticada por
--   PostgreSQL: la base la usan solo el backend (credenciales compartidas) y no
--   sustituye a la autenticación ni a la autorización de la API.
--
-- POLÍTICA DE ACTOR AUSENTE
--   * Sin ninguno de los dos valores la escritura se RECHAZA (SQLSTATE 28000).
--   * Con los dos a la vez, o con un app.usuario_id que no sea un entero positivo, se
--     RECHAZA (22023). Un id numérico que no exista en usuario lo rechaza la FK.
--   * Escrituras legítimas del sistema: tipo_actor = 'SISTEMA', usuario_id nulo y
--     proceso_sistema con el nombre del proceso. Hoy: REGISTRO_PACIENTE (RF-07,
--     registro público), ACTIVACION_CUENTA (RF-27, enlace de un solo uso) y
--     RECORDATORIOS (RF-35, tarea programada).
--   * Las migraciones posteriores que escriban datos de negocio deben abrir con:
--       select set_config('app.actor_sistema', 'MIGRACION_V<n>', true);
--     (Flyway ejecuta cada migración en su transacción.) V1 a V4 no cambian: corrieron
--     antes de que existieran los triggers.
--
-- CASCADAS: ON DELETE CASCADE ejecuta los triggers de las filas dependientes dentro de la
-- transacción del DELETE original; heredan el mismo actor.
--
-- CÓMO AUDITAR UNA TABLA NUEVA: la función es común pero el trigger se instala por tabla.
-- En la migración que crea la tabla (con clave primaria, obligatoria):
--     create trigger trg_auditoria
--         after insert or update or delete on public.<tabla>
--         for each row execute function public.auditar_cambio();
-- Para no copiar columnas sensibles, se pasan como argumentos las que se omiten de
-- datos_anteriores / datos_nuevos (ver consulta más abajo).
--
-- FUERA DE LA AUDITORÍA (decisión documentada)
--   * public.auditoria (evita recursión) y flyway_schema_history (infraestructura).
--   * Esquemas auth, storage y extensions: son de Supabase, no de esta aplicación. Ojo:
--     Supabase actualiza usuario.auth_id (ON DELETE SET NULL) sin pasar por el backend;
--     esa escritura quedará rechazada por no tener actor.
--   * TRUNCATE (los triggers por fila no lo ven; no lo usa la aplicación).
--   * UPDATE sin cambios reales (fila idéntica): no se registra.
--
-- FK DEL ACTOR: usuario_id es FK a usuario(id) con ON DELETE SET NULL, para no impedir la baja
-- física de usuarios (RF-34, RN-09). El id original se conserva en usuario_id_original (sin FK)
-- y así la trazabilidad no depende de que el usuario siga existiendo.
--
-- Esta migración no se edita una vez aplicada: cualquier cambio va en una V nueva.
-- =============================================================================

create table public.auditoria (
    id                  bigint generated always as identity primary key,
    fecha_registro      timestamptz  not null default now(),
    esquema             varchar(63)  not null,
    tabla               varchar(63)  not null,
    operacion           varchar(6)   not null check (operacion in ('INSERT', 'UPDATE', 'DELETE')),
    -- clave primaria de la fila afectada, genérica: {"id": 7} o {"id_medico": 1, "id_especialidad": 2}
    fila_id             jsonb        not null,
    tipo_actor          varchar(7)   not null check (tipo_actor in ('USUARIO', 'SISTEMA')),
    usuario_id          bigint references public.usuario (id) on delete set null,
    usuario_id_original bigint,
    proceso_sistema     varchar(100),
    datos_anteriores    jsonb,
    datos_nuevos        jsonb,
    constraint auditoria_datos_ck check (
        (operacion = 'INSERT' and datos_anteriores is null     and datos_nuevos is not null) or
        (operacion = 'UPDATE' and datos_anteriores is not null and datos_nuevos is not null) or
        (operacion = 'DELETE' and datos_anteriores is not null and datos_nuevos is null)
    ),
    -- USUARIO: id siempre conocido (usuario_id pasa a nulo solo si el usuario se borra);
    -- SISTEMA: sin usuario y con el nombre del proceso.
    constraint auditoria_actor_ck check (
        (tipo_actor = 'USUARIO' and usuario_id_original is not null and proceso_sistema is null
            and (usuario_id is null or usuario_id = usuario_id_original))
        or
        (tipo_actor = 'SISTEMA' and usuario_id is null and usuario_id_original is null
            and proceso_sistema is not null)
    )
);
comment on table public.auditoria is
    'Registro de INSERT/UPDATE/DELETE sobre las tablas de negocio, con el actor que los originó (V5).';
comment on column public.auditoria.usuario_id is
    'Actor humano: FK a usuario(id). Pasa a nulo si el usuario se borra; ver usuario_id_original.';

create index auditoria_usuario_idx on public.auditoria (usuario_id) where usuario_id is not null;
create index auditoria_tabla_fecha_idx on public.auditoria (tabla, fecha_registro desc);

-- Misma política de seguridad que V1: solo el backend accede a la base.
alter table public.auditoria enable row level security;
revoke all on public.auditoria from anon, authenticated;

-- -----------------------------------------------------------------------------
-- Función de trigger común. Argumentos opcionales (TG_ARGV): columnas a omitir de
-- los datos guardados.
-- -----------------------------------------------------------------------------
create function public.auditar_cambio() returns trigger
language plpgsql
set search_path = pg_catalog, public
as $$
declare
    v_usuario_txt text := nullif(btrim(current_setting('app.usuario_id', true)), '');
    v_sistema     text := nullif(btrim(current_setting('app.actor_sistema', true)), '');
    v_usuario     bigint;
    v_fila        jsonb;
    v_pk          jsonb;
    v_anteriores  jsonb;
    v_nuevos      jsonb;
begin
    -- La propia tabla de auditoría nunca se audita (evita recursión).
    if TG_RELID = 'public.auditoria'::regclass then
        return null;
    end if;

    -- Actor: exactamente uno de los dos contextos.
    if v_usuario_txt is not null and v_sistema is not null then
        raise exception 'Auditoría: contexto de actor ambiguo (app.usuario_id y app.actor_sistema)'
            using errcode = '22023';
    elsif v_usuario_txt is not null then
        if v_usuario_txt !~ '^[1-9][0-9]{0,17}$' then
            raise exception 'Auditoría: app.usuario_id inválido: %', v_usuario_txt
                using errcode = '22023';
        end if;
        v_usuario := v_usuario_txt::bigint;
    elsif v_sistema is null then
        raise exception 'Auditoría: escritura sobre %.% sin actor (falta app.usuario_id o app.actor_sistema)',
            TG_TABLE_SCHEMA, TG_TABLE_NAME
            using errcode = '28000';
    end if;

    if TG_OP = 'DELETE' then
        v_fila := to_jsonb(OLD);
    else
        v_fila := to_jsonb(NEW);
    end if;

    -- UPDATE que no cambia nada: no es un cambio.
    if TG_OP = 'UPDATE' and to_jsonb(OLD) = v_fila then
        return NEW;
    end if;

    -- Clave primaria de la fila, sin suponer nombre ni tipo de columna.
    select jsonb_object_agg(a.attname, v_fila -> a.attname::text)
      into v_pk
      from pg_index i
      join pg_attribute a on a.attrelid = i.indrelid and a.attnum = any (i.indkey)
     where i.indrelid = TG_RELID and i.indisprimary;
    if v_pk is null then
        raise exception 'Auditoría: la tabla %.% no tiene clave primaria', TG_TABLE_SCHEMA, TG_TABLE_NAME
            using errcode = '55000';
    end if;

    -- columnas omitidas (argumentos del trigger); sin argumentos TG_ARGV no sirve para restar
    if TG_OP in ('UPDATE', 'DELETE') then
        v_anteriores := to_jsonb(OLD);
        if TG_NARGS > 0 then
            v_anteriores := v_anteriores - TG_ARGV;
        end if;
    end if;
    if TG_OP in ('INSERT', 'UPDATE') then
        v_nuevos := v_fila;
        if TG_NARGS > 0 then
            v_nuevos := v_nuevos - TG_ARGV;
        end if;
    end if;

    insert into public.auditoria (esquema, tabla, operacion, fila_id, tipo_actor, usuario_id,
                                  usuario_id_original, proceso_sistema, datos_anteriores, datos_nuevos)
    values (TG_TABLE_SCHEMA, TG_TABLE_NAME, TG_OP, v_pk,
            case when v_usuario is not null then 'USUARIO' else 'SISTEMA' end,
            v_usuario, v_usuario, v_sistema, v_anteriores, v_nuevos);

    if TG_OP = 'DELETE' then
        return OLD;
    end if;
    return NEW;
end;
$$;

-- -----------------------------------------------------------------------------
-- Triggers: las 15 tablas de negocio de public, sin exclusiones.
-- -----------------------------------------------------------------------------
create trigger trg_auditoria after insert or update or delete on public.usuario
    for each row execute function public.auditar_cambio();
create trigger trg_auditoria after insert or update or delete on public.paciente
    for each row execute function public.auditar_cambio();
create trigger trg_auditoria after insert or update or delete on public.medico
    for each row execute function public.auditar_cambio();
create trigger trg_auditoria after insert or update or delete on public.funcionario
    for each row execute function public.auditar_cambio();
create trigger trg_auditoria after insert or update or delete on public.administrador
    for each row execute function public.auditar_cambio();
create trigger trg_auditoria after insert or update or delete on public.especialidad
    for each row execute function public.auditar_cambio();
create trigger trg_auditoria after insert or update or delete on public.medico_especialidad
    for each row execute function public.auditar_cambio();
create trigger trg_auditoria after insert or update or delete on public.consultorio
    for each row execute function public.auditar_cambio();
create trigger trg_auditoria after insert or update or delete on public.turno_semanal
    for each row execute function public.auditar_cambio();
create trigger trg_auditoria after insert or update or delete on public.reserva_orden
    for each row execute function public.auditar_cambio();
-- consulta: datos clínicos; se omiten del registro (queda quién, cuándo y sobre qué fila)
create trigger trg_auditoria after insert or update or delete on public.consulta
    for each row execute function public.auditar_cambio(
        'motivo', 'diagnostico', 'tratamiento', 'instrucciones_seguimiento', 'otros_datos');
create trigger trg_auditoria after insert or update or delete on public.pase
    for each row execute function public.auditar_cambio();
create trigger trg_auditoria after insert or update or delete on public.notificacion
    for each row execute function public.auditar_cambio();
create trigger trg_auditoria after insert or update or delete on public.anuncio
    for each row execute function public.auditar_cambio();
create trigger trg_auditoria after insert or update or delete on public.anuncio_imagen
    for each row execute function public.auditar_cambio();
