# Brief — Matias (Infra de seguridad y de errores: transversales previos al sprint)

**Rol:** Encargado de los transversales 2 y 3 del `PLAN.md` §3: **Spring Security + stub de
token** y **`GlobalExceptionHandler`**. Se aplican en la **jornada previa al arranque del sprint**
(junto con el trabajo de Daniel en la base de datos) para que el sprint arranque con la
infraestructura lista. La llamada "día 0" es de contexto, no de calendario.
**Plazo:** tu trabajo se entrega MERGEADO antes de que arranque el sprint de 10 días; el ritmo
lo administrás vos. Es el encargo con la restricción de prioridad más fuerte del grupo: todo
el sprint asume tus dos piezas ya mergeadas.
**Producto:** MediSync (GRUPO 2 – Sem 2 2026). Repo `GRUPO-2-Sem2-2026/`, rama `dia0/integracion`.
**Stack:** Java 21 + Spring Boot 4.1.1 (starters gen. 4: `webmvc`). El starter
`spring-boot-starter-security` ya está en el pom.
**DB:** PostgreSQL Supabase (config la prepara Daniel en su propio brief: para tu trabajo basta
que la app pueda volver a arrancar con datasource).

---

## Tu misión

Dejar el backend en dos estados verificables en cuanto a seguridad y errores:

1. **Seguridad:** endpoints públicos accesibles, el resto **401** sin token, y con token el
   request pasa (con el rol resuelto) a los 4 controllers del sprint.
2. **Errores:** toda excepción de negocio del paquete `exception/` se convierte, en todos
   los casos, en un **`ProblemDetail` RFC 7807**, con mensaje enlazado en español (RNF-09),
   nunca en un 500 genérico con stack trace.

De aquí en adelante, P4 prueba "reserva con token", P1 prueba "emisión con rol funcionario",
P2 prueba "alta de especialidad admin" — TODO depende de que tu config exista y funcione
antes del arranque del sprint.

**Dos salvedades de coordinación:**

- `AuthService.validarSesion(token)` pasa a ser de P2 pero **el stub lo escribís vos como parte
  de la config**; sprint 2 (CU 1.1) lo completa con la validación real
  de firma contra JWKS de Supabase. P4 sigue siendo el colaborador natural (es quien tiene el
  entorno de pruebas de Supabase en 2.1).
- Los roles específicos por endpoint los conoce P2 (dueño de
  `CatalogoService`/`UsuarioService`), pero la **regla de seguridad por ruta** es tuya:
  la declarás con base en el informe 006 y lo dejás documentado en el PR.

---

## Archivos a crear (ninguno existe aún)

Rutas relativas al paquete raíz
`GRUPO-2-Sem2-2026/Backend/medisync/src/main/java/com/grupo2_sem2_2026/medisync/`:

```
config/WebSecurityConfig.java          ← SecurityFilterChain + CORS
config/JwtAuthFilter.java              ← filtro (stub) que resuelve el token y pone el rol
config/package-info.java               ← con javadoc de la decisión (estilo del resto del repo)
global/GlobalExceptionHandler.java     ← @RestControllerAdvice (capa transversal única)
service/AuthService.java               ← YA EXISTE con firma: implementar SOLO validarSesion como STUB
src/test/java/.../config/SecurityConfigTest.java
src/test/java/.../global/GlobalExceptionHandlerTest.java
```

⚠ **Estructura de paquetes:** el repo NO tiene paquete `config/` ni paquete `global/`
hoy; crearlos está contemplado (decisión D11 de informes 008/009). Si preferís un solo paquete
`config/` con el handler adentro, documéntalo en el package-info; el handler no va con
los controllers.

---

## Detalle de implementación

### 1. `WebSecurityConfig` — SecurityFilterChain

En Spring Boot 4 la configuración es un `@Configuration` con un bean `SecurityFilterChain`
(el `WebSecurityConfigurerAdapter` YA NO EXISTE en la generación 4; la forma de configurar por
cadena es la única). Qué declara:

1. **Rutas públicas** (`permitAll`): las que el contrato marca 🌐 en el informe 006 y PLAN §7:
   - `POST /api/pacientes/registro` (CU 2.1; el único público del sprint de verdad).
   - `POST /api/auth/activar-cuenta`, `POST /api/auth/login`, `POST /api/auth/recuperar-password`,
     `POST /api/auth/restablecer-password` (de sprint 2, pero declararlas ya evita sorpresas).
2. **Todo lo demás** → `authenticated()` (y mientras el rol del arrow del stub exista, también
   `hasRole(...)` por ruta según informe 006: altas admin 🛡️, turnos/reservas 📋/🩺, reservas de
   paciente 🧑 — fijar los roles exactos con los códigos del paquete `model/Perfil`).
3. **Stateless:** `SessionCreationPolicy.STATELESS` (no hay sesión de servidor: token por request).
4. **CSRF disabled** para API con token en header (documento en package-info por qué).
5. **CORS:** para desarrollo, permitir el origen del frontend (`http://localhost:3000` y dominios
   de pruebas). En producción la regla tiene variable de entorno (documéntalo).
6. Registro del `JwtAuthFilter` antes de los filtros de autenticación de Spring.

### 2. `JwtAuthFilter` (stub sin firma criptográfica)

Responsabilidades del filtro en este sprint:

1. Tomar `Authorization: Bearer <token>`.
2. Llamar a `AuthService.validarSesion(token)`.
3. Con el resultado (`SesionDTO`), construir una `Authentication` con el rol e insertarla en el
   SecurityContext; si `validarSesion` lanza, que la excepción caiga en `401` (vía handler).

**Qué hace el STUB de `validarSesion` en este sprint** (marcado `// STUB sprint1`, sujeto a
los criterios de borrado del sprint 2): devuelve SesionDTO decodificando el JWT SIN verificar firma:

- decodifica el payload base64 y arma la identidad (perfil desde un claim; default si el claim
  no llega: `PERFIL = FUNCIONARIO` con nota en el javadoc: sprint 2 cambia esto).
- **Nunca la dejes como "cualquier header pasa": el test siguiente obliga a 401 cuando el
  header falta o viene formado mal.** La decisión de aceptar tokens sin firma es explícita y
  temporal (sprint 1 sola, sprint 2 con JWKS); deja por escrito en el javadoc los dos pasos para pasar a
  producción (verificar firma contra JWKS y refrescar el claim del perfil). Valida expiración (`exp`) como
  primer check de negocios.

Si querés conservar los roles de perfil de Supabase (los reales en los claims), P4 puede
pasarte un ejemplo de payload real para las pruebas — coordinar con él.

### 3. `GlobalExceptionHandler`

Un `@RestControllerAdvice` con handlers ordenados por jerarquía. La familia ya existe completa
en `exception/` (40 clases, 2 niveles: bases de sevicio + específicas + compartidas
`DatosInvalidosException`/`AccesoNoAutorizadoException`).

| Familia de validación → HTTP | Código base del handler |
| --- | --- |
| `*DuplicadaException`, `CapacidadTurnoAgotadaException`, `ReservaNoPermitidaException`, `CancelacionFueraDePlazoException`, `PresentacionFueraDePlazoException`, `SolapamientoTurnoException`, `CanalNoPermitidoException` | 409 CONFLICT |
| `*InexistenteException` (Usuario, Reserva, Turno, Orden, Paciente, Especialidad, Consulta) | 404 NOT_FOUND |
| `DatosInvalidosException` + `MethodArgumentNotValidException` (@Valid) | 400 BAD_REQUEST |
| `AccesoNoAutorizadoException`, `TokenInvalidoException`, `TokenExpiradoException`, `CredencialesInvalidasException` | 401 UNAUTHORIZED |
| excepciones de rol insuficiente (cuando el filtro ya aplique roles por ruta) | 403 FORBIDDEN |
| la excepción inesperada (catch-all de `Exception`) | 500 (mismo formato, sin stack trace) |

Forma del response (RFC 7807; Spring Boot lo arma con `ProblemDetail`):

```json
{
  "type": "https://medisync.com/errors/capacidad-turno-agotada",
  "title": "Conflicto de negocio",
  "status": 409,
  "detail": "El turno elegido no tiene cupos disponibles",
  "instance": "/api/reservas"
}
```

Recomendaciones:

- el `detail` lo emite la capa de negocio: las excepciones de negocio se lanzan con
  `super(mensaje)` y ese mensaje es la frase en español. El handler NO reescribe textos;
  si un mensaje suena mal, avisás al dueño del service.
- content-type `application/problem+json` (Spring lo manda solo con `ProblemDetail`).
- log warn para 400-409 (son negocio, no cuentan como fallas del servidor), log error para 500.
- Los tests de P1–P4 esperan 409/404 como `ProblemDetail`: el mapping de este archivo es el que
  lo habilita. Si falta un mapping, pídanlo por PR (dueño: vos).

### 4. Implementar el stub `AuthService.validarSesion`

El método EXISTE con firma en el código (la implementanda es REEMPLAZAR el throw):

```java
public SesionDTO validarSesion(String token)
```

Comportamiento esperado del stub (fin de sprint 1):

- `token` vacío o no-Bearer → `TokenInvalidoException` (401).
- decodifica sin verificencia de firma: persona y perfil desde claims; `exp` vencida →
  `TokenExpiradoException` (401). Marcar la clase y el método con `// STUB sprint1`, javadoc con
  los dos pasos del sprint 2 (verificación JWKS + revocación).
- Sprint 2 (CU 1.1) removes the stub.

---

## Tests a escribir

Patrón de la POC (§4.9.4): **sin BD y en segundos.** Nada de `@SpringBootTest` (la POC §4.9.8
descarta BD real y H2 dentro de `mvn test`). Ambiente: con JDK 21 Mockito se declara como
`-javaagent` en `maven-surefire-plugin` (arreglo ya probado por el equipo en la POC §4.9.7);
tocás el pom: coordiná con Daniel.

### `SecurityConfigTest` (paquete `config`)

`@WebMvcTest(controllers = RutaDeTest.class)` (un `@RestController` mínimo definido en
`src/test` con ruta inventada) + `@Import(WebSecurityConfig.class)` para levantar tu
FilterChain + `@MockitoBean` del `AuthService`. MockMvc simula el request sin abrir puerto y
sin datasource:

- `POST /api/pacientes/registro` sin token → 200/201 manejado (público).
- `POST /api/especialidades` sin token → 401 (y ProblemDetail, no stack).
- `POST /api/especialidades` con `Authorization: Bearer <payload elaborado>` con rol admin en
  el claim → el request pasa al controller (para probar SOLO la regla, usá un `@RestController`
  de test con ruta inventada).
- `GET /api/usuarios` con token expirado → 401 `TokenExpiradoException`.

### `GlobalExceptionHandlerTest` (paquete `global`)

- Mock del controller que lanza `ReservaInexistenteException("La reserva no existe")` → 404 con
  `detail` = ese mesmo texto y `content-type` problem+json.
- `CapacidadTurnoAgotadaException` → 409.
- `DatosInvalidosException` → 400.
- `MethodArgumentNotValidException` → 400 con el detalle del campo.
- `Exception` genérica → 500 con texto genérico NO stack.

---

## Convenciones

- **Nada de refactor de firmas existentes:** `AuthService.validarSesion` ya compila; reemplazás el
  `throw UnsupportedOperationException` actual con tu implementación. NO renombres
  clases ni métodos del día 0 de contratos (los que ya compilan).
- **Stubs marcados `// STUB sprint1`**, con una nota en el javadoc de de cuándo se reemplaza por la validación
  real (sprint 2, CU 1.1). El stub NO es eterno: los briefs de P1–P4 asumen su reemplazo real al pasar a sprint 2.
- **`ProblemDetail` RFC 7807 siempre** — nunca devolver mapas propios.
- **Nada de gestionar usuarios internos de Spring Security:** roles/nombres nunca como usuarios
  en memoria (perfiles en BD: `Perfil` de `model/`).
- **Los tokens NO se validan de la base local de Spring:** firmados por Supabase siempre.

---

## Criterios de aceptación

```bash
cd GRUPO-2-Sem2-2026/Backend/medisync
DB_URL=... DB_USER=... DB_PASSWORD=... ./mvnw spring-boot:run
# (requiere el trabajo de Daniel; en caso necesario, saltar con perfil local sin BD)
```

- `POST /api/pacientes/registro` SIN token: el request llega al controlador (P4 lo probará en 2.1).
- `POST /api/especialidades` SIN token → `401 problem+json`.
- `POST /api/especialidades` con un Bearer decodable (payload fabricado) con claim admin → el request pasa.
- `./mvnw test` verde con los 2 tests nuevos.
- Un `curl` a un endpoint que fuerza una excepción (puede ser un test de integración) →
  ProblemDetail con title/detail/status/singular
- `@EnableScheduling` sigue en `MedisyncApplication` (no lo toque).

## Dependencias

- **Consume:** `exception/*` (mapear 40 clases), `AuthService` (dueño de la firma; tú haces el stub),
  `model/Perfil` (rol→Spring authority), datasource de Daniel (para test con arranque completo).
- **Provee a:** los 4 briefs (P1–P4): seguridad por ruta + resolución de rol + mapeo de excepciones
  a `ProblemDetail`. A P4 le facilita las pruebas de 2.1; a P2 los 3 CU admin; a P1 el PATCH de
  3.5; a P3 los 7 endpoints de turnos.
- **Comparte con:** P4 (coordina el formato de token/claims para las pruebas de 2.1) y con P2
  (reglas de seguridad por módulo, PR cuando surjan nuevas rutas).
- **NO toques:** `pom.xml` (Daniel tiene el PR de Flyway; si absorbés cambios de security que
  falten, avisar en el mismo PR o coordinar orden), controllers de CU (los mappings los hacen los
  dueños), `application.properties` (dueño Daniel).

---

## Si te bloqueás

- **"Todas las rutas devuelven 401 aunque esté configurado":** la config del FilterChain no se
  aplica; en Boot 4 el bean `SecurityFilterChain` se registra solo, revisá anotaciones y orden
  de filtros (tu filter debe ir ANTES de los de autenticación).
- **"no puedo expose un bean `AuthenticationManager`":** no hace falta para este diseño: el
  filtro resuelve y setea el contexto directamente con `Authentication` preparado.
- **MethodArgumentNotValidException no cae en tu 400:** manejalo explícitamente en el handler;
  el resolver default de Boot no produce `problem+json` con tu formato.
- **No tengo JWT real para probar:** P4 puede darte un token real de Supabase del flujo de
  registro. Si nadie lo consigue, se prueba con un payload fabricado en formato Bearer hasta el
  antes del arranque del sprint (documentado como límite del sprint 1).
- **Un tutorial clásico de Spring Security no compila:** los tutoriales en línea suelen ser de
  la generación 3 (`spring-boot-starter-web`, `WebSecurityConfigurerAdapter`); este proyecto usa
  la generación 4 (`webmvc`, bean moderno de `SecurityFilterChain`).

---


## Si la base de datos de Daniel aún no está (y verificación cuando esté)

**Tu trabajo casi no depende de la BD:** la POC corre tests sin datasource y tus piezas
(SecurityFilterChain, filtro, handler) son código Java que compila y se prueba con
`@WebMvcTest` + mocks.

- Si aún no hay datasource: tus tests con `@WebMvcTest` no necesitan datasource real (el
  contexto web no carga JPA). Los criterios con `curl` sí quedan pendientes del arranque de la
  app.
- Si Daniel aún no mergeó: coordinar con él el orden del `pom.xml` (él la dependencia de Flyway,
  vos el `-javaagent` de Mockito en Surefire si tu suite lo pide): **un solo PR de pom a la
  vez**, avisándose mutuamente.

**Checklist de verificación cuando la parte de Daniel esté mergeada:**
1. Confirmar con Daniel que datasource + `V1__init.sql` quedaron aplicados en el arranque.
2. Arrancar la app: rutas públicas abiertas, protegidas con 401 sin token, con token de
   prueba decodable el acceso pasa según el payload, y `problem+json` presente en las
   excepciones de negocio.
3. Correr un caso de negocio real (alta de especialidad con token → 201; duplicado → 409 PD)
   para validar el handler integrado con datos reales.

## Supuestos

- El nombre del claim de perfil en el token y el default FUNCIONARIO del stub (anotados en el
  javadoc) pueden ajustarse cuando se implemente el CU 1.1 real; solo afectan al sprint 1.
- Daniel entrega la app con datasource que arranca; si al leer esto el datasource de Daniel no está completo,
  tu trabajo se puede hacer y sus tests corren con DS local (o `@SpringBootTest` skip); avisá
  en el PR si tu acceso con BD real queda pendiente.
- Si al confirmar los nombres reales resulta que Matias es una de las personas P1–P4, este brief
  sigue siendo su encargo individual: no depende de ser P2.
