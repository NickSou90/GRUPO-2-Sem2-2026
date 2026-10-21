# Verificación pendiente: Registro de Paciente y Reserva de Orden

**Actualizado:** 18/10/2026  
**Alcance:** CU 2.1 — Registro de Paciente y CU 2.2 — Reserva de Orden.  
**Fuera de alcance funcional:** implementar el caso de uso Iniciar Sesión. La autenticación real sí es una dependencia para probar la reserva desde HTTP; se detalla por separado.

Este documento distingue entre lógica probada con dobles de prueba, comportamiento probado contra PostgreSQL/Supabase y el flujo que todavía falta probar desde HTTP. Una prueba unitaria que simula Supabase o el repositorio no demuestra que la integración externa o la persistencia funcionen.

## Estado comprobado hasta ahora

### Registro de Paciente

- [x] Las pruebas unitarias de `UsuarioService.registrarPaciente` cubren el registro válido, CI fuera del padrón, cuenta ya registrada, correo ya existente en la BD, datos incompletos/incorrectos, normalización de CI y correo, error de Supabase y fallo de persistencia simulado.
- [x] Se realizó una prueba manual contra Supabase: el endpoint devolvió `201 Created`, se comprobó el paciente registrado y vinculado con un `auth_id`, y llegó el correo de confirmación.
- [ ] La prueba manual no es todavía una prueba automatizada reproducible que recorra HTTP, Supabase Auth y PostgreSQL.
- [ ] No se ha validado el flujo completo desde la confirmación del correo hasta poder autenticarse con la cuenta registrada.

### Reserva de Orden

- [x] Las pruebas unitarias de `ReservaService` cubren la reserva correcta y reglas de sesión/perfil, paciente activo y registrado, disponibilidad, suspensión, cupos, pase y datos de entrada.
- [x] La integración opt-in contra PostgreSQL/Supabase creó y leyó una reserva exitosa que quedó persistida. `AuthService` fue simulado; la reserva no se revirtió.
- [x] Se ejecutaron 13 escenarios de rechazo contra PostgreSQL/Supabase: solicitud incompleta, perfil de sesión incorrecto, usuario local inexistente, usuario local que no es paciente, paciente inactivo/no registrado, turno inexistente, fecha pasada/no correspondiente al día, turno suspendido, fecha desde la que rige la suspensión, cupos agotados y pase requerido no disponible. Los rechazos comprobaron que no aparecieran reservas nuevas.
- [x] Para provocar los errores, las pruebas cambiaron temporalmente filas existentes dentro de transacciones revertidas. Esos escenarios comprueban el comportamiento con PostgreSQL, pero no conservan cambios.
- [ ] No se probó por HTTP con Bearer real: tanto la sesión como la validación de token están simuladas/no implementadas.
- [ ] No se probó contra la BD el camino exitoso que usa un pase vigente y lo cambia a `EN_USO`.

## Pendientes para CU 2.1 — Registro de Paciente

### Pruebas automatizadas contra los servicios reales

- [ ] **Registro válido con fixture desechable:** insertar un paciente no registrado en el padrón existente; enviar el registro por HTTP; comprobar `201`, los datos devueltos y la correspondencia entre `usuario.id`, `usuario.auth_id`, `usuario.email`, `usuario.activo`, `usuario.tipo` y `paciente.registrado`.
- [ ] **Supabase Auth:** comprobar que se crea una única cuenta con el correo esperado y que el identificador UUID devuelto se persiste como `auth_id`. No registrar ni imprimir la contraseña en logs o reportes.
- [ ] **Confirmación de correo:** comprobar el envío y completar el enlace usando una cuenta de prueba. Verificar qué estado permite Supabase antes de confirmar y después de confirmar, y documentar el resultado esperado.
- [ ] **CI fuera del padrón:** probarlo a través del endpoint y comprobar la respuesta pública genérica (`400`) y que no se cree una cuenta Auth.
- [ ] **Duplicados:** probar por HTTP el paciente que ya está registrado y el correo que ya pertenece a un usuario local; comprobar respuesta y ausencia de nuevas cuentas o modificaciones parciales.
- [ ] **Validación HTTP:** probar JSON malformado, cuerpo vacío/nulo y campos obligatorios inválidos; verificar que el error sea consistente y que no se consulte/actualice el padrón ni se cree una cuenta.
- [ ] **Límites y formatos:** automatizar casos de CI de 7 y 8 dígitos (válidos), longitudes inválidas, correo inválido y correo sobre el límite de 254 caracteres.
- [ ] **Fallas reales de Auth:** con una configuración de prueba controlada, verificar clave/URL ausente o inválida, rechazo del proveedor, respuesta sin UUID válido y fallo de conectividad. Confirmar que no se marque el paciente como registrado si Auth no creó la cuenta.
- [ ] **Falla al guardar en PostgreSQL luego de crear Auth:** decidir e implementar la compensación necesaria (por ejemplo, eliminar la cuenta remota creada) o documentar y operar la reconciliación. La secuencia actual llama a Auth antes de guardar la fila local, por lo que una falla de BD puede dejar una cuenta remota huérfana.
- [ ] **Concurrencia de duplicados:** dos registros simultáneos con la misma CI o correo no deben producir dos cuentas ni dejar estados inconsistentes. La comprobación previa con `existsByEmail` por sí sola no garantiza esto ante carreras; revisar restricciones únicas y manejo de la colisión.
- [ ] **No filtración de contraseña:** comprobar respuesta, logs y persistencia; la contraseña no debe guardarse localmente ni devolverse al cliente.
- [ ] **Aislamiento del padrón:** confirmar que el registro no sustituya nombre/apellido ni otros datos provenientes del padrón con valores enviados por el cliente.

### Activación y relación con autenticación

- [ ] Definir y probar si la confirmación de correo es requisito para usar la cuenta.
- [ ] Implementar/probar activación o confirmación en Supabase y verificar que la fila local permanezca vinculada al mismo UUID.
- [ ] Probar inicio de sesión con la cuenta confirmada como prueba de integración de extremo a extremo, sin que eso signifique implementar o certificar todos los escenarios del CU Iniciar Sesión.
- [ ] Probar credenciales incorrectas y cuenta todavía no confirmada solo cuando se implemente el CU de inicio de sesión; esos resultados no forman parte de las pruebas actuales de Registro de Paciente.

## Pendientes para CU 2.2 — Reserva de Orden

### Reglas de negocio contra PostgreSQL

- [ ] **Pase vigente exitoso:** crear un pase habilitado del paciente para la especialidad, con vigencia que incluya la fecha; reservar y comprobar que la reserva lo referencia y que el pase queda `EN_USO`.
- [ ] **Pase expirado:** crear un pase cuya fecha de validez sea anterior a la reserva; comprobar `PaseRequeridoException`/respuesta HTTP esperada y ausencia de reserva.
- [ ] **Pase de otra especialidad o paciente:** verificar que no se use un pase ajeno y se rechace la reserva.
- [ ] **Pase no habilitado:** comprobar que un pase ya usado/no habilitado no satisfaga el requisito.
- [ ] **Rollback del pase:** inducir un fallo de persistencia de reserva después de seleccionar un pase; comprobar que el pase no queda cambiado a `EN_USO` si la reserva no se guardó.
- [ ] **Cupos con reservas existentes:** probar cero cupos, último cupo disponible y cupo agotado con filas de reserva preexistentes. Confirmar qué estados consumen cupo (actualmente la consulta cuenta `RESERVADO`) y verificar canceladas/no activas.
- [ ] **Numeración:** con reservas existentes de distintos estados, comprobar el número asignado y que no se repita. Confirmar si la regla funcional exige secuencia sin huecos o solo unicidad/monotonía.
- [ ] **Fecha de suspensión:** además del límite exacto ya probado, comprobar la fecha anterior a la suspensión y que sí se permite; la fecha de suspensión y posteriores deben rechazarse.
- [ ] **Turno habilitado:** comprobar la reserva para el día semanal correcto y el rechazo para los demás días. Probar el límite de fecha “hoy” con la zona horaria de Montevideo si la regla del CU lo permite.
- [ ] **Turno/médico/especialidad:** las FK y restricciones de PostgreSQL impiden algunas configuraciones incompletas. Verificar que esas restricciones existen y rechazan filas inválidas; no intentar evadirlas para fabricar una fila inconsistente. La excepción de servicio para esos estados imposibles puede permanecer cubierta por unit tests.
- [ ] **Concurrencia de cupos:** lanzar reservas simultáneas al último cupo y comprobar que no se exceda `cantidad_cupos`, que el bloqueo de turno opere en PostgreSQL y que los números asignados no colisionen.
- [ ] **Reserva repetida por el mismo paciente:** definir primero si puede tener más de una reserva activa para el mismo turno/fecha; después probar la regla con una restricción o validación explícita si corresponde.
- [ ] **Error de BD:** verificar manejo ante timeout/desconexión o violación de restricción sin respuesta de éxito y sin persistencia parcial.

### Endpoint y contrato HTTP de Reserva de Orden

- [ ] Agregar pruebas MVC del `ReservaController`: `201` y cuerpo correcto al reservar; errores convertidos al `ProblemDetail` esperado para `400`, `404` y `409`; comprobar título, detalle y estado.
- [ ] Probar encabezado `Authorization` ausente, esquema distinto de Bearer, Bearer vacío, espacios y token inválido/expirado.
- [ ] Probar que el identificador de paciente se toma de la sesión validada y no de datos controlables del request.
- [ ] Probar request JSON malformado, campos nulos y valores fuera de formato desde HTTP, no solo invocando el servicio.
- [ ] Confirmar que el endpoint queda protegido y que el autorregistro sigue siendo la única ruta pública intencional.

### Dependencia de autenticación (sin ampliar el alcance al CU de Login)

- [ ] `AuthService.validarSesion` actualmente lanza `UnsupportedOperationException`; implementar o conectar la validación real del token de Supabase antes de afirmar que se puede reservar desde la aplicación.
- [ ] La configuración de seguridad actual usa HTTP Basic y exige autenticación para el resto de las rutas. Integrar de forma coherente el Bearer token con la validación de Supabase; no basta con que el controlador lea el header si Security lo rechaza antes.
- [ ] Probar la reserva HTTP con un JWT real de un paciente de prueba y el `AuthService` real. Se puede obtener ese JWT directamente de Supabase para este test: no es necesario certificar aquí todo el caso de uso Iniciar Sesión, pero sí validar el token y el rol que consume Reserva de Orden.
- [ ] Probar token de otro rol, usuario Auth sin usuario local asociado, paciente dado de baja y token expirado/revocado; confirmar errores seguros y sin reserva.

## Datos de prueba y protección de la BD

- [ ] Usar exclusivamente pacientes, turnos, pases y cuentas identificados como fixtures de prueba y desechables.
- [ ] Separar fixtures durables para escenarios exitosos de las alteraciones temporales para errores. Registrar qué filas se crean y qué consultas permiten identificarlas.
- [ ] Antes de cualquier test que cambie datos, guardar/restaurar el estado dentro de una transacción y verificar el rollback. No ejecutar cleanup por un `DELETE` amplio.
- [ ] Mantener la reserva exitosa actual como evidencia si se desea; las siguientes ejecuciones del caso exitoso crean otra reserva durable. Revisar cupos y conteos antes de volver a ejecutarlo.
- [ ] No compartir `.env`, tokens, contraseñas ni claves de Supabase en Git, en el informe de pruebas o en la salida de Maven.
- [ ] Documentar el procedimiento para limpiar exclusivamente los fixtures autorizados, sin borrar la reserva de evidencia ni al paciente que se esté reutilizando.

## Criterio para considerar ambos casos de uso completos

Se podrá afirmar que **Registro de Paciente** está probado de extremo a extremo cuando una prueba reproducible valide el request HTTP, el padrón real, la creación de Auth, la persistencia y asociación por UUID, la confirmación requerida y los errores principales, sin estados parciales o cuentas huérfanas.

Se podrá afirmar que **Reserva de Orden** está probada de extremo a extremo cuando una prueba reproducible use un Bearer validado realmente, alcance el endpoint protegido, persista la reserva con cupos/numeración correctos, cubra el pase válido y los rechazos de negocio y HTTP, y demuestre que fallas y solicitudes concurrentes no crean reservas ni alteran pases de forma inconsistente.

Hasta entonces, la evidencia actual permite afirmar que la lógica de reserva y sus principales rechazos funcionan con PostgreSQL usando sesión simulada, y que Registro de Paciente tuvo una ejecución manual exitosa contra Supabase; no certifica aún ambos recorridos HTTP completos ni todas las condiciones externas.

## Comandos de referencia

Pruebas unitarias de estos casos (no requieren la BD real):

```bash
mvn -f Backend/medisync/pom.xml -Dtest=RegistroPacienteTest,ReservaServiceTest test
```

Pruebas de integración de Reserva de Orden (requieren `DB_URL`, `DB_USER`, `DB_PASSWORD` y el fixture correspondiente configurados localmente; los identificadores/fecha deben coincidir con el fixture y no deben copiarse desde este documento):

```bash
mvn -f Backend/medisync/pom.xml \
  -Dmedisync.integration=true \
  -Dmedisync.integration.paciente-id=<ID_PACIENTE_DE_PRUEBA> \
  -Dmedisync.integration.turno-id=<ID_TURNO_DE_PRUEBA> \
  -Dmedisync.integration.fecha=<FECHA_DEL_TURNO> \
  -Dtest=ReservaSupabaseIntegrationTest test
```

Para ejecutar solo los rechazos y no crear otra reserva exitosa:

```bash
mvn -f Backend/medisync/pom.xml \
  -Dmedisync.integration=true \
  -Dmedisync.integration.paciente-id=<ID_PACIENTE_DE_PRUEBA> \
  -Dmedisync.integration.turno-id=<ID_TURNO_DE_PRUEBA> \
  -Dmedisync.integration.fecha=<FECHA_DEL_TURNO> \
  '-Dtest=ReservaSupabaseIntegrationTest#rechaza*' test
```

El test `reservaTurnoEnPostgresYDejaLaReservaPersistida` deja una fila permanente; ejecutarlo solo cuando se quiera repetir deliberadamente la prueba exitosa y se haya confirmado que hay cupo. Los tests de rechazo preparan sus condiciones en transacciones que revierten los cambios.
