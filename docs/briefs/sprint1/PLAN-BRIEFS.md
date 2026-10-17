# Plan para crear los briefs del Sprint 1 — Backend MediSync (4 personas)

> Base temporal: **Informe 011** (`/Informes/informe-011-plan-sprint-1-implementacion-backend.html`).
> Verdad mayor: **el código del repo** (`GRUPO-2-Sem2-2026/Backend/medisync` en checkout `dia0/integracion`), por estar el Informe 011
> previo a los últimos cambios del repo (día 0 aplicado: contratos compilables, firmas.md v2 e Informe 012).
> Estructura de salida: copiada de **`DocumentosYDiagramas/Docs EJEMPLO/briefs/`** (PLAN.md + entregable.md +
> deudas.md + un `BRIEF_X.md` por persona).
>
> **Alcance de este documento:** instructivo de producción de los briefs. No es el brief del sprint; ese es el
> `PLAN.md` que se genera con este plan. Los 4 decks individuales se llaman `BRIEF_P1.md` … `BRIEF_P4.md`.

## Tabla de contenidos

1. Producto y stack vigente (resumen obligatorio para todas las cabeceras)
2. Estructura de archivos a crear en esta carpeta
3. Insumos de redacción (qué abrir para escribir cada cosa)
4. La estructura obligatoria de cada `BRIEF_Px.md` (por el ejemplo)
5. ~~Día 0~~ — ya se ejecutó: reconciliación informe 11 vs repo
6. Divergencias firmas.md ↔ código: cómo las tratan los briefs
7. Trabajo transversal que el informe 11 no repartía (y los briefs sí deben repartir)
8. Contenido mínimo por brief (P1–P4)
9. Proceso de redacción paso a paso
10. Checklist de verificación antes de cerrar
11. Deudas iniciales que debe crear `deudas.md`

---

## 1. Producto y stack vigente (resumen obligatorio para todas las cabeceras)

Toda cabecera de brief debe decir:

- **Producto:** MediSync (GRUPO 2 – Sem 2 2026).
- **Plazo:** sprint 1 = 10 días hábiles (ver cronograma en el futuro `PLAN.md`).
- **Stack:** Java **21** + **Spring Boot 4.1.1** (starters generación 4: `webmvc`, no `web`) + Spring Data JPA
  (Hibernate) + Lombok + PostgreSQL (**Supabase**, deploy Render).
- **Código:** `Backend/medisync`, paquete raíz
  `Backend/medisync/src/main/java/com/grupo2_sem2_2026/medisync/`.
- **Estado de partida (dato de cabecera, no promesa):** existen 13 entidades + 12 enums con atributos
  (`model/`), 48 DTO records (`dto/`), 40 excepciones (`exception/`), 10 repositories con 14 firmas derivadas
  (`repository/`), **11 services + `CsvImportService` + 4 procesadores CSV firmados pero con `throw
  UnsupportedOperationException`** (`service/`), 12 controllers `@RestController` **sin mappings**
  (`controller/`), 5 integraciones + `PdfGenerator` con firma (`integration/`), y `@EnableScheduling` en
  `MedisyncApplication` (NO tocar). No existe aún: mapeo JPA, datasource, security, `GlobalExceptionHandler`,
  migraciones, tests (solo `contextLoads` vacío).

## 2. Estructura de archivos a crear en esta carpeta

```
GRUPO-2-Sem2-2026/docs/briefs/sprint1/
├── PLAN.md          ← brief maestro del sprint (para todo el grupo backend)
├── entregable.md    ← ficha del entregable (origen, alcance sí/no, RF/CU, riesgos, cierre)
├── deudas.md        ← divergencias y decisiones diferidas D-001+
├── BRIEF_P1.md      ← CSV + Pase Previo + Emitir Orden
├── BRIEF_P2.md      ← Catálogo + Usuarios + transversales de infra
├── BRIEF_P3.md      ← Turnos
└── BRIEF_P4.md      ← Registro de Paciente + Reservar Orden + Supabase
```

Correspondencia con el ejemplo (`Docs EJEMPLO/briefs/`): `PLAN.md` ≙ su `PLAN.md`; `BRIEF_Px.md` ≙ sus
`BRIEF_Diego.md`/etc.; `entregable.md` y `deudas.md` se copian comparables 1 a 1.

## 3. Insumos de redacción (qué abrir para escribir cada cosa)

| Sección del brief | Insumo canónico | Advertencia |
| --- | --- | --- |
| Firmas de servicios y DTOs | `DocumentosYDiagramas/firmas.md` (v2, tras Informe 012) | copiar del **código** siempre que diverjan (§6) |
| Contrato de repositorios | el código: `repository/*.java` | las 14 derivadas ya compiladas; no inventar alias |
| Reparto P1–P4, dueños, clases por partes | Informe 011 §2 y §3 | re-ajustar con §7 de este plan |
| Rutas REST y shape de errores/problemas | `Informes/informe-006-api-endpoints.html` + `Informes/informe-003-division-tareas-backend.html` (§4–§8: `/api/v1`, RFC 7807, paginación `?pagina=&tamano=&orden=`, zona `America/Montevideo`) | verificar contra los javadoc de `CatalogoController`/`CsvImportController`/`UsuarioController` del código |
| Flujos detallados y RN de cada CU | `DocumentosYDiagramas/Docs/Documento de Casos de Uso.md` + diagramas (`Diagramas de Secuencia.drawio.xml`) | los diagramas previos al día 0: donde contradigan al código prevalece el código |
| Tablas/columnas para el mapeo JPA | `DocumentosYDiagramas/Docs/Documento de Modelo de Datos.md` (§3.2) | **no hay ningún `*.sql` ni Flyway en el repo**: nada de migraciones está escrito |
| Firmas vs secuencias (qué cambió y por qué) | `DocumentosYDiagramas/informe-firmas-vs-secuencias.md` + `Informes/informe-012-aplicacion-cambios-firmas.html` | para justificar decisiones en los briefs |
| Contratos compilables día 0 (la base del trabajo) | `planes/plan-dia0-contratos-2-agentes.md` + informes 008/009 (decisiones D1–D13) | cita las decisiones, no las re-decidas |

## 4. La estructura obligatoria de cada `BRIEF_Px.md` (por el ejemplo)

Se copia el esqueleto de `BRIEF_Diego.md`/`BRIEF_Matias.md` (Docs EJEMPLO). Cada brief, en orden:

1. **Cabecera** — `# Brief — Px (<nombre de rol>)` + líneas en bold: Rol (CU asignados del informe 011 §2) ·
   Plazo · Producto · Estado de partida (qué ya compila y qué está en `throw` de SU módulo). P1–P4 quedan
   anónimos de acuerdo a lo decidido; el mapeo a nombres reales se deja como marcador `<nombres>` en la
   sección 1 del `PLAN.md`.
2. **`## Tu misión`** — 1 párrafo + qué NO hace (lista explícita de módulos/CUs que no toca).
3. **`## Archivos a crear / a completar`** — dos párrafos separados, paths relativos al paquete raíz (§1):
   (a) archivos esqueleto con firma que SÍ existen y hay que **implementar** (borrar el `throw`), (b) archivos
   nuevos a crear (tests, config, mappings). Nada de estos debe contradecir la matriz del informe 011 §3.
4. **`## Especificación de los endpoints`** — por endpoint: verbo+ruta (del informe 006 o del javadoc del
   controller), request/record de entrada y shape JSON de respuesta con ejemplo realista, códigos HTTP y
   excepciones de negocio que mapean a cada código.
5. **`## Detalle de implementación`** — por clase: qué `throw UnsupportedOperationException(…)` reemplazar,
   reglas RN aplicables (con su ID), y qué paso del diagrama de secuencia cumple. **No re-firmar métodos**:
   las firmas ya compilan en el repo.
6. **`## Tests a escribir`** — mínimo: test unitario del service (happy path + 1 flujo alternativo del CU),
   paquete por service. El repo solo tiene `MedisyncApplicationTests.contextLoads` vacío: cada brief lista
   sus tests y su paquete destino.
7. **`## Convenciones`** — transversales (una vez por brief, copian del PLAN.md §"Convenciones"): token como
   primer parámetro en operaciones autenticadas, repos JPA derivado sin alias (D4), errores
   **`ProblemDetail` RFC 7807** en español (RNF-09), paginación `PagedResponse<T>`, fechas ISO-8601 con zona
   `America/Montevideo`, no renombrar firmas, no tocar `@EnableScheduling`, stubs marcados `// STUB sprint1`.
8. **`## Criterios de aceptación`** — comandos verificables (compilar + ejecutar los tests del paquete +
   `curl` de cada endpoint con respuesta esperada). Todo `curl` que pega a BD presupone el arranque del día 1
   de P2 (config §7.2 + security §7.3); si la config aún no existe, el criterio queda marcado como
   "post-integración".
9. **`## Dependencias`** — tres líneas al estilo del ejemplo: *Consume* (clases y dueño de cada una), *Provee
   a* (quién y qué), *Comparte* (clases por partes: quién tiene la base y quién las extiende, por qué método).
10. **`## Si te bloqueás`** — troubleshooting concreto del módulo (ej.: "no existe `PacienteRepository`
    (D9 informes 008/009): consultar a `UsuarioRepository` por discriminador"), referenciando las decisiones
    D1–D13 y firmas.md.

Reglas de redacción heredadas del ejemplo, aplicando a TODOS los briefs:

- **Un único dueño por clase compartida** (informe 011 §3), las extensiones fuera del dueño son PR con solo
  ese método y revisor = dueño.
- **Firmas verbatim del código** (`dia0/integracion`), nunca mezclar con equivalentes de diagramas viejos.
- **Cada firma en `throw` del código ya es un compromiso**: el brief de quien la implemente escriba
  explícitamente qué `UnsupportedOperationException("Sprint 1 — CU x")` va a reemplazar.

## 5. "Día 0" — ya se ejecutó: reconciliación informe 11 vs repo

El informe 11 pedía un **Taller de contratos día 0** (§5 del cronograma + §6 decisiones bloqueantes).
**Ya se hizo** (2 worktrees + merge a `dia0/integracion`, `planes/plan-dia0-contratos-2-agentes.md`,
informes 008/009/010/012 y `firmas.md` v2). Consecuencias para los briefs:

1. El cronograma de los briefs empieza en «**día 1**»; el día 0 queda como nota de contexto, no como tarea.
2. Las **6 decisiones bloqueantes** del informe 11 §6 quedaron así en el repo:

| # | Decisión (informe 11) | Estado en el repo (verdad) | Qué debe decir el brief |
| --- | --- | --- | --- |
| 1 | Campos de `ReservaRequest` (diagramas `(turnoId, pacienteId, fecha)` vs firmas `(medicoId, turnoId, fecha)`) | **Resuelta**: `dto/ReservaRequest.java` = `record ReservaRequest(Long turnoId, LocalDate fecha)`. Sin `pacienteId` (RN-08: el paciente se saca del token) y sin `medicoId` (el médico es atributo del turno) | Presentar la firma verbatim del código |
| 2 | `ReservaOrdenRepository` vs `ReservaRepository` | **Código**: `repository/ReservaRepository.java` (sobre la entidad `ReservaOrden`). El renombre a `ReservaOrdenRepository` NO se aplicó | Usar `ReservaRepository`; divergencia con firmas.md → deudas (D-002) |
| 3 | `guardar` vs `save` / naming JPA | **Resuelta** (D4): repos JPA derivado estándar + derivadas en español-estándar del código (`existsByCi`, `buscarPorPerfil`, `contarReservasActivas`, `buscarSolapadosPorConsultorio`…). No hay alias `guardar`; se usa `save` heredado | Listar las 14 firmas existentes como "no tocar" |
| 4 | Unicidades de BD (`consultorio`(número, piso), `especialidad.nombre`) y generación `identificadorOrden` | **Pendiente**: no hay SQL ni mapeo JPA ni lógica de negocio; existe solo la derivada `existsByNumeroAndPiso` | El `BRIEF_P2.md` documente la repartición del mapeo (§7.1) y el `BRIEF_P4.md` decida el dueño del formato/origen de `identificadorOrden` (sugerencia del informe 11: lo genera el `service`, no el `repository`) |
| 5 | Alta de paciente sin `PacienteRepository` | **Resuelta**: no existe repo de paciente; `UsuarioRepository` con discriminador + `registrarPaciente` en `UsuarioService` (sprint 1 impl. por P4 mediante PR) | `BRIEF_P4.md`: PR sobre clase de P2, dueño P2 |
| 6 | `CatalogoRepository` no existe | **Resuelta**: solo `EspecialidadRepository` y `ConsultorioRepository` | "Catálogo" es solo el `CatalogoService` |

Además el día 0 ya creó (el informe 11 lo pedía §4): `dto/` completo (48 records), `exception/` completo
(40 clases), firmas de ~50 métodos de services con `throw`, las 4 procesadores CSV, `PdfGenerator` y
`@EnableScheduling`. Nada de eso vuelve a hablarse.

## 6. Divergencias firmas.md ↔ código: cómo las tratan los briefs

`firmas.md` (v2) y el código están alineados salvo 3 puntos, en los que —por la regla del encargo— prevalece el
código ("ante la duda, el repo es la verdad mayor"):

| # | firmas.md v2 dice | el código tiene | Tratamiento |
| --- | --- | --- | --- |
| D-001 | `EstadoReserva {RESERVADO, EMITIDO, CANCELADO}` | `model/EstadoReserva.java`: `{RESERVADA, CANCELADA, EMITIDA, ATENDIDA}` (ATENDIDA sirve a RF-16) | Los briefs usan el enum del código (con nota de que `ATENDIDA` sirve a RF-16); anotar en `deudas.md` |
| D-002 | `ReservaOrdenRepository` | `repository/ReservaRepository.java` | Idem: nombre de código |
| D-003 | `FallaServicioAutenticacionException` | `exception/FallaServicioAuthException.java` (y base `AuthService` no `AutentificacionService`, D1) | Idem |

Regla para el texto: si en el sprint se decide alinear (`PR de contratos`), se cambian **código + firmas.md
juntos en un único PR** y se actualiza `deudas.md`; nunca un brief cambia una firma por su cuenta.

## 7. Trabajo transversal que el informe 11 no repartía (y los briefs sí deben repartir)

El repo post–día 0 quedó abierto en 5 áreas que el informe 11 (escrito antes) no asignó a ninguna
persona. Los briefs deben repartirlas; propuesta de asignación (ajustable en el proceso, paso 1):

### 7.1 Mapeo JPA de las 13 entidades (ninguna tiene `@Table/@Column/relaciones` ni herencia resuelta)

- P2 mapea sus entidades: `Usuario` (+`Paciente/Funcionario/Medico/Administrador`, **herencia JOINED** sobre
  `usuario`), `Especialidad`, `Consultorio`, `Notificacion`.
- P3: `TurnoSemanal`.
- P4: `ReservaOrden`, `Pase`.
- `Anuncio` y `Consulta` no tienen CU en sprint 1 (`CarteleraService` e `HistoriaClinicaService` quedan para
  después): se mapean recién cuando esos CU se asignen (tentativo P2 / P3, según informe 011 §2).
- Referencia de columnas/tablas: `Documento de Modelo de Datos.md` §3.2 (NO hay SQL en el repo: las tablas
  las crea este trabajo).

### 7.2 Config de datasource Supabase + arranque local (bloqueante de todo `curl`)

- P2 dueño de `application.properties` (o `application.properties` + perfil local): URL Supabase, credenciales
  por env vars (se van a Render); nunca credenciales versionadas. Un solo PR revisado.
- Decisión a documentar en `PLAN.md` si se adopta Flyway (NO está en pom.xml): recomendación — **sí** para este
  sprint, dueño P2. Si el grupo descarta Flyway, los DDL van a Supabase manual y queda en `deudas.md`.

### 7.3 Spring Security + stub de token (el "bloqueante día 1" del informe 11)

- P2 crea `AuthService.validarSesion(token)` → `SesionDTO` (stub permitido `// STUB sprint1`) + filtro/
  SecurityConfig que inyecta token y rol a los 4 controllers; P4 colabora (tests contra Supabase en 2.1).
- `spring-boot-starter-security` **ya está en pom**: sin config, TODA ruta queda bloqueada por el basic
  default de Spring Security; el brief de P2 debe explicitarlo como tarea del día 1.

### 7.4 `GlobalExceptionHandler` (errors → ProblemDetail RFC 7807)

- P2 dueño (prometido por informes 008/009/011): jerarquía `NegocioException` ya existe en `exception/`
  (2 niveles desde el día 0); queda mapear → 400/404/409 con mensajes en español, RNF-09.
- Cada `BRIEF_Px.md` dice qué excepciones SU flujo mapea (ya listadas por CU en el informe 11 §4.C).

### 7.5 Tests (solo existe `contextLoads` vacío)

- 1 test unitario por service (happy + 1 alternativo), paquete por service; sin BD real (mock-based, como
  el ejemplo). Cada brief lista sus tests; P2 suma el test del handler de errores.

## 8. Contenido mínimo por brief (P1–P4)

Reparto conforme a informe 011 §2 (vigente, verificado contra el código). Los «archivos construidos» son
clases esqueleto que ya existen con firma; el brief lista exactamente qué `throw` va a reemplazar.

### BRIEF_P1 — Importación CSV + Pase Previo + Emitir Orden

- **CUs:** 3.5 Configurar Pase Previo · 3.6 Importación Masiva CSV · 4.3 Emitir Orden.
- **A implementar:** `service/CsvImportService.importar(...)` (firma `importar(MultipartFile archivo,
  EsquemaCsv esquema, ProcesadorFilaCsv procesador) → ReporteImportacionDTO`), los 4
  `Procesador*Csv extends ProcesadorFilaCsv` (`procesar(int numeroFila, String[] valores) → ResultadoFila`),
  `CatalogoService.configurarPasePrevio(Long especialidadId, boolean requierePase) → EspecialidadDTO`,
  `ReservaService.emitirOrden(String token, String identificadorOrden) → OrdenDTO`,
  `integration/PdfGenerator.generarOrdenPdf(ReservaOrden, TurnoSemanal, Paciente, Medico) → byte[]`.
- **Por partes:** extiende `ReservaRepository` (usa `buscarPorIdentificadorOrden`, guarda `EMITIDA`) y
  `PaseRepository` (`buscarPaseEnUso`, guarda `EN_USO→CONSUMIDO`) — dueño base P4; y `CatalogoService` /
  `CatalogoController` (`PATCH /api/especialidades/{id}/pase-previo`) — dueño base P2.
- **Depende de:** P2 (catálogos), P4 (reservas), P3 (`TurnoRepository`, lectura), P2 (auth stub),
  usuarios (`UsuarioRepository`).
- **RN clave:** ciclo de pase (HABILITADO→EN_USO→CONSUMIDO, `EstadoPase`), RF-23 presentación en ventanilla
  (plazos de `PresentacionFueraDePlazoException`, `OrdenInexistenteException`, `OrdenFechaInvalidaException`).
- **No hace:** alta de entidades (P2), lógica de reserva (P4), turnos (P3), consultas (hist. clínica, sprint 2).

### BRIEF_P2 — Catálogo + Usuarios + infra transversal

- **CUs:** 3.1 Alta de Especialidades · 3.3 Alta de Usuarios · 3.4 Alta de Consultorios. (Ramas masivas →
  sprint 2, por el riesgo del informe 11 de que P1 sea cuello de botella; P2 desarrolla primero sus altas
  individuales y prueba la ruta masiva contra el stub de P1.)
- **A implementar:** `CatalogoService` (darAltaEspecialidad/darAltaConsultorio/listarEspecialidades/
  **listarConsultorios(filtro, Pageable)** con `EspecialidadFiltro`/`ConsultorioFiltro`),
  `UsuarioService` (darAltaUsuario, listarUsuarios, obtenerPerfil… base; `registrarPaciente` lo impl. P4 por PR),
  repos dueño: `UsuarioRepository`, `EspecialidadRepository`, `ConsultorioRepository`;
  `NotificacionService.enviarCorreoActivacion(email, enlace)` contra `ResendIntegration` (mock en sprint 1);
  `CatalogoController` (POST `/api/especialidades`, `POST /api/consultorios` + listados) y `UsuarioController`
  (incl. `POST /api/usuarios/internos` y `POST /api/altaMasiva/*` declarado, funcionando en sprint 2).
- **Transversales según §7** — DÍA 1 y BLOQUEANTES: datasource Supabase (7.2), SecurityConfig+stub
  `AuthService.validarSesion` con P4 (7.3), `GlobalExceptionHandler` (7.4), decisión Flyway (7.2), y porción
  del mapeo JPA (7.1).
- **Depende de:** P4 (SupabaseAuthIntegration 2ª tanda, día 5), P1 (contrato de `CsvImportService` solo para
  stubs de masiva).

### BRIEF_P3 — Turnos

- **CUs:** 4.1 Alta de Turno · 4.2 Suspender Turno.
- **A implementar:** dueño único `TurnoService` (con los 8 métodos: obtenerDatosFormularioAlta /
  darAltaTurno / previsualizarSuspension / suspenderTurno / habilitarTurno / listarTurnosPorConsultorio /
  listarTurnosDelMedico / listarPacientesDelTurno), `TurnoController` (rutas del informe 006),
  `TurnoRepository` (dueño; ya tiene `buscarPorConsultorio`, `buscarSolapadosPorConsultorio/PorMedico`).
- **Claves:** RN-03 solapamiento — intervalo **semiabierto [desde, hasta)**, doble verificación (consultorio
  y médico); RN-11: `fechaEnVigorConfirmada` al confirmar (flujo de 2 pasos con
  `PreviewSuspensionDTO`); usa `buscarReservasConfirmadasPorTurno` de `ReservaRepository` (solo lectura,
  dueño base P4).
- **Depende de:** P2 (formularios: listarEspecialidades/listarConsultorios, `buscarPorPerfil`),
  P4 (read-only de reservas confirmadas), P2 (auth).
- **No hace:** reservas, catálogos; queda dueño tentativo de 5.1 (sprint 2) según informe 011 §2.

### BRIEF_P4 — Registro de Paciente + Reservar Orden + Supabase

- **CUs:** 2.1 Registro de Paciente · 2.2 Reservar Orden.
- **A implementar:** `ReservaService` base (`reservarOrden(String token, ReservaRequest) → ReservaDTO`;
  **sin medicoId ni pacienteId en el request**, ver §5 decisión 1); dueño base de `ReservaRepository`
  (`contarReservasActivas(turnoId, fecha)` — decidir query derivada vs `@Query`; `buscarPorIdentificadorOrden`
  declarada, P1 usa; `buscarReservasConfirmadasPorTurno` declarada, P3 usa) y `PaseRepository`
  (`buscarPaseHabilitado(pacienteId, especialidadId, fecha)` — RN-02 pase previo); base de
  `SupabaseAuthIntegration.registrarCuenta(email, password)` (1ª tanda del informe 011 §3, **día 1**);
  `registrarPaciente(RegistroPacienteRequest(String cedula, String email, String password))` por PR en
  `UsuarioService` de P2 (padrón RN-10: nombre/apellido del registro, no del request).
- **NO hace:** alta de usuarios internos (P2), flujo de emisión (P1).
- **Depende de:** P2 (`UsuarioRepository`, auth, PR en su `UsuarioService`), P3 (`TurnoRepository` lectura;
  compila día 2).
- **RN clave:** RN-04 cupo (`contarReservasActivas` + `cantidadCupos`), RN-08 paciente del token,
  generación del `identificadorOrden` (§5: sugerencia del informe 11 — lo genera el service, no el repo).

## 9. Proceso de redacción paso a paso

1. **Paso 0 — nombres:** completar el mapping `P1–P4 → nombres reales` (aún pendiente de confirmación) en la
   sección 1 del `PLAN.md`. Los archivos se llaman `BRIEF_Px.md`; si se confirman nombres, renombrar a
   `BRIEF_<Nombre>.md` en la misma pasada.
2. **Paso 1 — `PLAN.md`:** escrito al estilo del `PLAN.md` de Docs EJEMPLO. Secciones: TOC · asignaciones
   confirmadas (tabla P1–P4 ↔ CU, extraída del §8 de este plan) · una sección breve por persona (resumen de
   su brief con enlace, no duplicándolo) · cronograma día a día (basado en informe 011 §5, empezando en día 1
   y con los transversales §7.2–§7.4 del día 1) · dependencias de archivos compartidos (matriz informe 011 §3
   corregida con la realidad del repo (renombrar D1: `AuthService`; D3: `EsquemaCsv` en `dto/`; etc.) ·
   contrato API final (rutas del informe 006 + owner) · convenciones transversales · verificación final
   (checklist de cierre con curl, `mvnw test`, criterios de 7.3/7.4).
3. **Paso 2 — `entregable.md`:** ficha correspondiente 1:1 al ejemplo (Título / Origen / Objetivo / Alcance
   sí-no / RF-CU cubiertos / Riesgos / Criterios de cierre / Deudas previas / Notas), con 9 CU del sprint 1 y
   las deudas D-001+ como lista de deudas previas.
4. **Paso 3 — `deudas.md`:** crear con las 3 divergencias del §6 como `D-001` a `D-003` (contexto: informe 012
   y código `dia0/integracion`; criterio de cierre: PR de contratos que alinee código+firmas.md o decisión de
   dejar el código). Las deudas que surjan al redactar (ej. Flyway sí/no) se agregan ahí con origen/fecha.
5. **Paso 4 — los 4 `BRIEF_Px.md` (paralelizables):** 4 agentes/redactores, cada uno con un brief completo
   siguiendo §4 y el §8 correspondiente; verificar firmas verbatim contra el código del checkout
   `dia0/integracion` (las firmas y paths del ejemplo son de otro proyecto —UrbanSafe—: prohibido copiarlos,
   en particular nada de `com/geotravel/`). Cada brief cierra con sus "supuestos" (qué stubs permite, qué
   asume del día 1 de P2).
6. **Paso 5 — review cruzado:** releer los 4 briefs buscando: (a) contradicciones de esquema/shape JSON entre
   P1↔P2↔P3↔P4 (sobre todo `ReservaDTO` con `identificadorOrden` previo a 4.3, DTOs del formulario de alta de
   turno, y los `Page<T>` vs `PagedResponse<T>`); (b) que toda clase «por partes» tenga UN dueño y revisor
   idénticos entre el brief del dueño y el del extensor; (c) que cada `curl` del criterio tenga dueño de
   config para poder levantar la app (7.2). Correcciones en la misma pasada.
7. **Paso 6 — cierre:** los archivos quedan en `docs/briefs/sprint1/`; **el commit se hace solo con la
   aprobación del usuario** (verificando antes el branch de trabajo, según la política del repo).

## 10. Checklist de verificación antes de cerrar

- [ ] Cada endpoint que aparece en un `BRIEF_Px.md` figura también en la tabla «Contratos API finales» del
  `PLAN.md`, con verbo/ruta/owner idénticos.
- [ ] Las 12 clases compartidas del informe 011 §3 tienen estrategia (dueño único / por partes / stub
  compartido) y TIENEN un dueño único también en los briefs, con el nombre de archivo exacto del código
  (ej.: `ReservaRepository`, no `ReservaOrdenRepository`).
- [ ] TODA firma citada en un brief fue copiada del código fuente de `dia0/integracion` (revisar
  especialmente los 3 registros del §6 frente a `firmas.md`).
- [ ] Cada brief lista sus tests y el paquete; ese paquete NO repite el de otro.
- [ ] Los criterios de aceptación son ejecutables tras el día 1 de P2 (config 7.2 + security 7.3).
- [ ] Nadie reparte de nuevo el día 0: el texto arranca en «día 1» y cita los contratos como YA congelados
  (`dia0/integracion`).
- [ ] `@EnableScheduling` intacto; no se inventan rutas que no están en informe 006 ni en javadoc de
  controllers; códigos HTTP 400/404/409 vía `ProblemDetail` (RFC 7807) para todas las excepciones de negocio.
- [ ] Cada divergencia D-001..D-003 está en `deudas.md` y los 4 briefs la mencionan igual.

## 11. Deudas iniciales que debe crear `deudas.md`

Seguir el formato del ejemplo (`deudas.md` de Docs EJEMPLO): origen/fecha · contexto · motivo del
diferimiento · criterio de cierre.

1. **D-001 — enum `EstadoReserva` desalineado con firmas.md** (código =
   `{RESERVADA, CANCELADA, EMITIDA, ATENDIDA}`; firmas.md v2 adoptó `{RESERVADO, EMITIDO, CANCELADO}`).
   Criterio de cierre: PR único que alinee código+firmas.md, decidiendo qué se hace con `ATENDIDA`
   (necesaria para RF-16) — o actualización de firmas.md al enum del código.
2. **D-002 — nombre del repositorio de reservas** (`ReservaRepository` en código vs
   `ReservaOrdenRepository` en firmas.md/informe 010/011). Criterio de cierre: decide el grupo; si renombra,
   PR de contratos (código+firmas.md+briefs juntos).
3. **D-003 — `FallaServicioAuthException` (código) vs `FallaServicioAutenticacionException` (firmas.md)**.
   Idem criterio.
4. **D-004 (potencial, nace en redacción) — Flyway vs DDL manual en Supabase**: si el PLAN.md decide Flyway,
   deuda cerrada en el propio sprint (se agrega pom + `db/migration/V1__init.sql`); si no, queda DDL manual y
   deuda de reproducibilidad.
5. **D-005 (potencial) — `PacienteService` sin métodos (D2 informes 008/009)**: dueño se define con CU 3.2 en
   sprint 2; nota en `BRIEF_P2.md` sobre la clase vacía.

---

### Notas finales

- Este plan fue validado línea por línea contra el estado `dia0/integracion` @ `92eae92` (checkout principal;
  los 2 worktrees de contratos son históricos).
- Informes citados: 003 (reparto macro B1–B4 ≙ P1–P4 con olas), 005, 006, 007, 008/009 (esqueleto +
  decisiones D1–D13), 010 (firmas en diagramas), 011 (base), 012 (aplicación de categorías A/C).
- Si cambian los insumos (nuevo informe o PR de contratos), regenerar los apartados §5–§6 y volver al paso 5.
