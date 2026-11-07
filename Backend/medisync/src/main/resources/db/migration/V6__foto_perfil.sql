-- =============================================================================
-- MediSync · V6 · Foto de perfil
--
-- usuario.ruta_foto_perfil guarda SOLO la ruta del objeto dentro del bucket privado
-- "perfiles" de Supabase Storage (por ejemplo usuarios/42/<uuid>.png). Nunca una URL:
-- las URLs firmadas caducan y las genera el backend al leer. Nulo = sin foto.
-- Solo agrega una columna nula: no escribe filas, así que no necesita actor de auditoría.
-- =============================================================================
alter table public.usuario add column ruta_foto_perfil varchar(255);

comment on column public.usuario.ruta_foto_perfil is
    'Ruta del objeto en el bucket privado perfiles de Supabase Storage. Nulo si no tiene foto.';
