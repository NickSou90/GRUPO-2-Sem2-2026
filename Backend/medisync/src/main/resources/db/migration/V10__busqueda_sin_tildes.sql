-- =============================================================================
-- MediSync · V10 · Búsquedas sin distinguir mayúsculas ni tildes
--
-- Los filtros de texto (nombre/apellido/correo de usuarios, nombre de
-- especialidad, paciente y médico en pendientes de emisión) deben encontrar
-- "Vélez" al buscar "velez", "VELEZ" o "vélez", y viceversa.
--
-- unaccent es una extensión estándar de PostgreSQL (contrib) y Supabase la
-- ofrece; va en el esquema extensions, igual que btree_gist en V1.
--
-- normalizar_busqueda(texto) = minúsculas + sin tildes (á→a, ü→u, ñ→n, ...).
-- Se aplica a los dos lados de la comparación (columna y texto buscado), así
-- las reglas son siempre las mismas. Es IMMUTABLE (la versión de un argumento
-- de unaccent no lo es) para poder usarla en índices si algún día hace falta.
-- search_path vacío: todo va calificado y no depende de la sesión.
--
-- No escribe filas: no necesita actor de auditoría.
-- Esta migración no se edita una vez aplicada: cualquier cambio va en una V nueva.
-- =============================================================================

create extension if not exists unaccent with schema extensions;

create or replace function public.normalizar_busqueda(texto text)
returns text
language sql
immutable
parallel safe
set search_path = ''
as $$
    select pg_catalog.lower(extensions.unaccent('extensions.unaccent'::regdictionary, texto))
$$;

-- Solo la usa el backend (dueño de la base); la Data API está apagada.
revoke all on function public.normalizar_busqueda(text) from public, anon, authenticated;
