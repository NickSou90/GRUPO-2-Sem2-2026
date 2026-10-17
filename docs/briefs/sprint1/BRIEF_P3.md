# Brief — P3 (Backend Turnos)

**Rol:** CU 4.1 Alta de Turno · CU 4.2 Suspender Turno; dueño único de `TurnoService`, `TurnoController`, `TurnoRepository` y del mapeo JPA de `TurnoSemanal`.
**Plazo:** Sprint 1 (10 días hábiles en total; el reparto interno del tiempo lo administrás vos). Los contratos del día 0 ya compilan, así que podés arrancar al toque.
**Producto:** MediSync (GRUPO 2 – Sem 2 2026). Stack: Java 21, Spring Boot 4.1.1, Spring Data JPA/Hibernate, Lombok y PostgreSQL (Supabase; deploy en Render).
**Estado de partida:** `TurnoService` contiene ocho métodos firmados con `throw UnsupportedOperationException` (mensajes exactos en «Detalle de implementación»); `TurnoController` es `@RestController` sin mappings; `TurnoRepository` extiende `JpaRepository<TurnoSemanal, Long>` y ya declara tres consultas derivadas. `TurnoSemanal` tiene `@Entity`, pero no tiene `@Id`, `@Table`, columnas ni relaciones JPA. No hay lógica de negocio ni datasource/mapeos completos.

---

## Tu misión

Implementar el módulo de turnos asignado: los pasos del alta de turno (CU 4.1), la previsualización y confirmación de suspensión (CU 4.2), la habilitación y las consultas declaradas en el servicio. Aplicar RN-03 al alta y a la habilitación, y RN-11 al cálculo y confirmación de la fecha de suspensión. Crear el mapeo JPA de `TurnoSemanal` y tests unitarios.

No implementes reservas ni lógica de cupos (P4), catálogos (P2) ni consultas/historia clínica (sprint 2). P3 queda como dueño tentativo de CU 5.1 `Registrar Consulta` (`HistoriaClinicaService`) en sprint 2; empieza su diseño cuando CU 4.2 quede estable.

## Archivos a completar y a crear

Todos los paths siguientes son relativos al paquete raíz `Backend/medisync/src/main/java/com/grupo2_sem2_2026/medisync/`.

**A completar:**

- `service/TurnoService.java`: implementar sus ocho métodos, conservando firmas y reemplazando los `UnsupportedOperationException` indicados abajo.
- `controller/TurnoController.java`: definir los siete mappings REST documentados y delegar la orquestación en `TurnoService`.
- `repository/TurnoRepository.java`: conservar las tres consultas derivadas existentes. Agrega consultas solo si los filtros de la API las requieren, sin renombrar ni alterar los contratos existentes.

**A crear:**

- Mapeo JPA de `model/TurnoSemanal.java`, según `Documento de Modelo de Datos.md` §3.2 (tabla `turno_semanal`). La entidad ya existe; completa sus anotaciones y relaciones/FK sin crear una segunda entidad.
- `src/test/java/com/grupo2_sem2_2026/medisync/service/TurnoServiceTest.java` y `src/test/java/com/grupo2_sem2_2026/medisync/controller/TurnoControllerTest.java`.

## Especificación de los endpoints

Todas las rutas autenticadas reciben `Authorization: Bearer <JWT Supabase>`. La autorización por rol depende del stub de autenticación y `SecurityConfig` de P2. Base de rutas según PLAN.md §7 e informe 006: `/api` (no `/api/v1`).

### 1. `POST /api/turnos` — alta (CU 4.1)

Rol: funcionario. Request `AltaTurnoRequest`; respuesta `201 Created`, `TurnoDTO`:

```json
{
  "diaSemana": "LUNES", "horaInicio": "09:00:00", "horaFin": "12:00:00",
  "medicoId": 17, "especialidadId": 4, "consultorioId": 2,
  "capacidadMaxima": 12
}
```

```json
{
  "id": 51, "diaSemana": "LUNES", "horaInicio": "09:00:00", "horaFin": "12:00:00",
  "medicoId": 17, "especialidadId": 4, "consultorioId": 2,
  "capacidadMaxima": 12, "estado": "DISPONIBLE"
}
```

`400 DatosInvalidosException` si faltan datos o el rango/capacidad no es válido; `409 SolapamientoTurnoException` por conflicto de médico o consultorio.

### 2. `GET /api/turnos` — listado

Acceso autenticado; filtros contractuales `consultorioId`, `especialidadId`, `estado` y paginación (`pagina`, `tamano`, `orden`, según convención acordada). Respuesta `200 PagedResponse<TurnoDTO>`:

```json
{
  "contenido": [{
    "id": 51, "diaSemana": "LUNES", "horaInicio": "09:00:00", "horaFin": "12:00:00",
    "medicoId": 17, "especialidadId": 4, "consultorioId": 2,
    "capacidadMaxima": 12, "estado": "DISPONIBLE"
  }],
  "pagina": 0, "tamano": 20, "totalElementos": 1
}
```

El PLAN declara filtros de especialidad y estado, pero el servicio actual solo ofrece listado por consultorio. No inventes una firma nueva para resolverlo: confirma si la API debe limitarse al filtro implementado o si el grupo acuerda extender el servicio.

### 3. `GET /api/turnos/mios` — turnos del médico autenticado

Rol: médico. Acepta filtros opcionales `minimoReservas`, `maximoReservas` y paginación. El médico se obtiene del token; no se recibe `medicoId`. Respuesta `200 PagedResponse<TurnoDTO>` con el mismo shape del listado.

```json
{
  "contenido": [{
    "id": 51, "diaSemana": "LUNES", "horaInicio": "09:00:00", "horaFin": "12:00:00",
    "medicoId": 17, "especialidadId": 4, "consultorioId": 2,
    "capacidadMaxima": 12, "estado": "DISPONIBLE"
  }],
  "pagina": 0, "tamano": 20, "totalElementos": 1
}
```

### 4. `GET /api/turnos/{id}/pacientes?fecha=2026-10-19` — pacientes del turno

Roles del informe 006: médico y funcionario. Respuesta de servicio `List<ReservaDeTurnoDTO>`; ejemplo:

```json
[
  {
    "identificadorOrden": "ORD-2026-00421", "numeroEnTurno": 1,
    "nombrePaciente": "Ana Pérez", "cedulaPaciente": "12345678",
    "estado": "RESERVADA", "pacienteId": 90
  }
]
```

La tabla de PLAN.md §7 menciona `PagedResponse<ReservaDeTurnoDTO>`, mientras que la firma existente devuelve `List<ReservaDeTurnoDTO>` y no recibe paginación. Conserva la firma del servicio y acuerda con el equipo si el controller devuelve la lista o la envuelve; no cambies el contrato de service unilateralmente. `fecha` es obligatoria e ISO `yyyy-MM-dd`. Errores: `404 TurnoInexistenteException`; `403 AccesoNoAutorizadoException` si corresponde por autorización del médico.

### 5. `POST /api/turnos/{id}/suspension/previsualizar` — preview (CU 4.2)

Rol: funcionario. Body JSON enum `TipoSuspension` como string; respuesta `200 PreviewSuspensionDTO`:

```json
"TEMPORAL"
```

```json
{
  "turno": {
    "id": 51, "diaSemana": "LUNES", "horaInicio": "09:00:00", "horaFin": "12:00:00",
    "medicoId": 17, "especialidadId": 4, "consultorioId": 2,
    "capacidadMaxima": 12, "estado": "DISPONIBLE"
  },
  "tipo": "TEMPORAL", "fechaEntradaEnVigor": "2026-10-26",
  "reservasAfectadas": [{
    "identificadorOrden": "ORD-2026-00421", "numeroEnTurno": 1,
    "nombrePaciente": "Ana Pérez", "cedulaPaciente": "12345678",
    "estado": "RESERVADA", "pacienteId": 90
  }]
}
```

`404 TurnoInexistenteException` si el turno no existe. La fecha y reservas se calculan conforme a RN-11; esta llamada no modifica el turno.

### 6. `POST /api/turnos/{id}/suspension/confirmar` — confirmar suspensión

Rol: funcionario. Body `SuspenderTurnoRequest`; `fechaEnVigorConfirmada` es la fecha que confirma el funcionario en el paso 2, no un valor supuesto por el backend. El `turnoId` del body debe coincidir con `{id}`. Respuesta `200 TurnoDTO`:

```json
{
  "turnoId": 51, "tipo": "TEMPORAL", "fechaEnVigorConfirmada": "2026-10-26"
}
```

```json
{
  "id": 51, "diaSemana": "LUNES", "horaInicio": "09:00:00", "horaFin": "12:00:00",
  "medicoId": 17, "especialidadId": 4, "consultorioId": 2,
  "capacidadMaxima": 12, "estado": "SUSPENDIDO_TEMPORAL"
}
```

`400 DatosInvalidosException` si la confirmación no coincide con los datos requeridos; `404 TurnoInexistenteException`. Vuelve a consultar reservas y recalcular RN-11 antes de persistir.

### 7. `POST /api/turnos/{id}/habilitacion` — habilitar

Rol: funcionario. Body `ModificacionTurnoRequest`; respuesta `200 TurnoDTO` en estado `DISPONIBLE`:

```json
{ "diaSemana": "MARTES", "horaInicio": "10:00:00", "horaFin": "13:00:00" }
```

`404 TurnoInexistenteException`; `409 SolapamientoTurnoException` si el cambio de día/franja genera conflicto RN-03. Valida datos de entrada antes de persistir.

### Errores comunes

- `400 Bad Request`: validación de entrada, mapeada por P2 a `ProblemDetail` (`DatosInvalidosException`).
- `404 Not Found`: recurso ausente, `TurnoInexistenteException`.
- `409 Conflict`: solapamiento de agenda, `SolapamientoTurnoException`.
- `401/403`: autenticación o rol; infraestructura transversal de P2. En el listado de pacientes puede aplicar `AccesoNoAutorizadoException`.

## Detalle de implementación

### CU 4.1 — alta en dos pasos (RN-03)

1. `obtenerDatosFormularioAlta(String token)` arma el formulario en una sola llamada: consume `CatalogoService.listarEspecialidades(EspecialidadFiltro filtro, Pageable pageable)` y `CatalogoService.listarConsultorios(ConsultorioFiltro filtro, Pageable pageable)` (P2), más `UsuarioRepository.buscarPorPerfil(Perfil.MEDICO)` (P2). Mapea los resultados a `DatosFormularioAltaDTO(especialidades, consultorios, medicos)`; los médicos retornan como `UsuarioDTO`.
2. El funcionario envía `AltaTurnoRequest(diaSemana, horaInicio, horaFin, medicoId, especialidadId, consultorioId, capacidadMaxima)` a `darAltaTurno(String token, AltaTurnoRequest request)`.
3. Valida requeridos, `horaInicio < horaFin` y capacidad positiva. Comprueba ambos ejes de RN-03, sin asumir que validar solo el consultorio basta.
4. Consulta `buscarSolapadosPorConsultorio(consultorioId, dia, desde, hasta)` y `buscarSolapadosPorMedico(medicoId, dia, desde, hasta)`. Rechaza conflicto con `SolapamientoTurnoException`; inserta sin conflicto con `EstadoTurno.DISPONIBLE`.

El intervalo es semiabierto **[desde, hasta)**: un turno que termina exactamente cuando otro comienza no se solapa. Valida también la relación entre médico y especialidad según el modelo; coordina la forma de consultar la especialidad asignada con P2.

### CU 4.2 — suspensión en dos pasos (RN-11)

1. `previsualizarSuspension(String token, Long turnoId, TipoSuspension tipo)` obtiene el turno o lanza `TurnoInexistenteException`. Lee las confirmadas mediante `ReservaRepository.buscarReservasConfirmadasPorTurno(Long turnoId)` (lectura de clase de P4); compone `PreviewSuspensionDTO` con las reservas afectadas y fecha calculada respetando RN-11. Sin reservas pendientes, la suspensión puede ser inmediata. No guarda cambios.
2. El funcionario revisa y confirma la fecha propuesta. `suspenderTurno(String token, SuspenderTurnoRequest request)` vuelve a leer reservas y recalcula. Solo persiste cuando acepta `fechaEnVigorConfirmada` y la fecha confirmada satisface la regla; aplica `SUSPENDIDO_TEMPORAL` o `SUSPENDIDO_PERMANENTE` conforme a `TipoSuspension`. No des por confirmada la fecha en el paso de preview.
3. `habilitarTurno(String token, Long turnoId, ModificacionTurnoRequest cambios)` vuelve a estado disponible según las reglas del turno; si modifica día u horario, repite las dos comprobaciones RN-03 excluyendo el propio turno del resultado de conflicto.

En este brief el scope de reglas es **RN-03 y RN-11**. No implementes cálculo de cupos (P4); no conviertas el preview en una reserva ni alteres la lógica de reservas de P4.

### Contratos existentes y throws a reemplazar

Las firmas del source prevalecen sobre `firmas.md` cuando difieren. Conserva estos ocho métodos literalmente:

```java
public DatosFormularioAltaDTO obtenerDatosFormularioAlta(String token) {
public TurnoDTO darAltaTurno(String token, AltaTurnoRequest request)
        throws DatosInvalidosException, SolapamientoTurnoException {
public PreviewSuspensionDTO previsualizarSuspension(String token, Long turnoId, TipoSuspension tipo)
        throws TurnoInexistenteException {
public TurnoDTO suspenderTurno(String token, SuspenderTurnoRequest request)
        throws TurnoInexistenteException {
public TurnoDTO habilitarTurno(String token, Long turnoId, ModificacionTurnoRequest cambios)
        throws TurnoInexistenteException, SolapamientoTurnoException {
public Page<TurnoDTO> listarTurnosPorConsultorio(String token, Long consultorioId, Pageable pageable) {
public Page<TurnoDTO> listarTurnosDelMedico(String token, FiltroTurnosMedico filtro, Pageable pageable) {
public List<ReservaDeTurnoDTO> listarPacientesDelTurno(String token, Long turnoId, LocalDate fecha)
        throws TurnoInexistenteException, AccesoNoAutorizadoException {
```

Reemplaza los cuerpos que lanzan, respectivamente: `UnsupportedOperationException("Sprint 1 — CU 4.1 Alta de Turno, pasos 1-2 (RF-20)")`; `UnsupportedOperationException("Sprint 1 — CU 4.1 Alta de Turno, pasos 3-7 (RF-20)")`; `UnsupportedOperationException("Sprint 1 — CU 4.2 Suspender Turno, pasos 4-5 (RF-21)")`; `UnsupportedOperationException("Sprint 1 — CU 4.2 Suspender Turno, pasos 6-7 (RF-21)")`; `UnsupportedOperationException("Sprint 1 — RF-22")`; `UnsupportedOperationException("Sprint 1 — RF-24")`; `UnsupportedOperationException("Sprint 1 — RF-18")`; y `UnsupportedOperationException("Sprint 1 — RF-14")`.

### Mapeo y clases compartidas

`TurnoSemanal` corresponde a `turno_semanal`: `id`, `dia`, `hora_inicio`, `hora_fin`, `cantidad_cupos`, `estado`, `fecha_suspension`, `id_medico`, `id_especialidad`, `id_consultorio`, `id_funcionario`. Usa §3.2 del modelo de datos como fuente de columnas/FK; `fecha_suspension` admite nulo. El enum del código es `EstadoTurno {DISPONIBLE, SUSPENDIDO_TEMPORAL, SUSPENDIDO_PERMANENTE}`. `TipoSuspension {TEMPORAL, PERMANENTE}` y `DiaSemana {LUNES, MARTES, MIERCOLES, JUEVES, VIERNES, SABADO, DOMINGO}` también se toman del código.

No edites las entidades/repositories de P2 para resolver referencias; coordina el mapeo con sus dueños. `ReservaRepository` pertenece a P4: solo consume `buscarReservasConfirmadasPorTurno(Long turnoId)`; no modifiques sus métodos base. Nombre real del repo: `ReservaRepository` (D-002), aunque `firmas.md` use otro nombre.

## Tests a escribir

Testing según la POC (§3.5/§4.9): JUnit + Mockito, mock-based, sin BD real ni `@SpringBootTest`.
Ubicación de servicio: `com.grupo2_sem2_2026.medisync.service`; controller: `com.grupo2_sem2_2026.medisync.controller` (ajusta al patrón de tests establecido en el módulo).

- `TurnoServiceTest`: alta exitosa crea/retorna un turno `DISPONIBLE`; verifica llamadas a ambas derivadas de solapamiento.
- Solapamiento detectado (por consultorio o médico) lanza `SolapamientoTurnoException` y no persiste. Simúlalo haciendo que una de las consultas mock devuelva un turno conflictivo.
- CU 4.2: preview recupera las reservas confirmadas, arma `PreviewSuspensionDTO` con su fecha; después confirmar suspende el turno con el tipo/fecha confirmados.
- Mock explícito de `ReservaRepository`: su método `buscarReservasConfirmadasPorTurno` puede continuar con `UnsupportedOperationException` si P4 aún no integró la consulta; el test de P3 prueba contra el contrato mockeado, no contra ese cuerpo temporal.
- `TurnoControllerTest` (patrón POC §4.9.4): `@WebMvcTest(TurnoController.class)` +
  `@MockitoBean` del service + MockMvc; verificar status/JSON/delegación para alta, un preview
  y una confirmación.

No dependas de Supabase ni de datasource real para unit tests (la persistencia se valida por
la colección Postman/Newman del sprint). Agregá escenario de turno inexistente para asegurar
el `404` con el handler de Matias. Sumá tus peticiones de turnos con assertions a
`postman/Medisync-Sprint1.postman_collection.json`.

## Convenciones

- Preserva nombres y firmas compilables del checkout; código > `firmas.md` si hay divergencias. No renombres derivadas JPA existentes.
- Repositorio JPA estándar: hereda `save`, `findAll`, `findById`; nombres derivados claros, sin alias español innecesario.
- Intervalos de agenda semiabiertos **[desde, hasta)**; igualdad entre fin e inicio no es conflicto.
- Fechas ISO-8601; `LocalDate` en JSON como `yyyy-MM-dd`, horas `LocalTime` como `HH:mm:ss`; zona de operaciones `America/Montevideo` cuando se necesite fecha actual.
- Paginación en `PagedResponse<T>(contenido, pagina, tamano, totalElementos)`. Los parámetros transversales los termina de fijar P2 (D-006); no inventar shapes alternativos sin esa coordinación.
- Errores `ProblemDetail` RFC 7807 con `detail` claro en español (RNF-09), mapeados por el `GlobalExceptionHandler` de P2.
- Las llamadas autenticadas usan `String token` como primer parámetro de servicio. El backend no emite JWT.
- No tocar `@EnableScheduling`; no versionar secretos. Prefijo vigente en el PLAN: `/api`; cambios de prefijo se confirman transversalmente.

## Criterios de aceptación

Desde `GRUPO-2-Sem2-2026/Backend/medisync`:

```bash
./mvnw clean package -DskipTests
./mvnw test
```

Los tests de P3 pasan sin BD real. Una vez disponibles datasource, SecurityConfig y handler de P2 y las consultas de P4 (post-integración), validar el conflicto de alta:

```bash
curl -i -X POST localhost:8080/api/turnos \
  -H "Authorization: Bearer $TOK_FUNC" -H "Content-Type: application/json" \
  -d '{"diaSemana":"LUNES","horaInicio":"09:00:00","horaFin":"12:00:00","medicoId":17,"especialidadId":4,"consultorioId":2,"capacidadMaxima":12}'
# Con conflicto RN-03: 409 ProblemDetail, excepción de negocio SolapamientoTurnoException.
```

Validar preview y su respuesta con reservas mockeadas o integración habilitada:

```bash
curl -i -X POST localhost:8080/api/turnos/51/suspension/previsualizar \
  -H "Authorization: Bearer $TOK_FUNC" -H "Content-Type: application/json" -d '"TEMPORAL"'
# 200 PreviewSuspensionDTO con turno, tipo, fechaEntradaEnVigor y reservasAfectadas.
```

Completar además el flujo de confirmación con la fecha que mostró preview (no con otra calculada por el cliente) y verificar `TurnoDTO` actualizado. Mientras no haya datasource/JPA, la prueba de `curl` queda explícitamente **post-integración**.

## Dependencias

- **Consume:** `CatalogoService` (P2: `listarEspecialidades`/`listarConsultorios`); `UsuarioRepository` (P2: médicos vía `buscarPorPerfil`); `ReservaRepository` (P4: lectura de confirmadas); auth stub y `GlobalExceptionHandler` (P2).
- **Provee a:** P4 y P1, lectura de agenda a través de `TurnoRepository` (incluidas las consultas de solapamiento y `buscarPorConsultorio`).
- **Comparte:** ninguna clase propia. P3 es dueño único de `TurnoService`, `TurnoController` y `TurnoRepository`; no hay extensión por partes de esas tres clases.

## Si te bloqueás

- Para verificar RN-03 en un test, mockea una lista no vacía en `buscarSolapadosPorConsultorio` o `buscarSolapadosPorMedico`, comprueba `SolapamientoTurnoException` y que `save` no se llamó. Asegura además que ambos métodos se consultan para cada creación.
- Si `buscarReservasConfirmadasPorTurno` aún lanza `UnsupportedOperationException`, no dependas de su implementación incompleta: mockea la firma del contrato y deja la integración de la query a P4.
- Si ves `ReservaOrdenRepository` en `firmas.md`, el nombre compilable es `ReservaRepository` (D-002); no renombres ni crees un duplicado.
- Si `GET /api/turnos` exige filtros que no cubre `listarTurnosPorConsultorio`, acuerda con el grupo la expansión antes de agregar una firma. Lo mismo para la discrepancia `List` versus `PagedResponse` en pacientes.
- Usa `Documento de Modelo de Datos.md` §3.2 para columnas/FK de `turno_semanal`; consulta a P2 antes de acoplarte a cambios aún pendientes del mapeo de `Usuario`, `Consultorio` o `Especialidad`.
- En discrepancia entre `firmas.md` y código, conserva el source y comunica el ajuste: los briefs documentan contratos, no los re-firman.


## Si la base de datos de Daniel aún no está (y verificación cuando esté)

**Podés avanzar sin la BD:**

- Implementar los 8 métodos de `TurnoService` completos (formularios, alta con doble verificación de solapamiento, previa/confirmación de suspensión, listados) con repos mockeados: JUnit/Mockito cubre toda tu lógica.
- Escribir el mapeo JPA de `TurnoSemanal` (compila sin BD; su `validate` real es en el arranque) y los mappings de `TurnoController`.
- Declarar tus excepciones con el mapping HTTP (409 solapamiento, 404 turno inexistente) — pedido por PR a Matias si falta alguno.
- Probar el flujo previa → confirmación con `ReservaRepository` mockeado (la derivada de P4 puede seguir en `throw`; tu test va contra el contrato mockeado).

**Qué queda tapado sin BD:** los `curl` post-integración y la `validate` real del mapeo.

**Checklist de verificación cuando la parte de Daniel esté mergeada:**
1. Confirmar con Daniel que `V1__init.sql` incluye la tabla `turno_semanal` con las columnas del Modelo de Datos §3.2 (unicidad por consultorio y por médico si el modelo la define).
2. Arrancar la app: el `validate` de Hibernate debe pasar con tu `TurnoSemanal` mapeado contra su tabla.
3. Correr los `curl` de tus 7 endpoints con token (conflicto de alta → 409 `SolapamientoTurnoException`; suspender turno inexistente → 404) y las peticiones de tu colección Newman.

## Supuestos

- P2 completa auth, catálogos, entidades compartidas, datasource y manejo RFC 7807; P4 integra `ReservaRepository` y mantiene su propiedad base.
- La fecha de entrada en vigor se presenta en preview y la confirma el funcionario en la segunda llamada, conforme a RN-11. La confirmación vuelve a validar reservas antes de guardar.
- El enum persistido y serializado es el del código (`EstadoTurno`); no se reutilizan valores de diagramas o firmas antiguos.
- Cupos/reservas y cualquier cálculo de capacidad pertenecen a P4. El diseño de `HistoriaClinicaService` para el CU 5.1 empieza después de estabilizar CU 4.2 en sprint 2.
- Paginación de listado de pacientes y compatibilidad de filtros de `GET /api/turnos` quedan sujetas a confirmación por las discrepancias anotadas; no se altera ninguna firma existente mientras tanto.
