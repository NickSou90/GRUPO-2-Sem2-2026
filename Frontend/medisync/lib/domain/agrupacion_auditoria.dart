// Agrupación del registro de auditoría para listarlo: primero por día y,
// dentro de cada día, por persona (o proceso del sistema). Función pura.
import 'models/registro_auditoria.dart';

/// Acciones de un mismo autor en un mismo día, de la más reciente a la más
/// antigua.
class GrupoPersonaAuditoria {
  GrupoPersonaAuditoria(this.clave, RegistroAuditoria primero)
    : registros = [primero];

  /// Identifica al autor: `usuario:<id>` o `sistema:<proceso>`.
  final String clave;
  final List<RegistroAuditoria> registros;

  /// Registro del que se toman los datos del autor (nombre, CI, tipo).
  RegistroAuditoria get autor => registros.first;
}

/// Acciones de un día, agrupadas por autor. Los autores van ordenados por
/// su acción más reciente del día.
class GrupoDiaAuditoria {
  GrupoDiaAuditoria(this.dia);

  /// Medianoche local del día.
  final DateTime dia;
  final List<GrupoPersonaAuditoria> personas = [];
}

/// Agrupa [registros] por día (más reciente primero) y por autor. Ordena
/// por fecha descendente sin depender del orden de llegada.
List<GrupoDiaAuditoria> agruparAuditoria(List<RegistroAuditoria> registros) {
  final ordenados = [...registros]
    ..sort((a, b) {
      final porFecha = b.fecha.compareTo(a.fecha);
      return porFecha != 0 ? porFecha : b.id.compareTo(a.id);
    });
  final dias = <GrupoDiaAuditoria>[];
  for (final registro in ordenados) {
    final dia = DateTime(
      registro.fecha.year,
      registro.fecha.month,
      registro.fecha.day,
    );
    if (dias.isEmpty || dias.last.dia != dia) dias.add(GrupoDiaAuditoria(dia));
    final personas = dias.last.personas;
    final clave = _claveAutor(registro);
    final existente = personas.where((grupo) => grupo.clave == clave);
    if (existente.isEmpty) {
      personas.add(GrupoPersonaAuditoria(clave, registro));
    } else {
      existente.first.registros.add(registro);
    }
  }
  return dias;
}

String _claveAutor(RegistroAuditoria registro) => registro.esSistema
    ? 'sistema:${registro.procesoSistema ?? ''}'
    : 'usuario:${registro.usuarioId ?? '?'}';

const _diasSemana = [
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
  'Domingo',
];

String _dos(int valor) => valor.toString().padLeft(2, '0');

/// «Viernes 20/11/2026».
String tituloDiaAuditoria(DateTime dia) =>
    '${_diasSemana[dia.weekday - 1]} ${_dos(dia.day)}/${_dos(dia.month)}/${dia.year}';

/// «10:30».
String horaAuditoria(DateTime fecha) => '${_dos(fecha.hour)}:${_dos(fecha.minute)}';
