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

- Los tres van en un `backup-<fecha>.tar.gz`, que se **cifra** (AES-256, con la clave del secret
  `BACKUP_PASSPHRASE`) y se guarda como `backup-<fecha>.tar.gz.enc`, *artifact* de la ejecución. El
  workflow comprueba que el archivo cifrado se puede abrir antes de subirlo, y nunca sube la copia
  sin cifrar.
- GitHub borra cada artifact a los 7 días, así que siempre hay como máximo 7 copias.
- El repositorio es privado: solo los integrantes del grupo pueden descargar los backups. Contienen
  historias clínicas y otros datos personales (ley 18.331), por eso van cifrados: aunque alguien
  consiguiera el archivo, sin la clave no puede leerlo. Igual no se comparten fuera del grupo ni se
  suben a otro lado. Ver [cumplimiento-normativo.md](cumplimiento-normativo.md), punto 8.

## Configuración (una sola vez)

Cargar dos secrets de Actions en el repositorio: **Settings → Secrets and variables → Actions → New
repository secret**. Hace falta permiso de administrador del repositorio.

| Nombre | Valor |
|---|---|
| `SUPABASE_DB_URL` | URI del **Session pooler** de Supabase (**Connect → Session pooler**), con la contraseña de la base |
| `BACKUP_PASSPHRASE` | Clave para cifrar los backups: **20 caracteres o más**, generada al azar (por ejemplo, con un gestor de contraseñas) |

Sobre `BACKUP_PASSPHRASE`:
- **Guardarla también fuera de GitHub**, en un lugar que el grupo pueda consultar (un gestor de
  contraseñas compartido o similar). GitHub no deja volver a ver un secret: si se pierde la clave,
  los backups ya guardados no se pueden abrir.
- Sin este secret el workflow **falla a propósito** en el primer paso: es preferible no tener backup
  ese día a guardar datos de salud sin cifrar.
- Si se cambia la clave, los backups anteriores siguen abriéndose con la clave vieja (hasta que
  GitHub los borre a los 7 días).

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
| `Falta el secret BACKUP_PASSPHRASE o tiene menos de 20 caracteres` | Cargar o alargar la clave de cifrado |
| `password authentication failed` | Cambió la contraseña de la base; actualizar el secret |
| `Network is unreachable` / timeout | Se cargó la conexión directa en lugar del Session pooler |

## Restaurar un backup

1. En **Actions → Backup diario**, abrir la ejecución del día deseado y descargar el artifact.
2. Descomprimirlo y descifrarlo (PowerShell). Hace falta la clave `BACKUP_PASSPHRASE`; `openssl`
   viene incluido con Git para Windows, no hay que instalar nada:

   ```powershell
   Expand-Archive .\backup-2026-11-18T0530Z.zip -DestinationPath .\restauracion
   $env:BACKUP_PASSPHRASE = "<clave de cifrado de los backups>"
   & "C:\Program Files\Git\usr\bin\openssl.exe" enc -d -aes-256-cbc -pbkdf2 -iter 600000 `
     -pass env:BACKUP_PASSPHRASE `
     -in .\restauracion\backup-2026-11-18T0530Z.tar.gz.enc `
     -out .\restauracion\backup-2026-11-18T0530Z.tar.gz
   Remove-Item Env:BACKUP_PASSPHRASE
   tar -xzf .\restauracion\backup-2026-11-18T0530Z.tar.gz -C .\restauracion
   ```

   Si la clave es incorrecta, `openssl` responde `bad decrypt` y no genera un archivo válido.
   Al terminar la restauración, borrar la carpeta `restauracion`: tiene los datos sin cifrar.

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
