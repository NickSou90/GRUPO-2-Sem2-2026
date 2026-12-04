-- =============================================================================
-- MediSync · V20 · Aceptación de la política de privacidad
--
-- Los datos de salud son sensibles: tratarlos exige consentimiento expreso y por
-- escrito del titular (Ley 18.331, art. 9 y 18), y hay que informarle quién es
-- el responsable, para qué se usan y a quién se comunican (art. 13). El paciente
-- acepta la política al registrarse (RF-07); quien ya tenía cuenta la acepta en
-- su próximo ingreso. Se guarda qué versión aceptó y cuándo, como constancia.
-- Ver docs/cumplimiento-normativo.md, puntos 1, 2 y 10.
--
-- Las dos columnas van juntas: o el paciente no aceptó ninguna versión (nulas),
-- o aceptó una en una fecha. paciente ya tiene trigger de auditoría (V5): queda
-- registrado quién aceptó y cuándo.
-- =============================================================================

alter table public.paciente
    add column privacidad_version     varchar(20),
    add column privacidad_aceptada_en timestamptz,
    add constraint paciente_privacidad_ck check (
        (privacidad_version is null) = (privacidad_aceptada_en is null)
    );

comment on column public.paciente.privacidad_version is
    'Versión de la política de privacidad que aceptó el paciente (V20); nula si nunca aceptó.';
comment on column public.paciente.privacidad_aceptada_en is
    'Cuándo aceptó esa versión (V20).';
