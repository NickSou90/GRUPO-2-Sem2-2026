# Despliegue en Render

Backend y front web se publican en Render desde la rama `main`, cada uno como un servicio
aparte. La app Android no se publica en Render: se compila apuntando a la URL del backend.

| Servicio | Tipo en Render | Carpeta | Se publica cuando cambia |
|---|---|---|---|
| Backend | Web Service (Docker) | `Backend/medisync` | `Backend/medisync/**` en `main` |
| Front web | Static Site | `Frontend/medisync` | `Frontend/medisync/**` en `main` |

## Front web (Static Site)

Render no trae Flutter. El script [`Frontend/medisync/render-build.sh`](../Frontend/medisync/render-build.sh)
descarga la versión fijada (3.47.9) y compila con `flutter build web`.

Configuración del servicio (**New → Static Site**, repositorio del grupo):

| Campo | Valor |
|---|---|
| Branch | `main` |
| Root Directory | `Frontend/medisync` |
| Build Command | `bash render-build.sh` |
| Publish Directory | `build/web` |
| Auto-Deploy | On Commit |
| Build Filters → Included Paths | `Frontend/medisync/**` |

Variables de entorno del Static Site:

| Variable | Valor |
|---|---|
| `API_BASE_URL` | URL del backend, p. ej. `https://medisync-backend-y74g.onrender.com` (sin `/` final) |
| `FLUTTER_VERSION` | Opcional. Por defecto `3.47.9`; cambiarla solo si el equipo actualiza Flutter |

En **Redirects/Rewrites** agregar una regla para que los enlaces de los correos
(`/restablecer-password?token=…`, `/activar-cuenta?token=…`) abran la app en lugar de dar 404:

| Source | Destination | Action |
|---|---|---|
| `/*` | `/index.html` | Rewrite |

El build tarda varios minutos porque descarga Flutter en cada deploy.

## Backend: base de datos (Supabase)

Desde el 2026-11-30 la base está en un proyecto de Supabase en **East US (North Virginia,
`us-east-1`)**, la misma región que el backend en Render. Antes estaba en São Paulo y cada consulta
sumaba ~120 ms de ida y vuelta entre continentes.

| Variable | Valor |
|---|---|
| `DB_URL` | `jdbc:postgresql://<host-del-pooler>:5432/postgres?sslmode=require`: **Connect → Type JDBC → Session pooler**, copiando el host tal cual (p. ej. `aws-2-us-east-1.pooler.supabase.com`; el número de `aws-N` depende del proyecto) |
| `DB_USER` | `postgres.<project-ref>` |
| `DB_PASSWORD` | Contraseña de la base |
| `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SECRET_KEY` | Del mismo proyecto (Project Settings → API Keys) |

- Tiene que ser el **Session pooler** (5432). La conexión directa (`db.<ref>.supabase.co`) es solo
  IPv6 y Render no la alcanza.
- Si el log del deploy muestra `SSL error: Remote host terminated the handshake` o `Broken pipe` al
  abrir la primera conexión, es la CPU del plan gratis: el primer saludo SSL tarda más de lo que
  espera el pooler. `spring.flyway.connect-retries` en `application.properties` reintenta hasta que
  entra; no hace falta cambiar variables.
- Un proyecto nuevo de Supabase se arma así: Flyway crea las tablas al primer arranque del backend;
  a mano en el panel van Auth (*Email provider* activado, *Confirm email* desactivado, *Site URL* y
  *Redirect URLs* con la URL del front) y los buckets `anuncios` (público) y `perfiles` (privado).
- El backup diario usa su propio secret (`SUPABASE_DB_URL`, ver [backups.md](backups.md)): al cambiar
  de proyecto hay que actualizarlo también.

## Backend: arranque de la JVM

El `Dockerfile` fija `JAVA_OPTS="-XX:MaxRAMPercentage=75 -XX:TieredStopAtLevel=1"`:

- `MaxRAMPercentage=75`: la JVM usa como máximo el 75 % de los 512 MB del plan gratis.
- `TieredStopAtLevel=1`: solo el compilador JIT rápido (C1). Con 0,1 CPU, el optimizador C2 dejaba
  la app unas 2,5 veces más lenta durante los primeros minutos tras cada arranque. Medido el
  2026-12-06: ahora calienta en segundos y los pedidos quedan en ~200 ms, que es la red
  Uruguay ↔ Virginia.

No hace falta cargar `JAVA_OPTS` en Render. Si se carga, reemplaza el valor completo del
`Dockerfile`, así que tiene que incluir las dos opciones.

## Backend: variables que dependen del front

En el Web Service del backend, una vez creado el Static Site:

| Variable | Valor | Para qué |
|---|---|---|
| `FRONT_URL` | URL del Static Site, p. ej. `https://medisync-front.onrender.com` | Los enlaces de los correos de activación y de recuperación de contraseña apuntan a esta URL |
| `MEDISYNC_CORS_ORIGINS` | `https://medisync-front.onrender.com,http://localhost:3000` | Orígenes desde los que el navegador puede llamar a la API, separados por comas |

Con `MEDISYNC_CORS_ORIGINS` cargada, el backend acepta **solo** esos orígenes. `http://localhost:3000`
queda incluido para que el equipo pueda correr el front en su máquina contra el backend de Render
(`flutter run -d chrome --web-port=3000 --dart-define=API_BASE_URL=<URL del backend>`). Quien use
otro puerto tiene que agregarlo a la lista.

## App Android (APK)

La APK no se publica en Render, pero depende del front publicado: el enlace del correo de
recuperación (`/restablecer-password?token=…`) se abre en la app solo si Android verifica el dominio
contra [`web/.well-known/assetlinks.json`](../Frontend/medisync/web/.well-known/assetlinks.json),
que se publica con el Static Site. Si la verificación falla, el enlace se abre en el navegador.

### Keystore del grupo

El release se firma con el keystore del grupo. Esa firma es la que figura en `assetlinks.json`.
Son dos archivos que **no están en el repo** (los ignora `android/.gitignore`) y se pasan por privado:

| Archivo | Dónde va |
|---|---|
| `medisync-release.jks` | `Frontend/medisync/android/` |
| `key.properties` | `Frontend/medisync/android/` (tiene la contraseña) |

Sin ellos la APK compila igual, firmada con la clave debug de la máquina, pero el enlace del correo
se abre en el navegador. Si se pierden todas las copias hay que generar otro keystore, cambiar la
huella SHA-256 en `assetlinks.json` y reinstalar la app en todos los celulares.

### Compilar e instalar

Desde `Frontend/medisync`, con Android SDK y los dos archivos en su lugar:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://medisync-backend-y74g.onrender.com
```

Sin `--dart-define=API_BASE_URL` la app apunta a `http://localhost:8080`. La APK queda en
`build\app\outputs\flutter-apk\app-release.apk`.

- Si el celular tiene una versión firmada con otra clave, hay que desinstalarla antes: Android no
  deja actualizar una app con una firma distinta.
- Android verifica el dominio al instalar. El `assetlinks.json` tiene que estar publicado antes:
  `https://medisync-front.onrender.com/.well-known/assetlinks.json` debe devolver el JSON, no la
  página de la app.
- Para comprobar la verificación: `adb shell pm get-app-links com.example.medisync` debe mostrar
  `medisync-front.onrender.com: verified`.

Si cambia el dominio del front o el `applicationId` (`com.example.medisync`), hay que actualizar el
`intent-filter` de `AndroidManifest.xml` y `assetlinks.json`.

## Servidor dormido (plan gratuito)

El backend se apaga tras 15 minutos sin uso y el primer pedido después tarda hasta unos 2 minutos.
El front lo maneja solo (`EstadoServidor`): si pasaron más de 14 minutos desde la última respuesta,
antes del pedido real hace un GET a `/api/anuncios` con un timeout largo y muestra el aviso
"Conectando con el servidor…". No se usa un ping periódico para mantenerlo despierto, porque
consumiría las horas gratuitas del mes.

## Ramas

Render publica lo que llega a `main`. Lo que esté solo en `Frontend` u otra rama no se ve en el
sitio publicado hasta que se mergee a `main`.
