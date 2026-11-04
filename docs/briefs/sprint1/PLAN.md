# Plan del Entregable — Sprint 1 de implementación del backend (4 personas)

> Producto vigente: **MediSync** (gestión de consultas médicas, GRUPO 2 – Sem 2 2026).
> Stack: **Java 21 + Spring Boot 4.1.1** (starters gen. 4: `webmvc`) + Spring Data JPA (Hibernate) + Lombok
> + PostgreSQL **Supabase** (deploy en Render). build: Maven (`./mvnw`).
> Código: `Backend/medisync`, paquete raíz
> `Backend/medisync/src/main/java/com/grupo2_sem2_2026/medisync/`.
> Base de partida: rama `dia0/integracion` @ `92eae92` — **día 0 de contratos YA mergeado**: DTOs (48 records),
> excepciones (40 clases), 14 firmas derivadas de repositorios, firmas de services con
> `throw UnsupportedOperationException`, `@EnableScheduling` activo. Sin lógica de negocio, sin mapeo JPA,
> sin datasource, sin security, sin handler de errores, sin tests (solo `contextLoads` vacío).
>
> **Mapeo P1–P4 → nombres reales: `<PENDIENTE DE CONFIRMAR — completar al asignar los briefs>`**
>
> Briefs individuales: [`BRIEF_P1.md`](BRIEF_P1.md) · [`BRIEF_P2.md`](BRIEF_P2.md) ·
> [`BRIEF_P3.md`](BRIEF_P3.md) · [`BRIEF_P4.md`](BRIEF_P4.md) · ficha: [`entregable.md`](entregable.md) ·
> deudas: [`deudas.md`](deudas.md).

## Tabla de contenidos

1. Alcance del sprint
2. Asignaciones confirmadas
3. Transversales de infra (bloqueantes, previos al sprint)
4. Resumen por persona (ver detalle en su brief)
5. Cronograma de referencia (equipo) / cada persona administra su tiempo
6. Dependencias de archivos compartidos
7. Contratos API del sprint 1
8. Convenciones transversales
9. Verificación final (checklist de cierre)
10. Notas operativas

---

## 1. Alcance del sprint

**Sí entra (9 CU + el cierre de flujo 4.3, días 8–9):**

| CU | Título | Persona |
| --- | --- | --- |
| 3.1 | Alta de Especialidades | P2 |
| 3.3 | Alta de Usuarios (internos) | P2 |
| 3.4 | Alta de Consultorios | P2 |
| 3.5 | Configurar Pase Previo | P1 |
| 3.6 | Importación Masiva CSV | P1 |
| 4.1 | Alta de Turno | P3 |
| 4.2 | Suspender Turno | P3 |
| 2.1 | Registro de Paciente | P4 |
| 2.2 | Reservar Orden | P4 |
| 4.3 | Emitir Orden (cierre del flujo 2.2 → 4.3, PDF + pase) | P1 |

**No entra (sprint 2):** ramas masivas de 3.1/3.3/3.4 (dependen del `CsvImportService` real de P1; en este
sprint P2 las prueba contra stub), 3.2 Alta de Pacientes, 5.1 Registrar Consulta, 5.2 Otorgar Pase,
1.1 Iniciar Sesión completo (queda el stub transversal), `HistoriaClinicaService`, `EstadisticasService`,
`BackupService` como lógica real (el job está declarado), `CarteleraService`.

## 2. Asignaciones confirmadas

| # | Persona | Rol (CUs) | Construye en sprint 1 | Depende de |
| --- | --- | --- | --- | --- |
| P1 | `<nombre>` | 3.5 · 3.6 · 4.3 | `CsvImportService` + 4 `Procesador*Csv`; `configurarPasePrevio` en `CatalogoService`; `emitirOrden` en `ReservaService`; `PdfGenerator`; ext. en `ReservaRepository`/`PaseRepository` | P2 (catálogos + auth), P4 (reservas), P3 (`TurnoRepository` lectura) |
| P2 | `<nombre>` | 3.1 · 3.3 · 3.4 | `CatalogoService`/`Controller` (base), `UsuarioService`/`Controller` (base), `UsuarioRepository`, `EspecialidadRepository`, `ConsultorioRepository`, `NotificacionService` (`enviarCorreoActivacion`); **+ transversales §3** | P4 (2ª tanda SupabaseAuth, más adelante), P1 (contrato CSV para stubs) |
| P3 | `<nombre>` | 4.1 · 4.2 | `TurnoService`/`TurnoController`/`TurnoRepository` (dueño único) | P2 (formularios de alta), P4 (reservas confirmadas, lectura) |
| P4 | `<nombre>` | 2.1 · 2.2 | `ReservaService` (base), `ReservaRepository`, `PaseRepository` (bases), `SupabaseAuthIntegration` (`registrarCuenta`), `registrarPaciente` en `UsuarioService` (por PR) | P2 (`UsuarioRepository` + auth), P3 (`TurnoRepository` lectura) |

> **Infra adicional (día 0):** Daniel (5ª persona) se encarga del punto 1 —y de la BD en general
> con Flyway— y Matias de los puntos 2 y 3. Ver `BRIEF_Daniel.md` y `BRIEF_Matias.md`.

## 3. Transversales de infra (bloqueantes, previos al arranque del sprint)

Estas tareas **no** estaban repartidas por el informe 011 (escrito antes del día 0) y el repo las exige.
**Dos de ellas pasaron a personas de infra** (briefs individuales): Daniel (BD, `BRIEF_Daniel.md`)
y Matias (seguridad y errores, `BRIEF_Matias.md`), ambas en la jornada previa al arranque del sprint ("día 0 de infra"):

1. **Datasource + esquema — Daniel (previo al sprint, bloquea todo `curl`).** `application.properties` con
   Supabase por env vars, adopción de **Flyway** (cierre de D-004) y `V1__init.sql` con el esquema
   completo. Detalle e introducción a Flyway: `BRIEF_Daniel.md`.
2. **Spring Security + stub de token — Matias (previo al sprint).** `spring-boot-starter-security` ya está en
   el pom: sin configuración, **todas las rutas quedan bloqueadas por el basic default**. Crear
   `SecurityConfig` + filtro que resuelva el JWT de Supabase (`AuthService.validarSesion(token) →
   SesionDTO`, stub permitido `// STUB sprint1`) e inyecte el rol a los controllers.
   Detalle: `BRIEF_Matias.md`. P4 sigue siendo colaborador (pruebas de Supabase en 2.1).
3. **`GlobalExceptionHandler` — Matias (previo al sprint).** Mapear la jerarquía de `exception/` (ya completa) a
   `ProblemDetail` RFC 7807: 400 validación, 404 inexistente, 409 conflicto de negocio, 401/403 auth.
   Mensajes en español (RNF-09). Detalle: `BRIEF_Matias.md`. Cada brief lista las excepciones que
   su flujo mapea.
4. **Mapeo JPA de entidades — repartido por dueño:**
   - P2: `Usuario` (+ `Paciente/Funcionario/Medico/Administrador`, **herencia JOINED**), `Especialidad`,
     `Consultorio`, `Notificacion`.
   - P3: `TurnoSemanal` (hoy: `20:+` espera mapping).
   - P4: `ReservaOrden`, `Pase`.
   - `Anuncio`/`Consulta` no tienen CU en sprint 1: se mapean con 5.1/Cartelera (sprint 2).
   - Referencia de columnas: `DocumentosYDiagramas/Docs/Documento de Modelo de Datos.md` §3.2. **No hay SQL
     en el repo: las tablas las crea este sprint.**

## 4. Resumen por persona (ver detalle en su brief)

- **P1 — CSV + Pase Previo + Emitir Orden:** implementa el flujo genérico de importación (firma
  `CsvImportService.importar(MultipartFile, EsquemaCsv, ProcesadorFilaCsv) → ReporteImportacionDTO` y los 4
  procesadores), el `PATCH /api/especialidades/{id}/pase-previo` (3.5) y la emisión de orden con PDF y
  ciclo de pase (4.3). Clases «por partes»: extensión en repos de P4 y en `CatalogoService`/`CatalogoController`
  de P2.
- **P2 — Catálogo + Usuarios + infra:** dueño de los repos de datos, altas administrativas individuales,
  envío de correo de activación (Resend mock) y de **todo el bloque transversal §3**. Collabora con el stub
  de autenticación con P4.
- **P3 — Turnos:** dueño único del módulo turno: 2 pasos de alta (formularios + alta con solapamientos RN-03
  en intervalo `[desde, hasta)`), y suspenso en 2 pasos (preview + confirmar con `fechaEnVigorConfirmada`).
- **P4 — Registro + Reserva + Supabase:** registro de paciente contra padrón (RN-10) con cuenta en Supabase
  Auth, y la reserva con cupo (RN-04), pase previo (RN-02) y `identificadorOrden`. Dueño base de
  `ReservaRepository` y `PaseRepository` (P1 y P3 extienden/consumen por PR).

## 5. Cronograma de referencia (los briefs NO organizan por días)

El día 0 (taller de contratos) **ya se ejecutó** (merge a `dia0/integracion`). Desde la
actualización del paquete, **cada persona administra sus tiempos** dentro del sprint (ver nota
de "Plazo/Prioridad sugerida" en cada brief): este cronograma queda solo como calendario de
referencia del equipo y para los 3 checkpoints acordados (integración, mitad, demo).

Ojo con las dependencias de infra: **Daniel (datasource + Flyway) y Matias (security + handler)
entregan antes del arranque** (ver sus briefs); si su parte aún no está, cada brief explica cómo
avanzar y cómo verificar después.

| Fase (referencia) | Contenido típico | Salida esperada |
| --- | --- | --- |
| **Infra previa** | Daniel: datasource + Flyway + `V1__init.sql`. Matias: SecurityConfig + filtro/stub + `GlobalExceptionHandler` | app que arranca: públicos abiertos, resto 401, excepciones → ProblemDetail |
| **Arranque** | P2 cerrar D-006 + mapeo JPA; P4 `registrarCuenta`; P1 contrato CSV congelado; P3 mapeo `TurnoSemanal` + validaciones de 4.1 | PRs de contrato y primeras piezas compartidas |
| **Núcleo** | P2 altas 3.1/3.4; P4 núcleo 2.1 y 2.2 (cupo/pase); P3 4.1 con solapamientos; P1 flujo genérico 3.6 + 3.5 | tests unitarios verde por módulo (sin BD, patrón POC) |
| **Medio** | P2 3.3 internos + activación; P4 cierre 2.2; P3 4.2 preview/confirm; P1 completa 3.6 + bordes | checkpoint de mitad de sprint |
| **Integración** | reemplazo de stubs, merge + review cruzado de las clases «por partes» (`ReservaService`, `SupabaseAuthIntegration`, `CatalogoService`) | sin `// STUB sprint1` en rutas de negocio activas |
| **Cierre** | P1 4.3 emisión (plazos RN + pase + PDF); pruebas de integración 2.2 → 4.3; cierre de excepciones HTTP | flujos integrados; colección Newman con las peticiones de todos |
| **Demo + retro** | demo: 3.1 → 3.4, 2.1 → 2.2 → 4.3, 4.1 → 4.2; plan de sprint 2 (3.2, 5.1, 5.2, 1.1, masivas de P2; `HistoriaClinicaService` → P3) | demo para el equipo |

## 6. Dependencias de archivos compartidos

Estrategia: **dueño único** = solo esa persona edita el archivo. **Por partes** = el dueño implementa la base y
las extensiones LLEGAN POR PR con solo ese método, revisor = dueño. Stubs marcados `// STUB sprint1` se borran
en la fase de integración.

| Archivo/clase | Quiénes tocan | Estrategia |
| --- | --- | --- |
| `repository/UsuarioRepository.java` | P2 base; P4/P1 leen; P3 lee (`buscarPorPerfil`) | **dueño único P2** |
| `repository/ReservaRepository.java` (⚠ D-002) | P4 base (`contarReservasActivas`, `buscarPorIdentificadorOrden`, `buscarReservasConfirmadasPorTurno`) · P1 (guardar `EMITIDA`) · P3 lee | **por partes** base P4, ext P1 |
| `repository/PaseRepository.java` | P4 base (`buscarPaseHabilitado`) · P1 (`buscarPaseEnUso`, guardar ciclo) | **por partes** base P4, ext P1 |
| `repository/TurnoRepository.java` | P3 dueño; P4/P1 leen | **dueño único P3** |
| `repository/EspecialidadRepository.java` / `ConsultorioRepository.java` | P2 dueño; P3 lee (formularios); P1 lee (`exists*`) | **dueño único P2** |
| `service/CatalogoService.java` | P2 (altas/listados) · P1 (`configurarPasePrevio`) · P3 lee (formularios) | **por partes** base P2, ext P1 |
| `service/CatalogoController.java` | P2 (POST/GET especialidades + consultorios) · P1 (`PATCH pase-previo`) | **por partes** base P2, ext P1 |
| `service/ReservaService.java` + `ReservaController.java` | P4 (`reservarOrden` + listado/detalle) · P1 (`emitirOrden` + `orden.pdf`) | **por partes** base P4, ext P1 |
| `service/UsuarioService.java` + `UsuarioController.java` | P2 (altas internos) · P4 (`registrarPaciente` por PR) | **por partes** base P2, ext P4 |
| `integration/SupabaseAuthIntegration.java` | P4 (`registrarCuenta`, temprano) · P2 (`crearCuentaSinPassword`, más adelante) | **por partes** 2 tandas |
| `service/AuthService.java` (stub `validarSesion`) + SecurityConfig | los 4 controllers | **stub hecho por Matias día 0** (P4 colabora en pruebas de Supabase; sprint 2: CU 1.1 real) |
| `service/CsvImportService.java` (+ `ProcesadorFilaCsv`, 4 procesadores, `dto/EsquemaCsv`) | P1 construye · P2 consume con stub (sprint 2 real) | **dueño único P1** |
| `service/NotificacionService.java` | P2 (`enviarCorreoActivacion`); sprint 2: P1/P4/P3 | **dueño único P2** |
| `exception/` + `GlobalExceptionHandler` | Matias dueño del handler y del mapping; las excepciones de negocio por familia ya existen | **dueño único Matias** (día 0; solicitudes de mapping por PR) |
| `application.properties` (+ Flyway, `db/migration/*`) | todos, pero solo Daniel edita | **dueño único Daniel** (día 0; ver `BRIEF_Daniel.md`) |
| `MedisyncApplication.java` (`@EnableScheduling`) | — | **NO tocar** |
| `pom.xml` | Daniel (Flyway) y Matias (security, si faltara) | **un solo PR temprano cada uno, coordinados** |
| Colección `postman/Medisync-Sprint1.postman_collection.json` | P1–P4 agregan sus peticiones con assertions | archivo en el repo; ejecutable con `npx newman run` |

## 7. Contratos API del sprint 1

Base `/api/v1` según informe 003; RUTA dentro del path según informe 006 (contrato de 50 endpoints).
⚠ Toda llamada autenticada lleva `Authorization: Bearer <JWT Supabase>`; `JwtAuthFilter` se construye en §3.2.
Nota: decidir el prefijo real (`/api` de informe 006 vs `/api/v1` de informe 003) — tarea temprana de P2, queda
en `PLAN.md` actualizado si cambia.

| Verbo | Ruta | CU | Owner | Roles | Body → Response |
| --- | --- | --- | --- | --- | --- |
| POST | `/api/especialidades` | 3.1 | P2 | 🛡️ | `AltaEspecialidadRequest` → `EspecialidadDTO` (201) |
| GET | `/api/especialidades` | (4.1) | P2 | todos | `?nombre=&requierePase=&pagina=&tamano=&orden=` → `PagedResponse<EspecialidadDTO>` (params según `EspecialidadFiltro`) |
| POST | `/api/consultorios` | 3.4 | P2 | 🛡️ | `AltaConsultorioRequest` → `ConsultorioDTO` (201) |
| GET | `/api/consultorios` | (4.1) | P2 | todos | `?piso=&numero=&consultorioId=&tamano=&orden=` → `PagedResponse<ConsultorioDTO>` (params según `ConsultorioFiltro`) |
| POST | `/api/usuarios/internos` | 3.3 | P2 | 🛡️ | `AltaUsuarioRequest` → `UsuarioDTO` (201) + correo activación |
| GET | `/api/usuarios` | 3.3 | P2 | 🛡️ 📋 | filtros+pág. → `PagedResponse<UsuarioDTO>` |
| GET | `/api/usuarios/{id}` | 3.3 | P2 | 🛡️ 📋 | → `UsuarioDTO` — ⚠ requiere agregar `obtenerUsuario(id)` a `UsuarioService` (decisión temprana) |
| PUT | `/api/usuarios/{id}` | (todos) | P2 | autenticado | `EditarPerfilRequest` → `PerfilDTO` (retorno real del código) |
| DELETE | `/api/usuarios/{id}` | 3.3 | P2 | 🛡️ | baja lógica/física → 204 |
| POST | `/api/auth/activar-cuenta` | 3.3 | P2 | 🌐 | body `token + password nueva` (DTO a fijar temprano; NO existe aún en `dto/`) → 204 |
| GET | `/api/auth/session` | (stub) | P2 | todos | → `SesionDTO` (bootstrap frontend) |
| POST | `/api/pacientes/registro` | 2.1 | P4 | 🌐 | `RegistroPacienteRequest(cedula, email, password)` → `RegistroPacienteResponse(usuarioId, nombre, apellido, email)` (201) |
| POST | `/api/reservas` | 2.2 | P4 | 🧑 | `ReservaRequest(turnoId, fecha)` → `ReservaDTO` (201; incluye `identificadorOrden`) |
| GET | `/api/reservas` | 2.2 | P4 | 🧑 📋 | histórico filtrado → `PagedResponse<ReservaDTO>` |
| GET | `/api/reservas/{id}` | 2.2 | P4 | 🧑 📋 | → `ReservaDTO` |
| DELETE | `/api/reservas/{id}` | (cierre 2.2) | P4 | 🧑 | `cancelarReserva` dentro de plazo → 204; libera cupo y devuelve el pase a HABILITADO (⚠ el throw del código incluye sprint 1 y el informe 006 lista la ruta) |
| PATCH | `/api/especialidades/{id}/pase-previo` | 3.5 | P1 | 🛡️ | `boolean requierePase` → `EspecialidadDTO` (200) |
| POST | `/api/imports/{tipo}` | 3.6 | P1 | 🛡️ | multipart CSV → `ReporteImportacionDTO` (200). ⚠ `tipo=pacientes` queda operable recién en sprint 2 (el alta base es CU 3.2): en sprint 1 rechaza con reporte o se excluye — ver `deudas.md` |
| POST | `/api/reservas/{identificadorOrden}/emision` | 4.3 | P1 | 📋 | el path lleva el `identificadorOrden` (String, lo que consume `emitirOrden`) → `OrdenDTO` (200) |
| GET | `/api/reservas/{identificadorOrden}/orden.pdf` | 4.3 | P1 | 📋 | → `application/pdf` |
| POST | `/api/turnos` | 4.1 | P3 | 📋 | `AltaTurnoRequest` → `TurnoDTO` (201) |
| GET | `/api/turnos` | 4.1 | P3 | todos | `?consultorioId=` → `PagedResponse<TurnoDTO>` (filtros por especialidad/estado: el service solo tiene `listarTurnosPorConsultorio`; ampliar con servicio crud — decisión P3 día 2-3) |
| GET | `/api/turnos/mios` | 4.1 | P3 | 🩺 | → `PagedResponse<TurnoDTO>` con `?minimoReservas=&maximoReservas=` (del informe 006) |
| GET | `/api/turnos/{id}/pacientes` | (4.2) | P3 | 🩺 📋 | `?fecha=` → `List<ReservaDeTurnoDTO>` (retorno real de `listarPacientesDelTurno`, sin paginación) |
| POST | `/api/turnos/{id}/suspension/previsualizar` | 4.2 | P3 | 📋 | `TipoSuspension` → `PreviewSuspensionDTO` |
| POST | `/api/turnos/{id}/suspension/confirmar` | 4.2 | P3 | 📋 | `SuspenderTurnoRequest(turnoId, tipo, fechaEnVigorConfirmada)` → `TurnoDTO` |
| POST | `/api/turnos/{id}/habilitacion` | 4.2 | P3 | 📋 | `ModificacionTurnoRequest` → `TurnoDTO` |
| GET | `/api/pases` | (5.2 sp2) | P4 | 🧑 | `?estado=` → `PagedResponse<PaseDTO>` |

Branching/codes: 201 creación · 200 OK · 204 sin body · 400 validación (`DatosInvalidosException`) ·
401/403 auth/rol · 404 inexistente (`*InexistenteException`) · 409 conflicto de negocio (`*Duplicada`,
`*Agotada`, `*NoPermitida`, `*FueraDePlazo`, `SolapamientoTurnoException`).

## 8. Convenciones transversales

- **Token:** primera operación autenticada opera con `String token` (el paciente/médico se resuelve DEL
  token, RN-08). El backend NO emite tokens: el usuario/auth de Supabase lo hace.
- **Repositorios:** JPA derivado estándar (D4): heredados (`save`, `findAll`, `findById`) donde alcanza;
  derivadas con nombre claro, sin alias español superfluo. Las 14 derivadas existentes **no se renombran**.
- **Servicios:** nombres firmados por firmas.md v2; **cuerpo actual de los métodos es
  `throw new UnsupportedOperationException("Sprint 1 — CU x")`**: reemplazar, no mover.
- **Errores:** `ProblemDetail` (RFC 7807) con `detail` legible en español (RNF-09) — GlobalExceptionHandler
  de P2.
- **Paginación:** `PagedResponse<T>(contenido, pagina, tamano, totalElementos)` (D3 firmas.md). Nombres

  HTTP de params: cerrada convención en inglés estándar de Spring Data `?page=&size=&sort=` (cierre D-006 por P2).
  Se inyecta directamente `Pageable` en controllers y se mapea la salida a `PagedResponse`.

- **Fechas:** ISO-8601 con zona `America/Montevideo`. IDs: `Long`.
- **Estados:** `EstadoReserva` del código `{RESERVADA, CANCELADA, EMITIDA, ATENDIDA}` (⚠ D-001), no el
  de firmas.md v2; `EstadoPase {HABILITADO, EN_USO, CONSUMIDO, VENCIDO}`; `EstadoTurno {DISPONIBLE,
  SUSPENDIDO_TEMPORAL, SUSPENDIDO_PERMANENTE}`.
- **Ciclo del pase:** HABILITADO → (reserva 2.2, RN-14) `EN_USO` → (emisión 4.3) `CONSUMIDO`; `VENCIDO` por
  fecha. Un método de repo por grupo de estado derivada (`buscarPaseHabilitado` / `buscarPaseEnUso`),
  NUNCA update por query con estado como parámetro.
- **Testing (fuente: Documento de Pruebas de Concepto §3.5 y §4.9):** JUnit (la versión la trae
  la línea de Spring Boot; en Boot 4.1.1 no se elige version aparte) + Mockito para todo, sin
  servicios externos en `mvn test`. Dos niveles:
  (1) tests de service con `@ExtendWith(MockitoExtension.class)` mockeando repositories e
  integraciones; (2) tests de controller con `@WebMvcTest(XController.class)` + `@MockitoBean`
  de los collaborators + MockMvc (sin JDBC ni contexto completo; corren en ~2 s).
  **Prohibido** `@SpringBootTest` contra Supabase y **NO hay H2 en la suite** (decisión de la
  POC §4.9.8: los tests de distintos integrantes interferirían entre sí, y H2 no valida el
  comportamiento real de PostgreSQL). La capa de persistencia se valida contra la base real vía
  colección de Postman con assertions, ejecutada con `npx newman run` — cada brief agrega sus
  peticiones a `postman/Medisync-Sprint1.postman_collection.json` (baseUrl en variable, repetible,
  se limpia a sí misma: patrón POC §4.9.5).
- **Jobs:** `@EnableScheduling` en `MedisyncApplication` NO se toca; los @Scheduled existentes quedan
  declarados (backup `0 30 2 * * *`, recordatorios `0 */15 * * * *`), implementación real sprint 2+.
- **Ramas y PRs:** rama por CU (`cu-3.6-csv-import`, `cu-3.1-alta-especialidad`, `cu-4.1-alta-turno`,
  `cu-2.2-reservar-orden`…); extensor envía PR con SOLO su método; revisor = dueño; rebase diario contra
  `dia0/integracion`. Conventional Commits.

## 9. Verificación final (checklist de cierre)

### 9.1 Compilación y tests
```bash
cd GRUPO-2-Sem2-2026/Backend/medisync
./mvnw clean package -DskipTests   # compila limpio
./mvnw test                        # pasa todos los unit tests (1 por service, happy + 1 alt)
```

### 9.2 Flujos integrados (contra Supabase real, backend en :8080)
```bash
# 3.1 + 3.4 (auth admin)
curl -X POST localhost:8080/api/especialidades -H "Authorization: Bearer $TOK_ADMIN" \
  -H "Content-Type: application/json" -d '{"nombre":"Cardiologia","descripcion":"...","requierePase":true}'
# → 201 EspecialidadDTO con id

# 2.1 (público)
curl -X POST localhost:8080/api/pacientes/registro -H "Content-Type: application/json" \
  -d '{"cedula":"11111111","email":"p1@test.uy","password":"Passw0rd!"}'
# → 201 RegistroPacienteResponse con nombre/apellido del padrón

# 2.2 → 4.3 (mismo paciente, misma reserva)
curl -X POST localhost:8080/api/reservas -H "Authorization: Bearer $TOK_PACIENTE" \
  -H "Content-Type: application/json" -d '{"turnoId":1,"fecha":"2026-10-20"}'
# → 201 ReservaDTO con numero e identificadorOrden
curl -X POST localhost:8080/api/reservas/1/emision -H "Authorization: Bearer $TOK_FUNCIONARIO"
# → 200 OrdenDTO; EstadoReserva pasa a EMITIDA y pase a CONSUMIDO

# 4.1 → 4.2 (funcionario)
curl -X POST localhost:8080/api/turnos/1/suspension/previsualizar \
  -H "Authorization: Bearer $TOK_FUNC" -H "Content-Type: application/json" -d '"TEMPORAL"'
# → PreviewSuspensionDTO con reservasConfirmadas y fechaEnVigor
```

### 9.3 Errores
```bash
curl localhost:8080/api/reservas/999 -H "Authorization: Bearer $TOK_PACIENTE"
# → 404 ProblemDetail (ReservaInexistenteException)
curl -X POST localhost:8080/api/especialidades -H "Authorization: Bearer $TOK_ADMIN" \
  -H "Content-Type: application/json" -d '{"nombre":"Cardiologia"}'
# → 409 EspecialidadDuplicadaException
```

### 9.4 Categorías
- [ ] Todos los CU del §1 con endpoint funcionando + test unitario verde.
- [ ] Stubs reemplazados en la fase de integración (ningún `// STUB sprint1` necesario en prod).
- [ ] `ProblemDetail` para todas las excepciones de negocio de los CU del sprint (español).
- [ ] SecurityConfig activa: sin autenticación explícita a los 5 endpoints públicos, el resto 401.
- [ ] `@EnableScheduling` intacto.
- [ ] `deudas.md` actualizado con lo que quedó para sprint 2.

## 10. Notas operativas

- **DoD por CU:** contrato congelado (ya) → lógica del service → mapeo/repositorio → controller + mapping
  HTTP de excepciones → test unitario (happy + 1 alt.) → nota en diagrama de secuencia si cambió una firma.
- **Riesgos principales (del informe 011):** P1 cuello de botella (mitigado: masivas a sprint 2 + stub);
  desalineo de firmas (mitigado: día 0 hecho + PR de contratos único); token/auth tarde (mitigado: día 0
  bloqueante); ciclo del pase inconsistente (mitigado: una única fuente en `EstadoPase` + derivadas).
- **Archivo de decisiones:** ver `deudas.md`; contrato de repos y services = el código del
  checkout `dia0/integracion`.
