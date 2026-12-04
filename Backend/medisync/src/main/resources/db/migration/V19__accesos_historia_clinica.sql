-- =============================================================================
-- MediSync · V19 · Registro de accesos a la historia clínica
--
-- La auditoría de V5 registra escrituras; esta tabla registra LECTURAS: cada vez
-- que alguien que no es el propio paciente abre su historia clínica, sus
-- antecedentes o el detalle de una consulta, y también los intentos denegados.
-- La historia clínica es reservada (Ley 18.335 art. 18) y sin este registro no
-- se puede investigar un acceso indebido ni contarle al paciente quién la vio.
-- Ver docs/cumplimiento-normativo.md (punto 7) y docs/api/accesos-historia-clinica.md.
--
-- Decisiones:
--   * Sin FKs: el registro no depende de que el usuario, el paciente o la
--     consulta sigan existiendo (misma idea que auditoria.usuario_id_original).
--   * Sin trigger de auditoría: es un registro en sí, como public.auditoria
--     (AuditoriaTriggerIntegrationTest la excluye del invariante de V5).
--   * Lo escribe el backend después de responder la lectura, en su propia
--     transacción (RegistroAccesosHistoriaClinicaService).
-- =============================================================================

create table public.acceso_historia_clinica (
    id          bigint generated always as identity primary key,
    fecha       timestamptz not null default now(),
    id_usuario  bigint      not null,
    perfil      varchar(20) not null
        check (perfil in ('PACIENTE', 'MEDICO', 'FUNCIONARIO', 'ADMINISTRADOR')),
    -- nulo solo si se pidió una consulta que no existe
    id_paciente bigint,
    recurso     varchar(15) not null check (recurso in ('HISTORIA', 'ANTECEDENTES', 'CONSULTA')),
    -- solo para recurso = CONSULTA
    id_consulta bigint,
    permitido   boolean     not null,
    constraint acceso_hc_consulta_ck check ((recurso = 'CONSULTA') = (id_consulta is not null)),
    constraint acceso_hc_paciente_ck check (id_paciente is not null or recurso = 'CONSULTA')
);

comment on table public.acceso_historia_clinica is
    'Lecturas de historias clínicas por terceros (y los intentos denegados), V19.';

create index acceso_hc_paciente_fecha_idx on public.acceso_historia_clinica (id_paciente, fecha desc);
create index acceso_hc_usuario_fecha_idx on public.acceso_historia_clinica (id_usuario, fecha desc);
create index acceso_hc_fecha_idx on public.acceso_historia_clinica (fecha desc);

-- Misma política que el resto: solo el backend accede a la base.
alter table public.acceso_historia_clinica enable row level security;
revoke all on public.acceso_historia_clinica from anon, authenticated;
