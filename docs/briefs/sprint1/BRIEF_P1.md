# Brief — P1 (Importación CSV + Pase Previo + Emitir Orden)

**Rol:** Responsable de CU 3.5 Configurar Pase Previo, CU 3.6 Importación Masiva CSV y CU 4.3 Emitir Orden.
**Plazo:** Sprint 1 (10 días hábiles en total; el reparto interno del tiempo lo administrás vos).
**Prioridad sugerida:** (1) contrato CSV congelado con P2 → (2) 3.5 pase previo → (3) 3.6 flujo genérico → (4) 4.3 emisión, que cierra el flujo 2.2→4.3 al final.
**Producto:** MediSync (GRUPO 2 – Sem 2 2026). Java 21, Spring Boot 4.1.1, Spring Data JPA, PostgreSQL/Supabase; build Maven.
**Estado de partida:** Los DTO, excepciones, firmas de servicios, interfaces de repositorio y esqueleto de integraciones del día 0 compilan. `CsvImportController`, `CatalogoController` y `ReservaController` son `@RestController` vacíos, sin mappings; `EsquemaCsv` y los records ya existen. El módulo P1 aún tiene estos stubs literales: `throw new UnsupportedOperationException("Sprint 1 — CU 3.6 Importación Masiva CSV")`, `throw new UnsupportedOperationException("Sprint 1 — Alta de Especialidades")`, `throw new UnsupportedOperationException("Sprint 1 — Alta de Consultorios")`, `throw new UnsupportedOperationException("Sprint 1 — Alta de Pacientes")`, `throw new UnsupportedOperationException("Sprint 1 — Alta de Usuarios")`, `throw new UnsupportedOperationException("Sprint 1 — CU 3.5 Configurar Pase Previo (RF-29)")`, `throw new UnsupportedOperationException("Sprint 1 — CU 4.3 Emitir Orden (RF-23)")` y `throw new UnsupportedOperationException("Sprint 1 — RF-23")`. Reemplazá solo los stubs que corresponden a P1.

---

## Tu misión

Entregar importación CSV tolerante a rechazos por fila, configuración de pase previo para nuevas reservas y emisión de orden de ventanilla con validación de fecha/plazo, transición del pase y PDF. Orden de trabajo sugerido (ajustable por vos): **primero** el contrato de CSV (es lo que P1 congela para P2; apenas esté mergeado, P2 prueba su ruta masiva contra un stub tuyo), **después** la implementación completa del flujo 3.6, en paralelo el 3.5 (método corto, ideal para dejar la primera clase compartida integrada) y **al final** 4.3, que cierra el flujo 2.2→4.3 cuando la reserva de P4 ya reservó.

**No implementás:** altas individuales ni mapeo base de catálogos (P2); la reserva y generación de `identificadorOrden` (P4); alta, suspensión o modificación de turnos (P3); historia clínica, consultas y demás CU de sprint 2. No amplíes el alcance de ramas masivas de P2 más allá de entregar y congelar el contrato que necesitan para sus stubs.

---

## Archivos a completar y a crear

Todos los paths Java siguientes son relativos a `Backend/medisync/src/main/java/com/grupo2_sem2_2026/medisync/` (paquete raíz). Los archivos de prueba son relativos a `Backend/medisync/src/test/java/com/grupo2_sem2_2026/medisync/`.

### Ya existen con firma (reemplazar el throw)

- `service/CsvImportService.java` — firma literal:

  ```java
  public ReporteImportacionDTO importar(MultipartFile archivo, EsquemaCsv esquema,
                                        ProcesadorFilaCsv procesador) throws ArchivoInvalidoException {
  ```

- `service/ProcesadorFilaCsv.java` — la interface ya tiene su contrato; no renombrar ni cambiar su firma.
- Los cuatro `service/Procesador*Csv.java` implementan el método exacto de la interface: `ResultadoFila procesar(int numeroFila, String[] valores);`.
- `service/CatalogoService.java` — implementar únicamente la firma existente (P2 conserva la base):

  ```java
  public EspecialidadDTO configurarPasePrevio(Long especialidadId, boolean requierePase)
          throws EspecialidadInexistenteException {
  ```

- `service/ReservaService.java` — implementar únicamente la firma existente (P4 conserva la base):

  ```java
  public OrdenDTO emitirOrden(String token, String identificadorOrden) {
  ```

- `integration/PdfGenerator.java` — firma existente:

  ```java
  public byte[] generarOrdenPdf(ReservaOrden reserva, TurnoSemanal turno, Paciente paciente, Medico medico) {
  ```

### A crear

- `service/CsvImportServiceTest.java` y pruebas de los cuatro procesadores en el paquete `service`.
- `service/CatalogoServicePasePrevioTest.java` y `service/ReservaServiceEmitirOrdenTest.java` (nombres P1 para evitar colisión con los `*ServiceTest` base de P2 y P4).
- `integration/PdfGeneratorTest.java`.
- Si se cubren las rutas con pruebas web: `controller/CsvImportControllerTest.java`, `controller/CatalogoControllerTest.java` y `controller/ReservaControllerTest.java`.
- Los mappings para las cuatro rutas de este brief se agregan a los controllers existentes; no se crean ni renombrar clases de producción. Cambios en clases compartidas por PR de un solo método/mapping y revisión del dueño base.

---

## Especificación de los endpoints

Rutas de `PLAN.md` §7. Requieren `Authorization: Bearer <JWT Supabase>` y autorización por rol. En la tabla de roles del plan, 🛡️ = administrador y 📋 = funcionario.

| Verbo y ruta | Rol | Entrada exacta del contrato | Respuesta |
| --- | --- | --- | --- |
| `PATCH /api/especialidades/{id}/pase-previo` | 🛡️ Administrador | JSON booleano `requierePase` (body escalar, por ejemplo `true`) | `200 EspecialidadDTO` |
| `POST /api/imports/{tipo}` | 🛡️ Administrador | multipart CSV; `tipo` ∈ `especialidades`, `consultorios`, `pacientes`, `usuarios` | `200 ReporteImportacionDTO` |
| `POST /api/reservas/{identificadorOrden}/emision` | 📋 Funcionario | Sin body; el path lleva el `identificadorOrden` (String), que es lo que consume `emitirOrden` — resuelto en PLAN §7 | `200 OrdenDTO` |
| `GET /api/reservas/{identificadorOrden}/orden.pdf` | 📋 Funcionario | Sin body; mismo recurso, generado on demand | `200 application/pdf` (bytes) |

### Shapes de entrada y respuesta

`PATCH` no recibe un request record: el contrato de §7 define `boolean requierePase` como body. El record de respuesta es:

```java
public record EspecialidadDTO(Long id, String nombre, String descripcion, boolean requierePase) {
}
```

```json
{
  "id": 12,
  "nombre": "Cardiologia",
  "descripcion": "Atención de salud cardiovascular",
  "requierePase": true
}
```

CSV llega como multipart con el archivo subido en el campo `archivo` (nombre de campo a mantener consistente al crear el mapping). Los records exactos son:

```java
public record EsquemaCsv(String entidad, List<String> columnas) {
}
public record ReporteImportacionDTO(int totalFilas, int filasDadasDeAlta,
                                     List<RechazoDTO> rechazos) {
}
public record RechazoDTO(int numeroFila, String motivo) {
}
```

El código y los javadocs disponibles **no fijan todavía los valores de `columnas` de ningún esquema**: no inventes encabezados en una ruta de contrato congelada. Congelá las listas exactas con P2 lo antes posible y hacé que esquema y procesador correspondan al `tipo`.

Ejemplo realista tras procesar CSV válido de especialidades; las filas inválidas no revierten las válidas:

```json
{
  "totalFilas": 3,
  "filasDadasDeAlta": 2,
  "rechazos": [
    { "numeroFila": 4, "motivo": "Ya existe la especialidad Cardiologia" }
  ]
}
```

Las firmas exactas de los records son:

```java
public record OrdenDTO(String identificadorOrden, ReservaDTO reserva,
                       String nombreArchivo, byte[] pdf) {
}
public record ReservaDTO(Long id, String identificadorOrden, Long pacienteId, Long medicoId,
                         Long especialidadId, Long turnoId, LocalDate fecha,
                         int numeroEnTurno, EstadoReserva estado) {
}
```

`OrdenDTO` se serializa como JSON; el campo `pdf` es bytes (Jackson normalmente lo representa como Base64):

```json
{
  "identificadorOrden": "MS-2026-00125",
  "reserva": {
    "id": 125,
    "identificadorOrden": "MS-2026-00125",
    "pacienteId": 81,
    "medicoId": 22,
    "especialidadId": 12,
    "turnoId": 7,
    "fecha": "2026-10-20",
    "numeroEnTurno": 5,
    "estado": "EMITIDA"
  },
  "nombreArchivo": "orden-MS-2026-00125.pdf",
  "pdf": "<bytes del PDF codificados en Base64>"
}
```

El endpoint de descarga devuelve el mismo documento como bytes PDF, no el JSON de `OrdenDTO`.

### Errores HTTP

| Estado | Caso y excepción de negocio exacta |
| --- | --- |
| `400 Bad Request` | CSV vacío, ilegible, no CSV o encabezado incorrecto: `ArchivoInvalidoException`; aborta antes de procesar filas. Para errores de forma del request se aplica el handler transversal. |
| `404 Not Found` | Especialidad inexistente: `EspecialidadInexistenteException`. Identificador de orden no encontrado: `OrdenInexistenteException`. |
| `409 Conflict` | Fecha de la orden distinta del día actual: `OrdenFechaInvalidaException`. Presentación con menos de 15 minutos: `PresentacionFueraDePlazoException`. |
| `401/403` | Falta autenticación o el rol no habilita la operación; responsabilidad de la seguridad y handler de P2. |

Errores de validación de una fila CSV se reflejan en `rechazos`, no como error HTTP global. `tipo` fuera del conjunto permitido debe rechazarse como request inválido; el contrato día 0 no nombra una excepción específica para ese caso: coordinar el mapping de 400 con P2, sin introducir una firma de service nueva.

---

## Detalle de implementación

### `CsvImportService` y procesadores (CU 3.6; RF-25–RF-28)

Reemplazá `throw new UnsupportedOperationException("Sprint 1 — CU 3.6 Importación Masiva CSV")` y los throws de cada `Procesador*Csv` que se listan en cabecera.

- Paso 1 del CU: exponer al cliente el esquema esperado. Congelá con P2 las columnas y su orden; `EsquemaCsv` solo contiene `entidad` y `columnas` y no provee constantes.
- Pasos 2–3: validar que el archivo exista, sea legible/no vacío y que el encabezado coincida exactamente con `esquema.columnas()`. Ante error, lanzar `ArchivoInvalidoException` antes de procesar cualquier fila.
- Pasos 4–5: recorrer las filas con numeración de línea del CSV, pasar `numeroFila` y `String[] valores` a `ProcesadorFilaCsv.procesar`, acumular aceptadas y convertir cada `ResultadoFila(false, motivoRechazo)` en `RechazoDTO`. Mantener altas exitosas si otra fila falla: no es todo-o-nada. Incluir duplicados intraarchivo en la validación concreta del procesador.
- Paso 6 y flujo B: construir el `ReporteImportacionDTO`, incluso si todas las filas se rechazan (altas 0); si el archivo no tiene filas de datos, confirmar con el contrato congelado si se reporta total cero o se considera archivo vacío inválido.
- Cada procesador valida sus datos de dominio y delega en los servicios/repositorios que correspondan. Especialidades y consultorios se apoyan en catálogo P2; paciente y usuario tienen altas base fuera de P1. P1 entrega el contrato apenas pueda (es prioridad 1), no implementa esas altas individuales.
- RF-25/RF-26/RF-27/RF-28 mapean respectivamente los cuatro procesadores. La firma exacta del resultado, que vive en `dto/ResultadoFila.java` (no en `service`), es:

  ```java
  public record ResultadoFila(boolean aceptada, String motivoRechazo) {
  }
  ```

**Esquemas de columnas pendientes de decisión explícita:** el código actual no declara encabezados para especialidades, consultorios, pacientes ni usuarios. No trates nombres inferidos de DTOs como contrato aprobado. Congelá y documentá exactamente las cuatro listas en la implementación compartida con P2 antes de que P2 use su stub.

### `CatalogoService.configurarPasePrevio` (CU 3.5; RF-29; RN-02)

Reemplazá `throw new UnsupportedOperationException("Sprint 1 — CU 3.5 Configurar Pase Previo (RF-29)")`.

- Resolver `especialidadId`; si no existe, lanzar `EspecialidadInexistenteException`.
- Actualizar `requierePase` y guardar la especialidad; devolver `EspecialidadDTO` actualizado. La modificación rige para reservas nuevas y **no altera** reservas ya realizadas.
- El flujo del CU requiere confirmación del administrador (pasos 3–5); si cancela (alternativo A, paso 5.1A), no modificar ni persistir. La ruta PATCH representa la confirmación ya efectuada.
- Extensión de archivo compartido: P2 es dueño de `CatalogoService` y `CatalogoController`; enviá PR limitado al método de service y mapping PATCH, revisor P2.

### `ReservaService.emitirOrden` y `PdfGenerator` (CU 4.3; RF-23; RN-06/RN-15)

Reemplazá `throw new UnsupportedOperationException("Sprint 1 — CU 4.3 Emitir Orden (RF-23)")` y `throw new UnsupportedOperationException("Sprint 1 — RF-23")`.

- Paso 1–2: buscar por `identificadorOrden` usando esta firma existente: `Optional<ReservaOrden> buscarPorIdentificadorOrden(String identificadorOrden);`; ausencia → `OrdenInexistenteException` (alternativo 1).
- Paso 3: validar que la fecha corresponda al día actual; en caso contrario → `OrdenFechaInvalidaException` (alternativo 2).
- Paso 4: cargar `TurnoSemanal` con repositorio de P3 y comprobar que la presentación sea al menos 15 minutos antes de `horaInicio`; si no, `PresentacionFueraDePlazoException` (RN-06, alternativo 3). Usar reloj/zona de Montevideo de forma testeable.
- Pasos 5–7: cargar paciente y médico con `UsuarioRepository` de P2; generar PDF on-demand con la firma literal de `PdfGenerator` listada arriba; cambiar estado de la reserva a `EMITIDA` y guardar con el repositorio; si la reserva está vinculada a un pase, localizarlo con la firma existente `Optional<Pase> buscarPaseEnUso(Long pacienteId, Long especialidadId);`, cambiarlo a `CONSUMIDO` y guardar.
- Mantener el flujo transaccional: una falla al generar el documento o persistir no debe dejar una reserva emitida con pase sin consumir (o al revés). `EstadoPase` del código contiene `HABILITADO`, `EN_USO`, `CONSUMIDO`, `VENCIDO`; transiciones por service únicamente. **Nunca** hacer update de estado por query de repositorio.
- `PdfGenerator` genera un PDF válido en memoria, sin persistirlo; el nombre de archivo lo decide el service (`OrdenDTO` ya tiene `nombreArchivo`). El GET PDF debe localizar la reserva emitida y devolver `application/pdf` con `Content-Disposition` apropiado.
- ReservaRepository y ReservaService son «por partes»: P4 posee la base, P1 envía solo los métodos/extensiones de emisión para revisión de P4. P1 no implementa `reservarOrden` ni cambia el flujo de P4.

**D-001:** el enum del código es `EstadoReserva {RESERVADA, CANCELADA, EMITIDA, ATENDIDA}`. Gana el código sobre `firmas.md` (`RESERVADO`, `EMITIDO`, `CANCELADO`); no renombres ni añadas estados desde este brief.

---

## Tests a escribir

Testing según la POC (§3.5/§4.9): **JUnit + Mockito, sin BD real ni `@SpringBootTest`** en la
suite. Patrón: tests de service con `@ExtendWith(MockitoExtension.class)` mockeando
repositories/services (y fijando reloj/fechas donde haga falta); si llegás a testear un
controller, `@WebMvcTest` + `@MockitoBean` + MockMvc. Además: agregá tus peticiones con
assertions a la colección `postman/Medisync-Sprint1.postman_collection.json` — la del sprint
es ejecutable con `npx newman run` contra el backend levantado, repetible y se limpia a sí
misma (POC §4.9.5).

| Clase de test (paquete destino) | Happy path del CU | Un flujo alternativo / borde mínimo |
| --- | --- | --- |
| `com.grupo2_sem2_2026.medisync.service.CsvImportServiceTest` | CSV con encabezado exacto y tres filas, dos aceptadas: reporte total/altas/rechazos correctos. | Encabezado desalineado → `ArchivoInvalidoException`, verificar cero llamadas a `procesar`. Añadir caso todas rechazadas → reporte con cero altas. |
| `com.grupo2_sem2_2026.medisync.service.ProcesadorEspecialidadesCsvTest` | Fila válida delega el alta y devuelve aceptada. | Duplicada o inválida devuelve motivo de rechazo sin alta. |
| `com.grupo2_sem2_2026.medisync.service.ProcesadorConsultoriosCsvTest` | Fila válida crea consultorio por servicio P2. | Clave duplicada devuelve rechazo. |
| `com.grupo2_sem2_2026.medisync.service.ProcesadorPacientesCsvTest` | Fila válida delega registro al contrato acordado con P2. | Fila inválida/duplicada se rechaza sin persistir. |
| `com.grupo2_sem2_2026.medisync.service.ProcesadorUsuariosCsvTest` | Fila válida delega alta al contrato P2. | Fila inválida/duplicada se rechaza. |
| `com.grupo2_sem2_2026.medisync.service.CatalogoServicePasePrevioTest` | Especialidad existente cambia bandera y retorna DTO actualizado. | ID inexistente → `EspecialidadInexistenteException`; verificar que no se guarda. |
| `com.grupo2_sem2_2026.medisync.service.ReservaServiceEmitirOrdenTest` | Emisión válida devuelve `OrdenDTO`, reserva `EMITIDA`, PDF presente y pase `CONSUMIDO` si aplica. | Probar al menos una excepción de fecha/plazo y ausencia de orden (`OrdenInexistenteException`); verificar que no se mutan ni guardan reserva/pase en error. |
| `com.grupo2_sem2_2026.medisync.integration.PdfGeneratorTest` | El resultado tiene cabecera PDF `%PDF` y contenido identificable de orden/paciente/turno. | Datos mínimos incompletos se tratan sin producir un documento corrupto (definir resultado/error explícito). |

Sumá pruebas de controller si se crea la clase indicada en Archivos: status, permisos por rol, JSON exacto y `Content-Type` del PDF. Cubrí el mapeo de errores RFC 7807 en conjunto con P2, dueño del handler global.

---

## Convenciones

- Token: primera operación de service autenticada lo recibe como `String token`; resuelve la sesión/rol, no se acepta un paciente del body para sustituir identidad. Las operaciones cuyo contrato compilado no incluye token (`configurarPasePrevio`, `importar`) conservan exactamente su firma; los controllers aplican autenticación.
- Repositorios: JPA derivado estándar; usar `save`, `findById` y nombres derivados existentes. No renombrar ninguna de las 14 firmas congeladas ni crear alias innecesarios.
- Errores: `ProblemDetail` RFC 7807 con detalle legible en español (RNF-09); P2 implementa el `GlobalExceptionHandler` y el mapping general 400/404/409.
- Paginación, cuando aplique: `PagedResponse<T>(contenido, pagina, tamano, totalElementos)`.
- Fechas: ISO-8601; lógica temporal en la zona `America/Montevideo`. IDs: `Long`.
- Estado del pase: `EstadoPase` del código; cambiarlo en service y guardar la entidad. No escribir consultas de actualización de estado.
- Stubs transitorios se marcan `// STUB sprint1`; P2 consume tu stub apenas el contrato esté mergeado. Reemplazá los stubs propios al terminar tu flujo y retirá los stubs de integración en la jornada de integración (ver PLAN §5).
- No tocar `@EnableScheduling` en `MedisyncApplication`; no mover ni renombrar métodos/records/clases.
- Rutas del brief son las de `PLAN.md` §7. La ruta `/api` frente al prefijo `/api/v1` del informe 003 la cierre P2 temprano; resolverlo en el plan de API, no variar endpoints unilateralmente.

---

## Criterios de aceptación

Desde `Backend/medisync`:

```bash
./mvnw -q -DskipTests compile
./mvnw -q -Dtest='*CsvImportServiceTest,*Procesador*CsvTest,CatalogoServicePasePrevioTest,ReservaServiceEmitirOrdenTest,PdfGeneratorTest' test
```

Con backend en `localhost:8080`, la infra del día 0 ya mergeada (datasource de Daniel, Security + handler de Matias) y tokens de roles autorizados. Los cuatro `curl` son **post-integración** con dichos elementos y mappings implementados. El archivo CSV debe usar las columnas exactas congeladas con P2, aún no especificadas por el código actual.

```bash
# PATCH: 200, EspecialidadDTO con requierePase=true
curl -i -X PATCH 'http://localhost:8080/api/especialidades/12/pase-previo' \
  -H "Authorization: Bearer $TOK_ADMIN" -H 'Content-Type: application/json' -d 'true'

# Importación: 200, ReporteImportacionDTO; plantilla con encabezado de contrato congelado
curl -i -X POST 'http://localhost:8080/api/imports/especialidades' \
  -H "Authorization: Bearer $TOK_ADMIN" \
  -F 'archivo=@especialidades.csv;type=text/csv'

# Emisión: 200, OrdenDTO con reserva.estado=EMITIDA; si usaba pase, estado CONSUMIDO
curl -i -X POST 'http://localhost:8080/api/reservas/MS-2026-00125/emision' \
  -H "Authorization: Bearer $TOK_FUNCIONARIO"

# Descarga PDF: 200, Content-Type: application/pdf y bytes iniciados por %PDF
curl -i 'http://localhost:8080/api/reservas/MS-2026-00125/orden.pdf' \
  -H "Authorization: Bearer $TOK_FUNCIONARIO" -o orden-125.pdf
```

Verificación de errores post-integración: CSV inválido → 400 `ProblemDetail`; especialidad inexistente / identificador no encontrado → 404 con `EspecialidadInexistenteException` / `OrdenInexistenteException`; fecha no actual o menos de 15 minutos → 409 con `OrdenFechaInvalidaException` / `PresentacionFueraDePlazoException`. `./mvnw test` completo también debe pasar.

---

## #2 Dependencias

- **Consume:** `EspecialidadRepository`, `UsuarioRepository`, `CatalogoService` y autenticación (`SecurityConfig`/`AuthService`) — P2; `ReservaRepository` y `PaseRepository` — P4; `TurnoRepository` — P3; `ReservaOrden`, `Pase`, `Paciente`, `Medico`, `TurnoSemanal`, records y excepciones — contratos del día 0. `CsvImportService` consume `EsquemaCsv`, `ProcesadorFilaCsv` y procesadores; es dueño P1.
- **Provee a:** P2, el contrato CSV de importación y los cuatro procesadores para su stub masivo (las rutas masivas reales de P2 se integran en sprint 2); controllers/frontend, `ReporteImportacionDTO`, configuración de pase, emisión `OrdenDTO` y endpoint de PDF. P4 recibe su extensión de emisión para completar el flujo 2.2 → 4.3.
- **Comparte:** `CatalogoService`/`CatalogoController` — base P2, extensión P1 del método `configurarPasePrevio` y PATCH; `ReservaService`/`ReservaController` — base P4, extensión P1 del método `emitirOrden` y descarga PDF; `ReservaRepository`/`PaseRepository` — base P4, extensión P1 de búsqueda/guardado para emisión. Toda extensión por PR con solo el método/mapping asignado, revisor dueño base. `TurnoRepository` (P3) y `UsuarioRepository` (P2) solo lectura para P1.

---

## Si te bloqueás

- `buscarPorIdentificadorOrden` devuelve vacío: revisar el formato/origen del identificador que generó P4 y que se almacena en la reserva. La recomendación del plan es que lo genere el **service**, no el repositorio. El modelo actual `ReservaOrden.java` aún no muestra un campo `identificadorOrden`; coordinar con P4 su representación/mapeo antes de escribir una consulta derivada nueva.
- No aparece `buscarPaseEnUso`: el contrato está en `repository/PaseRepository.java`; comprobar checkout/PR de P4 y pedirle integrar el método. No reemplazarlo por un update de estado ni modificar estado en una query.
- No podés resolver turno, paciente o médico desde `ReservaOrden`: sus FKs/relaciones todavía esperan el mapeo de sprint 1 (P4 para ReservaOrden/Pase, P3 para TurnoSemanal, P2 para usuarios); acordar accesos con los dueños antes de implementar el service.
- El estado `EMITIDA` no compila si copiás `firmas.md`: D-001, el enum real `EstadoReserva` tiene `RESERVADA`, `CANCELADA`, `EMITIDA`, `ATENDIDA`; usa el código. Para D-002, el repositorio real se llama `ReservaRepository`, no `ReservaOrdenRepository`.
- P2 prueba la ruta masiva apenas exista tu contrato: entregá temprano `EsquemaCsv` + las columnas acordadas y dejá un `// STUB sprint1` que respete exactamente la firma literal ya documentada en «Ya existen con firma». No cambies la firma para resolver el stub.
- Si la BD (Daniel) o la security (Matias) no están listas cuando leas esto, mirá la sección «Si la base de datos de Daniel aún no está»: podés avanzar sin ellas y los `curl` quedan para la verificación posterior. Si el prefijo API difiere, `PLAN.md` §7 da `/api`; el informe 003 menciona `/api/v1`, decisión temprana de P2.
- Firmas/rutas en comentarios históricos de controllers, secuencias o `firmas.md` difieren del plan: prevalecen código para firmas y `PLAN.md` §7 para endpoints congelados; los controllers actuales no tienen mappings. P1 no reutiliza rutas `/api/altaMasiva/*` de comentarios antiguos.

---


## Si la base de datos de Daniel aún no está (y verificación cuando esté)

**Podés avanzar sin la BD, sin trampas:** la estrategia de testing de la POC corre `mvn test` SIN datasource.

- Implementar el flujo completo de `CsvImportService` + los 4 procesadores con repos mockeados: lógica, rechazos por fila y reporte se prueban al 100% con JUnit/Mockito.
- Implementar `configurarPasePrevio` y `emitirOrden` completos (validaciones, transición de pase, `identificadorOrden` contra el contrato de P4) con repos mockeados.
- Escribir los mappings del controller (rutas, records, HTTP) y los PRs que compilan.
- Probar `PdfGenerator` de forma aislada (genera `byte[]`, no necesita BD).
- Congelar con P2 las columnas exactas de los 4 esquemas CSV.

**Lo único que queda tapado sin BD:** los `curl` post-integración de tus criterios y la verificación del mapeo real (Repository→tabla).

**Checklist de verificación cuando la parte de Daniel esté mergeada:**
1. Confirmar con Daniel: datasource + `V1__init.sql` aplicada (log `Migrating ... version 1 - init`).
2. Arrancar `./mvnw spring-boot:run` con env vars — debe NO fallar por schema.
3. Confirmar que tus PR compilan y `./mvnw test` sigue en verde (sin datasource).
4. Correr tus 4 `curl` de criterios + los errores (404/409) contra el backend levantado.
5. Correr tus peticiones en `postman/Medisync-Sprint1.postman_collection.json` con `npx newman run`.

## Supuestos

- Stubs aceptados: P2 consume un stub `// STUB sprint1` de `CsvImportService` con el contrato ya congelado (tan pronto lo escribas y lo publiques). El stub no vale como implementación final ni altera el endpoint establecido. Los tests simulan repos/servicios, no piden Supabase.
- Se asume que la infra previa está mergeada (datasource de Daniel y security/roles/handler de Matias). Sin ella, no se puede exigir ningún `curl` integrado ni la verificación post-Daniel.
- Se asume que P4 conserva `ReservaRepository`/`PaseRepository` base, implementa reserva y el origen del identificador, y entrega las extensiones por PR. P3 mantiene `TurnoRepository`; P2 mantiene catálogos/usuarios base.
- P1 decide con P2 y congela las cuatro listas de columnas CSV porque el checkout no contiene headers ni esquemas predefinidos. No se debe deducir que el orden/valores de campos de una tabla o DTO ya sean contrato CSV.
- P1 puede decidir los detalles internos de parser, mensajes de rechazo en español, formato visual del PDF y nombre del archivo siempre que respete las firmas/DTOs, RN y entradas de dominio. Si se decide un prefijo distinto de `/api`, se actualiza el contrato del plan con P2 antes de implementar.
- La persistencia/mapeo de columnas del dominio se guía por `Documento de Modelo de Datos.md` §3.2; tablas relevantes: `especialidad`, `reserva_orden`, `pase` y sus FKs. No asumir que el mapeo JPA ya está listo ni apropiarse del trabajo asignado a P2/P3/P4.
