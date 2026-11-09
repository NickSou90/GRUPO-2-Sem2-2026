import '../../domain/models/consulta_clinica.dart';
import '../../domain/models/catalogos.dart';
import '../../domain/models/filtro_historia_clinica.dart';
import 'consultas_repo.dart';
import 'datos_demo_consultas.dart';

/// Implementación DEMO de `ConsultasRepo` (plan móvil 3 §5): solo lectura,
/// sin red. Devuelve las semillas de `datos_demo_consultas.dart` con fechas
/// remapeadas a fechas PASADAS recientes relativas al "hoy" del reloj
/// inyectable (los tests fijan el reloj), ordenadas de la más reciente a
/// la más antigua.
///
/// ⚠ DESDE EL PLAN MÓVIL 7 (§2.4 — revisión B1) el mock ya NO se usa como
/// default de la vista: la ÚNICA composición del `ConsultasRepo` en el app
/// es la fábrica `crearConsultasRepo` (HTTP por default; `MEDISYNC_DEMO=true`
/// mantiene este mock) y los tests inyectan su fuente por constructor. La
/// vista/VM jamás lo montan por default en producción («repositorio» null
/// → default del VM = fábrica). No conoce servicios HTTP; constructor
/// acepta [semillas] para que los tests inyecten consultas propias (campos
/// clínicos null/parciales, otros pacientes). La bandera de la notificación
/// vive a nivel de SESIÓN (estática de la clase): la alerta de "nueva
/// consulta" aparece UNA sola vez por sesión, aunque la vista se remonte
/// o se alterne entre tabs; persistirla en sesión real es parte del HTTP de
/// la fase de conexión.
class ConsultasRepoMock implements ConsultasRepo {
  static const _especialidadesDemo = <int, String>{
    1: 'Terapia',
    2: 'Oftalmología',
    3: 'Psicología',
  };

  ConsultasRepoMock({DateTime Function()? ahora, this._semillas})
    : _ahora = ahora ?? DateTime.now;

  /// Bandera de la notificación a nivel de SESIÓN (estática de la clase):
  /// true cuando el mensaje ya fue entregado a cualquier carga y no vuelve
  /// a mostrarse aunque se cree otra instancia del mock (cada re-entrada a
  /// la tab Historia crea una, por eso NO puede ser un campo de instancia).
  /// En la fase de conexión, la persistencia la lleva el backend (ver TODO
  /// de `marcarNotificacionLeida`).
  static bool _notificacionLeidaSesion = false;

  /// SOLO PARA TESTS: reinicia la bandera de sesión de la notificación, de
  /// modo que cada test de "una sola vez" arranque desde el estado de la
  /// rama. NO usar en código de producción (incluido `lib/` fuera de
  /// `test/`): la vida real de la bandera es la del backend.
  static void restablecerNotificacionParaTest() {
    _notificacionLeidaSesion = false;
  }

  /// Reloj del mock (las semillas demo se remapean a este "hoy").
  final DateTime Function() _ahora;

  final List<ConsultaClinica>? _semillas;

  // El modo demo usa el conjunto de especialidades de sus semillas; la
  // aplicación productiva usa los mismos filtros contra el endpoint RF-12.
  @override
  Future<List<ConsultaClinica>> obtenerConsultasPaciente(
    String pacienteId, {
    int? especialidadId,
    DateTime? desde,
    DateTime? hasta,
    OrdenConsultasHistoria orden = OrdenConsultasHistoria.descendente,
  }) async {
    final ahora = _ahora();
    final semillas = _semillas ?? consultasDemo(ahora: () => ahora);
    final especialidad = especialidadId == null
        ? null
        : _especialidadesDemo[especialidadId];
    final consultas =
        semillas.where((consulta) {
          if (consulta.pacienteId != pacienteId) return false;
          if (especialidadId != null && consulta.especialidad != especialidad) {
            return false;
          }
          final fecha = DateTime(
            consulta.fecha.year,
            consulta.fecha.month,
            consulta.fecha.day,
          );
          if (desde != null && fecha.isBefore(_soloFecha(desde))) return false;
          if (hasta != null && fecha.isAfter(_soloFecha(hasta))) return false;
          return true;
        }).toList()..sort(
          (a, b) => orden == OrdenConsultasHistoria.ascendente
              ? a.fecha.compareTo(b.fecha)
              : b.fecha.compareTo(a.fecha),
        );
    return List.unmodifiable(consultas);
  }

  @override
  Future<List<Especialidad>> listarEspecialidades() async => List.unmodifiable([
    for (final item in _especialidadesDemo.entries)
      Especialidad(
        id: item.key,
        nombre: item.value,
        descripcion: '',
        requierePase: false,
      ),
  ]);

  static DateTime _soloFecha(DateTime fecha) =>
      DateTime(fecha.year, fecha.month, fecha.day);

  // TODO(fase-conexion): PATCH /api/notificaciones/{id}/leer — la marca de
  // leída pasa del flag en memoria a la persistencia del backend.
  @override
  Future<String?> marcarNotificacionLeida(String pacienteId) async {
    // Sin consultas no hay aviso de "nueva consulta" que mostrar.
    final semillas = _semillas ?? consultasDemo(ahora: () => _ahora());
    final hayDelPaciente = semillas.any(
      (consulta) => consulta.pacienteId == pacienteId,
    );
    if (!hayDelPaciente) return null;
    // La alerta aparece UNA sola vez por SESIÓN: tras la primera entrega la
    // notificación queda marcada (bandera estática) y toda instancia viva
    // o nueva del mock vuelve a responder null.
    if (_notificacionLeidaSesion) return null;
    _notificacionLeidaSesion = true;
    return mensajeNotificacionDemo;
  }

  /// Detalle on-demand (RF-13, plan Móvil 7 §2.2 en modo demo): lookup
  /// por id sobre la MISMA fuente del listado ([_semillas] si el test las
  /// inyectó; la demo remapeada si no) — INSTANTÁNEO (cero spinner en
  /// demo; M3 lo testa). `reservaId`/`otrosDatos` no existen en este modo.
  @override
  Future<ConsultaClinica> detalleConsulta(String consultaId) async {
    final semillas = _semillas ?? consultasDemo(ahora: () => _ahora());
    final encontradas = semillas.where((consulta) => consulta.id == consultaId);
    if (encontradas.isEmpty) {
      throw ArgumentError(
        'El modo demo no conoce la consulta "$consultaId" (no está en su '
        'fuente; RF-13).',
      );
    }
    return Future.value(encontradas.first);
  }
}
