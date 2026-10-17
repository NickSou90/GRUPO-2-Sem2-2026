# Entregable — sprint-1-implementacion-backend

## Título

Sprint 1 de implementación del backend MediSync (4 personas)

## Origen

El esqueleto de clases del backend está mergeado en `dia0/integracion` (día 0 de contratos:
DTOs, excepciones, firmas de services/repos compilables, todos los cuerpos con
`throw UnsupportedOperationException`). El Informe 011 repartió los 9 CU del primer sprint
de implementación entre 4 personas del backend; este entregable materializa ese reparto
ajustado a la realidad del repo posterior al día 0.

RF cubiertos (según `firmas.md`): RF-05 alta de especialidad, RF-08 alta de usuario interno,
RF-11 alta de consultorio, RF-07 configurar pase previo, RF-12 importación masiva CSV,
RF-13/14/15 alta/suspensión/rehabilitación de turno, RF-24 registro de paciente,
RF-17 reserva de orden, RF-23 emisión de orden.

## Objetivo

Que al cierre del sprint (10 días hábiles) el backend exponga en producción los flujos
individuales del sprint 1 en `/api`: alta administrativa (especialidades, consultorios,
usuarios internos con activación por correo), importación masiva CSV, pase previo,
turnos (alta con solapamientos y suspensión en 2 pasos), registro de paciente con cuenta
Supabase, reserva de orden con cupo y pase previo, y emisión de orden con PDF.

El alcance **no** incluye: consultas / historia clínica (5.1), otorgar pase (5.2),
alta de pacientes administrativa (3.2), login completo (1.1 — queda el stub transversal
`validarSesion`), estadísticas, backup real, cartelera.

## Alcance

- Sí entra:
  - Implementación de ~30 métodos de services que hoy están en `throw UnsupportedOperationException`.
  - Mapeo JPA completo de las entidades que persisten esos flujos (herencia JOINED de `Usuario`).
  - Controller mappings + validación + rutas del contrato API (subset informe 006).
  - Config de datasource Supabase (día 1, P2) + decisión Flyway.
  - `SecurityConfig` + resolución de JWT Supabase (stub `validarSesion`).
  - `GlobalExceptionHandler` → `ProblemDetail` RFC 7807 en español.
  - `PdfGenerator` real para la orden emitida.
  - 1 test unitario por service modificado (happy + 1 flujo alternativo).
- No entra:
  - Ramas masivas de P2 (van a sprint 2; stub disponible día 4).
  - Implementación real de jobs (`BackupService`, `procesarRecordatoriosPendientes`) — declarados.
  - Integraciones reales de Resend/FCM (mock en sprint 1).
  - `HistoriaClinicaService` / `EstadisticasService` / `CarteleraService` (sin CU del sprint).
  - Mapeo JPA de `Anuncio`/`Consulta` (sin CU del sprint).

## Dependencias de stack

Java 21 + Spring Boot 4.1.1 + Spring Data JPA + PostgreSQL (Supabase) + Lombok, tal como
están en el pom de `dia0/integracion`. No se agrega stack nuevo salvo Flyway (decisión P2
día 1). Si hubiera que cambiar stack, se pausa y se reabre contrato.

## RF / Casos de uso cubiertos

Ver tabla del `PLAN.md` §1: CUs 3.1, 3.3, 3.4, 3.5, 3.6, 4.1, 4.2, 2.1, 2.2 (+4.3 días 8–9),
con dueño y clases de cada uno. Fuente detallada por CU: `BRIEF_Px.md` correspondiente.

## Riesgos

- P1 cuello de botella con `CsvImportService` (mitigado: ramas masivas a sprint 2; P2 prueba
  contra stub desde el día 4).
- Token/auth llega tarde y bloquea 4 controllers (mitigado: día 1 bloqueante P2/P4, §3.2).
- Ciclo del pase inconsistente entre 2.2, 4.3 y 5.2 (mitigado: una sola familia
  `buscarPase*` sobre `EstadoPase`; transiciones solo via `service`).
- Clases «por partes» pisadas (mitigado: dueño + PR de un solo método + rebase diario).
- `application.properties` sin datasource rompe cualquier arranque (mitigado: P2 día 1).
- Divergencias firmas.md ↔ código (D-001/D-002/D-003): los briefs codifican lo que dice el
  código; el alineamiento queda en `deudas.md` como PR futuro.

## Criterios de cierre

- `./mvnw clean package -DskipTests` compila; `./mvnw test` verde (tests por service).
- Flujos del checklist `PLAN.md` §9 responden con los HTTP y cuerpos esperados contra
  Supabase real (2.1, 2.2→4.3, 4.1→4.2, 3.1/3.4, 3.6, 3.5).
- Toda excepción de negocio de los CU del sprint mapea a `ProblemDetail` (400/404/409).
- Sin `// STUB sprint1` pendientes de reemplazo al cierre.
- `@EnableScheduling` intacto; `deudas.md` actualizado.

## Deudas previas que aplican

- D-001 a D-003 (divergencias firmas.md ↔ código, ver `deudas.md`).
- D-004 Flyway sí/no, D-005 `PacienteService` vacío (se crean al redactar si aplican).

## Notas

- Camino de los briefs: `docs/briefs/sprint1/` (este folder).
- El contrato de firmas operativo es el código de `dia0/integracion`; firmas.md es la
  documentación viva y se actualiza en PR de contratos únicamente.
- El mapeo P1–P4 → nombres reales está pendiente de confirmación (`PLAN.md` cabecera).
- Convención de paginación `PagedResponse<T>`; nombres de query params a fijar el día 1.
