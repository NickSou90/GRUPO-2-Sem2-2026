# Brief — P4 (Registro de Paciente + Reservar Orden)

**Rol:** P4, responsable de CU 2.1 Registro de Paciente y CU 2.2 Reservar Orden; base de `ReservaRepository` y `PaseRepository`; primera tanda de `SupabaseAuthIntegration`; implementación de `registrarPaciente` por PR en el servicio de P2.
**Plazo:** Sprint 1 (10 días hábiles en total; el reparto interno del tiempo lo administrás vos).
**Prioridad sugerida:** (1) `registrarCuenta` (1ª tanda de SupabaseAuth: es la parte de tu trabajo de la que P2 y Matias dependen) → (2) núcleo de 2.1 → (3) núcleo de 2.2 con pruebas de cupo/pase → (4) listado/detalle/cancelación + cerrar con 2.1.
**Producto:** MediSync (GRUPO 2 – Sem 2 2026).
**Stack:** Java 21, Spring Boot 4.1.1 (`webmvc`), Spring Data JPA/Hibernate, Lombok, PostgreSQL Supabase; Maven (`./mvnw`). Código en `Backend/medisync`, paquete raíz `Backend/medisync/src/main/java/com/grupo2_sem2_2026/medisync/`.
**Estado de partida:** los contratos del día 0 compilan. No hay lógica de negocio ni mapeo JPA completo. Los métodos de `ReservaService` están en `throw UnsupportedOperationException`: `reservarOrden` → `"Sprint 1 — CU 2.2 Reservar Orden (RF-08)"`; `cancelarReserva` → `"Sprint 1 — RF-09"`; `listarReservas` → `"Sprint 1 — RF-10"`; `obtenerReserva` → `"Sprint 1 — RF-11"`; `emitirOrden` → `"Sprint 1 — CU 4.3 Emitir Orden (RF-23)"` (lo reemplaza P1). `UsuarioService.registrarPaciente` tiene `"Sprint 1 — CU 2.1 Registro de Paciente (RF-07)"`; `SupabaseAuthIntegration.registrarCuenta` tiene `"Sprint 1 — RF-07"`. `ReservaController` y `PacienteController` están vacíos y sin mappings; `UsuarioController` también está vacío y lo mantiene P2.

---

## Tu misión

Completar el registro de un paciente que figura en el padrón, incluida la creación de su cuenta en Supabase Auth, y permitir que un paciente autenticado reserve un turno con número e identificador únicos. Implementá el historial y detalle para que el frontend y P1 puedan localizar la reserva. La cancelación también entra en este sprint: `cancelarReserva` está documentado como RF-09 y su `throw` indica explícitamente Sprint 1.

No implementás la emisión de órdenes ni el PDF (P1), altas/catálogos de usuarios internos ni la infraestructura de seguridad global (P2), ni alta/suspensión de turnos (P3). Tampoco implementás CU 5.2 ni el listado HTTP de pases `GET /api/pases?estado=`: ambos quedan fuera de alcance y ese listado es Sprint 2. El ciclo de pase que inicia la reserva sí es parte de CU 2.2.

---

## Archivos a completar y a crear

Todos los paths Java siguientes son relativos a `Backend/medisync/src/main/java/com/grupo2_sem2_2026/medisync/`.

**A completar (reemplazá los `throw` de tu alcance, sin re-firmar métodos):**

- `service/ReservaService.java`: implementar `reservarOrden`, `cancelarReserva`, `listarReservas` y `obtenerReserva`. No tocar `emitirOrden`, que corresponde a P1, ni los métodos Sprint 2.
- `repository/ReservaRepository.java`: dueño P4 de la base; mantener las firmas existentes y agregar solo las consultas que exija la lógica o la propiedad de ordenación/filtros. El nombre de código es `ReservaRepository` aunque la entidad sea `ReservaOrden` (D-002).
- `repository/PaseRepository.java`: dueño P4 de la base; mantener las dos derivadas ya firmadas y el CRUD JPA heredado. P1 consumirá `buscarPaseEnUso` por PR.
- `integration/SupabaseAuthIntegration.java`: implementar `registrarCuenta(String email, String password)`; P2 agregará `crearCuentaSinPassword(String email)` en la segunda tanda (le sirve cuando ponga a punto el alta de internos). Preservar la estructura y el manejo de errores compartidos.
- `service/UsuarioService.java`: P2 es el dueño del archivo. Agregar `registrarPaciente` mediante PR pequeño y coordinado; no modificar métodos de alta interna de P2.
- `controller/ReservaController.java` y `controller/PacienteController.java`: agregar los mappings de reserva y autorregistro respectivamente. El registro se expone desde `PacienteController` y delega en `UsuarioService.registrarPaciente`; no dupliques ese método en otro servicio.

Firmas de service que no se deben alterar: `public ReservaDTO reservarOrden(String token, ReservaRequest request)`; `public void cancelarReserva(String token, Long reservaId) throws ReservaInexistenteException, CancelacionFueraDePlazoException`; `public Page<ReservaDTO> listarReservas(String token, FiltroReservasPaciente filtro, Pageable pageable)`; `public ReservaDTO obtenerReserva(String token, Long reservaId) throws ReservaInexistenteException, AccesoNoAutorizadoException`; `public RegistroPacienteResponse registrarPaciente(RegistroPacienteRequest request)`; `public String registrarCuenta(String email, String password)`.

**A completar en el modelo y a crear:**

- Completar el mapeo JPA existente en `model/ReservaOrden.java` y `model/Pase.java` con `@Id`, generación, tabla, columnas, enumeraciones y relaciones/FK del modelo de datos §3.2. Extender el modelo cuando falten datos necesarios para persistir el contrato: hoy `ReservaOrden` no declara `identificadorOrden` ni sus referencias a paciente, turno y pase; `Pase` no declara las referencias a paciente/especialidad/consulta. Definí con el equipo el mapeo antes de inventar columnas o asociaciones. Caso concreto a fijar: la entidad `Pase` persiste `fechaValidez` y el DTO/contrato HTTP usa `fechaVencimiento` — documentá el mapping (columna `fecha_validez` ↔ `fechaVencimiento`) para que el JSON no verse tentado a renombrar campos. Caso concreto a fijar: la entidad `Pase` persiste `fechaValidez` y el DTO/contrato HTTP usa `fechaVencimiento` — documentá el mapping (columna `fecha_validez` ↔ `fechaVencimiento`) para que el JSON no verse tentado a renombrar campos.
- Agregar `src/test/java/com/grupo2_sem2_2026/medisync/service/ReservaServiceTest.java` y `src/test/java/com/grupo2_sem2_2026/medisync/service/RegistroPacienteTest.java` (package `com.grupo2_sem2_2026.medisync.service`). Usar mocks; no requerir Supabase ni base real.
- Si la persistencia requiere un método derivado nuevo, agrégalo como extensión pequeña por PR cuando el repositorio lo comparta. P1 revisa las extensiones de repositorio.

El modelo de datos indica `reserva_orden` (`id`, `fecha`, `hora`, `numero`, `estado`, `id_paciente`, `id_turno`, `id_funcionario`, `id_pase`) y `pase` (`id`, `fecha_validez`, `estado`, `id_consulta`, `id_paciente`, `id_especialidad`). La ausencia actual de algunas propiedades Java es una tarea de mapeo, no autorización para cambiar el contrato HTTP.

---

## Especificación de los endpoints

Base de rutas: se adopta el prefijo verificable `/api` del informe 006 y del `PLAN.md` §7 (no `/api/v1`). Los controladores fuente todavía no tienen mappings: incorporalos conforme a estos contratos. Toda petición autenticada usa `Authorization: Bearer <JWT Supabase>`.

### `POST /api/pacientes/registro` — CU 2.1, público

El informe 006, el plan vigente y `PacienteController` como clase de padrón sustentan esta ruta. `RegistroPacienteRequest` es exactamente `record RegistroPacienteRequest(String cedula, String email, String password)`. Nombre y apellido no se aceptan en el body: salen del padrón (RN-10).

```json
{
  "cedula": "11111111",
  "email": "ana.perez@example.uy",
  "password": "Passw0rd!"
}
```

Respuesta `201 Created`, `RegistroPacienteResponse(Long usuarioId, String nombre, String apellido, String email)`:

```json
{
  "usuarioId": 42,
  "nombre": "Ana",
  "apellido": "Pérez",
  "email": "ana.perez@example.uy"
}
```

- `400 Bad Request` — `DatosInvalidosException` (datos ausentes o inválidos).
- `404 Not Found` — `PacienteNoEnPadronException` (RN-10: la cédula no corresponde a un paciente del padrón).
- `409 Conflict` — `CuentaYaRegistradaException` (ya existe cuenta para ese paciente/correo).

### `POST /api/reservas` — CU 2.2, paciente autenticado

Firma del DTO: `record ReservaRequest(Long turnoId, LocalDate fecha)`. No incluyas `pacienteId` ni `medicoId`: el paciente se resuelve desde el token (RN-08) y el médico es atributo del turno. El formato de fecha es ISO-8601, por ejemplo `2026-10-20`.

```json
{
  "turnoId": 18,
  "fecha": "2026-10-20"
}
```

Ejemplo de datos relacionados que el servicio consulta: `TurnoSemanal(id=18, cantidadCupos=12, estadoTurno=DISPONIBLE, dia=MARTES)` con su médico y especialidad; la especialidad puede tener `requierePase=true`. Estos datos no son campos adicionales del request.

Respuesta `201 Created`, shape exacto de `ReservaDTO(Long id, String identificadorOrden, Long pacienteId, Long medicoId, Long especialidadId, Long turnoId, LocalDate fecha, int numeroEnTurno, EstadoReserva estado)`:

```json
{
  "id": 73,
  "identificadorOrden": "MS-20261020-18-0007",
  "pacienteId": 42,
  "medicoId": 9,
  "especialidadId": 3,
  "turnoId": 18,
  "fecha": "2026-10-20",
  "numeroEnTurno": 7,
  "estado": "RESERVADA"
}
```

El ejemplo del identificador ilustra un valor único; el formato definitivo debe quedar documentado y no puede depender del repositorio. Generalo en `ReservaService` antes de persistir, salvo que el CU disponga lo contrario; el CU exige identificador único, no un patrón de texto concreto.

- `400 Bad Request` — `DatosInvalidosException` para datos incompletos o fecha inválida.
- `404 Not Found` — `TurnoInexistenteException` si el turno no existe o no está disponible para esa fecha.
- `409 Conflict` — `ReservaNoPermitidaException` (RN-08), `CapacidadTurnoAgotadaException` (RN-04) y `PaseRequeridoException` (RN-02), conforme a la convención de PLAN §7. No confundas esta excepción de negocio con el 403 del filtro de autenticación/rol.

### `GET /api/reservas` — historial propio

Autenticado como paciente. La firma de service es `Page<ReservaDTO> listarReservas(String token, FiltroReservasPaciente filtro, Pageable pageable)`. El filtro existente es `record FiltroReservasPaciente(Long especialidadId, LocalDate desde, LocalDate hasta, DireccionOrden orden)`. La respuesta HTTP envuelve la página en `PagedResponse<T>(List<T> contenido, int pagina, int tamano, long totalElementos)`.

```http
GET /api/reservas?especialidadId=3&desde=2026-10-01&hasta=2026-10-31&orden=ASC&pagina=0&tamano=20
```

```json
{
  "contenido": [
    {
      "id": 73,
      "identificadorOrden": "MS-20261020-18-0007",
      "pacienteId": 42,
      "medicoId": 9,
      "especialidadId": 3,
      "turnoId": 18,
      "fecha": "2026-10-20",
      "numeroEnTurno": 7,
      "estado": "RESERVADA"
    }
  ],
  "pagina": 0,
  "tamano": 20,
  "totalElementos": 1
}
```

HTTP devuelve `200 OK`; `401/403` corresponden al filtro de seguridad/rol. Para este brief se ejemplifica `pagina`, `tamano` y `orden` conforme al contrato `PagedResponse`; el grupo debe fijar esos nombres transversalmente (temprano por P2; §8 del PLAN) y usar una sola variante en controller, documentación y prueba.

### `GET /api/reservas/{id}` — detalle propio

La firma es `ReservaDTO obtenerReserva(String token, Long reservaId) throws ReservaInexistenteException, AccesoNoAutorizadoException`. Devuelve el mismo shape de `ReservaDTO` de la creación con `200 OK`.

- `404 Not Found` — `ReservaInexistenteException`.
- `403 Forbidden` — `AccesoNoAutorizadoException` si la reserva no pertenece al paciente autenticado.

### `DELETE /api/reservas/{id}` — cancelar reserva propia

Incluido en Sprint 1: el source declara `public void cancelarReserva(String token, Long reservaId) throws ReservaInexistenteException, CancelacionFueraDePlazoException` y el `throw` es `"Sprint 1 — RF-09"`. El informe 006 lista `DELETE /api/reservas/{id}`. En éxito devuelve `204 No Content`; la reserva cambia a `CANCELADA`, libera cupo y, si tenía pase, este vuelve a `HABILITADO` conforme a RN-13.

- `404 Not Found` — `ReservaInexistenteException`.
- `409 Conflict` — `CancelacionFueraDePlazoException` (RN-05, menos de 48 horas de antelación).
- `403 Forbidden` — denegación por pertenencia al usuario autenticado, si se valida en este flujo; coordinar el mapping con P2 porque la firma no declara `AccesoNoAutorizadoException`.

Fuera de este brief: `GET /api/pases?estado=` (Sprint 2, CU 5.2 según PLAN §7). No lo agregues como endpoint funcional. Los records existentes tienen firma `PaseDTO(Long id, Long pacienteId, Long especialidadId, LocalDate fechaVencimiento, EstadoPase estado)` y `OrdenDTO(String identificadorOrden, ReservaDTO reserva, String nombreArchivo, byte[] pdf)`; no son la respuesta de `POST /api/reservas` (`ReservaDTO`).

---

## Detalle de implementación

### CU 2.1 — registro y cuenta externa

1. Validá campos y formatos; request exacto `RegistroPacienteRequest(String cedula, String email, String password)`. No confíes en nombre/apellido enviados por cliente.
2. Consultá el padrón por cédula usando `Optional<Usuario> buscarPorCi(String ci)` de `UsuarioRepository` y verificá que corresponde al subtipo `Paciente` cargado previamente y aún no registrado. `PacienteNoEnPadronException` representa el flujo alternativo de RN-10.
3. Comprobá que no exista una cuenta previa; `boolean existsByEmail(String email)` de `UsuarioRepository` lleva a `CuentaYaRegistradaException`. Revisá también unicidad por CI cuando corresponda al discriminador del modelo.
4. Llamá `SupabaseAuthIntegration.registrarCuenta(String email, String password)`. La firma real devuelve `String` (UID de Supabase), no una entidad `Cuenta`. No persistas la contraseña localmente.
5. Creá/persistí el perfil `Paciente` con nombre y apellido del padrón, email proporcionado, `activo=true` y `registrado=true`; devolvé ID local y datos del padrón en `RegistroPacienteResponse`. El `Usuario` actual expone `dni`, `correo` y `activo`, mientras que el modelo relacional usa `ci`, `email`, `tipo`; coordiná el mapeo con P2 y no cambies las firmas del repositorio sin PR.
6. Gestioná el fallo externo/local para no confirmar registro parcial. El identificador Supabase no tiene propiedad declarada en el modelo actual; coordiná con P2 si el vínculo debe persistirse. No devuelvas secretos ni UID en el response existente.

El `CU 2.1` del Documento de Casos de Uso ordena verificar primero la cédula en padrón, luego la cuenta previa, crear la cuenta y confirmar. El documento de modelo de datos distingue paciente de padrón (`registrado=false`) de paciente que completó registro. Mantener esa distinción.

### CU 2.2 — reservar una orden

1. Recibí el `String token` como primer parámetro. Resolvé sesión/usuario y perfil a partir del token; RN-08 prohíbe aceptar un paciente del body. Si la cuenta no es paciente, lanzá `ReservaNoPermitidaException`.
2. Cargá el turno con `TurnoRepository.findById(Long)` heredado de `JpaRepository`. El código no declara `buscarPorId`; sí declara `Page<TurnoSemanal> buscarPorConsultorio(Long consultorioId, Pageable pageable)`. Si no existe o no puede reservarse en la fecha indicada, lanzá `TurnoInexistenteException`.
3. Validá estado, fecha de suspensión, día de semana y que la fecha corresponda al turno/franja. El `TurnoSemanal` tiene `cantidadCupos`, `estadoTurno` y `dia`; sus FKs de médico, especialidad y consultorio deben quedar en el mapeo coordinado con P3.
4. Para RN-04 compará `ReservaRepository.contarReservasActivas(Long turnoId, LocalDate fecha)` con `TurnoSemanal.cantidadCupos`. Considerá activas las reservas `RESERVADA`, no las canceladas. Si el total alcanzó el cupo, lanzá `CapacidadTurnoAgotadaException`. La consulta debe contar por turno y fecha y excluir `CANCELADA`.
5. Obtené del turno la especialidad. Si `Especialidad.requierePase` es `true`, consultá `PaseRepository.buscarPaseHabilitado(Long pacienteId, Long especialidadId, LocalDate fecha)`. Si no existe pase vigente asignado al paciente y especialidad, lanzá `PaseRequeridoException`. Si existe, asociá el pase y pasalo a `EstadoPase.EN_USO` (RN-14) en la misma unidad transaccional de la reserva.
6. Asigná el próximo número del turno, generá `identificadorOrden` único en el servicio y persistí `ReservaOrden` en estado `EstadoReserva.RESERVADA`. Asegurá concurrencia suficiente para no superar `cantidadCupos` ni repetir `(turno, fecha, numero)`; el MER exige esa unicidad.
7. Convertí a `ReservaDTO` incluyendo `identificadorOrden`, ids relacionados, fecha, `numeroEnTurno` y estado. El DTO tiene `numeroEnTurno`, no `numero`.

### Historial, detalle y cancelación

- `listarReservas(String token, FiltroReservasPaciente filtro, Pageable pageable)` devuelve `Page<ReservaDTO>` solo para el paciente identificado por token y aplica filtros por especialidad/fechas/orden. El controller traduce metadatos al record `PagedResponse`, sin cambiar la firma de service.
- `obtenerReserva(String token, Long reservaId)` valida existencia y pertenencia; produce `ReservaInexistenteException` o `AccesoNoAutorizadoException` según la firma documentada.
- `cancelarReserva(String token, Long reservaId)` valida plazo de 48 horas (RN-05), marca `CANCELADA` y reactiva a `HABILITADO` el pase asociado (RN-13) sin alterar su vigencia. El service declara exactamente `throws ReservaInexistenteException, CancelacionFueraDePlazoException`; no añadas excepciones checked a la firma.

### Clases compartidas y colaboración

- Sos dueño de la base de `ReservaRepository` (D-002) y `PaseRepository`. Sus contratos actuales son `long contarReservasActivas(Long turnoId, LocalDate fecha)`, `Optional<ReservaOrden> buscarPorIdentificadorOrden(String identificadorOrden)`, `List<ReservaOrden> buscarReservasConfirmadasPorTurno(Long turnoId)`, `Optional<Pase> buscarPaseHabilitado(Long pacienteId, Long especialidadId, LocalDate fecha)` y `Optional<Pase> buscarPaseEnUso(Long pacienteId, Long especialidadId)`. No reemplaces `save`, `findById` ni `findAll` por alias locales.
- P1 extiende los repos por PR, solo para lo que requiera emisión, y consume `buscarPaseEnUso`; vos implementás base. Para pases son dos derivadas, no un selector con estado variable: decisión de informe 010 §5.H y PLAN §8.
- P3 es dueño único de `TurnoRepository`. Consumí `findById` heredado y las firmas exactas del repo; no edites el archivo. Pedí métodos faltantes por PR.
- P2 es dueño de `UsuarioRepository`, `UsuarioService` y `UsuarioController`. `registrarPaciente` se agrega al `UsuarioService` por PR; P4 implementa `PacienteController` para el endpoint de padrón/registro conforme al informe 006. Acordá integración antes de tocar archivos compartidos.
- `SupabaseAuthIntegration` se trabaja en dos tandas: `registrarCuenta` es tuya (prioridad alta: P2 y Matias la consumen); `crearCuentaSinPassword` la implementa P2 más adelante. Colaborá con Matias en el stub de `AuthService.validarSesion`/`SecurityConfig` para el token de paciente (viste sus criterios). El handler global es de Matias; no lo reemplaces en paralelo.

---

## Tests a escribir

Testing según la POC del proyecto (Documento de Pruebas de Concepto §3.5/§4.9): unitarios y
**mock-based con JUnit + Mockito**. No uses credenciales, servicio Supabase real ni
`@SpringBootTest` en la suite (POC §4.9.8: `mvn test` corre sin BD). Patrón: services con
`@ExtendWith(MockitoExtension.class)`; controllers con `@WebMvcTest` + `@MockitoBean` + MockMvc.
Inyectá mocks para repositories, servicios de token y la integración externa, y sumá tus
peticiones con assertions a la colección `postman/Medisync-Sprint1.postman_collection.json`
(ejecutada con `npx newman run`, baseUrl en variable).

### `ReservaServiceTest`

Paquete `com.grupo2_sem2_2026.medisync.service`.

- Camino feliz: token PACIENTE, turno disponible con cupo, especialidad sin pase; verificar `RESERVADA`, `identificadorOrden`, número y llamada de persistencia.
- Cupo agotado: `contarReservasActivas` igual a `cantidadCupos`; verificar `CapacidadTurnoAgotadaException` y que no se guarde una reserva.
- Pase requerido ausente: `requierePase=true`, sin pase habilitado; verificar `PaseRequeridoException` y que no se cree una reserva.
- Recomendado: caso con pase encontrado confirma transición a `EN_USO`; casos turno inexistente y token/perfil no permitido.
- Para listado/detalle/cancelación, cubrir pertenencia, filtros/página, inexistencia y límite temporal si el alcance del endpoint se prueba en la suite.

### `RegistroPacienteTest`

Paquete `com.grupo2_sem2_2026.medisync.service` (prueba de `UsuarioService.registrarPaciente`, luego de integrar el PR de P2).

- Camino feliz: paciente del padrón sin cuenta; stub de `registrarCuenta` devuelve UID; verificar `Paciente` activo y registrado y `RegistroPacienteResponse` con nombre/apellido tomados del padrón.
- Cédula no registrada en padrón → `PacienteNoEnPadronException` y no llamar Supabase.
- Email ya registrado → `CuentaYaRegistradaException` y no crear cuenta externa.
- Opcional: error del proveedor de autenticación no deja persistencia local parcial.

Los mocks deben verificar que no se envía contraseña al repositorio y que paciente/medico no se aceptan desde el request de reserva. No sustituyas estos tests por un `contextLoads`.

---

## Convenciones

- **Código como fuente de verdad:** copiar firmas y nombres desde `dia0/integracion`; no las versiones anteriores de los diagramas o informes.
- **D-001 — Estado de reserva:** usar `EstadoReserva {RESERVADA, CANCELADA, EMITIDA, ATENDIDA}` del código. `firmas.md` conserva `{RESERVADO, EMITIDO, CANCELADO}`; no renombres los valores. `ATENDIDA` se conserva por RF-16.
- **D-002 — repositorio:** usar `ReservaRepository` del código sobre entidad `ReservaOrden`, no renombrar a `ReservaOrdenRepository`.
- **Token:** en operaciones autenticadas, el primer parámetro del service es `String token`; identidad del paciente sale del token (RN-08). No emitas JWT desde el backend.
- **Repositorios:** JPA estándar y nombres derivados existentes. No cambies ni dupliques firmas; `save`, `findById` y `findAll` son heredados.
- **Errores:** `ProblemDetail` RFC 7807, con detalle legible en español (RNF-09); P2 implementa `GlobalExceptionHandler`. Mapeos objetivo: 400 validación, 404 inexistente, 409 conflicto, 401/403 autenticación/rol/pertenencia.
- **Paginación:** records `Page<T>` en services y `PagedResponse<T>(contenido, pagina, tamano, totalElementos)` en la API. Usá los nombres de query que P2 fije al cerrar D-006.
- **Fechas:** ISO-8601; fechas de calendario como `LocalDate`. La configuración de zona horaria del backend es `America/Montevideo`.
- **Estados de pase:** `EstadoPase {HABILITADO, EN_USO, CONSUMIDO, VENCIDO}`. Transiciones de esta iteración: `HABILITADO → EN_USO` al reservar, `EN_USO → CONSUMIDO` al emitir (P1); cancelación reactiva a `HABILITADO` según RN-13.
- **Convivencia:** clase compartida por partes = dueño implementa base, extensor envía PR con solo el método y dueño revisa. Stubs necesarios se marcan `// STUB sprint1`. No tocar `@EnableScheduling`.

---

## Criterios de aceptación

Desde `GRUPO-2-Sem2-2026/Backend/medisync`:

```bash
./mvnw clean package -DskipTests
./mvnw test
```

Ambos comandos compilan y pasan. Los curls siguientes son post-integración: datasource Supabase de Daniel disponible, SecurityConfig de Matias permite acceso público solo al registro, JWT filtrado para operaciones privadas y `GlobalExceptionHandler` activo. No incluyas secretos en el repositorio.

```bash
# CU 2.1: endpoint público, devuelve 201 y RegistroPacienteResponse con datos del padrón
curl -i -X POST localhost:8080/api/pacientes/registro \
  -H 'Content-Type: application/json' \
  -d '{"cedula":"11111111","email":"p4@test.uy","password":"Passw0rd!"}'

# CU 2.2: paciente autenticado, devuelve 201 y ReservaDTO con identificadorOrden
curl -i -X POST localhost:8080/api/reservas \
  -H "Authorization: Bearer $TOK_PACIENTE" -H 'Content-Type: application/json' \
  -d '{"turnoId":18,"fecha":"2026-10-20"}'

# RN-04: turno lleno devuelve 409 ProblemDetail / CapacidadTurnoAgotadaException
curl -i -X POST localhost:8080/api/reservas \
  -H "Authorization: Bearer $TOK_PACIENTE" -H 'Content-Type: application/json' \
  -d '{"turnoId":18,"fecha":"2026-10-20"}'

# Historial paginado y detalle propio devuelven 200
curl -i 'localhost:8080/api/reservas?pagina=0&tamano=20' \
  -H "Authorization: Bearer $TOK_PACIENTE"
curl -i localhost:8080/api/reservas/73 -H "Authorization: Bearer $TOK_PACIENTE"

# Cancelación incluida en Sprint 1; devuelve 204 si cumple RN-05
curl -i -X DELETE localhost:8080/api/reservas/73 \
  -H "Authorization: Bearer $TOK_PACIENTE"
```

Verificá también que registro con cédula fuera de padrón devuelve 404 `PacienteNoEnPadronException`, correo duplicado devuelve 409 `CuentaYaRegistradaException`, reserva sin pase requerido devuelve 409 `PaseRequeridoException` y reserva inexistente devuelve 404 `ReservaInexistenteException`, siempre en `ProblemDetail` español.

---

## Dependencias

- **Consume:** `UsuarioRepository` y `UsuarioService` base de P2; P4 agrega `registrarPaciente` por PR. `TurnoRepository` de P3 solo lectura. `SupabaseAuthIntegration` común (base P4, segunda tanda P2). `AuthService.validarSesion` y SecurityConfig de Matias; P4 colabora con el stub. Consume datasource de Daniel y `GlobalExceptionHandler` de Matias.
- **Provee:** `ReservaRepository` base a P1 (emisión) y P3 (lectura de reservas confirmadas); `PaseRepository` base a P1 (ciclo de emisión); `SupabaseAuthIntegration.registrarCuenta` a P2 para completar la integración común. P1 puede localizar reserva por `buscarPorIdentificadorOrden`.
- **Comparte:** `ReservaService` y `ReservaController`: base de reservas P4, extensión de emisión P1 por PR. `ReservaRepository`/`PaseRepository`: base P4, extensión P1. `SupabaseAuthIntegration`: `registrarCuenta` P4 (temprano), `crearCuentaSinPassword` P2 (más adelante). `UsuarioService`/`UsuarioController` son de P2; P4 agrega su método de service por PR y coordina su controlador de registro sin invadir las altas internas.

---

## Si te bloqueás

- **D-001:** el enum compilable del código es `{RESERVADA, CANCELADA, EMITIDA, ATENDIDA}`; ajustá el uso del servicio a esos identificadores, no a los de `firmas.md`.
- **D-002:** la clase en `repository/` se llama `ReservaRepository`; no crees `ReservaOrdenRepository` paralelo. Entidad sigue siendo `ReservaOrden`.
- **Métodos reales de turno:** el código de `TurnoRepository` no declara `buscarPorId`; usá `findById(Long)` heredado. Sí declara `buscarPorConsultorio(Long consultorioId, Pageable pageable)` y dos `buscarSolapados...`; P4 solo consume el repo.
- **Pase, ¿una o dos derivadas?:** decidido en informe 010 §5.H: dos, `buscarPaseHabilitado(Long pacienteId, Long especialidadId, LocalDate fecha)` y `buscarPaseEnUso(Long pacienteId, Long especialidadId)`. El segundo queda disponible para P1; no agregues un estado como parámetro.
- **Formato del identificador:** el código actual no declara propiedad Java `identificadorOrden` en `ReservaOrden`, aunque `ReservaDTO` sí la requiere y el repo ya declara `buscarPorIdentificadorOrden`. Definí columna/índice único y formato con P1/P2 antes de migrar; el SERVICE lo genera, no el repositorio.
- **Mapeo de usuario:** `Usuario` contiene `dni` y `correo`, mientras `UsuarioRepository` deriva `existsByCi`, `existsByEmail` y `buscarPorCi`; el modelo relacional contiene `ci` y `email`. Acordá con P2 una representación JPA compatible con las derivadas antes de ejecutar consultas.
- **Ruta de registro discrepante:** informe 011 anterior propone `/api/usuarios/registro-paciente` y `/api/usuarios/paciente`; informe 006 lista `POST /api/pacientes/registro`, respaldado por el `PLAN.md` y el `PacienteController` del código (actualmente sin mappings). Este brief adopta `/api/pacientes/registro`; actualizá el contrato solo si P2 confirma una decisión transversal.
- **Cancelación:** no la difieras a Sprint 2: el código asigna a su `throw` el texto Sprint 1 y firma la excepción `CancelacionFueraDePlazoException`. `DELETE /api/reservas/{id}` está incluida en el contrato del `PLAN.md` §7. Mantente atento si el plan se actualiza al integrarse con el brief de P4/P1.
- Consultá `docs/briefs/sprint1/PLAN.md` §§6–8 y `deudas.md` para el esquema de PRs, estados y mapping HTTP; no cambies contratos existentes unilateralmente.

---


## Si la base de datos de Daniel aún no está (y verificación cuando esté)

**Podés avanzar sin la BD:**

- Implementar todo el service: `reservarOrden` (cupo RN-04, pase RN-02, `identificadorOrden`, transición `RESERVADA`), listado/detalle/cancelación, y `registrarPaciente` — todo verificable con repos e integración mockeados (patrón de la POC).
- Escribir el mapeo JPA de `ReservaOrden` y `Pase` (compila sin BD; la `validate` real es en el arranque) y los mappings de `ReservaController`/`PacienteController`.
- `registrarCuenta` contra Supabase Auth NO necesita la base de datos: es una llamada HTTP con credenciales por env vars — podés probarla con un entorno de Supabase antes de que Daniel termine, coordinando con Matias.
- Cerrar el formato de `identificadorOrden` y comunicarlo a P1 (lo consume en 4.3).

**Qué queda tapado sin BD:** los `curl` con persistencia real, la `validate` de tu mapeo, y la prueba del ciclo completo 2.2 → 4.3.

**Checklist de verificación cuando la parte de Daniel esté mergeada:**
1. Confirmar con Daniel: datasource + `V1__init.sql`, sobre todo `reserva_orden` y `pase` (¿ya está la columna de `identificadorOrden`? era tu pedido).
2. Arrancar la app: tu mapeo debe pasar `validate` contra sus tablas.
3. Tu suite unitaria: verde sin datasource, como siempre.
4. Correr tus `curl` de criterios: registro público 201, reserva 201 con `identificadorOrden`, cupo agotado 409, cancelación 204 con pase re-habilitado; y las peticiones de tu colección Newman.
5. Integrar con P1 la prueba del ciclo completo: reservar (2.2) → emitir (4.3) → la reserva queda `EMITIDA` y el pase `CONSUMIDO`.

## Supuestos

- El datasource es de Daniel y la autenticación transversal + handler de Matias (día 0 de infra); los curls son de aceptación post-integración, no requisitos para tu primer commit.
- Padrón significa un `Paciente` persistido previamente por las altas de P2/sprint 2. P4 no crea ni importa pacientes del padrón como parte de CU 2.1.
- Registro exitoso deja al usuario local `activo=true` y al subtipo `Paciente` con `registrado=true`; las credenciales residen en Supabase.
- Reserva de orden crea `EstadoReserva.RESERVADA`; `EMITIDA` y el consumo definitivo del pase son responsabilidad de P1 en CU 4.3.
- La generación y persistencia del identificador corresponden al servicio. El valor de ejemplo no congela un algoritmo de secuencia; la unicidad sí es obligatoria.
- Los códigos y mensajes de negocio pasan por el `GlobalExceptionHandler` de P2. Cualquier discrepancia entre la ruta resumida en PLAN, los informes antiguos y estos controllers se resuelve mediante PR coordinado, nunca renombrando firmas de service.
