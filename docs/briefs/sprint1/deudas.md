# Deudas técnicas — Sprint 1 backend

Registro de decisiones diferidas durante la redacción e integración del sprint. Cada entrada
indica contexto, motivo del diferimiento y criterio de cierre. Formato tomado de
`Docs EJEMPLO/briefs/deudas.md`.

**Regla general:** el código del checkout `dia0/integracion` es la verdad operativa; firmas.md
es la documentación viva. Si el grupo alinea una divergencia, se hace en UN PR de contratos
(código + firmas.md + briefs juntos), nunca patch aislado.

## D-001 — Enum `EstadoReserva` desalineado con firmas.md (cerrada — Daniel, 2026-11-16)

- **Fecha**: 2026-10-16. **Origen**: reconciliación Informe 011/firmas.md v2 vs código (`dia0/integracion`).
- **Estado**: cerrada. El enum ya es `{RESERVADO, CANCELADO, EMITIDO}` (commit "Correccion de
  enums"), igual que firmas.md y el check de `reserva.estado` en `V1__init.sql`. `ATENDIDA` no se
  agrega: el grupo decidió que la consulta queda realizada al registrarla (RF-15 cubierto por
  RF-16) y se ajustó el Documento de Requerimientos. Se quitaron el método vacío
  `marcarConsultaRealizada` y la regla `PATCH /api/consultas/*/realizada`.
- **Contexto**: firmas.md v2 (tras Informe 012) registra
  `EstadoReserva {RESERVADO, EMITIDO, CANCELADO}`; el código
  `model/EstadoReserva.java` implementa `{RESERVADA, CANCELADA, EMITIDA, ATENDIDA}`, donde
  `ATENDIDA` cubre RF-16 (registrar consulta cierra el ciclo). Los briefs del sprint 1 usan
  el del código (regla: conflicto → el repositorio gana).
- **Motivo del diferimiento**: cambiar el enum a mitad de sprint toca los 3 flujos del ciclo
  (2.2, 4.2, 4.3) y quedaría sin demo tiempo para re-test.
- **Criterio de cierre**: PR de contratos único que elija la versión definitiva
  (recomendado: el del código, actualizar firmas.md v3) y verifique
  `ReservaDTO.estado` en los 3 flujos con test.

## D-002 — Nombre del repositorio de reservas (abierta)

- **Fecha**: 2026-10-16. **Origen**: Informe 011 §6.2 + Informe 010 §5.1 vs código.
- **Estado**: abierta.
- **Contexto**: firmas.md y los informe 010/011 llaman al repositorio
  `ReservaOrdenRepository` (modelo `ReservaOrden`); el código mantiene
  `repository/ReservaRepository.java` sobre la entidad `ReservaOrden`. Los briefs dicen
  `ReservaRepository`.
- **Motivo del diferimiento**: renombrar la interfaz hoy rompe el check-out de las 3
  personas que la tocan (P4 dueño, P1 extensor, P3 lectora).
- **Criterio de cierre**: decisión del grupo; si renombra, PR de contratos que actualice
  código + firmas.md + los 4 briefs en un solo merge (día 7 o sprint 2).

## D-003 — `FallaServicioAuthException` vs `FallaServicioAutenticacionException` (abierta)

- **Fecha**: 2026-10-16. **Origen**: firmas.md v2 vs `exception/FallaServicioAuthException.java` |
  pareja del renombre D1 de los informes 008/009 (`AutentificacionService` → `AuthService`).
- **Estado**: abierta.
- **Contexto**: el código conserva la versión corta; firmas.md la larga. Impacto mínimo
  (es la excepción de la familia `UsuarioException` usada en 2.1/3.3 cuando Supabase falla).
- **Criterio de cierre**: unificar en el PR de contratos de D-001/D-002 (mismo batch).


## D-004 — Flyway vs DDL manual en Supabase (cerrada — Daniel, 2026-10-17)

- **Fecha**: 2026-10-16. **Origen**: redacción de briefs; el repo NO tiene ninguna SQL ni
  la dependencia en `pom.xml`, y las tablas del Modelo de Datos (§3.2) no existen aún.
- **Estado**: cerrada el 2026-10-17. Se adopta Flyway: `spring-boot-starter-flyway` +
  `flyway-database-postgresql` en `pom.xml` (en Spring Boot 4 la autoconfiguración de Flyway
  está en el starter; con `flyway-core` solo no se ejecutan las migraciones),
  `db/migration/V1__init.sql` y `ddl-auto=validate`. La V1 se aplicó con éxito contra el
  proyecto Supabase `medisync` (Session pooler, sa-east-1).

- **Contexto**: migrar entidades JPA con `ddl-auto` automático en Supabase es frágil en
  producción y no deja historial; Flyway da `V1__init.sql` reproducible y abre el camino a
  seeds de demo.
- **Criterio de cierre**: si se adopta Flyway → pom + `db/migration/V1__init.sql` en el
  sprint, deuda cerrada; si se descarta → registrar `ddl-auto: validate/create-drop` elegido
  + DDL manual ejecutado a mano (reproducibilidad pendiente en sprint 2).

## D-005 — `PacienteService` sin métodos (cerrada — Daniel, 2026-10-30)

- **Fecha**: 2026-10-16. **Origen**: decisión D2 de informes 008/009.
- **Estado**: cerrada el 2026-10-30 con el CU 3.2. Se eliminó `PacienteService`: el alta individual
  (`darAltaPaciente`, `POST /api/pacientes`) y la masiva (`importarPacientesCsv`) quedan en
  `CatalogoService`, como dice firmas.md y como las otras altas del administrador (CU 3.1 y 3.4).
  Ningún código usaba la clase.
- **Contexto**: la clase `service/PacienteService.java` existe vacía con javadoc pendiente;
  el `darAltaPaciente` de sprint 2 vive hoy en `CatalogoService` (firmas.md). El informe 011
  nombra dueño tentativo de 3.2 a P2, quien deberá resolver si se elimina `PacienteService`
  o se muda ahí el CU.
- **Criterio de cierre**: al asignar CU 3.2 en el plan del sprint 2.


## D-006 — Nomenclatura de query params de paginación (cerrada — decidida por P2 día 1)

- **Fecha**: 2026-10-18. **Origen**: informe 006 (`?page=&size=&sort=`) vs informe 003
  (`?pagina=&tamano=&orden=`), con el wrapper `PagedResponse<T>` cerrado por el día 0.
- **Estado**: cerrada.
- **Contexto**: los listados del sprint (usuarios, especialidades, consultorios, turnos,
  reservas) necesitan una sola convención; el frontend depende de ella.
- **Resolución**: Se adopta la convención estándar de Spring Data en inglés: `?page=&size=&sort=`.
  Permite mapeo directo transparente en controllers con `org.springframework.data.domain.Pageable`.
  La respuesta JSON mantiene el contrato acordado en español según `PagedResponse<T>` (`contenido`, `pagina`, `tamano`, `totalElementos`).
- **Criterio de cierre**: Decisión registrada en `PLAN.md` §8 y comunicada al equipo.


## D-007 — Validación criptográfica y ciclo de vida del token Supabase (cerrada — CU 1.1 + RF-02, 2026-10-21)

- **Fecha**: 2026-10-17. **Origen**: Informe 014; stub temporal de `AuthService.validarSesion`.
- **Estado**: cerrada. La cadena usa el resource server de Spring Security: verifica firma (JWKS,
  ES256/RS256), emisor, audiencia `authenticated` y expiración (`config/SupabaseJwtConfig`) una sola
  vez por request, y `SesionJwtAuthenticationConverter` exige que la sesión de Supabase siga abierta
  (`auth.sessions`, claim `session_id`) y que la cuenta esté activa. `POST /api/auth/logout` (RF-02)
  revoca la sesión en Supabase y desde ese momento el token deja de autenticar. Tests: token válido,
  firma ajena, vencido, otro emisor, otra audiencia, sesión cerrada y cuenta dada de baja.
  **A verificar en el entorno**: que el usuario de la base pueda leer `auth.sessions`.
- **Contexto**: el stub decodifica el payload base64url sin verificar la firma. Para producción,
  debe delegar la validación real a `SupabaseAuthIntegration.validarToken`, verificar la firma
  contra JWKS de Supabase y resolver la revocación/refresh del claim.
- **Motivo del diferimiento**: el brief acota el día 0 a un stub sin verificación criptográfica;
  la integración real corresponde al sprint 2/CU 1.1 y requiere coordinación con el entorno de P4.
- **Criterio de cierre**: implementar la verificación contra JWKS y el tratamiento de revocación/
  refresh en CU 1.1; agregar tests con tokens válidos, firma inválida, vencimiento y revocación,
  y dejar el flujo de producción sin decodificación no verificada.

## D-008 — Claim real de perfil en el JWT (cerrada — CU 1.1, 2026-10-21)

- **Fecha**: 2026-10-17. **Origen**: Informe 014; claim asumido en el stub `validarSesion`.
- **Estado**: cerrada. El token de Supabase no trae el perfil de MediSync: el perfil y el estado
  se leen de la tabla `usuario` buscando por `auth_id` = `sub` del JWT. Se eliminó
  `AuthService.CLAIM_PERFIL` y el default `FUNCIONARIO`.
- **Contexto**: `AuthService.CLAIM_PERFIL` se fijó temporalmente a `perfil`; si falta, el stub
  asigna `FUNCIONARIO`. El claim no-string también cae silenciosamente a ese default.
- **Motivo del diferimiento**: el nombre y la forma del claim deben confirmarse contra el payload
  real de Supabase cuando P4 disponga del entorno/token.
- **Criterio de cierre**: P4 aporta un payload real y, en sprint 2/CU 1.1, se confirma y documenta
  el claim; ajustar la constante y el tratamiento de tipo/default, con tests para claim válido,
  ausente y de tipo incorrecto.

## D-009 — Arranque con datasource real y suite completa verde (abierta — Daniel)

- **Fecha**: 2026-10-17. **Origen**: Informe 014; verificación de `./mvnw test` y criterio de arranque del brief.
- **Estado**: abierta.
- **Contexto**: no se ejecutó el arranque completo con datasource. La suite terminó con
  `29 run, 1 error`: `MedisyncApplicationTests.contextLoads` falla por datasource ausente,
  problema preexistente previsto en el plan del día 0.
- **Motivo del diferimiento**: la configuración y disponibilidad del datasource pertenecen al
  trabajo de Daniel; los tests de seguridad y errores se ejecutaron sin base de datos.
- **Criterio de cierre**: con datasource real configurado, completar el arranque de la aplicación
  y ejecutar `./mvnw test` hasta obtener `Failures: 0, Errors: 0, Skipped: 0` en toda la suite.

- **Avance 2026-10-17 (Daniel)**: datasource configurado (variables `DB_URL`, `DB_USER`,
  `DB_PASSWORD`, leídas de `Backend/medisync/.env` en local). Flyway conecta y aplica la V1.
  Se eliminó `MedisyncApplicationTests.contextLoads` (decisión de la POC §4.9.8: `mvn test`
  corre sin BD); `./mvnw test` pasa sin variables de BD. El arranque se detiene después de
  Flyway porque las entidades de `model/` todavía no declaran `@Id`
  (`Entity 'Usuario' has no identifier`). Queda abierta hasta que P2/P3/P4 mapeen las
  entidades y el `validate` de Hibernate pase contra la V1. Ojo: en el código, `Medico` y
  `Administrador` heredan de `Funcionario`, pero el Modelo de Datos define los cuatro perfiles
  como disjuntos bajo `Usuario` (V1 lo exige con la FK `(id, tipo)`): hay que corregirlo al mapear.


## D-010 — Prueba con token real de Supabase (abierta — P4, día 1+)

- **Fecha**: 2026-10-17. **Origen**: Informe 014; pruebas del stub con payloads Bearer fabricados.
- **Estado**: abierta.
- **Contexto**: la matriz de roles y la decodificación se probaron con tokens/payloads fabricados;
  no se verificó un token de una cuenta real de Supabase.
- **Motivo del diferimiento**: el token y entorno de pruebas de Supabase corresponden a la
  integración de P4 y la aceptación del brief permite payloads fabricados para el día 0.
- **Criterio de cierre**: P4 ejecuta una prueba con token real del entorno Supabase; documentar
  claims observados y resultado de validación, sin conservar secretos ni tokens en el repositorio.

## D-011 — Confirmación de roles por ruta (abierta — revisión de P2)

- **Fecha**: 2026-10-17. **Origen**: Informe 014; matriz de Informe 006 y plan §5a.
- **Estado**: abierta.
- **Contexto**: `WebSecurityConfig` implementa la matriz declarada para rutas y roles, incluidos
  los patrones específicos de `identificadorOrden`, `/turnos/mios` y `/usuarios/internos`.
  Los roles concretos quedan sujetos a confirmación del dueño de los módulos.
- **Motivo del diferimiento**: P2 conoce las reglas operativas de `CatalogoService` y
  `UsuarioService`; el brief asigna la revisión de roles al PR, no la bloquea antes de implementarlos.
- **Criterio de cierre**: P2 revisa la matriz completa del PR y deja aprobación o cambios por ruta;
  si hay ajustes, actualizar `WebSecurityConfig` y sus tests en ese mismo PR.

## D-012 — Prefijo de API `/api` vs `/api/v1` (abierta — decide P2, día 1)

- **Fecha**: 2026-10-17. **Origen**: Informe 014; divergencia del contrato documentada en informes 003/006 y briefs.
- **Estado**: abierta.
- **Contexto**: la configuración actual usa `/api` mediante `WebSecurityConfig.API_PREFIX`;
  queda por confirmar si el contrato debe versionarse como `/api/v1`.
- **Motivo del diferimiento**: la decisión del prefijo quedó asignada a P2 para el día 1 y no bloquea
  el cierre técnico del día 0.
- **Criterio de cierre**: P2 registra la decisión en el contrato/PLAN; si se adopta `/api/v1`, cambiar
  únicamente `WebSecurityConfig.API_PREFIX` y verificar los matchers con los tests de seguridad.

## D-013 — Validación HTTP 422 vs 400 (abierta — Grupo, PR de contratos)

- **Fecha**: 2026-10-17. **Origen**: Informe 014; Informe 006 frente al brief de Matías y plan §7.
- **Estado**: abierta.
- **Contexto**: Informe 006 especifica 422 para validación; el brief y el plan más recientes especifican
  400. `GlobalExceptionHandler` implementa 400.
- **Motivo del diferimiento**: la resolución afecta el contrato común y debe alinearse en un PR que
  actualice implementación y documentación en conjunto.
- **Criterio de cierre**: el Grupo decide y registra un único status en el PR de contratos; actualizar
  el handler, tests y documentación de API para que todos reflejen la misma decisión.

## D-014 — Javadoc obsoleto de `CatalogoController` (abierta — P2, sprint 1)

- **Fecha**: 2026-10-17. **Origen**: Informe 014; ruta antigua detectada al cotejar el brief y el plan.
- **Estado**: abierta.
- **Contexto**: el javadoc de `CatalogoController` menciona `/api/altaMasiva/*`, mientras que el
  contrato vigente usa `/api/imports/{tipo}`.
- **Motivo del diferimiento**: el controller pertenece a su dueño, P2; el trabajo del día 0 no modifica
  controllers de casos de uso.
- **Criterio de cierre**: P2 actualiza el javadoc para documentar `/api/imports/{tipo}` y revisa que
  no permanezcan referencias a `/api/altaMasiva/*` en ese controller.

## D-015 — Mapeos de excepciones de framework adicionales (abierta — bajo solicitud por PR)

- **Fecha**: 2026-10-17. **Origen**: Informe 014; revisión de cobertura de `GlobalExceptionHandler`.
- **Estado**: abierta.
- **Contexto**: errores de framework como 405, 415, 412 y parámetros faltantes todavía pueden caer
  al catch-all 500 en lugar de tener un `ProblemDetail` específico.
- **Motivo del diferimiento**: el brief prioriza las excepciones de negocio, `@Valid`, JSON malformado
  y ruta inexistente; ampliar el contrato para estos casos depende de la necesidad de los consumidores.
- **Criterio de cierre**: si P2/P1/P4 solicita el mapeo en un PR, extender `ResponseEntityExceptionHandler`,
  añadir tests por status y verificar para cada caso el status y content-type `application/problem+json`.

## D-016 — Convención de lanzar solo excepciones concretas (abierta — convención del equipo)

- **Fecha**: 2026-10-17. **Origen**: Informe 014; seis bases de subsistema no mapeadas directamente.
- **Estado**: abierta.
- **Contexto**: las 34 excepciones concretas tienen mapeos explícitos; si un service lanza una de las
  seis clases base del subsistema directamente, la respuesta será el catch-all 500.
- **Motivo del diferimiento**: el handler no debe inferir status de negocio desde una excepción base
  ambigua; corresponde a los servicios lanzar sus excepciones concretas y al equipo sostener esa convención.
- **Criterio de cierre**: documentar la convención en las guías de equipo y verificar en el próximo PR
  de services que no se lancen clases base directamente; reemplazar esos lanzamientos por la clase
  concreta adecuada y agregar/ajustar tests del mapeo.


## D-017 — Columna `usuario.auth_id` fuera del Modelo de Datos (abierta — Daniel, revisión del grupo)

- **Fecha**: 2026-10-17. **Origen**: `V1__init.sql`; arbitraje de esquema de `BRIEF_Daniel.md`.
- **Estado**: abierta.
- **Contexto**: el Modelo de Datos §3.2 no tiene cómo vincular un `usuario` con su cuenta de
  Supabase Auth. V1 agrega `auth_id uuid unique references auth.users(id) on delete set null`,
  nula para pacientes del padrón que todavía no se registraron (RN-10). La alternativa (vincular
  por `email`) se rompe si el usuario cambia el correo en Auth.
- **Motivo del diferimiento**: el brief pide no agregar columnas fuera del §3.2 sin registrarlo;
  sin esta columna el backend no puede resolver el usuario a partir del `sub` del JWT (D-007, D-008).
- **Criterio de cierre**: el grupo aprueba la columna y se agrega al §3.2 del Modelo de Datos,
  o elige otra forma de vínculo y se escribe una migración nueva que la reemplace.

## D-018 — Columna `tipo` en las subtablas de usuario (abierta — Daniel, revisión del grupo)

- **Fecha**: 2026-10-17. **Origen**: `V1__init.sql`.
- **Estado**: abierta.
- **Contexto**: para que la base garantice la disyunción del §3.1, cada subtabla (`paciente`,
  `medico`, `funcionario`, `administrador`) tiene una columna `tipo` con default y CHECK fijos, y
  su FK es `(id, tipo) → usuario(id, tipo)`. Así un mismo `id` no puede estar en dos subtablas.
  No se mapea en JPA (la escribe el default).
- **Motivo del diferimiento**: es una columna técnica que el §3.2 no lista.
- **Criterio de cierre**: el grupo aprueba el mecanismo y se menciona en el §3.1/§3.2 del Modelo
  de Datos, o se reemplaza por control en el servicio con una migración nueva.

## D-019 — `TipoSuspension` sin columna en `turno_semanal` (abierta — P3 + Daniel)

- **Fecha**: 2026-10-17. **Origen**: comparación de `model/` y `TurnoService` con el Modelo de Datos.
- **Estado**: abierta.
- **Contexto**: `TurnoService.previsualizarSuspension` y `SuspenderTurnoRequest` reciben un
  `TipoSuspension` (TEMPORAL/PERMANENTE). Con `fecha_suspension` futura el turno sigue
  `HABILITADO` (RN-11, 2.3.3 restricción 12), pero ni el Modelo de Datos ni `turno_semanal`
  guardan qué tipo de suspensión se programó, así que el job que aplica la suspensión al llegar
  la fecha no sabe a qué estado pasarlo.
- **Motivo del diferimiento**: agregar la columna requiere cambiar el Modelo de Datos.
- **Criterio de cierre**: el grupo decide (columna `tipo_suspension` nula en `turno_semanal`, u
  otra solución), se actualiza el Modelo de Datos y se agrega en una migración nueva.

## D-020 — `EstadoCuenta` sin respaldo en el esquema (abierta — P2 + Daniel)

- **Fecha**: 2026-10-17. **Origen**: comparación de `UsuarioDTO` con el Modelo de Datos.
- **Estado**: abierta.
- **Contexto**: `UsuarioDTO` expone `EstadoCuenta {PENDIENTE_ACTIVACION, ACTIVA, DADA_DE_BAJA}`;
  el Modelo de Datos solo tiene `usuario.activo` (y `paciente.registrado`). No hay columna para
  `PENDIENTE_ACTIVACION`.
- **Motivo del diferimiento**: puede resolverse sin columna nueva, derivando el estado
  (`activo = false` → `DADA_DE_BAJA`; `auth_id` nulo o cuenta Auth sin confirmar →
  `PENDIENTE_ACTIVACION`; resto → `ACTIVA`), pero depende de D-017 y del flujo de activación por correo.
- **Criterio de cierre**: P2 documenta la regla de derivación en el mapper, o el grupo agrega una
  columna al Modelo de Datos con su migración.


## D-021 — `AuthService.activarCuenta` sigue como stub (cerrada — RF-27, 2026-10-30)

- **Fecha**: 2026-10-21. **Origen**: resolución de conflictos del PR #11 (P2).
- **Estado**: cerrada el 2026-10-30. `crearCuentaSinPassword` crea la cuenta con
  `admin/generate_link` (`type=invite`, secret key) y devuelve el `auth_id` y el código de un solo
  uso; `darAltaUsuario` guarda el `auth_id` (antes no lo guardaba y el usuario no podía iniciar
  sesión) y borra la cuenta de Auth si falla el guardado. `activarCuenta` canjea el código en
  `/auth/v1/verify`, define la contraseña y deja `activo = true`. Supabase responde igual a un
  código vencido, usado o inexistente, así que los tres dan el mismo 400. Verificado en vivo.
- **Contexto**: `activarCuenta` valida formato y reconoce solo los tokens fijos `token-invalido`
  y `token-expirado`; no activa la cuenta en Supabase ni en `usuario`. Está marcado `// STUB sprint1`.
- **Motivo del diferimiento**: la activación real necesita el enlace que genera
  `SupabaseAuthIntegration.crearCuentaSinPassword`, que el brief de P2 deja como stub de segunda
  tanda hasta que P4 tenga funcionando `registrarCuenta`.
- **Criterio de cierre**: `crearCuentaSinPassword` real (P4) y `activarCuenta` que consuma ese
  enlace, defina la contraseña en Supabase y deje la cuenta activa; tests de token válido,
  inválido/usado y vencido.

## D-022 — Perfil propio resuelto sin el token (cerrada — 2026-10-21)

- **Fecha**: 2026-10-21. **Origen**: revisión del PR #11 (P2).
- **Estado**: cerrada. Los services reciben la `SesionDTO` que autenticó la cadena de seguridad;
  `obtenerPerfil` y `editarPerfil` operan sobre el usuario de la sesión y `PUT /api/usuarios/{id}`
  rechaza con `AccesoNoAutorizadoException` si `{id}` no es el propio (tests en `UsuarioServiceTest`).
- **Contexto**: `UsuarioService.obtenerPerfil` y `editarPerfil` ignoran el token y operan sobre el
  primer usuario activo de la tabla. Con datos reales, un usuario autenticado leería o modificaría
  el perfil de otro. El brief de P2 pide extraer el usuario de la autenticación y aplicar
  autorización de pertenencia en `PUT /api/usuarios/{id}`.
- **Motivo del diferimiento**: identificar al usuario a partir del token requiere el `sub` validado
  (D-007/D-008, CU 1.1).
- **Criterio de cierre**: resolver el usuario por `usuario.auth_id` = `sub` del token validado,
  rechazar con 403 si `{id}` no es el propio y cubrirlo con tests.

## D-023 — Columna `consultorio.ubicacion` fuera del Modelo de Datos (abierta — Daniel, revisión del grupo)

- **Fecha**: 2026-10-21. **Origen**: arranque de la aplicación tras el merge del PR #11.
- **Estado**: abierta.
- **Contexto**: el CU 3.4 expone `ubicacion` en `AltaConsultorioRequest`/`ConsultorioDTO` y la
  entidad `Consultorio` la mapea, pero el Documento de Modelo de Datos §3.2 no tiene esa columna.
  Sin ella, `ddl-auto=validate` impedía arrancar. `V3__consultorio_ubicacion.sql` la agrega como
  `varchar(100)` opcional (el brief de P2 ya preveía agregarla o registrar la omisión).
- **Motivo del diferimiento**: el cambio del documento del Drive lo decide el grupo.
- **Criterio de cierre**: agregar `ubicacion` al Modelo de Datos §3.2 o, si el grupo la descarta,
  quitarla de la entidad y los DTOs con una migración que elimine la columna.

## D-024 — Sin reenvío del enlace de activación (cerrada — Daniel, 2026-11-16)

- **Fecha**: 2026-10-30. **Origen**: RF-27 (alta de usuarios internos).
- **Estado**: cerrada el 2026-11-16. `POST /api/usuarios/{id}/reenviar-activacion` (solo
  ADMINISTRADOR, 204) genera un código nuevo con `generate_link` de tipo `invite` y manda el mismo
  correo de activación (`/activar-cuenta?token=`); el canje no cambia. Sobre una cuenta existente
  **sin confirmar**, Supabase reutiliza la cuenta y reemplaza el código (el anterior deja de
  servir); solo responde `email_exists` si la cuenta ya está confirmada (código de
  `adminGenerateLink` en `supabase/auth`). Respuestas: 404 si el usuario no existe; 409 si la
  cuenta ya está activa o ya se activó en Supabase (por ejemplo, dada de baja después); 400 si es
  un paciente (completa su registro, CU 2.1) o no tiene `auth_id`. No modifica la base. El
  vencimiento sigue en 1 hora. Falta el botón en el listado de usuarios del front (cuentas con
  estado `PENDIENTE_ACTIVACION`).
- **Contexto**: los enlaces de activación duran 1 hora, porque Supabase usa un único vencimiento
  para todos los códigos por correo (Authentication → Email OTP Expiration = 3600 s, el mismo de
  la recuperación de contraseña del RF-04). Si vence, la cuenta queda pendiente para siempre: no
  hay endpoint para generar otro enlace y volver a darla de alta da 409 porque el correo ya existe.
  El correo y el error solo dicen "comuníquese con un administrador".
- **Motivo del diferimiento**: fuera del alcance del RF-27; requiere decidir el mecanismo.
- **Criterio de cierre**: endpoint del administrador para reenviar la activación de una cuenta
  pendiente (`generate_link` de tipo `recovery` o `magiclink` sobre la cuenta existente, porque
  `invite` falla con `email_exists`), o subir el vencimiento en Supabase asumiendo que también
  afecta a la recuperación de contraseña.

## D-025 — Configuración manual de Supabase y variables por entorno (abierta — Daniel)

- **Fecha**: 2026-10-30. **Origen**: RF-04, RF-19 y RF-27.
- **Estado**: abierta.
- **Contexto**: además de las variables de antes, el backend necesita, en cada entorno
  (local, Render, otro proyecto de Supabase):
  - `SUPABASE_SECRET_KEY` (`sb_secret_...`, una por entorno, Project Settings → API Keys). Es de
    administrador: solo en el backend, nunca en el front ni en el repo. Supabase la rechaza si la
    llamada parece de un navegador (por ejemplo `Invoke-RestMethod` de PowerShell 5.1 sin `-UserAgent`).
  - `FRONT_URL` (base de los enlaces `/restablecer-password` y `/activar-cuenta`; por defecto
    `http://localhost:3000`) y `DOMINIO_INSTITUCIONAL` (RN-07; por defecto `matute.uk`).
  - El bucket de Storage `anuncios`, **público**, con límite de 5 MB y tipos `image/jpeg`,
    `image/png` e `image/webp`. Se crea a mano en el panel: no va en Flyway porque el esquema
    `storage` es de Supabase.
  - **Confirm email desactivado** (Authentication → Sign In / Providers → Email), con **Enable
    Email provider activado**: si se apaga el proveedor, el login con contraseña falla para todos
    con HTTP 422 (`email_provider_disabled`). Se comprueba en `GET {SUPABASE_URL}/auth/v1/settings`
    con la anon key: `external.email = true` y `mailer_autoconfirm = true`. El CU 2.1 no
    tiene paso de confirmación por correo: la verificación de RF-07 es la del padrón (RN-10), el
    Sistema de Correo no participa en RF-07 y el CU 1.1 admite al "paciente que completó su
    registro". Con la opción activada, Supabase manda su propio correo (SMTP por defecto: solo a
    miembros del equipo y pocos por hora) y el login responde "cuenta no activada" hasta que se
    confirme. No afecta RF-04 ni RF-27, que usan `generate_link`. Las cuentas creadas con la
    opción activada quedan sin confirmar: hay que confirmarlas a mano en `auth.users`.
- **Avance 2026-11-04**: `Backend/medisync/Dockerfile` listo (Arquitectura §4.2). En Render: Web
  Service con runtime *Docker* y *Root Directory* `Backend/medisync`; el puerto lo toma de `PORT`.
  Probado en local con 512 MB y 0,1 CPU (como el plan gratis): usa ~320 MB y tarda ~2 min en
  arrancar. Sumar `DB_POOL_SIZE=3` y, cuando corresponda, `RESEND_API_KEY` y `RESEND_FROM`.
- **Avance 2026-11-05**: servicio creado en Render (plan gratis, región Virginia, *Auto-Deploy* en
  cada commit a `main`): `https://medisync-backend-y74g.onrender.com`. Variables cargadas:
  `DB_URL`, `DB_USER`, `DB_PASSWORD`, `DB_POOL_SIZE=3`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`,
  `SUPABASE_SECRET_KEY` (propia de Render, distinta de la local), `FRONT_URL`,
  `DOMINIO_INSTITUCIONAL=matute.uk`, `RESEND_FROM` y `RESEND_API_KEY` (propia de Render). Probado:
  `GET /api/anuncios` 200, endpoints protegidos sin token 401 y login con Supabase Auth.
  Tras 15 min sin pedidos el servicio se duerme y el primer pedido tarda ~2 min (Arquitectura
  §4.6). Para cambiar solo variables alcanza con *Save and deploy* (sin *rebuild*).
- **Avance 2026-11-30 (Daniel)**: la base pasó a un proyecto nuevo de Supabase en `us-east-1`
  (North Virginia), la región del backend en Render, porque Render (Virginia) contra la base en
  `sa-east-1` sumaba ~120 ms por consulta. No se migraron datos: Flyway creó el esquema V1–V16 y se
  cargaron datos ficticios para la defensa. El proyecto viejo queda como respaldo. A mano en el
  panel: Auth (Email provider activado, Confirm email desactivado, Site URL y Redirect URLs del
  front), buckets `anuncios` (público) y `perfiles` (privado) y Data API desactivada (el backend no
  la usa). Render no arrancaba contra el pooler nuevo: con 0,1 CPU el primer saludo SSL superaba el
  tiempo de espera del pooler. Se resolvió con `spring.flyway.connect-retries=10`. Pasos en
  [despliegue-render.md](../../despliegue-render.md).
- **Motivo del diferimiento**: `FRONT_URL` sigue en `http://localhost:3000` porque el front no
  está desplegado; con ese valor el CORS solo acepta el front local y los enlaces de los correos
  apuntan a la PC de quien los abre.
- **Criterio de cierre**: `FRONT_URL` con la URL del front desplegado, bucket creado en cada
  proyecto de Supabase que se use y los pasos documentados en el instructivo de despliegue.

## D-026 — Correo (Resend) y push (FCM) del backend (cerrada — backend, 2026-11-15)

- **Fecha**: 2026-10-30. **Origen**: RF-04 y RF-27.
- **Estado**: cerrada para el backend el 2026-11-15. El canal FCM está en `main` desde el
  2026-11-17 (PR #89, migración `V9__tokens_fcm`). `ResendIntegration` envía por la API REST de Resend cuando hay
  `RESEND_API_KEY` (clave cargada en Render desde el 2026-11-05); sin clave conserva el modo mock.
  Los envíos externos corren después del commit, en un hilo secundario y con reintento.
- **Cierre backend FCM (2026-11-15)**: `token_fcm` persiste tokens por paciente; `POST` y `DELETE`
  `/api/notificaciones/dispositivos` registran y dan de baja el token del paciente autenticado. Con
  credenciales, el backend envía por Firebase Cloud Messaging desde la app Firebase `medisync`; sin
  credenciales, conserva el modo `[MOCK FCM]` y no bloquea la interfaz ni el correo. Los avisos de
  RF-16, RF-17 y RF-35 se envían por cada token registrado, y `UNREGISTERED` provoca la baja
  automática del token sin reintento.
- **Avance 2026-11-04**: `ResendIntegration` ya enviaba de verdad por la API REST de Resend
  (`RestClient`) cuando había `RESEND_API_KEY`; sin clave seguía el mock. Correo y push salían en un
  hilo secundario después del commit, con reintento y la misma `Idempotency-Key` en cada intento
  (Arquitectura §6, RNF-10). Se probó en vivo el correo de recuperación (RF-04).
- **Avance 2026-11-05**: clave de Resend cargada en Render. RF-27 probado desde Render: el alta de
  un funcionario `@matute.uk` envía el correo de activación y llega a la casilla del equipo
  (catch-all de Cloudflare en `matute.uk`). El enlace todavía no abre porque el front no tiene las
  pantallas `/activar-cuenta?token=` (llama a `POST /api/auth/activar-cuenta` con
  `tokenActivacion` y `passwordNueva`) ni `/restablecer-password?token=` (RF-04: llama a
  `POST /api/auth/restablecer-password` con `tokenRecuperacion` y `passwordNueva`). Esas pantallas
  siguen pendientes y no forman parte del cierre FCM.
- **App móvil (2026-11-20)**: la app Android ya registra el token de push. `NotificacionesPush`
  pide el permiso, obtiene el token con `getToken()`, lo registra cuando inicia sesión un PACIENTE,
  lo vuelve a registrar si Firebase lo renueva y lo da de baja al cerrar la sesión, antes del logout.
  Con la app abierta, el push se muestra como aviso dentro de la app. En la web no hay push. La app
  usa el proyecto Firebase `grupo2-sem2-2026` (`android/app/google-services.json`). Falta la prueba
  E2E en un celular.
- **Coordinación pendiente de entorno**: confirmar/configurar las credenciales de la service account
  en Render mediante `FIREBASE_CREDENTIALS_JSON` (en local se admite `FIREBASE_CREDENTIALS_PATH`)
  y asegurar que el proyecto Firebase de la app (`google-services.json`) sea el mismo que usa el
  backend. Las credenciales no se guardan en el repositorio.
- **Ojo**: el dominio institucional (`DOMINIO_INSTITUCIONAL`, por defecto `matute.uk`) tiene que
  recibir correo para que llegue la activación de usuarios internos; con la clave cargada, los
  recordatorios (RF-35) salen a los correos de los pacientes de la base. Correos inexistentes
  rebotan y Resend puede suspender la cuenta por rebotes.
- **Contexto**: al registrar esta deuda, `ResendIntegration` y `FirebaseMessagingIntegration` solo
  escribían en el log. La lógica de recuperación y activación por correo estaba completa, pero sin
  envío real; el cuerpo del correo local (con enlaces) puede verse con
  `logging.level.com.grupo2_sem2_2026.medisync.integration.ResendIntegration=DEBUG`, nunca en Render.
- **Criterio de cierre backend**: integración FCM, persistencia y endpoints documentados, en `main`
  desde el PR #89; Resend real con su clave y prueba de activación ya registradas. Las pantallas
  frontend de recuperación (`/restablecer-password`, PR #74) y de activación (`/activar-cuenta`,
  PR #102) ya están en `main`. La integración de push en la app móvil, la coordinación de
  credenciales/proyecto Firebase y la prueba móvil punta a punta permanecen como pendientes
  externos o de sus briefs propios.

## D-027 — Formulario de contacto público sin límite por IP ni captcha (abierta — Daniel, 2026-11-16)

- **Fecha**: 2026-11-16. **Origen**: revisión de `POST /api/contacto` (PR #87).
- **Estado**: abierta, mitigada.
- **Contexto**: la ruta es pública y cada mensaje manda 2 correos por la misma cuenta de Resend que
  la activación de cuentas, la recuperación de contraseña y los recordatorios. Tal como entró:
  - Con 3 mensajes por correo y 30 en total por hora, cambiando el correo en cada envío se podían
    mandar 60 correos por hora y agotar en menos de 2 horas la cuota diaria del plan gratuito
    (100), dejando sin activación ni recuperación de contraseña al resto del sistema.
  - La copia a quien escribió repetía su nombre y su mensaje a una dirección que no se verifica:
    servía para mandarle un texto propio a un tercero desde el dominio de MediSync (spam o
    phishing con nuestro nombre, riesgo de que Resend suspenda la cuenta).
- **Mitigación aplicada (2026-11-16)**: la confirmación es un texto fijo, sin nada de lo que
  escribió la persona; el total baja a 10 mensajes por hora y se agrega un tope de 20 por día
  (como mucho 40 correos, quedan al menos 60 para el resto). Ver `docs/api/contacto.md`.
- **Lo que falta**: los límites viven en memoria y se reinician con el servidor, y un script puede
  seguir ocupando el cupo del formulario (no el del resto del sistema) y dejar sin contacto a los
  usuarios reales durante el día.
- **Criterio de cierre**: límite por IP (leyendo bien `X-Forwarded-For` detrás del proxy de Render)
  o un captcha (por ejemplo Cloudflare Turnstile) validado en el backend.

---

Ninguna deuda bloquea la redacción de los briefs: los 4 están escritos con el código
vigente y citan la deuda pertinente cuando corresponde.
