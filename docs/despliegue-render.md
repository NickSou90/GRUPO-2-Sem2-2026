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

## Servidor dormido (plan gratuito)

El backend se apaga tras 15 minutos sin uso y el primer pedido después tarda hasta unos 2 minutos.
El front lo maneja solo (`EstadoServidor`): si pasaron más de 14 minutos desde la última respuesta,
antes del pedido real hace un GET a `/api/anuncios` con un timeout largo y muestra el aviso
"Conectando con el servidor…". No se usa un ping periódico para mantenerlo despierto, porque
consumiría las horas gratuitas del mes.

## Ramas

Render publica lo que llega a `main`. Lo que esté solo en `Frontend` u otra rama no se ve en el
sitio publicado hasta que se mergee a `main`.
