# Brief — Daniel (Base de datos: datasource, Supabase y Flyway)

**Rol:** Quinta persona del backend. Dueño de todo lo relativo a la base de datos del sprint:
configuración del datasource, migraciones Flyway con el esquema completo del modelo, y la
decisión D-004 (antes dejada como deuda en `deudas.md`).
**Plazo:** previa al arranque del sprint (la llamada "jornada de infra"). La app debe arrancar
conectada a Supabase y el esquema mergeado **antes de que el resto empiece a probar endpoints**;
el ritmo exacto lo administrás vos.
**Producto:** MediSync (GRUPO 2 – Sem 2 2026).
**DB:** PostgreSQL hospedada en **Supabase** (la app se despliega en Render). Conviene leer el
`PLAN.md` de esta carpeta para ver de dónde va a venir la presión sobre tu esquema.

---

## Tu misión

Dejar el proyecto **conectado y con esquema**. Nadie del sprint puede ejecutar un solo `curl`
contra datos reales hasta que la app tenga un datasource válido, y escribir mapeos JPA sin
tablas reales termina en entidades que no casan con la base. Concretamente:

1. Configurar el datasource contra Supabase con credenciales por variables de entorno
   (nada versionado en git).
2. **Adoptar Flyway** (cierra la deuda D-004) y construir la migración inicial `V1__init.sql`
   con el esquema completo de `Documento de Modelo de Datos.md` §3.2.
3. Verificar en tu PR: arranque limpio con esquema aplicado y validado por Hibernate.

**De dónde nace esta tarea:** es el transversal 1 del `PLAN.md` §3. Era de P2; con este brief
pasa a ser tuya. P2 conserva su lógica de negocio (altas de catálogo y usuarios), pero ya no
edita `application.properties` ni las dependencias de BD sin coordinar contigo.

---

## ¿Qué es Flyway? (introducción si nunca lo usaste)

Flyway es la herramienta estándar de **migraciones versionadas** en Java. Idea central: el
esquema de la base NO lo define Hibernate "a ciegas", sino una carpeta de archivos SQL
ordenados que la aplicación ejecuta sola la primera vez que arranca.

```
Backend/medisync/src/main/resources/db/migration/
└── V1__init.sql        ← 1ª migración: crea TODO el esquema
```

Cómo funciona, en 6 puntos:

1. **Dependencia:** agregas `org.flywaydb:flyway-core` y también `flyway-database-postgresql`
   — desde Flyway 10, el soporte de cada motor es un módulo aparte. Con Spring Boot la
   ejecución es automática al arrancar, ANTES de que Hibernate toque nada. No hace falta
   plugin de Maven ni comandos manuales.
2. **Nombres:** `V<numero>__<descripcion>.sql` (doble underscore). Ejemplos: `V1__init.sql`,
   `V2__seeds_demo.sql`, `V3__correccion_pase.sql`. Cada versión se ejecuta **una sola vez**.
3. **Historial:** Flyway crea una tabla `flyway_schema_history` donde registra qué migraciones
   aplicó y con qué checksum. Si modificás una migración YA APLICADA, el arranque falla con
   "Migration checksum mismatch". Regla de oro: **nunca editar una migración ya aplicada**
   — el siguiente cambio es una migración nueva (`V2__...`) que altera lo que haga falta.
4. **`ddl-auto`:** con Flyway, Hibernate deja de crear tablas. En `application.properties`:
   `spring.jpa.hibernate.ddl-auto=validate`. Hibernate solo VERIFICA que las entidades
   coinciden con las columnas de Flyway: así se detecta en el arranque si el mapeo JPA y tu
   SQL se desalinean. **Este valor no es opcional:** con `none` no hay control; con `update`
   Hibernate compite con Flyway y terminás con dos creadores de esquema sin saber quién puso qué.
5. **Rollback:** Flyway Community no hace rollback automático. Arreglar una migración
   equivocada = escribir una migración nueva que corrija. Por eso cada migración se prueba
   en una copia del entorno (otro proyecto Supabase, o esquema local) antes de mergear.
6. **Probar sin afectar a nadie:** migrá siempre primero a una BD aparte (proyecto Supabase
   de prueba u otro schema) y recién merguea lo comprobado.

Propiedades que activan esto en `application.properties`:

```properties
spring.flyway.enabled=true
spring.flyway.locations=classpath:db/migration
spring.jpa.hibernate.ddl-auto=validate
```

---

## Archivos a crear / a completar

Rutas relativas a `GRUPO-2-Sem2-2026/Backend/medisync/src/main/resources/`.

```
application.properties          ← YA EXISTE: completar (datasource + flyway + ddl-auto). No reemplazar props existentes.
db/migration/V1__init.sql       ← A CREAR (tuya): esquema completo del modelo de datos.
db/migration/V2__seeds_demo.sql ← A CREAR (opcional, recomendado): filas mínimas de demostración.
```

En `pom.xml`: dependencias `flyway-core` + `flyway-database-postgresql` (sin declarar versión a
mano: la gestiona el parent de Spring Boot). Consejo: un solo PR para el pom, temprano, avisando
a Matias en caso de que ambos toquen `pom.xml` el mismo día.

---

## Especificación técnica

### 1. Conexión a Supabase

Supabase ofrece dos modos de conexión: **directo** (puerto 5432) y **pooler** (6543 en modo
transaction / 5432 en modo session). Para una app con pool propio (Spring Boot + Hikari) se
recomienda el **modo session del pooler, puerto 5432** (o conexión directa si el hosting lo
permite; Render no tiene IP fija: el pooler evita reglas de acceso).

```properties
# application.properties — los valores reales jalan de variables de entorno
spring.datasource.url=${DB_URL:jdbc:postgresql://<host>.pooler.supabase.com:5432/postgres?currentSchema=public&sslmode=require}
spring.datasource.username=${DB_USER}
spring.datasource.password=${DB_PASSWORD}
spring.datasource.hikari.maximum-pool-size=5
```

Reglas de secretos:

- **Nunca** credenciales reales dentro del archivo versionado: usá placeholders `${DB_URL}`,
  `${DB_USER}`, `${DB_PASSWORD}` que resuelven de variables de entorno (IDE local, Render en producción).
- Puede versionarse un `.env.example` que documente los nombres de las 3 variables, pero NO el
  `.env` real (verificá que `.gitignore` lo excluye).
- Ámbito de la decisión del modo de conexión (directo vs pooler): documentalo en tu PR para
  que Render use el mismo.

### 2. `V1__init.sql` — el esquema completo

Fuente única de columnas: `DocumentosYDiagramas/Docs/Documento de Modelo de Datos.md` §3.2.
Eso no significa inventar nada: tu SQL materializa ese documento. Resumen de orientación:

- **Herencia de `usuario`** (los briefs recomiendan **JOINED**):
  `usuario` con los datos comunes (más flag `activo`) y una tabla por subclase —
  `paciente`, `funcionario`, `medico`, `administrador` — cada una con `id` FK compartido al padre.
  Consejo: conversá con P2 (dueño del mapeo de esas entidades) ANTES de cerrar la estrategia;
  el `validate` de Hibernate exige que mapeo y DDL casen exacto.
- **Tablas del dominio:** `especialidad` (unicidad de `nombre`), `medico_especialidad` (N:M),
  `consultorio` (unicidad compuesta `numero` + `piso`), `turno_semanal`, `reserva_orden`
  (considerá el índice/unicidad para `identificadorOrden` cuyo formato lo define P4 en su
  service), `pase`, `consulta`, `notificacion`, `anuncio`, `anuncio_imagen` (esta última y
  `consulta` no tienen CU en sprint 1, pero las incluye el modelo: crearlas en V1 evita migraciones parciales después).
- **Recomendaciones de tipos:**
  - enums de `model/` → `VARCHAR` con el dominio en comentario (Hibernate busca con
    `@Enumerated(STRING)`); si querés, agregá un `CHECK` como defensa final.
  - fechas de negocio → `DATE`; horas → `TIME`; timestamps de sistema → `TIMESTAMPTZ`.
  - `id` → `BIGINT GENERATED ALWAYS AS IDENTITY` (o `BIGSERIAL`), encaja con `Long id` del esqueleto.
- **FK explícitas** con `ON DELETE` decidido por cada relación según el modelo; la baja de
  usuario es lógica (flag), así que la mayoría va restrictiva (no cascade silencioso).

Relación con los otros briefs: ellos escriben la entidad JPA, vos creás el DDL. Cuando
difieran, el árbitro es el Documento de Modelo de Datos y la resolución va en PR — nunca cada
quien lo resuelve por su lado. Cualquier colisión → nota en `deudas.md`.

### 3. `V2__seeds_demo.sql` (recomendado)

Filas mínimas para probar los CU con datos reales:

```sql
INSERT INTO especialidad (nombre, descripcion, requiere_pase) VALUES
  ('Cardiologia', 'Especialidad de demostracion', true);
INSERT INTO consultorio (numero, piso, ubicacion) VALUES (1, 1, 'Ala norte');
-- más: 1 funcionario, 1 medico (usuario + medico), 1 turno_semanal de ese medico en ese consultorio,
-- 1 paciente existente en el padrón (para probar el alta de cuenta del RN-10)
```

Ojo: los seeds deben casar con las columnas de TU V1 (no con las entidades; las entidades se
mapean aparte) y con los nombres de columna del Modelo de Datos.

---

## Tests / verificaciones a entregar

Aquí no corresponden tests de service, pero sí dos verificaciones en tu propio PR:

1. **Arranque limpio:** `./mvnw spring-boot:run` con variables de entorno; en el log esperado:
   - Flyway: `Successfully validated 1 migration` y luego `Migrating schema "public" to version "1 - init"`.
   - Hibernate: validation de esquema en verde al terminar el arranque.
2. **Inspección directa:** SQL Editor de Supabase (o psql):
   `SELECT * FROM flyway_schema_history;` debe listar la V1 con éxito; y `SELECT tablename FROM pg_tables WHERE schemaname='public';`
   debe mostrar las tablas del §3.2 con sus PK/FK.

**No agregues tests con `@SpringBootTest` dentro de la suite:** la POC (§4.9.8) decidió que
`mvn test` corre SIN BD (ni Supabase real ni H2). La verificación del contexto completo con
tu datasource va por `spring-boot:run` + la colección Postman/Newman, no por la suite.

---

## Convenciones

- **Un cambio = una migración nueva.** Nunca editar una migración ya merged.
- **Nada de secretos en git:** env vars; `.env.example` sí, `.env` no.
- **`ddl-auto=validate` siempre** tras adoptar Flyway.
- **Arbitraje de esquema:** el Documento de Modelo de Datos §3.2 manda; el DDL no agrega
  columnas que el modelo no defina. Pendiente → `deudas.md`.
- **Nada de refactors de código Java:** tuyo es el SQL, el datasource y Flyway. Las entidades
  de `model/` las mapean P2/P3/P4 según sus briefs.

---

## Criterios de aceptación

```bash
cd GRUPO-2-Sem2-2026/Backend/medisync
./mvnw clean package -DskipTests
DB_URL=... DB_USER=... DB_PASSWORD=... ./mvnw spring-boot:run
# log esperado: Successfully validated 1 migration → Migrating ... version 1 - init → Validating schema en verde
```

- `flyway_schema_history` registra la `V1__init` aplicada con éxito.
- Las tablas del esquema existen con sus PK/FK y las dos unicidades del modelo
  (`especialidad.nombre`, `consultorio numero+piso`).
- `./mvnw test` sigue en verde y **sin variables de entorno de BD**: al configurar el datasource, el
  viejo `MedisyncApplicationTests.contextLoads` (`@SpringBootTest`) pasaría a exigir BD — eliminá o
  transformá ese test (es el único del repo) para cumplir la decisión de la POC §4.9.8; la
  verificación con BD real queda en la colección Postman/Newman.
- Nadie más editó `application.properties` en el sprint: tú eres su dueño.

---

## Dependencias

- **Eres dueño de:** `application.properties` (datasource), `db/migration/*`, las dependencias
  de Flyway en `pom.xml` (PR único, coordinado con Matias), y la decisión D-004.
- **Consume:** Documento de Modelo de Datos §3.2 (fuente de tablas) y el paquete `model/` (tipos).
- **Provee a:** los 4 briefs del sprint (P1–P4) un datasource UP + esquema validado; a P2 la
  base para su mapeo de entidades (validate cruzado); a Matias una app que arranca (su
  SecurityConfig y handler se prueban sobre tu arranque).
- **NO depende de:** ningún CU del sprint (tu trabajo es previo al arranque).

---

## Si te bloqueás

- **Checksum mismatch:** tocaste una migración ya aplicada. Arreglo local: restaurar el historial
  o descartar la BD de prueba; en la rama main NUNCA se arregla editando el archivo: se escribe
  una `V2` nueva y se avisa al equipo.
- **Conexión rechazada / timeout:** revisar el puerto (5432 directo vs 6543 pooler transaction /
  5432 session), el `sslmode=require` y que el host incluya `<region>.pooler.supabase.com` si
  corresponde. En Render recordá que el pool lo resuelve el backend, no el cliente SQL.
- **"Location not found" / migración no descuberta:** el camino exacto es
  `src/main/resources/db/migration/V1__init.sql` (nombre exacto de la carpeta).
- **Hibernate dice "column X not found" al validar:** desalineamiento entidad ↔ DDL: mira qué
  entidad tiene ese campo (el dueño del mapeo es P2/P3/P4 según `PLAN.md` §6), coordiná en PR,
  escribiendo primero la migración nueva si corresponde.
- **Fila de seeds duplicada:** si la unicidad existe, la corrida falla e indica la fila; los
  seeds pueden usar `ON CONFLICT DO NOTHING` si la unicidad es parte del diseño.

---

## Supuestos

- Se puede utilizar un proyecto Supabase de prueba (Free Tier aparte o schema local) para validar
  migraciones antes de merguear. Si no existe, este es tu primer pedido al equipo.
- El formato exacto de `identificadorOrden` (y su columna) lo decide P4 en sprint; tu V1 puede
  crear la columna (o migración `V2`) cuando se defina — no lo inventes vos.
- Si al momento del merge la app de P2 aún no mapea todas las entidades, puede que el `validate`
  marque tablas sin mapeo: es esperado hasta que su parte del mapeo esté; no ajustes tu DDL
  por adelantado, anótalo como nota en el PR.
