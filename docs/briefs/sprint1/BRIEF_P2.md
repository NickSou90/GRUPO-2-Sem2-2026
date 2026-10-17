# Brief — P2 (Catálogo + Usuarios)

**Rol:** P2, CU 3.1 Alta de Especialidades · CU 3.3 Alta de Usuarios internos · CU 3.4 Alta de Consultorios, más el mapeo JPA de sus entidades (transversal 4 del PLAN §3).

> **Cambio de reparto (actualización):** los transversales 1–3 del PLAN §3 pasaron a personas de infra en el día 0: el punto 1 (datasource + Flyway) es de **Daniel** (`BRIEF_Daniel.md`) y los puntos 2 y 3 (SecurityConfig + stub de token y `GlobalExceptionHandler`) son de **Matias** (`BRIEF_Matias.md`). Este brief ya NO incluye esas tareas.
**Plazo:** Sprint 1 (10 días hábiles en total; el reparto interno del tiempo lo administrás vos).
**Prioridad sugerida:** (1) cerrar D-006 (params de paginación) y avisar al grupo — bloquea a todos los listados → (2) mapeo JPA de tus entidades (verifica después con el esquema de Daniel) → (3) altas 3.1/3.4 → 3.3 con activación → (4) 2ª tanda de SupabaseAuth, cuando P4 tenga funcionando su registrarCuenta.
**Producto:** MediSync (GRUPO 2 – Sem 2 2026). Stack: Java 21, Spring Boot 4.1.1, Spring Data JPA/Hibernate, Lombok y PostgreSQL en Supabase (deploy en Render).
**Estado de partida:** los contratos compilan en `dia0/integracion`; `application.properties` solo declara `spring.application.name=medisync`; `pom.xml` ya incluye `spring-boot-starter-security` y `spring-boot-starter-validation`; las entidades existen como clases Java, pero todavía no tienen mapeo JPA completo. No hay datasource, configuración de Security, `GlobalExceptionHandler`, migraciones ni tests funcionales. Los métodos de servicio siguen en `throw UnsupportedOperationException`.

---

## Tu misión

Implementar las altas y los listados individuales de especialidades, consultorios y usuarios internos; completar las operaciones de perfil y baja que ya tienen contrato; enviar el correo de activación con Resend (mock en este sprint); y completar el mapeo JPA de tus entidades (`Usuario` con herencia JOINED y subclases, `Especialidad`, `Consultorio`, `Notificacion`). También dejás listo `CatalogoService` para que P1 extienda esa clase por PR con `configurarPasePrevio`.

No implementas turnos (P3), reservas ni registro de pacientes (P4 implementa `registrarPaciente` por PR en tu `UsuarioService`), importación CSV real (P1; P2 prueba contra el stub de P1 apenas su contrato esté mergeado), el login completo CU 1.1 ni las ramas masivas de CU 3.1/3.3/3.4 (sprint 2). Sí entra el cierre de alta interna mediante `POST /api/auth/activar-cuenta`. No implementes `NotificacionService` fuera de `enviarCorreoActivacion` ni `SupabaseAuthIntegration` fuera del método de segunda tanda descrito abajo.

## Archivos a completar y a crear

Todos los paths de Java de esta sección son relativos al paquete raíz `GRUPO-2-Sem2-2026/Backend/medisync/src/main/java/com/grupo2_sem2_2026/medisync/`. Los paths de configuración, migración y pruebas son relativos a `GRUPO-2-Sem2-2026/Backend/medisync/`.

**Implementar reemplazando el `throw UnsupportedOperationException`:**

```text
service/CatalogoService.java
  darAltaEspecialidad(AltaEspecialidadRequest)
  configurarPasePrevio(Long, boolean)               [parte compartida con P1]
  listarEspecialidades(EspecialidadFiltro, Pageable)
  darAltaConsultorio(AltaConsultorioRequest)
  listarConsultorios(ConsultorioFiltro, Pageable)
service/UsuarioService.java
  obtenerPerfil(String)
  editarPerfil(String, EditarPerfilRequest)
  darAltaUsuario(AltaUsuarioRequest)
  listarUsuarios(UsuarioFiltro, Pageable)
  darBajaUsuario(Long)
service/NotificacionService.java
  enviarCorreoActivacion(String, String)
service/AuthService.java
  validarSesion(String)                              [stub de seguridad, // STUB sprint1]
  activarCuenta(String, String)                     [cierre CU 3.3]
integration/ResendIntegration.java
  enviarCorreo(String, String, String)              [mock local sprint 1]
integration/SupabaseAuthIntegration.java
  crearCuentaSinPassword(String)                    [segunda tanda: cuando P4 tenga registrarCuenta funcionando]
```

Las firmas completas y los tipos de retorno se detallan en «Detalle de implementación». No cambies firmas existentes ni muevas lógica entre servicios. `darAltaPaciente` en `CatalogoService` y los métodos CSV de altas no pertenecen a este trabajo del sprint.

**Crear/configurar (solo lo tuyo tras el cambio de reparto):**

```text
mapeo JPA de model/Usuario.java (+Paciente/Funcionario/Medico/Administrador), Especialidad.java,
Consultorio.java y Notificacion.java                  [transversal 4 del PLAN §3]
src/test/java/com/grupo2_sem2_2026/medisync/service/CatalogoServiceTest.java
src/test/java/com/grupo2_sem2_2026/medisync/service/UsuarioServiceTest.java
src/test/java/com/grupo2_sem2_2026/medisync/service/NotificacionServiceTest.java
```

Completa el mapeo JPA de `model/Usuario.java`, `Paciente.java`, `Funcionario.java`, `Medico.java`, `Administrador.java`, `Especialidad.java`, `Consultorio.java` y `Notificacion.java`; no crees repositorios nuevos para las subclases. ⚠ `Consultorio` (entidad) hoy no tiene `ubicacion`, pero `AltaConsultorioRequest`/`ConsultorioDTO` sí la exponen: agregá el atributo a la entidad y su columna del modelo de datos, o registrá la omisión como deuda antes de cerrar el mapeo.

## Especificación de los endpoints

Los contratos de rutas corresponden a `PLAN.md` §7. Las clases `CatalogoController`, `UsuarioController` y `AutentificacionController` actualmente no tienen mappings; implementa los mappings aquí indicados sin inventar rutas de otros proyectos. Toda ruta requiere bearer token salvo activación; las reglas de rol se aplican donde indica la tabla del plan. Los ejemplos de cuerpo reflejan los records existentes, salvo donde se señala una deuda de contrato.

### `POST /api/especialidades` — CU 3.1

Solo administrador. Devuelve `201 Created` con el recurso creado.

```json
{
  "nombre": "Cardiología",
  "descripcion": "Atención cardiovascular",
  "requierePase": true
}
```

`AltaEspecialidadRequest(String nombre, String descripcion, boolean requierePase)` → `EspecialidadDTO(Long id, String nombre, String descripcion, boolean requierePase)`:

```json
{"id": 12, "nombre": "Cardiología", "descripcion": "Atención cardiovascular", "requierePase": true}
```

### `GET /api/especialidades` — listado

Usuarios autenticados. Acepta `nombre`, `requierePase`, parámetros de paginación y orden. La firma devuelve `Page<EspecialidadDTO>`; el JSON de API debe envolverse como `PagedResponse<T>` (`contenido`, `pagina`, `tamano`, `totalElementos`). D-006 deja por decidir si los nombres HTTP son `pagina/tamano/orden` o `page/size/sort`; fijá la convención lo antes posible (bloquea a TODOS los listados del sprint) y comunicala al grupo en un único aviso.

```json
{
  "contenido": [{"id": 12, "nombre": "Cardiología", "descripcion": "Atención cardiovascular", "requierePase": true}],
  "pagina": 0, "tamano": 20, "totalElementos": 1
}
```

### `POST /api/consultorios` — CU 3.4

Solo administrador. Devuelve `201 Created`.

```json
{"numero": 4, "piso": 2, "ubicacion": "Ala norte"}
```

`AltaConsultorioRequest(int numero, int piso, String ubicacion)` → `ConsultorioDTO(Long id, int numero, int piso, String ubicacion)`:

```json
{"id": 8, "numero": 4, "piso": 2, "ubicacion": "Ala norte"}
```

### `GET /api/consultorios` — listado

Usuarios autenticados. Filtros opcionales `piso`, `numero`, `consultorioId`, con paginación y orden fijados según D-006. Respuesta `PagedResponse<ConsultorioDTO>`; ejemplo:

```json
{
  "contenido": [{"id": 8, "numero": 4, "piso": 2, "ubicacion": "Ala norte"}],
  "pagina": 0, "tamano": 20, "totalElementos": 1
}
```

### `POST /api/usuarios/internos` — CU 3.3

Solo administrador. Crea cuenta sin contraseña, devuelve `201 Created` con `UsuarioDTO` y envía correo de activación. El correo institucional se valida según RN-07. El cuerpo corresponde a `AltaUsuarioRequest(Perfil perfil, String cedula, String nombre, String apellido, String email, Long especialidadId)`; `especialidadId` se exige para el perfil médico.

```json
{
  "perfil": "MEDICO", "cedula": "45678901", "nombre": "Lucía", "apellido": "Pérez",
  "email": "lucia.perez@institucion.uy", "especialidadId": 12
}
```

Respuesta `UsuarioDTO(Long id, String cedula, String nombre, String apellido, String email, Genero genero, Perfil perfil, EstadoCuenta estado, Long especialidadId)`:

```json
{
  "id": 41, "cedula": "45678901", "nombre": "Lucía", "apellido": "Pérez",
  "email": "lucia.perez@institucion.uy", "genero": null,
  "perfil": "MEDICO", "estado": "PENDIENTE_ACTIVACION", "especialidadId": 12
}
```

### `GET /api/usuarios` — listado

Solo perfiles autorizados de administración. Filtros de `UsuarioFiltro(String nombre, String cedula, Genero genero, Perfil perfil, DireccionOrden orden)` y paginación. Devuelve `PagedResponse<UsuarioDTO>` con la misma forma anterior.

### `GET /api/usuarios/{id}` y `PUT /api/usuarios/{id}`

`GET` devuelve `UsuarioDTO` según el contrato de `PLAN.md`. **Pendiente de reconciliar:** el service existente solo declara `obtenerPerfil(String token) → PerfilDTO`, sin `id` ni método de consulta de usuario por id. No inventes una firma de service; registra/resuelve esta brecha con el equipo antes de fijar la implementación del GET. Ejemplo del response esperado por PLAN (no lo respalda aún una firma del service):

```json
{"id":41,"cedula":"45678901","nombre":"Lucía","apellido":"Pérez","email":"lucia.perez@institucion.uy","genero":"FEMENINO","perfil":"MEDICO","estado":"ACTIVA","especialidadId":12}
```

`PUT` usa el método real `editarPerfil(String token, EditarPerfilRequest request) → PerfilDTO`, por lo que devuelve perfil personal, no `UsuarioDTO`, y debe aplicar el ID del path solo si coincide con la identidad autenticada.

Request `EditarPerfilRequest(String telefono, String domicilio, Genero genero)`:

```json
{"telefono": "+598 99 123 456", "domicilio": "Av. Rivera 1200", "genero": "FEMENINO"}
```

Respuesta `PerfilDTO(String nombre, String apellido, String email, String telefono, String domicilio, Genero genero)`:

```json
{"nombre": "Lucía", "apellido": "Pérez", "email": "lucia.perez@institucion.uy", "telefono": "+598 99 123 456", "domicilio": "Av. Rivera 1200", "genero": "FEMENINO"}
```

### `DELETE /api/usuarios/{id}` — baja

Solo administrador. La implementación calcula baja lógica o física según RN-09 mediante `TipoBaja`. Responde `204 No Content` sin cuerpo; el modo concreto se registra internamente/queda disponible en el service, no como body HTTP.

### `POST /api/auth/activar-cuenta` — cierre CU 3.3

Público, porque el usuario todavía activa su cuenta. Respuesta `204 No Content`. El `AuthService` existente declara `activarCuenta(String tokenActivacion, String passwordNueva)`. **No existe `ActivarCuentaRequest` en `dto/` al momento de redactar**: definir el record/mapping (campos propuestos `tokenActivacion` y `passwordNueva`) y documentar el contrato antes de usarlo; no afirmar que el DTO ya existe.

```json
{"tokenActivacion":"enlace-token-de-un-solo-uso","passwordNueva":"ClaveSegura-2026"}
```

### `GET /api/auth/session` — soporte bootstrap

Requiere bearer token y devuelve `SesionDTO(String accessToken, String refreshToken, String usuarioId, String email, String nombreCompleto, Perfil perfil)`. En sprint 1 la validación del token es stub controlado. CU 1.1 y login completo permanecen fuera de alcance.

```json
{"accessToken":"stub-admin-sprint1","refreshToken":"","usuarioId":"41","email":"admin@institucion.uy","nombreCompleto":"Admin Demo","perfil":"ADMINISTRADOR"}
```

### Códigos y `ProblemDetail`

- `201`: alta de especialidad, consultorio o usuario interno.
- `200`: listados y consulta/edición de perfil.
- `204`: baja y activación de cuenta.
- `400`: `DatosInvalidosException` o errores de validación del request.
- `401`: token ausente, inválido o expirado; `403`: usuario autenticado sin rol/permisos.
- `404`: recurso no encontrado, por ejemplo `EspecialidadInexistenteException` o `UsuarioInexistenteException`.
- `409`: duplicados/conflictos, incluidos `EspecialidadDuplicadaException`, `ConsultorioDuplicadoException` y `UsuarioDuplicadoException`.
- `400`: también `CorreoFueraDeDominioException` (dato de entrada inválido). `FallaServicioAuthException` indica fallo del proveedor externo: mapea a `503 Service Unavailable` (o el status de integración que acuerde el grupo), no a conflicto de negocio.

El body de error usa Problem Details RFC 7807 (`type`, `title`, `status`, `detail`, `instance`); `detail` debe ser claro y estar en español. No devuelvas stack traces ni secretos.

## Detalle de implementación

### `CatalogoService` y `CatalogoController`

Conserva estas firmas exactas del código (los `throw` actuales se reemplazan; `Page` se convierte a `PagedResponse` en el controller):

```java
public EspecialidadDTO darAltaEspecialidad(AltaEspecialidadRequest request)
        throws DatosInvalidosException, EspecialidadDuplicadaException;
public EspecialidadDTO configurarPasePrevio(Long especialidadId, boolean requierePase)
        throws EspecialidadInexistenteException;
public Page<EspecialidadDTO> listarEspecialidades(EspecialidadFiltro filtro, Pageable pageable);
public ConsultorioDTO darAltaConsultorio(AltaConsultorioRequest request)
        throws DatosInvalidosException, ConsultorioDuplicadoException;
public Page<ConsultorioDTO> listarConsultorios(ConsultorioFiltro filtro, Pageable pageable);
```

Inyecta `EspecialidadRepository` y `ConsultorioRepository`. Valida campos obligatorios y reglas del CU; evita duplicados (`existsByNombre` y `existsByNumeroAndPiso`) y refuerza las restricciones con unicidad de base de datos. Implementa filtros ordenables/paginados usando los records existentes `EspecialidadFiltro` y `ConsultorioFiltro`; mapea a sus DTO. Para `configurarPasePrevio`, busca por ID, cambia solo `requierePase` y persiste: afecta reservas nuevas, no las ya creadas. P1 tiene esa clase compartida por partes y extiende el servicio por PR revisado por P2.

Añade mappings para `POST/GET /api/especialidades` y `POST/GET /api/consultorios` en el controller existente. El javadoc actual documenta POST y la futura ruta de pase previo; `PLAN.md` §7 establece los GET. Responde `201` en altas, `200` en listados. No agregues todavía importación masiva real.

### `UsuarioService` y `UsuarioController`

Firmas exactas disponibles en código:

```java
public PerfilDTO obtenerPerfil(String token);
public PerfilDTO editarPerfil(String token, EditarPerfilRequest request);
public UsuarioDTO darAltaUsuario(AltaUsuarioRequest request);
public Page<UsuarioDTO> listarUsuarios(UsuarioFiltro filtro, Pageable pageable);
public TipoBaja darBajaUsuario(Long usuarioId);
public RegistroPacienteResponse registrarPaciente(RegistroPacienteRequest request);
```

`registrarPaciente` también está firmado, pero lo implementa P4 por PR en esta clase; no lo sobrescribas ni cambies su firma. Para el alta interna aplica validaciones de datos, RN-07 (dominio institucional), especialidad obligatoria para médico, y unicidad con `UsuarioRepository.existsByCi` / `existsByEmail`. La secuencia del CU es primero crear cuenta remota sin contraseña, luego persistir localmente y enviar el enlace de activación; ante fallo de Supabase no dejes un usuario local huérfano. Persiste el usuario con estado pendiente y perfil correcto. Baja: usa `TipoBaja.LOGICA` cuando hay historial/relaciones que conservar y `TipoBaja.FISICA` cuando RN-09 permite borrar físicamente.

Completa los mappings de `POST /api/usuarios/internos`, `GET /api/usuarios`, `GET/PUT/DELETE /api/usuarios/{id}` en `UsuarioController`. `UsuarioService` no tiene método `obtenerUsuario(Long id)` y sus métodos de perfil reciben token; coordina la decisión sobre GET por ID antes de implementar, sin crear firma a escondidas. Para `PUT`, extrae el token de la autenticación y aplica autorización de pertenencia. Los listados deben mapear el `Page` a `PagedResponse<T>`.

### `NotificacionService`, `ResendIntegration` y segunda tanda de Supabase

Firma real:

```java
public void enviarCorreoActivacion(String email, String enlaceActivacion);
public void enviarCorreo(String email, String asunto, String contenidoHtml);
public String crearCuentaSinPassword(String email);
```

Implementa `enviarCorreoActivacion` delegando en `ResendIntegration.enviarCorreo(email, asunto, contenidoHtml)` con asunto y contenido HTML en español y enlace escapado. En sprint 1 la integración Resend es mock: permite testear sin red ni credenciales y no registra datos sensibles. Los otros métodos públicos de `NotificacionService` continúan en `throw UnsupportedOperationException`; no los “completes” incidentalmente. Conserva el método ya existente `crearCuentaSinPassword` como stub de segunda tanda (lo implementás cuando P4 tenga funcionando `registrarCuenta`), marcado `// STUB sprint1` y coordinado con P4, que es dueño de `SupabaseAuthIntegration.registrarCuenta(String email, String password)`.

Firma de activación exacta:

```java
public void activarCuenta(String tokenActivacion, String passwordNueva)
        throws TokenInvalidoException, TokenExpiradoException;
```

### Transversales (a), (b) y (c): pasaron a infra previa (ver los briefs de Daniel y Matias)

- **(a) datasource + Flyway** → **Daniel** (`BRIEF_Daniel.md`): él decide D-004, configura el datasource y crea `V1__init.sql`. Tu parte: alinearel mapeo de tus entidades con SUS tablas (`validate` cruzado) y avisarle CUALQUIER divergencia de columnas.
- **(b) SecurityConfig + filtro + stub `validarSesion`** → **Matias** (`BRIEF_Matias.md`). El stub del token puede quedar acotado a pruebas; tú solo coordinas las reglas por ruta cuando toques tus controllers.
- **(c) `GlobalExceptionHandler`** → **Matias**. Cuando necesites un mapping de excepción nuevo (p. ej. de la familia `CatalogoException`/`UsuarioException`), el pedido es por PR a él; tu handler-req queda registrado en tu brief pero no lo implementás.

### Transversal (d): mapeo JPA de las entidades P2

Consulta `DocumentosYDiagramas/Docs/Documento de Modelo de Datos.md` §3.2. Usa tablas `usuario`, `paciente`, `funcionario`, `medico`, `administrador`, `especialidad`, `consultorio` y `notificacion`. Mapea la jerarquía con `@Inheritance(strategy = InheritanceType.JOINED)` y claves primarias compartidas en tablas de subclase. El modelo relacional describe `usuario.tipo` y la especialización como total/disjunta; verifica con el equipo si se persiste ese atributo como discriminador explícito o se deriva desde la clase JPA, y conserva la unicidad de correo y la estrategia acordada para cédula por tipo. No añadas credenciales a `usuario`: Supabase las gestiona.

Completa `@Id`/generación de ID, `@Table`, columnas `snake_case`, nulabilidad y relaciones necesarias en las entidades existentes. `Paciente` agrega `registrado`. `Especialidad.nombre` es único; `Consultorio(numero, piso)` es único. `Notificacion` debe contemplar FKs `id_paciente`, `id_reserva` e `id_consulta` y la regla de que exactamente una de las dos referencias de origen esté presente; el modelo Java actual solo contiene `id`, `mensaje` y `fechaEnvio`, por lo que agrega asociaciones/campos según el MER y coordina tablas aún propiedad de P3/P4. Añade índices/restricciones también en Flyway. Revisa el desacuerdo existente entre campos Java (`dni`, `correo`) y columnas documentadas (`ci`, `email`) y establece el mapeo explícito.

## Tests a escribir

Tests unitarios basados en mocks, sin conexión a Supabase ni base real:

- `CatalogoServiceTest`: alta válida de especialidad y duplicado; alta de consultorio y combinación `(numero, piso)` duplicada; filtros/listados y ausencia al configurar pase previo. Mockea `EspecialidadRepository` y `ConsultorioRepository`.
- `UsuarioServiceTest`: alta interna correcta con creación sin password y notificación; al menos un alternativo (dominio inválido, duplicado o fallo Supabase sin persistencia); baja lógica frente a física con `TipoBaja` esperado. Mockea collaborators e interfaces.
- `NotificacionServiceTest`: confirma asunto/cuerpo/enlace delegados a `ResendIntegration` sin enviar correo real.

Sin `@SpringBootTest` en la suite, según la POC del proyecto (§4.9.8): no hay BD real
(Supabase) ni H2 dentro de `mvn test`. Patrón vigente (POC §4.9.4): services con
`@ExtendWith(MockitoExtension.class)`;
controllers con `@WebMvcTest` + `@MockitoBean` (Boot 4 eliminó `@MockBean`) + MockMvc.
Agregá además tus peticiones de 3.1/3.3/3.4 con assertions a la colección
`postman/Medisync-Sprint1.postman_collection.json` (201 + header Location + cuerpo; 409 en
duplicado; baseUrl variable — POC §4.9.5).

## Convenciones

- Token bearer de Supabase como primer argumento en operaciones autenticadas de service; el paciente/médico se resuelve desde el token cuando corresponda.
- Repositorios JPA estándar (`save`, `findAll`, `findById`) y derivadas con nombres claros. No renombres `existsByCi`, `existsByEmail`, `buscarPorCi`, `buscarPorPerfil`, `existsByNombre` ni `existsByNumeroAndPiso`.
- Errores por `ProblemDetail` RFC 7807, detalle legible en español (RNF-09).
- Los listados exponen `PagedResponse<T>(contenido, pagina, tamano, totalElementos)`; fija una sola nomenclatura de query params para todo el backend y registra D-006.
- Fechas ISO-8601 con zona `America/Montevideo`; IDs `Long`; enums del código vigente.
- No cambies firmas ya acordadas. Los cuerpos `throw UnsupportedOperationException` son stubs a reemplazar, no métodos para mover.
- Marca los stubs temporales como `// STUB sprint1`; no cambies `MedisyncApplication.java` ni quites `@EnableScheduling`.
- Para clases compartidas, el dueño implementa la base y revisa el PR del extensor, que debe contener únicamente el método/extensión acordados.

## Criterios de aceptación

Desde `GRUPO-2-Sem2-2026/Backend/medisync`:

```bash
./mvnw clean compile
./mvnw test
```

Ambos comandos terminan correctamente; tests cubren los casos anteriores. Con la infra del día 0 ya mergeada (datasource de Daniel + Security y handler de Matias) y backend en `localhost:8080`:

```bash
curl -i -X POST http://localhost:8080/api/especialidades \
  -H "Authorization: Bearer $TOK_ADMIN" -H "Content-Type: application/json" \
  -d '{"nombre":"Cardiología","descripcion":"Atención cardiovascular","requierePase":true}'
# 201 Created y EspecialidadDTO con id

curl -i -X POST http://localhost:8080/api/consultorios \
  -H "Authorization: Bearer $TOK_ADMIN" -H "Content-Type: application/json" \
  -d '{"numero":4,"piso":2,"ubicacion":"Ala norte"}'
# 201 Created y ConsultorioDTO con id

curl -i -X POST http://localhost:8080/api/usuarios/internos \
  -H "Authorization: Bearer $TOK_ADMIN" -H "Content-Type: application/json" \
  -d '{"perfil":"MEDICO","cedula":"45678901","nombre":"Lucía","apellido":"Pérez","email":"lucia.perez@institucion.uy","especialidadId":12}'
# 201 Created, estado PENDIENTE_ACTIVACION y correo mock invocado
```

Verifica además `GET /api/especialidades`, `GET /api/consultorios` y `GET /api/usuarios` con su forma `PagedResponse`; configurar pase previo para ID inexistente produce 404; duplicados producen 409; activación válida devuelve 204; y el filtro rechaza el token no reconocido. El comportamiento de 401/403 y el stub de token son de **Matias (día 0 de infra, previo al sprint)**; tus criterios los asumen. No uses los ejemplos con base real hasta disponer del esquema migrado (Daniel, `V1__init.sql`) y los tokens de entorno.

## Dependencias

- **Consume:** PostgreSQL/Supabase y variables de entorno; `UsuarioRepository`, `EspecialidadRepository` y `ConsultorioRepository` (dueño P2); `ResendIntegration` (dueño P2, mock); `SupabaseAuthIntegration` (P4 implementa `registrarCuenta`, P2 agrega `crearCuentaSinPassword`); DTOs/excepciones existentes.
- **Provee a:** P3, listados y repositorio de especialidades/consultorios/usuarios para formularios de turnos; P1, catálogos, auth stub y clases para pase previo; P4, repositorio de usuario, auth y soporte de `UsuarioService.registrarPaciente`.
- **Comparte:** P1 extiende `CatalogoService`/`CatalogoController` por PR con `configurarPasePrevio` y PATCH `/api/especialidades/{id}/pase-previo`; P4 extiende `UsuarioService` por PR con `registrarPaciente`; P4 es dueño de la primera tanda de `SupabaseAuthIntegration.registrarCuenta`, P2 añade la segunda tanda `crearCuentaSinPassword`. P2 es dueño de los repositories y del mapeo JPA (transversal 4). `application.properties`/`db/migration` son de Daniel; SecurityConfig + `GlobalExceptionHandler` son de Matias (día 0 de infra).

## Si te bloqueás

- Si la herencia `JOINED` no guarda el perfil, comprueba `@Inheritance`, IDs compartidos y la decisión pendiente sobre `usuario.tipo`; no sustituyas JOINED por SINGLE_TABLE sin acuerdo, porque el Modelo de Datos §3.1 define tablas por subclase.
- Si la unicidad falla con requests simultáneos, combina la prevalidación de repositorio con constraints únicas; traduce la violación de integridad a 409 y no dependas solo de `exists*`.
- `EspecialidadFiltro`, `ConsultorioFiltro`, `UsuarioFiltro` y `PagedResponse` ya existen en `dto/`; verifica sus campos antes de diseñar parámetros. `ActivarCuentaRequest` **no** existe actualmente.
- Si todas las rutas devuelven 401, puede ser el basic default de Spring Security porque aún falta `SecurityFilterChain`; es el comportamiento previsto hasta configurar el filtro. No lo atribuyas a un bug de cada controller.
- Si `GET /api/usuarios/{id}` no se puede enlazar a un método, el contrato de PLAN §7 y el service actual divergen: `obtenerPerfil(String token)` no obtiene un usuario por ID. Escala y acuerda endpoint/método sin falsear la firma actual.
- `PUT /api/usuarios/{id}`: el código (`editarPerfil(String, EditarPerfilRequest)`) devuelve `PerfilDTO` y el `PLAN.md` §7 ya lo refleja; mantene `PerfilDTO` si tocas esa ruta.
- Hay divergencias documentales D-001/D-002/D-003 registradas en `deudas.md`: `EstadoReserva` distinto a firmas, `ReservaRepository` vs `ReservaOrdenRepository` y `FallaServicioAuthException` vs `FallaServicioAutenticacionException`. Para P2 afecta directamente el nombre corto de `FallaServicioAuthException`: usa el tipo real del código hasta un PR conjunto de contratos.
- Las rutas de este brief proceden de `PLAN.md` §7, no del javadoc incompleto de los controllers; la ruta de activación es `/api/auth/activar-cuenta`. No reutilices rutas de UrbanSafe.
- P1/P4 son dueños de sus métodos por partes. Envía un PR con solo tu trabajo base y solicita revisión al extensor antes de integrar su método compartido.


## Si la base de datos de Daniel aún no está (y verificación cuando esté)

**Podés avanzar sin la BD:**

- Escribir el mapeo JPA completo de tus entidades: compila sin BD; su validación real es el arranque. Trabajá en paralelo con Daniel sin pisarlo: cualquier divergencia de columnas va a un PR conversado con él.
- Implementar los services y controllers de tus 3 CUs y probarlos UNITARIAMENTE con repos mockeados (patrón del POC): la suite no necesita datasource.
- Cerrar D-006 (los nombres de parámetros de paginación) y comunicarlo: no depende de la BD.
- Mock `ResendIntegration` para `enviarCorreoActivacion`: sin BD, sin red.

**Qué queda tapado:** todo `curl` con persistencia real, el `ddl-auto=validate` de tus entidades
y la prueba con datos sembrados. La verificación contra el esquema real es post-Daniel.

**Checklist de verificación cuando la parte de Daniel esté mergeada:**
1. Confirmar con Daniel: datasource + `V1__init.sql` aplicada (log `Migrating ... version 1 - init`).
2. Arrancar `./mvnw spring-boot:run` — tu mapeo debe pasar el `validate` contra sus tablas.
   Si Hibernate reclama una columna, el arbitraje es el Documento de Modelo de Datos y la resolución
   va en PR (tu mapa o su DDL, lo que corrija el desalineamiento).
3. Correr tu suite de tests unitarios (verde, como siempre — la suite no pega a BD).
4. Correr tus `curl` de criterios (201 + Location + JSON; 409 en duplicado; 401/404 en errores)
   y tus peticiones con `npx newman run`.
5. Probar el flujo completo 3.3: alta de interno → correo de activación con mock → `activar-cuenta` → 204.

## Supuestos

- El grupo adopta Flyway (recomendación) y resuelve D-004 con la migración `V1__init.sql`; si decide DDL manual, deja la alternativa reproducible y explícita.
- P2 define y comparte el token/perfil de prueba del stub y su condición de desactivación fuera del entorno local; `validarSesion` no valida criptográficamente un JWT real en sprint 1.
- La API se mantiene con el prefijo `/api` de `PLAN.md` §7. Poné el cierre de D-006 como tu primera tarea: es decisión transversal.
- La alta interna está en sprint 1, incluida la creación sin password y el endpoint público de activación. El login CU 1.1 completo y las importaciones masivas reales quedan para sprint 2.
- Los modelos Java actuales necesitan asociación/columnas adicionales para reflejar completamente las tablas documentadas. Los cambios de esquema y tablas compartidas se coordinan con los dueños P3/P4 antes de ejecutar la migración.
- Las firmas citadas son las del checkout de código; en los desacuerdos con `firmas.md` prevalece el código y las divergencias se cierran en un PR conjunto, no modificando firmas desde este brief.
