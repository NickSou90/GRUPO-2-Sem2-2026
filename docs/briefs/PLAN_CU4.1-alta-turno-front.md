# CU 4.1 · Frontend F2 — Agente "Alta de Turno" — plan ejecutable (worktree propio)

> **Fecha:** 20/10/2026 · **Proyecto:** MediSync — frontend Flutter (Dart SDK ^3.13.5, targets web y Android) del GRUPO 2, sem. 2 2026.
> **Quién:** este plan es para un agente IA que ejecuta SOLO el CU 4.1 (Alta de turno, actor 📋 Funcionario).
> **Paralelo:** existe el plan gemelo para el **CU 4.2** (Suspender turno + habilitación): `docs/briefs/PLAN_CU4.2-suspender-turno-front.md` en el worktree `worktrees/cu-4.2-suspender-turno-front`. Ambos corren **en paralelo** y están diseñados para no pisarse (ver §4 y §8).
> **Este documento es autocontenido:** incluye el código congelado completo (§5). Si algo no queda claro, consulta las fuentes del §1 y detente a preguntar en tu reporte — nunca inventes.

---

## 1. Fuentes de referencia — léalas antes de escribir código

> El repo git vive en `/home/matute/Projects/proyecto-final/GRUPO-2-Sem2-2026`, con ramas por CU en worktrees bajo `/home/matute/Projects/proyecto-final/worktrees/`. Tu entorno de trabajo es TU worktree; la documentación vive fuera del repo y es idéntica para ambos worktrees.

| Ficha | Ruta (absoluta) | Qué es (fuente de verdad) |
|---|---|---|
| F1 | `/home/matute/Projects/proyecto-final/BRIEF_F2_Frontend_CU4.1_CU4.2.md` | **Brief del CU 4.1 y 4.2**: shapes JSON, tabla de endpoints, errores → UI, tests y criterios de aceptación | Fuente base de TODO este plan (tú ejecutas solo la parte 4.1) |
| F2 | `/home/matute/Projects/proyecto-final/Mock-Ups-mediSync/src/Funcionario/Alta_de_Turno/index.html` + `script.js` | **Mock-up del alta**: estructura, textos literales, cascada especialidad → médico, sección de éxito | Fuente visual y de textos |
| F3 | `/home/matute/Projects/proyecto-final/Mock-Ups-mediSync/src/turnos.js` (+ `comun.js`) | Lógica demo (validación del alta y sus mensajes). `calcularSuspensionTurno` es del CU 4.2 — no la tocas | Referencia de comportamientos y textos |
| F4 | (en TU worktree) `Frontend/medisync/` | Esqueleto Flutter: `lib/data/services/api_client.dart` + `api_error.dart`, `lib/routing/` con su `README.md`, `lib/ui/componentes/`, `lib/ui/estilos/app_theme.dart` | Se reutiliza según §4.1 |
| F5 | (en TU worktree) `Frontend/medisync/lib/routing/README.md` | Reglas de routing: enum `RutaApp`, `GoRoute`, conexión de la barra por rol | Obligatorio seguirlo al agregar tu ruta |
| F6 | `/home/matute/Projects/proyecto-final/GRUPO-2-Sem2-2026/Backend/medisync/src/main/java/com/grupo2_sem2_2026/medisync/dto/` | Records del día 0 (`AltaTurnoRequest`, `TurnoDTO`, `DatosFormularioAltaDTO`, `UsuarioDTO`, `EspecialidadDTO` = `{id, nombre, descripcion, requierePase}`, `ConsultorioDTO` = `{id, numero, piso, ubicacion}`) | Contrato de transporte — no los tocas |

**Orden de lectura:** este documento íntegro · F1 (brief completo) · F2 (mock-up) · F5 (routing) · F4 cuando toques código.

---

## 2. Qué entrega este CU y qué queda fuera

**Entregas (CU 4.1 — actor Funcionario):**

1. Pantalla **«Alta de turno»** según mock-up `Alta_de_Turno`: formulario «Datos del turno» con cascada especialidad → médico, validación preventiva, alta vía `POST /api/turnos`, sección de éxito «Turno registrado» y manejo del `409` por solapamiento (RN-03) sin perder lo escrito.
2. La **interface congelada `TurnoRepo`** y su implementación **HTTP** (`turno_repo_http.dart`) sobre `ApiClient`.
3. Los contratos congelados (`turno.dart`, `preview_suspension.dart`, `turno_repo.dart`, `banner_mensaje.dart`), **escritos byte-idénticos** al plan gemelo (§5) para que el merge paralelo se auto-resuelva.
4. Tests unitarios y de widget de todo lo que tocas (§6).

**NO entregas (otro plan / otro CU):**

- Suspensión en dos pasos, listado «Turnos de atención» y habilitación → **agente del CU 4.2** (aunque comparte tus archivos congelados y tu interface).
- Emisión de orden (CU 4.3), pantallas del médico, reservas/cupos (P4), catálogos (P2 — solo los consumes en el plan B del formulario).
- `paged_response.dart` → lo crea F1; tu `listarTurnos` NO depende de esa clase (§6 M2).

---

## 3. Reglas de trabajo del agente (worktree y rama)

- **Worktree:** `/home/matute/Projects/proyecto-final/worktrees/cu-4.1-alta-turno-front` — rama `cu-4.1-alta-turno-front` (creada desde `Frontend` @ `12dec29`). **Escribís SOLO dentro de este worktree.**
- **Raíz de código Dart:** `Frontend/medisync/` dentro del worktree; todos los paths de este plan son relativos a `lib/` salvo indicación.
- Verificá antes de empezar: `git branch --show-current` → `cu-4.1-alta-turno-front`.
- **Prohibido:** `git push`, `merge`, `rebase`, `switch`/`checkout` de otras ramas, comandos `worktree`, tocar `worktrees/cu-4.2-suspender-turno-front` o `worktrees/frontend`, modificar el backend. Los commits en TU rama se hacen al cierre de cada milestone con `git add <archivos> && git commit` (Conventional Commits, §6).
- **Prohibido:** tocar `pubspec.yaml` (no hay dependencias nuevas: `http` y `go_router` ya están). Pickers nativos de Material (`showTimePicker`); si necesitaras un picker externo, desiste y resuélvelo con Material.
- Calidad obligatoria al cerrar cada milestone: `flutter analyze` sin issues y `flutter test` en verde, ejecutados desde `Frontend/medisync/`.
- Verificaciones manuales con `flutter run -d chrome` (y `flutter run -d <device>` si hay device) cuando el milestone lo pida.

---

## 4. Arquitectura y reparto de archivos (diseño anticolisión)

### 4.1 Componentes EXISTENTES que reutilizás SIN modificar

| Componente | Path (desde `lib/`) | Uso en CU 4.1 |
|---|---|---|
| `ApiClient` | `data/services/api_client.dart` | Único punto de transporte; base `/api` vía `--dart-define=API_BASE_URL`; su `post` admite JSON crudo (para el preview del 4.2) |
| `sealed class ApiError` | `data/services/api_error.dart` | `ErrorDatosInvalidos` (400), `ErrorSesion` (401/403), `ErrorConflicto` (409 RN-03), `ErrorNoEncontrado` (404), `ErrorConexion` (timeout/red) — la UI muestra siempre `mensajeDeBackend`, nunca JSON crudo |
| `TokenProvider` | `data/services/token_provider.dart` | Inyecta el JWT Supabase; el rol funcionario es quien habilita las rutas |
| `Tarjeta` | `ui/componentes/tarjeta.dart` | Contenedor del formulario y de la sección de éxito |
| `CampoFormulario` | `ui/componentes/campo_formulario.dart` | Campos de texto del formulario (capacidad; horas como campo de solo lectura) |
| `BotonPrincipal` | `ui/componentes/boton_principal.dart` | «Dar de alta turno» (con `cargando: true` durante el POST) |
| `BarraNavegacion` + `OpcionNavegacion` | `ui/componentes/barra_navegacion.dart` | Ya envuelve el navbar del rol |
| `NavbarFuncionario` + `SeccionFuncionario` | `ui/funcionario/componentes/navbar_funcionario.dart` | El enum YA incluye `altaTurno` y `suspenderTurno` — no lo modificás; solo conectás `onSeleccionar` en las vistas |
| `AppTheme` | `ui/estilos/app_theme.dart` | Colores y espaciados del proyecto |
| Routing | `routing/ruta_app.dart`, `routing/app_router.dart`, `app.dart` | Agregás TU ruta con las anclas exactas del §4.3 |
| Botones outlined del mock | — | `OutlinedButton`/`TextButton` de Material con textos del mock («Limpiar», «Ver turnos de atención») |

### 4.2 Archivos NUEVOS — propiedad de rama

**Congelados (§5): escribís EXACTAMENTE estos cuatro archivos con el código literal de §5.** El agente del CU 4.2 escribe los mismos bytes en su rama: así el add/add paralelo se auto-resuelve en el merge.

1. `lib/domain/models/turno.dart`
2. `lib/domain/models/preview_suspension.dart`
3. `lib/data/repositories/turno_repo.dart` (interface; la implementación HTTP es tuya)
4. `lib/ui/componentes/banner_mensaje.dart`

**Suyos (solo rama 4.1):**

5. `lib/data/repositories/turno_repo_http.dart` — implementación HTTP de la interface (M2)
6. `lib/ui/componentes/campo_selector.dart` — wrapper de `DropdownButtonFormField` con estilo del proyecto (tu pantalla tiene 4 selects: día, especialidad, médico y consultorio; el CU 4.2 NO crea este archivo: su único select usa `DropdownButtonFormField` inline) (M3)
7. `lib/ui/funcionario/alta_turno/alta_turno_view.dart` — la carpeta existe con `.gitkeep`; borrás el `.gitkeep` al crear la vista
8. `lib/ui/funcionario/alta_turno/alta_turno_view_model.dart`
9. Tests propios: `test/domain/models/turno_test.dart`, `test/data/repositories/turno_repo_http_test.dart`, `test/ui/funcionario/alta_turno/**`, `test/routing/ruta_alta_turno_test.dart`

**Del CU 4.2 (NO los creás ni los tocás):** `lib/data/repositories/turno_repo_mock.dart`, todo `lib/ui/funcionario/suspender_turno/**`, `test/domain/models/preview_suspension_test.dart`, `test/data/repositories/turno_repo_mock_test.dart`, tests de `test/ui/funcionario/suspender_turno/**`.

### 4.3 Archivos COMPARTIDOS que ambos CU editan (anclas anticolisión)

| Archivo | TU cambio (CU 4.1) | El CU 4.2 cambia (NO te importa) |
|---|---|---|
| `lib/routing/ruta_app.dart` | Insertás EXACTAMENTE después de la línea `funcionario('/funcionario'),` la línea `funcionarioAltaTurno('/funcionario/alta-turno'),` | Su valor va al FINAL del enum (después de `administrador`) |
| `lib/routing/app_router.dart` | Import arriba + subtree `routes:` DENTRO del `GoRoute` de `RutaApp.funcionario` | Import + `GoRoute` top-level DESPUÉS del de `administrador` |
| `lib/ui/funcionario/inicio/inicio_funcionario_view.dart` | Conectás `onSeleccionar` con el switch completo: tu caso `altaTurno` navega; el caso `suspenderTurno` queda como `break; // Se habilita con el merge del CU 4.2.` | Espejo: su caso `suspenderTurno` navega y el tuyo queda en `break;` |
| `test/routing/app_router_test.dart` | **NO lo tocas** — tu test de ruta va en `test/routing/ruta_alta_turno_test.dart` | Idem (tiene el suyo) |

Con estas anclas, el único conflicto posible al fusionar es pequeño: el bloque de imports de `app_router.dart` y el switch del inicio — la resolución trivial es «conservar ambos» (§8).

---

## 5. Contratos congelados — ESCRIBIS ESTOS CUATRO ARCHIVOS BYTE A BYTE

> Código validado: `flutter analyze` limpio y tests de `fromJson` contra los JSON del brief en verde. Copialos SIN alterar ni un carácter (incluidos comentarios y `// ignore_for_file`). En tu milestone M1 son TODOS los archivos nuevos. Idénticos en las dos ramas → el merge paralelo se auto-resuelve.

### 5.1 `lib/domain/models/turno.dart`

```dart
// ignore_for_file: constant_identifier_names
//
// Los enums de transporte usan MAYÚSCULAS porque envían nombres EXACTOS del
// backend (DiaSemana, EstadoTurno, TipoSuspension, EstadoReserva) — contrato.
// Modelos de dominio del turno y sus enums de transporte — CONTRATO CONGELADO CU 4.1/4.2.
// Los enums viajan con nombres EXACTOS del backend (sin acentos); las etiquetas
// de presentación (esp-UY, con acentos) se exponen vía `etiqueta`. Mapeo único.
//
// Fuente: `BRIEF_F2_Frontend_CU4.1_CU4.2.md` + records `TurnoDTO`, `AltaTurnoRequest`,
// `DatosFormularioAltaDTO`, `UsuarioDTO`, `EspecialidadDTO`, `ConsultorioDTO` (día 0).

// `DiaSemana` backend: {LUNES, MARTES, MIERCOLES, JUEVES, VIERNES, SABADO, DOMINGO}.
enum DiaSemana {
  LUNES('Lunes'),
  MARTES('Martes'),
  MIERCOLES('Miércoles'),
  JUEVES('Jueves'),
  VIERNES('Viernes'),
  SABADO('Sábado'),
  DOMINGO('Domingo');

  const DiaSemana(this.etiqueta);

  final String etiqueta;

  /// Parsea el nombre EXACTO que viaja en JSON (sin acentos).
  static DiaSemana desdeJson(String valor) {
    for (final dia in values) {
      if (dia.name == valor) {
        return dia;
      }
    }
    throw ArgumentError('DiaSemana no reconocido: $valor');
  }
}

/// `EstadoTurno` backend: {DISPONIBLE, SUSPENDIDO_TEMPORAL, SUSPENDIDO_PERMANENTE}.
enum EstadoTurno {
  DISPONIBLE('Disponible'),
  SUSPENDIDO_TEMPORAL('Suspendido temporalmente'),
  SUSPENDIDO_PERMANENTE('Suspendido permanentemente');

  const EstadoTurno(this.etiqueta);

  final String etiqueta;

  static EstadoTurno desdeJson(String valor) {
    for (final estado in values) {
      if (estado.name == valor) {
        return estado;
      }
    }
    throw ArgumentError('EstadoTurno no reconocido: $valor');
  }
}

/// `TipoSuspension` backend: {TEMPORAL, PERMANENTE}.
enum TipoSuspension {
  TEMPORAL('Temporal'),
  PERMANENTE('Permanente');

  const TipoSuspension(this.etiqueta);

  final String etiqueta;

  static TipoSuspension desdeJson(String valor) {
    for (final tipo in values) {
      if (tipo.name == valor) {
        return tipo;
      }
    }
    throw ArgumentError('TipoSuspension no reconocido: $valor');
  }
}

/// `TurnoDTO` del backend: id, diaSemana, horaInicio, horaFin, medicoId,
/// especialidadId, consultorioId, capacidadMaxima, estado.
class Turno {
  const Turno({
    required this.id,
    required this.diaSemana,
    required this.horaInicio,
    required this.horaFin,
    required this.medicoId,
    required this.especialidadId,
    required this.consultorioId,
    required this.capacidadMaxima,
    required this.estado,
  });

  final int id;
  final DiaSemana diaSemana;

  /// `LocalTime` backend, formato HH:mm:ss.
  final String horaInicio;
  final String horaFin;
  final int medicoId;
  final int? especialidadId;
  final int consultorioId;
  final int capacidadMaxima;
  final EstadoTurno estado;

  /// Presentación «09:00» a partir de «09:00:00» (formato del mock-up).
  String get horaInicioCorta => _horaCorta(horaInicio);

  String get horaFinCorta => _horaCorta(horaFin);

  /// Franja de presentación: «09:00 a 12:00».
  String get franja => '$horaInicioCorta a $horaFinCorta';

  static String _horaCorta(String completa) {
    final partes = completa.split(':');
    return partes.take(2).join(':');
  }

  factory Turno.fromJson(Map<String, Object?> json) {
    return Turno(
      id: (json['id'] as num).toInt(),
      diaSemana: DiaSemana.desdeJson(json['diaSemana']! as String),
      horaInicio: json['horaInicio']! as String,
      horaFin: json['horaFin']! as String,
      medicoId: (json['medicoId'] as num).toInt(),
      especialidadId: json['especialidadId'] == null
          ? null
          : (json['especialidadId'] as num).toInt(),
      consultorioId: (json['consultorioId'] as num).toInt(),
      capacidadMaxima: (json['capacidadMaxima'] as num).toInt(),
      estado: EstadoTurno.desdeJson(json['estado']! as String),
    );
  }

  /// Serialización de alta (`AltaTurnoRequest` del backend).
  Map<String, Object?> toJsonAlta() => {
        'diaSemana': diaSemana.name,
        'horaInicio': horaInicio,
        'horaFin': horaFin,
        'medicoId': medicoId,
        'especialidadId': especialidadId,
        'consultorioId': consultorioId,
        'capacidadMaxima': capacidadMaxima,
      };

  /// Serialización de habilitación (`ModificacionTurnoRequest` del backend).
  Map<String, Object?> toJsonHabilitacion() => {
        'diaSemana': diaSemana.name,
        'horaInicio': horaInicio,
        'horaFin': horaFin,
      };
}

/// Ítem de los catálogos utilizados en la UI (id + texto de presentación).
/// Se llena desde `GET`/`DatosFormularioAltaDTO`; también permite al listado
/// resolver médico y especialidad a partir de sus IDs (el `TurnoDTO` viaja
/// desnormalizado por ID).
class Referencia {
  const Referencia({required this.id, required this.texto, this.especialidadId});

  final int id;
  final String texto;

  /// Solo en referencias de médicos: habilita la cascada especialidad → médicos.
  final int? especialidadId;
}

/// `DatosFormularioAltaDTO` del backend: especialidades, consultorios y médicos
/// en una sola llamada (paso 1–2 de CU 4.1).
class DatosFormularioAlta {
  const DatosFormularioAlta({
    required this.especialidades,
    required this.consultorios,
    required this.medicos,
  });

  final List<Referencia> especialidades;
  final List<Referencia> consultorios;
  final List<Referencia> medicos;

  factory DatosFormularioAlta.fromJson(Map<String, Object?> json) {
    final especialidades = _listaDe(json, 'especialidades', (e) {
      return Referencia(
        id: (e['id'] as num).toInt(),
        texto: e['nombre']! as String,
      );
    });

    // `ConsultorioDTO(id, numero, piso, ubicacion)`: el texto de presentación
    // es la ubicación si viene, si no «Consultorio N» (texto del mock-up).
    final consultorios = _listaDe(json, 'consultorios', (c) {
      final ubicacion = c['ubicacion'] as String?;
      final numero = (c['numero'] as num).toInt();
      final texto =
          ubicacion == null || ubicacion.isEmpty ? 'Consultorio $numero' : ubicacion;
      return Referencia(id: (c['id'] as num).toInt(), texto: texto);
    });

    // `UsuarioDTO(id, ..., nombre, apellido, ..., especialidadId)`.
    final medicos = _listaDe(json, 'medicos', (u) {
      return Referencia(
        id: (u['id'] as num).toInt(),
        texto: '${u['nombre'] as String} ${u['apellido'] as String}',
        especialidadId: u['especialidadId'] == null
            ? null
            : (u['especialidadId'] as num).toInt(),
      );
    });

    return DatosFormularioAlta(
      especialidades: especialidades,
      consultorios: consultorios,
      medicos: medicos,
    );
  }

  static List<Referencia> _listaDe(
    Map<String, Object?> json,
    String clave,
    Referencia Function(Map<String, Object?>) mapear,
  ) {
    return (json[clave] as List<Object?>)
        .whereType<Map<String, Object?>>()
        .map(mapear)
        .toList();
  }
}
```

### 5.2 `lib/domain/models/preview_suspension.dart`

```dart
// ignore_for_file: constant_identifier_names
//
// Los enums de transporte usan MAYÚSCULAS porque envían nombres EXACTOS del
// backend (DiaSemana, EstadoTurno, TipoSuspension, EstadoReserva) — contrato.
// Modelos de la suspensión en dos pasos — CONTRATO CONGELADO CU 4.1/4.2.
// Fuente: `PreviewSuspensionDTO`, `ReservaDeTurnoDTO`, `TipoSuspension`,
// `EstadoReserva` del backend (día 0) y `BRIEF_F2_Frontend_CU4.1_CU4.2.md`.

import 'turno.dart';

/// `EstadoReserva` backend: {RESERVADA, CANCELADA, EMITIDA, ATENDIDA}.
enum EstadoReserva {
  RESERVADA('Reservada'),
  CANCELADA('Cancelada'),
  EMITIDA('Emitida'),
  ATENDIDA('Atendida');

  const EstadoReserva(this.etiqueta);

  final String etiqueta;

  static EstadoReserva desdeJson(String valor) {
    for (final estado in values) {
      if (estado.name == valor) {
        return estado;
      }
    }
    throw ArgumentError('EstadoReserva no reconocido: $valor');
  }
}

/// `ReservaDeTurnoDTO` backend: reservaId, numeroEnTurno, nombrePaciente,
/// cedulaPaciente, estado, pacienteId.
/// ⚠ Divergencia a congelar con P3: el mock-up muestra además la fecha/hora
/// de la reserva; el contrato actual NO la trae — se muestra solo lo que viaja.
class ReservaDeTurno {
  const ReservaDeTurno({
    required this.reservaId,
    required this.numeroEnTurno,
    required this.nombrePaciente,
    required this.cedulaPaciente,
    required this.estado,
    required this.pacienteId,
  });

  final int reservaId;
  final int numeroEnTurno;
  final String nombrePaciente;
  final String cedulaPaciente;
  final EstadoReserva estado;
  final int pacienteId;

  factory ReservaDeTurno.fromJson(Map<String, Object?> json) {
    return ReservaDeTurno(
      reservaId: (json['reservaId'] as num).toInt(),
      numeroEnTurno: (json['numeroEnTurno'] as num).toInt(),
      nombrePaciente: json['nombrePaciente']! as String,
      cedulaPaciente: json['cedulaPaciente']! as String,
      estado: EstadoReserva.desdeJson(json['estado']! as String),
      pacienteId: (json['pacienteId'] as num).toInt(),
    );
  }
}

/// `PreviewSuspensionDTO` backend: turno, tipo, fechaEntradaEnVigor,
/// reservasAfectadas.
class PreviewSuspension {
  const PreviewSuspension({
    required this.turno,
    required this.tipo,
    required this.fechaEntradaEnVigor,
    required this.reservasAfectadas,
  });

  final Turno turno;
  final TipoSuspension tipo;

  /// `LocalDate` backend, formato yyyy-MM-dd (America/Montevideo).
  /// Sin reservas activas futuras: es HOY (aplicación inmediata, paso 4.1A).
  final String fechaEntradaEnVigor;
  final List<ReservaDeTurno> reservasAfectadas;

  factory PreviewSuspension.fromJson(Map<String, Object?> json) {
    return PreviewSuspension(
      turno: Turno.fromJson(json['turno']! as Map<String, Object?>),
      tipo: TipoSuspension.desdeJson(json['tipo']! as String),
      fechaEntradaEnVigor: json['fechaEntradaEnVigor']! as String,
      reservasAfectadas: (json['reservasAfectadas'] as List<Object?>)
              .whereType<Map<String, Object?>>()
              .map(ReservaDeTurno.fromJson)
              .toList(),
    );
  }
}
```

### 5.3 `lib/data/repositories/turno_repo.dart`

```dart
// ignore_for_file: constant_identifier_names
//
// Los enums de transporte usan MAYÚSCULAS porque envían nombres EXACTOS del
// backend (DiaSemana, EstadoTurno, TipoSuspension, EstadoReserva) — contrato.
// Contrato de fuente de datos de turnos — interface CONGELADA CU 4.1/4.2.
//
// `lib/data/repositories/` — patrón mock-ups: las vistas NO hacen HTTP;
// ViewModel → TurnoRepo → ApiClient. CU 4.1 aporta la implementación HTTP
// (`turno_repo_http.dart`); CU 4.2 la demo (`turno_repo_mock.dart`, patrón
// `turnos.js` + RN-11). Ambas implementan ESTA interface sin modificarla.
//
// Errores: los métodos propagan `ApiError` (sealed, ya tipado) — la UI hace
// `on ApiError catch` y muestra `mensajeDeBackend` (RNF-09, español).

import '../../domain/models/preview_suspension.dart';
import '../../domain/models/turno.dart';

abstract interface class TurnoRepo {
  /// `GET /api/turnos` — listado de soporte del CU 4.1/4.2 (lectura).
  /// Filtros contractuales + paginación `?page=&size=&sort=` (D-006 cerrada).
  Future<List<Turno>> listarTurnos({
    int? consultorioId,
    int? especialidadId,
    EstadoTurno? estado,
    int? page,
    int? size,
  });

  /// `obtenerDatosFormularioAlta()` — paso 1–2 de CU 4.1 (una sola llamada).
  /// ⚠ Ruta REST a congelar con P3; mientras tanto la impl HTTP usa el plan B
  /// (catálogos de P2) y la impl mock devuelve datos demo (patrón `turnos.js`).
  Future<DatosFormularioAlta> obtenerDatosFormularioAlta();

  /// `POST /api/turnos` — alta de turno, `201` → `TurnoDTO` (DISPONIBLE).
  Future<Turno> crearTurno({
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
    required int medicoId,
    required int especialidadId,
    required int consultorioId,
    required int capacidadMaxima,
  });

  /// `POST /api/turnos/{id}/suspension/previsualizar` — paso 4–5 de CU 4.2.
  /// ATENCIÓN: body JSON ESCALAR (`"TEMPORAL"` / `"PERMANENTE"`, no un objeto).
  Future<PreviewSuspension> previsualizarSuspension({
    required int turnoId,
    required TipoSuspension tipo,
  });

  /// `POST /api/turnos/{id}/suspension/confirmar` — paso 6–7 de CU 4.2.
  /// SIEMPRE envía la `fechaEntradaEnVigor` que mostró el preview
  /// (`SuspenderTurnoRequest`); jamás una fecha recalculada por el cliente.
  Future<Turno> confirmarSuspension({
    required int turnoId,
    required TipoSuspension tipo,
    required String fechaEnVigorConfirmada,
  });

  /// `POST /api/turnos/{id}/habilitacion` — re-habilita con día/franja
  /// (`ModificacionTurnoRequest`). `409` si el cambio de franja entra en
  /// conflicto (RN-03): se propaga `ErrorConflicto`.
  Future<Turno> habilitarTurno({
    required int turnoId,
    required DiaSemana diaSemana,
    required String horaInicio,
    required String horaFin,
  });
}
```

### 5.4 `lib/ui/componentes/banner_mensaje.dart`

```dart
import 'package:flutter/material.dart';

import '../estilos/app_theme.dart';

/// Tipos de banner (equivalente a los `alert-*` del mock-up).
enum TipoBanner { error, exito, informacion }

/// Banner de aviso reutilizable — CONTRATO CONGELADO CU 4.1/4.2.
/// Se usa para mostrar mensajes de éxito, error (`mensajeDeBackend` del
/// `ApiError`) o información, sin exponer JSON crudo ni stack traces (RNF-09).
class BannerMensaje extends StatelessWidget {
  const BannerMensaje({super.key, required this.tipo, required this.texto});

  final TipoBanner tipo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final Color fondo;
    final Color frente;
    final IconData icono;
    switch (tipo) {
      case TipoBanner.error:
        fondo = esquema.errorContainer;
        frente = esquema.onErrorContainer;
        icono = Icons.error_outline;
      case TipoBanner.exito:
        fondo = const Color(0xFFEDF8F0);
        frente = AppTheme.exito;
        icono = Icons.check_circle_outline;
      case TipoBanner.informacion:
        fondo = AppTheme.primarioSuave;
        frente = AppTheme.informacion;
        icono = Icons.info_outline;
    }

    return Material(
      color: fondo,
      borderRadius: BorderRadius.circular(AppTheme.radioCampo),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.espacioMd),
        child: Row(
          children: [
            Icon(icono, color: frente),
            const SizedBox(width: AppTheme.espacioSm),
            Expanded(
              child: Text(texto, style: TextStyle(color: frente)),
            ),
          ],
        ),
      ),
    );
  }
}
```

---

## 6. TU TRABAJO — milestones

> Cada milestone termina con reporte breve (archivos tocados, resultado de `flutter analyze`/`flutter test`, dudas) y commit Conventional. No arrancás el siguiente milestone sin commit del anterior. Los checkpoints, merges y PRs los coordina el humano (§8).

### M0 · Lectura y verificación del entorno (sin código)

1. Leé este plan íntegro y el brief F1; recorré el mock-up F2 y su `script.js`.
2. En `Frontend/medisync/`: `flutter pub get`, `flutter analyze` (limpio) y `flutter test` (verde: tests del esqueleto de `ApiClient`, routing y componentes). Si algo falla sin que toques nada, detente y reporta.
3. Verificá `git branch --show-current`. NO hay commit (no cambiaste nada).

### M1 · Contratos congelados (4 archivos nuevos)

1. Crea los 4 archivos de §5 con el código EXACTO.
2. `flutter analyze` limpio (los `ignore_for_file` ya vienen en el código — no los quites).
3. **Commit:** `feat(turnos): contratos congelados de dominio y repo para CU 4.1/4.2`
4. **CHECKPOINT:** reporta el hash del commit y confirma que los 4 archivos coinciden con §5 carácter a carácter (diff).

### M2 · Repo HTTP + tests de dominio

1. `lib/data/repositories/turno_repo_http.dart` — `class TurnoRepoHttp implements TurnoRepo` con constructor `TurnoRepoHttp(this._api)` inyectando `ApiClient`:
   - `listarTurnos`: `GET /api/turnos` con query params SOLO de los filtros presentes (`consultorioId`, `especialidadId`, `estado` con el nombre exacto del enum) y `page`/`size` si no son nulos; `sort` se deja al congelamiento. El `ApiClient.get` devuelve `Map<String, Object?>`: decodifica la lista de la clave `contenido` (D-006: `PagedResponse` con claves en español) mapeando cada item con `Turno.fromJson`; si la clave no está o la lista queda vacía, devuelve lista vacía (con TODO del shape en el comentario del método). NO importes `domain/models/paged_response.dart`.
   - `obtenerDatosFormularioAlta`: **plan B** mientras P3 no congele la ruta — arma `DatosFormularioAlta` con tres llamadas: `GET /api/especialidades`, `GET /api/consultorios` y `GET /api/usuarios` (en memoria quedate con los de perfil médico: la clave `perfil` con valor `MEDICO`, y mapea a `Referencia(id, nombre + apellido, especialidadId: ...)`). Comentario TODO de la ruta a congelar. Los errores HTTP los lanza el `ApiClient` — no los traduzcas.
   - `crearTurno`: `POST /api/turnos` con body JSON con las claves del record `AltaTurnoRequest` (`diaSemana` con `name` exacto, `horaInicio`/`horaFin` como `HH:mm:ss`, `medicoId`, `especialidadId`, `consultorioId`, `capacidadMaxima`) y propiedades `int` directas; la respuesta `201` es el objeto directo del `TurnoDTO` (sin envolver) → `Turno.fromJson(respuesta)`.
   - `previsualizarSuspension`: `POST /api/turnos/{id}/suspension/previsualizar` con body JSON **ESCALAR** (`cuerpo: tipo.name` — string crudo `"TEMPORAL"`/`"PERMANENTE"`, sin objeto; el `post` de `ApiClient` lo soporta). Respuesta → `PreviewSuspension.fromJson`.
   - `confirmarSuspension`: `POST /api/turnos/{id}/suspension/confirmar` con body `{"turnoId": ..., "tipo": "<name>", "fechaEnVigorConfirmada": "yyyy-MM-dd"}` → `Turno.fromJson`.
   - `habilitarTurno`: `POST /api/turnos/{id}/habilitacion` con body `{"diaSemana": "<name>", "horaInicio": "HH:mm:ss", "horaFin": "HH:mm:ss"}` → `Turno.fromJson`.
   - En TODOS los métodos: errores `ApiError` propagan tal cual (nunca atrapes y traduzcas); las rutas se construyen SIEMPRE con el prefijo `/api` que ya resuelve `ApiClient` (no hardcodees `API_BASE_URL`).
2. Tests `test/domain/models/turno_test.dart`:
   - Enums de transporte: `desdeJson` acepta `LUNES`/`MIERCOLES`/`SABADO`/`SUSPENDIDO_TEMPORAL`/`TEMPORAL`/`PERMANENTE` exactos; valor desconocido → `ArgumentError`; etiquetas con acentos «Miércoles», «Sábado».
   - `Turno.fromJson` con el JSON literal del brief → campos y `franja == '09:00 a 12:00'`.
   - `Turno.fromJson` con `especialidadId` ausente.
   - `Turno.toJsonAlta`/`toJsonHabilitacion` producen las claves exactas del record backend.
   - `DatosFormularioAlta.fromJson` con shapes reales (`EspecialidadDTO` nombre; `ConsultorioDTO` → texto `ubicacion` si viene, si no `Consultorio N`; `UsuarioDTO` → `nombre + apellido` y `especialidadId`).
   - `PreviewSuspension.fromJson` con el JSON literal del brief (turno, `tipo: TEMPORAL`, fecha, una reserva con `EstadoReserva.RESERVADA`).
3. Tests `test/data/repositories/turno_repo_http_test.dart` (estilo de los stubs de `test/data/services/api_client_test.dart`):
   - `listarTurnos` arma query correcta con y sin filtros (`/api/turnos?especialidadId=4&estado=DISPONIBLE&page=0&size=10`).
   - `crearTurno` envía el body exacto al path `/api/turnos` y en 201 mapea a `Turno`.
   - `previsualizarSuspension` manda el body crudo `"TEMPORAL"` e impacta en `/api/turnos/51/suspension/previsualizar`.
   - 400/409/404 del stub → `ErrorDatosInvalidos`/`ErrorConflicto`/`ErrorNoEncontrado` propagados con `mensajeDeBackend` intacto.
4. `flutter analyze` sin issues + `flutter test` en verde.
5. **Commit:** `feat(turnos): repo HTTP de turnos con alta y contratos de suspension` (o acentos correctos si tu convención lo permite)

### M3 · Pantalla «Alta de turno» + ruta + navbar

1. **`lib/ui/componentes/campo_selector.dart`** (componente nuevo tuyo):
   - Wrapper de `DropdownButtonFormField<T>` con `InputDecoration` consistente con `CampoFormulario` (`labelText`, `helperText`, radios del tema).
   - API mínima: `etiqueta`, `items` (pares valor/texto), `valor` (null = placeholder), `onChanged` (nullable → deshabilitado), `ayuda`. No sobre-ingeniería: si un select requiere un caso especial, ajusta en la vista sin romper la API.
2. **`lib/ui/funcionario/alta_turno/alta_turno_view_model.dart`** — `ChangeNotifier` puro, cero HTTP en la vista:
   - Estado: `enum EstadoAlta { cargandoFormulario, listo, enviando }` + `Turno? exito` + `(TipoBanner, String)? banner`; `notifyListeners()` en cada mutación.
   - Dependencia: `TurnoRepo` inyectada por constructor (la vista instancia `TurnoRepoHttp(<ApiClient>)`; el esqueleto no monta aún un cliente global — fijate cómo se construye el `ApiClient` con su `TokenProvider` en `test/data/services/api_client_test.dart` y replicá esa construcción en la vista; en los tests inyectás el repo por constructor).
   - `cargarFormulario()` → `repo.obtenerDatosFormularioAlta()`; en `ApiError` → banner con `mensajeDeBackend` y quedás en estado `listo` sin datos (la vista ofrece botón «Reintentar»).
   - `seleccionarEspecialidad(int? id)` → recalcula la lista de médicos filtrando `Referencia.especialidadId == id` y borra la selección de médico (cascada del mock-up).
   - `enviar(...)` con los 7 datos del formulario:
     - Validación preventiva (brief + mock F3): todo obligatorio, `horaInicio < horaFin` (dos horas iguales son inválidas), capacidad `1..100` (límites del mock `turnos.js`). En fallo → banner `(error, 'Completa los campos, indica un horario de fin posterior al inicio y entre 1 y 100 números.')` y NO llama a la API. Los validators por campo (mensajes cortos: «Selecciona el día», etc.) van en la vista.
     - `repo.crearTurno(...)` → `201` → `exito = Turno`, banner `(exito, 'Turno dado de alta. Ya está disponible para reservar órdenes.')`, estado limpio del formulario.
     - `on ApiError catch (error)`: `ErrorConflicto` → banner con `error.mensajeDeBackend` **sin limpiar el formulario**; `ErrorDatosInvalidos` → banner con el mensaje (la vista marca los campos); `ErrorSesion`/`ErrorNoEncontrado`/`ErrorConexion` → banner con su `mensajeDeBackend`; reintentar siempre manual (sin loops).
   - Horas: el VM recibe `TimeOfDay` del picker y convierte a `HH:mm:ss` con padding (`09:00` → `09:00:00`); sin UTC.
   - Textos visibles (labels/banners) centralizados como constantes en la vista — nunca strings mágicos repetidos.
3. **`lib/ui/funcionario/alta_turno/alta_turno_view.dart`** — según mock-up F2:
   - `Scaffold` + `appBar: NavbarFuncionario(seccionActual: SeccionFuncionario.altaTurno, onSeleccionar: ...)` (switch completo: `inicio` → `RutaApp.funcionario`, `altaTurno` → `RutaApp.funcionarioAltaTurno`, `suspenderTurno` → `break; // Se habilita con el merge del CU 4.2.`, `emitirOrden` → `break; // Fuera del brief F2.`).
   - Body: `SafeArea` + `SingleChildScrollView` + `ConstrainedBox(maxWidth: AppTheme.anchoContenido)` + padding `AppTheme.espacioLg` (patrón de `inicio_funcionario_view.dart`).
   - Encabezado: eyebrow «Funcionario · Atención semanal» (estilo `bodySmall` + `AppTheme.textoSecundario`), H1 «Alta de turno», subtítulo «Registra un horario de atención que se repetirá cada semana.»
   - `BannerMensaje` arriba de la tarjeta cuando `banner != null` (uno a la vez; el VM lo limpia en cada acción).
   - `Tarjeta` con H2 «Datos del turno» y `Form`:
     - **Día de la semana** — `CampoSelector` con `DiaSemana.values` por `etiqueta`; placeholder «Seleccionar día».
     - **Especialidad** — `CampoSelector` con las referencias cargadas; placeholder «Seleccionar especialidad».
     - **Hora de inicio / Hora de fin** — `CampoFormulario` readOnly + `onTap` → `showTimePicker`; se muestra `HH:mm`.
     - **Médico** — `CampoSelector` usado DESHABILITADO hasta elegir especialidad (placeholder «Selecciona una especialidad primero»); si la especialidad no tiene médicos, ayuda «No hay médicos registrados para esta especialidad.»
     - **Consultorio** — `CampoSelector` con las referencias; placeholder «Seleccionar consultorio».
     - **Cantidad máxima de números** — `CampoFormulario` teclado numérico, validator `1..100`, placeholder «Ej.: 12», ayuda «Cantidad de pacientes que podrán reservar por jornada.»
   - Acciones (fila a la derecha como el mock): `OutlinedButton` «Limpiar» (reinicia el formulario, oculta banner y sección de éxito, re-deshabilita el médico) + `BotonPrincipal` «Dar de alta turno» con `icono: Icons.add_circle_outline` y `cargando` según el estado del VM.
   - Sección de éxito (oculta hasta `exito != null`): `Tarjeta` con H2 «Turno registrado» y resumen en pares: **Día** (etiqueta), **Horario** (`turno.franja`), **Médico**, **Especialidad** (resueltos por ID contra `DatosFormularioAlta`), **Consultorio**, **Números disponibles** (capacidad). Debajo, `OutlinedButton` «Ver turnos de atención» con `onPressed: null` y comentario `// Se habilita con el merge del CU 4.2 (ruta suspender).`
4. **Ruta y navegación** (anclas de §4.3):
   - `ruta_app.dart`: después de `funcionario('/funcionario'),` insertás `funcionarioAltaTurno('/funcionario/alta-turno'),`
   - `app_router.dart`: import arriba; dentro del `GoRoute` de funcionario:
     ```dart
     routes: [
       GoRoute(
         path: 'alta-turno',
         name: RutaApp.funcionarioAltaTurno.name,
         builder: (context, state) => const AltaTurnoView(),
       ),
     ],
     ```
   - `inicio_funcionario_view.dart`: reemplazás `appBar: const NavbarFuncionario()` por la versión conectada (switch de §4.3, tu caso completo, `suspenderTurno` en `break;` con el comentario).
5. **Tests de widget** en `test/ui/funcionario/alta_turno/` (un `alta_turno_view_test.dart` alcanza; podés separar el VM si conviene):
   - submit con formulario vacío → banner error con el texto del mock y 0 llamadas al repo (repo fake con contador).
   - `horaInicio >= horaFin` → banner y sin llamada; capacidad `0` o `101` → idem.
   - Cascada: médico deshabilitado sin especialidad; al elegir especialidad lista filtrada por `especialidadId`; especialidad sin médicos → ayuda del mock visible.
   - Éxito 201 (repo fake): aparece «Turno registrado» con los 6 pares del resumen, formulario limpio y banner de éxito.
   - `409` (repo fake lanza `ErrorConflicto('...')`): banner con ese texto EXACTO y el formulario conserva lo escrito.
   - Navegación: ruta `/funcionario/alta-turno` responde (tu archivo nuevo `test/routing/ruta_alta_turno_test.dart`, estilo del existente en `test/routing/`); el navbar de la vista marca `altaTurno` activa.
6. `flutter analyze` sin issues, `flutter test` verde, `flutter run -d chrome` navegando desde el inicio de funcionario.
7. **Commit:** `feat(cu4.1): pantalla de alta de turno con cascada y manejo de 409`

### M4 · Cierre del CU

1. Recorré los **Criterios de aceptación** del brief (F1, última sección) uno por uno y confirmá cada uno en tu reporte (los que dependen de la API real pueden quedar «verificado contra mock/fake» si el backend aún no corre).
2. `flutter analyze` + `flutter test` en verde (doble check final).
3. **Reporte final:** archivos creados/modificados, lista de commits, resultados, divergencias al congelar (§7), dudas.
4. NO hagas merges ni PR — los coordina el humano (§8).

---

## 7. Divergencias que congelás con P3/F1/P2 (lista, no resuelvas unilateralmente)

1. **Ruta REST de `obtenerDatosFormularioAlta`** sin definir → usaste el plan B (tres llamadas de P2); P3 la definirá y se ajusta el repo en un PR chico.
2. **`GET /api/turnos`**: P3 advierte que el servicio actual solo lista por consultorio; las discrepancias de filtros/shape y el `sort` se congelan con P3 — tu repo es tolerante (M2) y la UI no se adapta a un filtro parcial.
3. **`TurnoDTO` desnormalizado** (viaja por ID sin nombre de médico/especialidad): el listado del 4.2 resuelve textos con tu `DatosFormularioAlta`; si P3 denormaliza el DTO, avisan y se ajusta en PR chico.
4. **`PagedResponse` (F1):** cuando se fusione lo de F1, `listarTurnos` puede migrar al genérico en otro PR chico.
5. **Textos del `409`:** el mock-up NO tiene banner de solapamiento («No se comprueban solapamientos en este mockup.») — el texto que muestras proviene de `mensajeDeBackend` (RNF-09). Anotalo para P3.

---

## 8. Convergencia con el CU 4.2 (no lo ejecutás — lo coordinan los humanos)

- **Orden de fusión: 4.1 PRIMERO → `Frontend`** (los contratos y la base del repo son tuyos). Luego el agente del CU 4.2 rebasea su rama sobre `Frontend` actualizado y resuelve los conflictos residuales (imports de `app_router.dart`, switch de `inicio_funcionario_view.dart`, enum de `ruta_app.dart`) según la guía de su §6·M5.
- Tu `break;` de `suspenderTurno` (switch del inicio) y tu botón deshabilitado «Ver turnos de atención» quedan habilitados por el CU 4.2 en su M5 al rebase (una línea cada uno).
- Los 4 archivos congelados byte-idénticos → el add/add paralelo se auto-resuelve y no genera conflicto.
- Si terminás ANTES que el CU 4.2, no bloquees: reportá el estado del CU y quedás listo para PR.
