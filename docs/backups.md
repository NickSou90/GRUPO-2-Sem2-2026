# Backups de la base de datos (RF-36)

> RF-36: El sistema debe generar un backup completo diario de la base de datos, manteniendo copias de
> hasta 7 días previos a la fecha.

El backup lo hace el workflow [`backup-diario.yml`](../.github/workflows/backup-diario.yml) de GitHub
Actions, no el backend. En el plan gratuito de Render el backend se duerme tras 15 minutos sin uso y
una tarea programada de madrugada casi nunca correría. El plan gratuito de Supabase tampoco ofrece
backups diarios descargables.

## Cómo funciona

- Corre todos los días a las 02:30 (hora de Uruguay) y también se puede lanzar a mano.
- Usa `supabase db dump`, la herramienta oficial de Supabase, y genera tres archivos:

| Archivo | Contenido |
|---|---|
| `roles.sql` | Roles de la base creados por el proyecto |
| `schema.sql` | Esquema: tablas, índices, funciones, políticas |
| `data.sql` | Datos de todas las tablas, incluidos los usuarios de Supabase Auth y el historial de Flyway |

- Los tres van en un `backup-<fecha>.tar.gz`, guardado como *artifact* de la ejecución.
- GitHub borra cada artifact a los 7 días, así que siempre hay como máximo 7 copias.
- El repositorio es privado: solo los integrantes del grupo pueden descargar los backups. Contienen
  datos personales (ley 18.331), así que no se comparten fuera del grupo ni se suben a otro lado.

## Configuración (una sola vez)

Cargar un secret de Actions en el repositorio: **Settings → Secrets and variables → Actions → New
repository secret**. Hace falta permiso de administrador del repositorio.

| Nombre | Valor |
|---|---|
| `SUPABASE_DB_URL` | URI del **Session pooler** de Supabase (**Connect → Session pooler**), con la contraseña de la base |

- Tiene que ser el *Session pooler*, no la conexión directa: los runners de GitHub no tienen IPv6 y
  la conexión directa de Supabase solo responde por IPv6.
- Si la contraseña tiene caracteres especiales (`@`, `:`, `/`, `#`, `%`…), van codificados en la URI
  (por ejemplo, `@` → `%40`).
- El secret no se guarda en el repositorio ni se ve en los logs.

Después de cargarlo, correr el workflow una vez a mano (**Actions → Backup diario → Run workflow**)
y comprobar que termina en verde y que el artifact se descarga.

## Si falla

GitHub avisa por correo a quien tenga activadas las notificaciones de Actions. Causas habituales:

| Mensaje | Causa |
|---|---|
| `Falta el secret SUPABASE_DB_URL` | El secret no está cargado o tiene otro nombre |
| `password authentication failed` | Cambió la contraseña de la base; actualizar el secret |
| `Network is unreachable` / timeout | Se cargó la conexión directa en lugar del Session pooler |

## Restaurar un backup

1. En **Actions → Backup diario**, abrir la ejecución del día deseado y descargar el artifact.
2. Descomprimirlo (PowerShell):

   ```powershell
   Expand-Archive .\backup-2026-11-18T0530Z.zip -DestinationPath .\restauracion
   tar -xzf .\restauracion\backup-2026-11-18T0530Z.tar.gz -C .\restauracion
   ```

3. Restaurar en un proyecto de Supabase **nuevo o vacío**, nunca encima de la base en uso. Hace falta
   `psql` (cliente de PostgreSQL) y la URI del Session pooler del proyecto destino:

   ```powershell
   $env:DESTINO = "<URI del Session pooler del proyecto destino>"
   cd .\restauracion\backup-2026-11-18T0530Z
   psql --single-transaction --variable ON_ERROR_STOP=1 `
     --file roles.sql --file schema.sql `
     --command "SET session_replication_role = replica" `
     --file data.sql --dbname $env:DESTINO
   ```

   `session_replication_role = replica` desactiva triggers y claves foráneas mientras se cargan los
   datos, para que el orden de las tablas no importe.

4. Apuntar el backend al proyecto restaurado: actualizar en Render `DB_URL`, `DB_USER`,
   `DB_PASSWORD`, `SUPABASE_URL`, `SUPABASE_ANON_KEY` y `SUPABASE_SECRET_KEY` con los del proyecto
   nuevo.
