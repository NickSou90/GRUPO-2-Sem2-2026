# MediSync

Sistema online de reserva de órdenes para una institución de asistencia médica. Proyecto final de la carrera Tecnólogo en Informática, Grupo 2, segundo semestre de 2026.

El paciente reserva un número con un médico dentro de un turno de atención semanal; el día de la consulta, el funcionario emite la orden en ventanilla y el médico registra la consulta en la historia clínica. El sistema tiene cuatro perfiles:

| Perfil | Acceso | Funcionalidades principales |
|---|---|---|
| Paciente | Web y aplicación Android | Registro, reserva y cancelación de órdenes, historial de reservas, historia clínica y notificaciones (correo, interfaz y push). |
| Funcionario | Web | Emisión de la orden en PDF, alta, suspensión y habilitación de turnos, cartelera de novedades y listados de reservas y turnos. |
| Médico | Web | Pacientes del turno, registro de la consulta, pases a especialidades y listados de turnos, consultas y especialidades. |
| Administrador | Web | Altas individuales y por CSV (pacientes, usuarios, especialidades y consultorios), listados, estadísticas y auditoría. |

## Prototipo publicado

- Aplicación web: https://medisync-front.onrender.com/ (la primera carga puede tardar hasta 2 minutos mientras el servidor se activa).
- Aplicación Android (APK): https://drive.google.com/file/d/1vZ11-IvIAQfzYaKRu2OSSbyLPLmYFQPm/view

## Tecnologías

| Capa | Tecnología |
|---|---|
| Backend | Java 21, Spring Boot 4.1 (API REST), Spring Data JPA, Maven |
| Base de datos | PostgreSQL en Supabase, migraciones con Flyway |
| Autenticación y archivos | Supabase Auth y Supabase Storage |
| Web y Android | Flutter (un único código para ambas) |
| Notificaciones | Resend (correo) y Firebase Cloud Messaging (push) |
| Órdenes en PDF | OpenPDF |
| Despliegue | Render (backend en Docker y web como sitio estático) |
| Respaldos | GitHub Actions, diario y cifrado |

## Estructura del repositorio

```text
Backend/medisync/        API REST en Spring Boot (código, migraciones Flyway y tests)
Frontend/medisync/       Aplicación Flutter (web y Android)
Frontend/e2e-playwright/ Pruebas de punta a punta con Playwright
docs/                    Documentación técnica: despliegue, respaldos, cumplimiento normativo y API
postman/                 Colecciones de Postman para probar la API
.github/workflows/       Respaldo diario de la base de datos
```

## Ejecución local

### Backend

Requiere JDK 21. La configuración se lee de un archivo `.env` en `Backend/medisync/`, que no se versiona: copiar `Backend/medisync/.env.example` como `.env` y completar los valores (base de datos, Supabase, Resend y Firebase). Sin las claves de Resend o Firebase, los correos y el push quedan en modo simulado y solo se registran en el log.

```powershell
cd Backend\medisync
.\mvnw.cmd spring-boot:run
```

El backend queda en `http://localhost:8080`. Flyway aplica las migraciones al arrancar.

### Frontend

Requiere Flutter 3.47 o superior. Por defecto apunta al backend local (`http://localhost:8080`); otra URL se indica con `--dart-define=API_BASE_URL=...`.

```powershell
cd Frontend\medisync
flutter pub get
flutter run -d chrome
```

Para Android: `flutter run -d <dispositivo>` o `flutter build apk --dart-define=API_BASE_URL=<url del backend>`.

## Pruebas

| Nivel | Comando | Notas |
|---|---|---|
| Unitarias e integración del backend | `.\mvnw.cmd test` en `Backend/medisync` | Las de PostgreSQL usan Testcontainers y necesitan Docker; sin Docker se omiten. |
| Unitarias del frontend | `flutter test` en `Frontend/medisync` | |
| Punta a punta | Ver [Frontend/e2e-playwright/README.md](Frontend/e2e-playwright/README.md) | Corren contra la web compilada y un backend real. |

## Despliegue

Backend y web se publican en Render desde la rama `main`. La configuración de cada servicio está en [docs/despliegue-render.md](docs/despliegue-render.md) y el procedimiento de respaldo y restauración en [docs/backups.md](docs/backups.md).

## Equipo

Nicolás Souto, Matías Ronca, Gastón Iriarte, Rafael Bogliacino, Manuel Diaz, Nelson Henriquez y Daniel Panzera.

Tutor: Ing. Fernando Arrieta Benítez.
