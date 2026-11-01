-- Lo mínimo que las migraciones esperan del entorno de Supabase y que un PostgreSQL
-- común no trae:
--   * el esquema "extensions" (V1 instala btree_gist ahí),
--   * auth.users (V1 lo referencia desde usuario.auth_id),
--   * los roles anon y authenticated (V1 les revoca permisos).
create schema if not exists extensions;
create schema if not exists auth;
create table if not exists auth.users (id uuid primary key);
create role anon nologin;
create role authenticated nologin;
