# CU 4.2 · Frontend F2 — Agente "Suspender Turno" — plan ejecutable (worktree propio)

> **Fecha:** 20/10/2026 · **Proyecto:** MediSync — frontend Flutter (Dart SDK ^3.13.5, targets web y Android) del GRUPO 2, sem. 2 2026.
> **Quién:** este plan es para un agente IA que ejecuta SOLO el CU 4.2 (Suspender turno temporal/permanente con habilitación, actor 📋 Funcionario).
> **Paralelo:** existe el plan gemelo para el **CU 4.1** (Alta de turno): `docs/briefs/PLAN_CU4.1-alta-turno-front.md` en el worktree `worktrees/cu-4.1-alta-turno-front`. Ambos corren **en paralelo** y están diseñados para no pisarse (ver §4 y §8).
> **Este documento es autocontenido:** incluye el código congelado completo (§5). Si algo no queda claro, consulta las fuentes del §1 y detente a preguntar en tu reporte — nunca inventes.

---

## 1. Fuentes de referencia — léalas antes de escribir código

> El repo git vive en `/home/matute/Projects/proyecto-final/GRUPO-2-Sem2-2026`, con ramas por CU en worktrees bajo `/home/matute/Projects/proyecto-final/worktrees/`. Tu entorno de trabajo es TU worktree; la documentación vive fuera del repo y es idéntica para ambos worktrees.

| Ficha | Ruta (absoluta) | Qué es (fuente de verdad) |
|---|---|---|
| F1 | `/home/matute/Projects/proyecto-final/BRIEF_F2_Frontend_CU4.1_CU4.2.md` | **Brief del CU 4.1 y 4.2**: shapes JSON (preview con body escalar, confirmación con fecha del preview), tabla de endpoints, errores → UI, tests y criterios de aceptación | Fuente base de TODO este plan (tú ejecutas solo la parte 4.2) |
| F2 | `/home/matute/Projects/proyecto-final/Mock-Ups-mediSync/src/Funcionario/Suspender_Turno/index.html` + `script.js` | **Mock-up del listado + diálogo de suspensión**: búsqueda, tarjetas con badge, diálogo en dos pasos («Revisar suspensión» → «Confirmar suspensión»), textos literales | Fuente visual y de textos |
| F3 | `/home/matute/Projects/proyecto-final/Mock-Ups-mediSync/src/turnos.js` | **Lógica demo completa**: seed de 8 turnos y 2 reservas, `calcularSuspensionTurno` (RN-11 simulada), `suspenderTurno` (control optimista), estados derivados | Fuente del mock y del algoritmo RN-11 a replicar (§6 M2) |
| F4 | (en TU worktree) `Frontend/medisync/` | Esqueleto Flutter: `lib/data/services/api_client.dart` + `api_error.dart`, `lib/routing/` con su `README.md`, `lib/ui/componentes/`, `lib/ui/estilos/app_theme.dart` | Se reutiliza según §4.1 |
| F5 | (en TU worktree) `Frontend/medisync/lib/routing/README.md` | Reglas de routing: enum `RutaApp`, `GoRoute`, conexión de la barra por rol | Obligatorio seguirlo al agregar tu ruta |
| F6 | `/home/matute/Projects/proyecto-final/GRUPO-2-Sem2-2026/Backend/medisync/src/main/java/com/grupo2_sem2_2026/medisync/` | Records/enum del día 0 (`PreviewSuspensionDTO`, `ReservaDeTurnoDTO`, `EstadoReserva`) y modelo de datos | Contrato de transporte — no los tocas |

**Orden de lectura:** este documento íntegro · F3 (`turnos.js` — es la fuente de tu mock y de RN-11) · F2 (mock-up) · F1 (brief completo) · F5 (routing).

---

## 2. Qué entrega este CU y qué queda fuera

**Entregas (CU 4.2 — actor Funcionario):**

1. **Listado de soporte «Turnos de atención»** según mock-up `Suspender_Turno`: búsqueda por médico o especialidad, tarjetas por turno con badge por estado, y accesos a suspender (turnos `DISPONIBLE`) y habilitar (turnos `SUSPENDIDO_*`).
2. **Suspensión en dos pasos**: diálogo con elección de tipo → `POST /api/turnos/{id}/suspension/previsualizar` (body ESCALAR) que muestra **fecha de entrada en vigor** y **reservas afectadas** → confirmación con `POST .../suspension/confirmar` enviando EXACTAMENTE la fecha mostrada en el preview. Cancelación (6.1A) sin llamar a la API. Aviso de aplicación inmediata cuando no hay reservas (4.1A).
3. **Habilitación**: acción sobre turnos suspendidos, día/franja editables precargadas → `POST /api/turnos/{id}/habilitacion`; `409` (RN-03) manejado sin perder datos.
4. La implementación **mock** de la interface congelada (`turno_repo_mock.dart`) con los datos demo de `turnos.js` y la **RN-11 simulada** (`calcularSuspensionTurno`): día siguiente a la última reserva futura, u hoy si no hay.
5. Los contratos congelados (`turno.dart`, `preview_suspension.dart`, `turno_repo.dart`, `banner_mensaje.dart`), **escritos byte-idénticos** al plan gemelo (§5) para que el merge paralelo se auto-resuelva.
6. Tests unitarios y de widget de todo lo que tocas (§6).

**NO entregas (otro plan / otro CU):**

- Pantalla del alta de turno y el repo HTTP → **agente del CU 4.1** (compartís archivos congelados e interface).
- Reservas y cupos (P4 backend), pantallas del médico (`/api/turnos/mios`, pacientes del turno), emisión de orden (CU 4.3).
- `paged_response.dart` → lo crea F1; tu mock NO depende de ella (devuelve listas directas) y el ruteo del backend real puede alimentar el listado más adelante en un PR chico.

---

## 3. Reglas de trabajo del agente (worktree y rama)

- **Worktree:** `/home/matute/Projects/proyecto-final/worktrees/cu-4.2-suspender-turno-front` — rama `cu-4.2-suspender-turno-front` (creada desde `Frontend` @ `12dec29`). **Escribís SOLO dentro de este worktree.**
- **Raíz de código Dart:** `Frontend/medisync/` dentro del worktree; todos los paths de este plan son relativos a `lib/` salvo indicación.
- Verificá antes de empezar: `git branch --show-current` → `cu-4.2-suspender-turno-front`.
- **Prohibido:** `git push`, comandos `merge`, `rebase` (excepto el paso explícito del M5 contra `Frontend` recién fusionado, que hace el HUMANO — vos solo esperás la señal), `switch`/`checkout` de otras ramas, comandos `worktree`, tocar `worktrees/cu-4.1-alta-turno-front` o `worktrees/frontend`, modificar el backend. Los commits en TU rama se hacen al cierre de cada milestone con `git add <archivos> && git commit` (Conventional Commits, §6).
- **Prohibido:** tocar `pubspec.yaml` (no hay dependencias nuevas). Pickers nativos de Material; si hiciera falta un picker externo, coordinado con F1/4.1 — mejor desistí de él.
- Calidad obligatoria al cerrar cada milestone: `flutter analyze` sin issues y `flutter test` en verde, desde `Frontend/medisync/`.
- Verificaciones manuales con `flutter run -d chrome` (y `flutter run -d <device>` si hay) según el milestone.

---

## 4. Arquitectura y reparto de archivos (diseño anticolisiones)

### 4.1 Componentes EXISTENTES que reutilizás SIN modificar

| Componente | Path (desde `lib/`) | Uso en CU 4.2 |
|---|---|---|
| `ApiClient` | `data/services/api_client.dart` | `GET /api/turnos`, y su `post` admite JSON crudo — clave para el body ESCALAR del preview |
| `sealed class ApiError` | `data/services/api_error.dart` | `ErrorDatosInvalidos` (400, ej. fecha inconsistente), `ErrorSesion` (401/403), `ErrorNoEncontrado` (404 → aviso y volver al listado refrescado), `ErrorConflicto` (409 RN-03 en habilitación), `ErrorConexion` — siempre `mensajeDeBackend`, nunca JSON crudo |
| `TokenProvider` | `data/services/token_provider.dart` | JWT Supabase inyectado por el `ApiClient` |
| `Tarjeta` | `ui/componentes/tarjeta.dart` | Contenedor de búsqueda y de las tarjetas de turno del listado |
| `CampoFormulario` | `ui/componentes/campo_formulario.dart` | Campo de búsqueda («Buscar médico o especialidad») |
| `BotonPrincipal` | `ui/componentes/boton_principal.dart` | «Revisar suspensión», «Confirmar suspensión» (con `cargando`), «Confirmar» de habilitación |
| `BarraNavegacion` + `OpcionNavegacion` | `ui/componentes/barra_navegacion.dart` | Ya envuelve el navbar del rol |
| `NavbarFuncionario` + `SeccionFuncionario` | `ui/funcionario/componentes/navbar_funcionario.dart` | El enum YA incluye `suspenderTurno` — no lo modificás; conectás `onSeleccionar` en la vista |
| `AppTheme` | `ui/estilos/app_theme.dart` | Colores/espaciados del proyecto |
| Routing | `routing/ruta_app.dart`, `routing/app_router.dart`, `app.dart` | Agregás TU ruta con las anclas exactas del §4.3 |

### 4.2 Archivos NUEVOS — propiedad de rama

**Congelados (§5): escribís EXACTAMENTE estos cuatro archivos con el código literal de §5.** El agente del CU 4.1 escribe los mismos bytes en su rama: así el add/add paralelo se auto-resuelve en el merge.

1. `lib/domain/models/turno.dart` (tu listado desnormaliza nombres con `DatosFormularioAlta` que viene aquí)
2. `lib/domain/models/preview_suspension.dart`
3. `lib/data/repositories/turno_repo.dart` (interface; la implementación mock es tuya)
4. `lib/ui/componentes/banner_mensaje.dart`

**Suyos (solo rama 4.2):**

5. `lib/data/repositories/turno_repo_mock.dart` — datos demo de `turnos.js` + RN-11 simulada (M2)
6. `lib/ui/funcionario/suspender_turno/suspender_turno_view.dart` + `suspender_turno_view_model.dart` (la carpeta existe con `.gitkeep`; borrás el `.gitkeep`)
7. Widgets propios de la pantalla (en `lib/ui/funcionario/suspender_turno/componentes/`): `tarjeta_turno.dart` (tarjeta del listado con badge), `badge_estado_turno.dart`, `dialogo_suspension.dart`, `dialogo_habilitacion.dart`
8. Tests propios: `test/domain/models/preview_suspension_test.dart`, `test/data/repositories/turno_repo_mock_test.dart`, `test/ui/funcionario/suspender_turno/**`, `test/routing/ruta_suspender_turno_test.dart`

**Del CU 4.1 (NO los creás ni los tocás):** `lib/data/repositories/turno_repo_http.dart`, `lib/ui/componentes/campo_selector.dart`, todo `lib/ui/funcionario/alta_turno/**`, `test/domain/models/turno_test.dart`, tests de `test/ui/funcionario/alta_turno/**`.

### 4.3 Archivos COMPARTIDOS que ambos CU editan (anclas anticolisiones)

| Archivo | TU cambio (CU 4.2) | El CU 4.1 cambia (NO te importa) |
|---|---|---|
| `lib/routing/ruta_app.dart` | TU valor va AL FINAL del enum: cambias `administrador('/administrador');` por `administrador('/administrador'),` y agregás `funcionarioSuspenderTurno('/funcionario/suspender-turno');` | Inserta su valor justo después de `funcionario('/funcionario'),` |
| `lib/routing/app_router.dart` | Import arriba (última posición del bloque) + `GoRoute` top-level DESPUÉS del de `administrador` con path completo | Import + subtree `routes:` dentro del `GoRoute` de `funcionario` |
| `lib/ui/funcionario/inicio/inicio_funcionario_view.dart` | Conectás `onSeleccionar` con el switch completo: tu caso `suspenderTurno` navega; `altaTurno` queda `break; // Se habilita con el merge del CU 4.1.` | Espejo: su `altaTurno` navega y `suspenderTurno` queda en `break;` |
| `test/routing/app_router_test.dart` | **NO lo tocas** — tu test va en `test/routing/ruta_suspender_turno_test.dart` | Idem (tiene el suyo) |

El único conflicto esperable al fusionar es pequeño: el bloque de imports de `app_router.dart` y el switch del inicio — la resolución trivial es «conservar ambos» (§8).

---

## 5. Contratos congelados — ESCRIBÍS ESTOS CUATRO ARCHIVOS BYTE A BYTE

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

> Cada milestone termina con reporte breve (archivos tocados, resultado de `flutter analyze`/`flutter test`, dudas) y commit Conventional. No arrancás el siguiente sin commit del anterior. El M5 depende del merge del CU 4.1 — hasta entonces tu CU está completo y «listo para PR» (M4).

### M0 · Lectura y verificación del entorno (sin código)

1. Leé este plan íntegro y el brief F1; estudiá a fondo `turnos.js` (F3): seed, filtros, `calcularSuspensionTurno`, `suspenderTurno` y los estados derivados de `turnoEncabezado`/`comun.js`; recorré el mock-up F2.
2. En `Frontend/medisync/`: `flutter pub get`, `flutter analyze` (limpio) y `flutter test` (verde con los tests del esqueleto). Si algo falla sin que toques nada, detené y preguntá.
3. Verificá `git branch --show-current`. NO hay commit (no cambiaste nada).

### M1 · Contratos congelados (4 archivos nuevos)

1. Crea los 4 archivos de §5 con el código EXACTO.
2. `flutter analyze` limpio (los `ignore_for_file` ya vienen — no los quites).
3. **Commit:** `feat(turnos): contratos congelados de dominio y repo para CU 4.1/4.2`
4. **CHECKPOINT:** reportá el hash del commit y confirmá que los 4 archivos coinciden con §5 carácter a carácter (diff).

### M2 · Mock con datos demo y RN-11 simulada

1. `lib/data/repositories/turno_repo_mock.dart` — `class TurnoRepoMock implements TurnoRepo`, constructor sin argumentos, con estado en memoria (sin `localStorage`; listas mutables locales):

   **Seed de turnos** (equivalente del seed de `turnos.js`; todos `EstadoTurno.DISPONIBLE`, `suspension` interna = null):

   | id | día | inicio–fin | medicoId | médico (texto) | especialidadId (id/texto) | consultorioId (texto) | capacidadMaxima |
   |---|---|---|---|---|---|---|---|
   | 1 | MIERCOLES | 09:00:00–12:00:00 | 1 | Dr. Orlando Fernández | 1 Terapia | 3 Consultorio 3 | 12 |
   | 2 | JUEVES | 14:00:00–18:00:00 | 5 | Dra. Laura Méndez | 3 Oftalmología | 5 Consultorio 5 | 16 |
   | 3 | VIERNES | 09:00:00–12:00:00 | 3 | Dra. María Ortega | 2 Pediatría | 1 Consultorio 1 | 12 |
   | 4 | JUEVES | 08:00:00–12:00:00 | 2 | Dr. Felipe Benítez | 1 Terapia | 2 Consultorio 2 | 16 |
   | 5 | JUEVES | 09:00:00–12:00:00 | 4 | Dr. Enrique Ramírez | 2 Pediatría | 1 Consultorio 1 | 12 |
   | 6 | VIERNES | 09:00:00–12:00:00 | 6 | Dr. Andrés Silva | 4 Psiquiatría | 4 Consultorio 4 | 12 |
   | 7 | JUEVES | 09:00:00–12:00:00 | 7 | Dra. Sofía Castro | 5 Psicología | 6 Consultorio 6 | 12 |
   | 8 | MIERCOLES | 08:00:00–12:00:00 | 8 | Dr. Gonzalo Morales | 6 Urología | 5 Consultorio 5 | 16 |

   **Seed de reservas demo** (solo turno 1; generadas en tiempo de ejecución para que no venzan): paciente demo `Romina Oliveira` (cedula `4.821.934-2`, pacienteId 1):
   - Reserva `1` — numeroEnTurno `7`, fecha `10:30` de la **próxima ocurrencia** del turno 1 (próximo MIERCOLES a partir de hoy con hora `10:30`, zona `America/Montevideo` — misma lógica de `proximaFechaTurno`; implementa un helper `_proximaOcurrencia(dia, hora)`).
   - Reserva `2` — numeroEnTurno `1`, misma fecha +7 días a las `09:00`.
   - Ambas con estado `EstadoReserva.RESERVADA` («confirmada» en el vocabulario del mock).

   **`obtenerDatosFormularioAlta()`** — coherente con el seed: especialidades ids 1..6 (texto según tabla), consultorios 1..6 con texto «Consultorio N», médicos 1..8 con `especialidadId` según tabla.

   **`listarTurnos()`** — aplica los filtros recibidos (`consultorioId`/`especialidadId`/`estado`) por igualdad; `page`/`size` paginan con `sublist` (desde `page*size`, tamaño `size`). La búsqueda textual «médico o especialidad» la hace la VISTA, NO el repo: la vista normaliza (`trim` + `lowercase` + sin diacríticos) y filtra sobre los textos resueltos por `obtenerDatosFormularioAlta()`. El repo NO implementa búsqueda textual (en el contrato real tampoco existe).

   **RN-11 simulada (`calcularSuspensionTurno`)** — método PRIVADO que replica `turnos.js` y alimenta `previsualizarSuspension`:
   1. Buscá el turno; inexistente → `throw ErrorNoEncontrado('No se encontró el turno.')` (mapea el mensaje del mock a `mensajeDeBackend`).
   2. Tipo inválido → `ErrorDatosInvalidos('Selecciona el tipo de suspensión.')`.
   3. Si el turno ya está suspendido y sigue vigente/programado → `ErrorDatosInvalidos('Este turno ya tiene una suspensión vigente o programada.')`.
   4. **Reservas afectadas**: del turno, estado `RESERVADA`, con fecha-hora posterior o igual a `DateTime.now()` (misma regla de `turnos.js`: incluye también las reservas de HOY más tarde), ordenadas ASCENDENTE por fecha.
   5. **Fecha de entrada en vigor**: si hay reservas → día siguiente a la ÚLTIMA (la más lejana); si no hay → **hoy**. Formato `yyyy-MM-dd` (America/Montevideo, helper `_hoy()` y `_sumarDias(fecha, 1)`).
   6. Devuelve `PreviewSuspension(turno, tipo, fechaEntradaEnVigor, reservasAfectadas)`.

   **`previsualizarSuspension()`** — llama a `calcularSuspensionTurno` y guarda internamente el resultado (para el paso final).
   **`confirmarSuspension()`** — control optimista de `turnos.js`: si NO hay preview previo del mismo turno, o si la `fechaEnVigorConfirmada` difiere de la fecha calculada AHORA → `throw ErrorDatosInvalidos('Las reservas cambiaron. Revisa nuevamente la fecha de vigencia antes de confirmar.')`. Si coincide → marca el turno `SUSPENDIDO_TEMPORAL`/`SUSPENDIDO_PERMANENTE`, guarda internamente `fechaSuspension` (solo mock; el listado NO la consume porque el contrato no la trae) y devuelve el `Turno` actualizado.
   **`habilitarTurno()`** — estado → `DISPONIBLE`, limpia suspensión interna, devuelve `Turno` con el día/franja recibidos (simula `ModificacionTurnoRequest`). Si el turno no estaba suspendido → `ErrorDatosInvalidos('El turno no está suspendido.')`.
2. Tests `test/data/repositories/turno_repo_mock_test.dart` (los del brief):
   - seed: 8 turnos y 2 reservas; `obtenerDatosFormularioAlta` coherente con el seed.
   - RN-11: turno con reservas futuras → `fechaEntradaEnVigor` == día siguiente a la última; turno sin reservas → fecha == HOY (paso 4.1A).
   - filtros de `listarTurnos` (especialidad, estado, paginación).
   - control optimista: confirmar con fecha distinta al preview → error con el mensaje EXACTO; repetir el preview y confirmar con la fecha correcta → estado `SUSPENDIDO_*`.
   - ya suspendido → error del mensaje del mock; habilitar → `DISPONIBLE`.
3. Tests `test/domain/models/preview_suspension_test.dart`: `PreviewSuspension.fromJson`/`ReservaDeTurno.fromJson` con los JSON literales del brief; `EstadoReserva` c/sus 4 estados y desconocido → `ArgumentError`. (El modelo `Turno` se testa en el CU 4.1 — no lo duplices acá, tus tests usan los modelos directamente.)
4. `flutter analyze` sin issues + `flutter test` verde.
5. **Commit:** `feat(cu4.2): mock de turnos con datos demo y RN-11 simulada`

### M3 · Listado «Turnos de atención» + ruta + navbar

1. **`suspender_turno_view_model.dart`** (`ChangeNotifier` puro):
   - Dependencia: `TurnoRepo` inyectada por constructor; la vista instancia `TurnoRepoMock()` (activa el demo completo sin backend; cuando P3 fusione la API, se cambia el default en un PR chico).
   - Estado: `cargando`, `turnos: List<Turno>`, `consulta: String`, `seleccionado: Turno?`, `banner`, dialogs en la vista.
   - `cargarListado()` → `repo.listarTurnos()` (sin filtros server-side en mock; la búsqueda filtra en memoria).
   - `buscar(consulta)`: normalización mock (`trim` + `lowercase` + sin diacríticos, como `normalizarBusquedaNombre` del mock) sobre `médico` o `especialidad` (resolvé textos con `repo.obtenerDatosFormularioAlta()` una vez y armá maps `medicoId→nombre`, `especialidadId→texto`, `consultorioId→texto` — el `TurnoDTO` viaja por IDs).
   - `previsualizar(turnoId, tipo)` → `repo.previsualizarSuspension` (para el diálogo); `confirmar(turnoId, tipo, fecha)` → `repo.confirmarSuspension` y después `cargarListado()` refresco + banner éxito.
   - `habilitar(turnoId, dia, horaInicio, horaFin)` → `repo.habilitarTurno` + refresco + banner; `on ApiError` → banner con `mensajeDeBackend` (404 → además cierra el diálogo y recarga el listado).
2. **Pantalla `suspender_turno_view.dart`** — según mock-up F2:
   - `Scaffold` + `appBar: NavbarFuncionario(seccionActual: SeccionFuncionario.suspenderTurno, onSeleccionar: ...)` (switch completo: tu caso navega a `RutaApp.funcionarioSuspenderTurno`; `altaTurno` → `break; // Se habilita con el merge del CU 4.1.`; `emitirOrden` → `break; // Fuera del brief F2.`).
   - Encabezado: eyebrow «Funcionario · Atención semanal», H1 «Suspender turno», subtítulo «Consulta los turnos semanales y programa una suspensión temporal o permanente.»
   - `Tarjeta` de búsqueda: H2 «Turnos de atención» + acceso tardío al alta (botón `OutlinedButton` «Alta de turno» con `onPressed: null` y comentario `// Se habilita con el rebase del M5 tras fusionar CU 4.1.`) + campo de búsqueda con label «Buscar médico o especialidad» y placeholder/hint «Escribe un nombre o especialidad...».
   - Contador bajo la búsqueda: «N turno(s) de atención» (literal del mock); estado vacío cuando no hay coincidencias: «No hay turnos que coincidan con tu búsqueda.»
   - Listado: columna de `TarjetaTurno` (tu componente en `componentes/tarjeta_turno.dart`) con: H3 nombre médico + especialidad (resueltos por ID), `BadgeEstadoTurno` (`componentes/badge_estado_turno.dart`: «Disponible» verde con `AppTheme.exito`/fondo `Color(0xFFEDF8F0)`; «Suspendido temporalmente»/«Suspendido permanentemente» ámbar `Color(0xFF80520B)` sobre `Color(0xFFFFF5E5)`), línea de detalles «{día} · {franja} · {consultorio} · {n} números» con `AppTheme.textoSecundario`.
     - Si estado `DISPONIBLE`: botón `OutlinedButton` «Suspender turno» → abre `DialogoSuspension`.
     - Si estado `SUSPENDIDO_*`: botón `OutlinedButton` «Habilitar» → abre `DialogoHabilitacion` (ⓘ divergencia mock: el mock NO muestra esta acción — la exige el brief; anotada en §7).
     - Badge «Suspensión programada» del mock NO es representable con el listado (`TurnoDTO` solo trae 3 estados y no la fecha) — NO la implementes; divergencia §7.
   - **`DialogoSuspension`** (`componentes/dialogo_suspension.dart`, `showDialog`/`Dialog` ancho ~680px como el mock):
     - Título «Suspender turno» + línea de detalle del turno seleccionado: `{médico} · {especialidad} · [{día=etiqueta}, {franja} · {consultorio}]`.
     - Radios «Tipo de suspensión»: `RadioListTile` «Temporal» (default `TEMPORAL`) / «Permanente» (estilo mock; SIN campo «Suspender hasta» — el temporal del mock tiene fecha de fin que NO existe en el contrato backend: NO la implementes; §7).
     - Botón `BotonPrincipal`/«Revisar suspensión» → `previsualizar` (body escalar vía repo). Mientras carga: spinner; `ApiError` → `BannerMensaje` error dentro del diálogo con `mensajeDeBackend`.
     - Con preview OK: sección «Revisar suspensión» con «Entrará en vigor el {fecha formateada es-UY}.»; si `reservasAfectadas` vacía → aviso de aplicación inmediata (paso 4.1A): «No hay reservas confirmadas pendientes. La suspensión se aplica de forma inmediata.»; si hay: texto del mock «Se mantienen N reservas confirmadas. La suspensión comienza después de la última consulta reservada.» y listado completo de reservas — cada fila `{numeroEnTurno} · {nombrePaciente} · {cedulaPaciente} · {estado.etiqueta}` (⚠ el contrato NO trae fecha/hora de reserva — esa columna del mock no se puede renderizar; §7).
     - Botones: «Cancelar» (cierra el diálogo SIN llamar a la API — paso 6.1A) y «Confirmar suspensión» → `confirmar` con la `fechaEntradaEnVigor` DEL PREVIEW (nunca recalculada). Éxito: cierra el diálogo, banner global de éxito con el texto del mock «Suspensión confirmada desde el {fecha}. Las reservas confirmadas se mantienen.», listado refrescado mostrando el badge actualizado.
   - **`DialogoHabilitacion`** (`componentes/dialogo_habilitacion.dart`): título «Habilitar turno»; detalle del turno; día editable con un `DropdownButtonFormField` inline (opciones `DiaSemana.values` por `etiqueta`, precargado con el actual); hora de inicio y fin editables vía `showTimePicker` (precargadas); banner de error; botones «Cancelar»/«Confirmar» → repo; `409` → banner error con `mensajeDeBackend` y sin perder los valores editados; `200` → cierra, banner éxito «Turno habilitado correctamente.» (divergencia: texto no está en el mock, no proviene del brief — lo define esa constante; §7) y listado refrescado.
   - `404` (cualquiera de los dos flujos): banner error + cerrar diálogo + recarga del listado (el turno pudo dejar de existir).
3. **Ruta y navegación** (anclas §4.3):
   - `ruta_app.dart`: el cierre del enum queda EXACTAMENTE así (movés el punto y coma):
     ```dart
     administrador('/administrador'),
     funcionarioSuspenderTurno('/funcionario/suspender-turno');
     ```
   - `app_router.dart`: import; después del `GoRoute` de `administrador`:
     ```dart
     GoRoute(
       path: RutaApp.funcionarioSuspenderTurno.path,
       name: RutaApp.funcionarioSuspenderTurno.name,
       builder: (context, state) => const SuspenderTurnoView(),
     ),
     ```
   - `inicio_funcionario_view.dart`: switch conectado (tu caso completo; `altaTurno` en `break;`).
4. **Widget tests** en `test/ui/funcionario/suspender_turno/` (del brief §Tests):
   - renderiza rows del demo con los 3 badge (Disponible/Temp/Perm) y contador «8 turno(s) de atención».
   - la búsqueda filtra en vivo por médico (ej. «ortega» encuentra a la Dra. María Ortega), por especialidad (ej. «terapia» trae todos los turnos de Terapia) y sin tildes (ej. «maria» encuentra a María Ortega); sin coincidencias → estado vacío visible con el texto del mock.
   - diálogo de suspensión: radios; «Revisar» llama al repo y muestra fecha en vigor; sin reservas → aviso de aplicación inmediata; con reservas muestra filas.
   - «Cancelar» NO llama a `confirmar` (repo fake con contador = 0).
   - «Confirmar» envía EXACTAMENTE la fecha del preview (capturando el argumento del repo fake).
   - habilitación visible SOLO en suspendidos; al confirmar 200 → badge «Disponible» en el refresh; `409` → banner con mensaje y valores conservados; `404` → recarga del listado.
   - Navegación: tu test `test/routing/ruta_suspender_turno_test.dart` — ruta `/funcionario/suspender-turno` responde; navbar marca `suspenderTurno` activa.
5. `flutter analyze` sin issues, `flutter test` verde, `flutter run -d chrome` navegando desde el inicio de funcionario.
6. **Commit:** `feat(cu4.2): listado de turnos y suspensión en dos pasos`

### M4 · Fix final y preparación para PR (tu CU queda COMPLETO, en espera del merge de 4.1)

1. Revisá los **criterios de aceptación** del brief que corresponden a 4.2 (badge por estado, preview escalar, sin-reservas 4.1A, fecha como el preview, cancel sin API, habilitación solo en suspendidos, 40x → UI).
2. `flutter analyze` + `flutter test` en verde (doble check).
3. **Reporte:** estado «listo para PR», commits, divergencias (§7), dudas.
4. NO merges/PR — eso lo hace el HUMANO tras fusionar 4.1 (§8).

### M5 · Convergencia (HUMANO guía base — agente NO la ejecuta a menos que el humano le pida otra cosa)

1. El humano fusiona `cu-4.1-alta-turno-front` → `Frontend` (PR o merge directo, decisión del humano).
2. El humano en el worktree de 4.2 ejecuta `git merge Frontend` (o rebase — así decide) sobre `cu-4.2-suspender-turno-front`.
3. Conflictos residuales esperables (y su resolución acreditada):
   - `ruta_app.dart`: conservar TODOS los valores del enum: al final quedan `funcionarioAltaTurno(...)` y `funcionarioSuspenderTurno(...)` junto a los existentes.
   - `app_router.dart`: conservar los dos imports y las dos rutas (subtree de 4.1 dentro de `funcionario` + tu `GoRoute` top-level de 4.2).
   - `inicio_funcionario_view.dart`: conserva ambos casos completos del switch (cada uno con su navegación; eliminar los `break;` comentados).
   - `add/add` de los 4 archivos congelados: si los bytes coinciden, git resuelve solo; si no, evalúa el diff — GANA §5 de los planes (son byte-idénticos por diseño).
4. Con la base fusionada, el agente hace los cambios de una línea que quedaron diferidos: (a) habilitar TU botón «Alta de turno» del listado (`onPressed: () => context.goNamed(RutaApp.funcionarioAltaTurno.name)`); (b) en `alta_turno_view.dart` (ya fusionada), habilitar su botón «Ver turnos de atención» → `context.goNamed(RutaApp.funcionarioSuspenderTurno.name)` y completar el caso `suspenderTurno` de su switch de navbar; (c) completar el caso `altaTurno` de TU switch de navbar. `flutter analyze` + `flutter test` en verde.
5. **Reporte final** + el humano abre el PR.

---

## 7. Divergencias que congelás con P3/F1 (listas, no las resuelvas unilateralmente)

1. **«Fecha de fin» de la suspensión temporal del mock** (`Suspender hasta (inclusive)` — requiere `suspension.hasta`) NO existe en el contrato backend (el modelo solo persiste `fecha_suspension` = entrada en vigor): NO se implementa; se congela con P3.
2. **`ReservaDeTurnoDTO` sin fecha/hora de reserva** ni `identificadorOrden`: el mock muestra la columna fecha/hora, el contrato solo trae `reservaId/numeroEnTurno/paciente/cedula/estado`. Se congela el shape del preview con P3 (también el filtro entregado «solo confirmadas»).
3. **`TurnoDTO` desnormalizado**: el listado del 4.2 resuelve médico/especialidad/consultorio con `obtenerDatosFormularioAlta` (viaja por ID); P3 podría denormalizar el DTO — se congela la shape del `GET /api/turnos` (los filtros contractuales != el servicio actual solo por consultorio).
4. **Badge «Suspensión programada» del mock** no representable con los tres estados del listado (el backend no expone la fecha de entrada en vigor en `TurnoDTO`): se congela (opción: el backend agrega `fechaEntradaEnVigor` del estado suspendido).
5. **Habilitación y textos no en el mock**: la acción «Habilitar» NO existe en el mock (turnos suspendidos son solo informativos) — la exige el brief; y sus textos («Turno habilitado correctamente.») no provienen de ninguna fuente — se congelan con el equipo.
6. **`PagedResponse` de F1**: cuando exista, el listado contra backend puede mapearse con el genérico en un PR chico.
7. **Texto del éxito de la suspensión**: el mock dice «Suspensión confirmada desde el {fecha}. Las reservas confirmadas se mantienen.» y el brief (paso 8) dice «Suspensión registrada correctamente» — este plan usa el del mock (es la fuente visual de textos); congelar con el equipo cuál prevalece.

---

## 8. Convergencia con el CU 4.1 (no lo ejecutás — lo coordinan los humanos)

- **Orden de fusión: 4.1 PRIMERO → `Frontend`**, luego tu M5 (rebase/merge guiado por humano, resolvers del §6 M5, PR final).
- Los 4 archivos congelados byte-idénticos → el add/add paralelo se auto-resuelve y no genera conflicto.
- El `break;` del CU 4.1 en el switch del inicio y su botón deshabilitado «Ver turnos de atención» quedan habilitados por TU M5.
- Si terminás M0..M4 ANTES de que el CU 4.1 se haya fusionado, no bloquees: quedás «listo para PR», el humano coordina.
