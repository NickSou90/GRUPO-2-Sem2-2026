// Registro de auditoría (`AuditoriaDTO` de `GET /api/auditoria`, solo
// administrador). Cada registro es un alta, modificación o baja sobre una
// tabla de negocio, con el actor que la originó (usuario o proceso del
// sistema). La frase legible («Creó una reserva») la arma
// `domain/descripcion_auditoria.dart`.
import 'catalogos.dart';
import 'url_foto.dart';
import '../../l10n/idioma_app.dart';

/// Operación registrada por el trigger de la base (transporte en inglés).
enum OperacionAuditoria {
  alta('INSERT'),
  modificacion('UPDATE'),
  baja('DELETE');

  const OperacionAuditoria(this.transporte);
  final String transporte;

  static OperacionAuditoria desdeTransporte(String valor) {
    for (final operacion in values) {
      if (operacion.transporte == valor) return operacion;
    }
    throw FormatException('Operación de auditoría desconocida: $valor');
  }
}

/// Opciones del filtro «Tipo de usuario»: los cuatro perfiles más las
/// acciones automáticas del sistema (registro público, recordatorios…).
enum TipoUsuarioAuditoria {
  paciente(Perfil.paciente),
  medico(Perfil.medico),
  funcionario(Perfil.funcionario),
  administrador(Perfil.administrador),
  sistema(null);

  const TipoUsuarioAuditoria(this.perfil);

  String get texto => switch (this) {
    TipoUsuarioAuditoria.paciente => textosActuales.rolPaciente,
    TipoUsuarioAuditoria.medico => textosActuales.rolMedico,
    TipoUsuarioAuditoria.funcionario => textosActuales.rolFuncionario,
    TipoUsuarioAuditoria.administrador => textosActuales.rolAdministrador,
    TipoUsuarioAuditoria.sistema => textosActuales.admSistema,
  };


  /// Perfil del actor; null para [sistema].
  final Perfil? perfil;
}

/// Filtros del registro de auditoría. Las fechas son días (inclusivos).
class FiltroAuditoria {
  const FiltroAuditoria({
    this.usuario = '',
    this.tipo,
    this.desde,
    this.hasta,
  });

  /// Nombre, apellido o cédula del autor (texto parcial).
  final String usuario;
  final TipoUsuarioAuditoria? tipo;
  final DateTime? desde;
  final DateTime? hasta;

  bool get vacio =>
      usuario.trim().isEmpty && tipo == null && desde == null && hasta == null;

  FiltroAuditoria copiar({
    String? usuario,
    TipoUsuarioAuditoria? Function()? tipo,
    DateTime? Function()? desde,
    DateTime? Function()? hasta,
  }) => FiltroAuditoria(
    usuario: usuario ?? this.usuario,
    tipo: tipo == null ? this.tipo : tipo(),
    desde: desde == null ? this.desde : desde(),
    hasta: hasta == null ? this.hasta : hasta(),
  );

  @override
  bool operator ==(Object other) =>
      other is FiltroAuditoria &&
      other.usuario == usuario &&
      other.tipo == tipo &&
      other.desde == desde &&
      other.hasta == hasta;

  @override
  int get hashCode => Object.hash(usuario, tipo, desde, hasta);
}

class RegistroAuditoria {
  const RegistroAuditoria({
    required this.id,
    required this.fecha,
    required this.tabla,
    required this.operacion,
    required this.esSistema,
    this.filaId = const {},
    this.usuarioId,
    this.actorNombre,
    this.actorCedula,
    this.actorPerfil,
    this.actorUrlFoto,
    this.procesoSistema,
    this.datosAnteriores,
    this.datosNuevos,
    this.objeto,
    this.referencias = const {},
    this.imagenesAgregadas,
    this.imagenesQuitadas,
  });

  final int id;

  /// Momento del cambio, en hora local.
  final DateTime fecha;
  final String tabla;
  final OperacionAuditoria operacion;

  /// Clave primaria de la fila afectada (`{"id": 7}` en casi todas).
  final Map<String, Object?> filaId;

  /// true si el cambio lo hizo un proceso automático (sin usuario).
  final bool esSistema;

  /// Id del autor; se conserva aunque su cuenta se haya borrado.
  final int? usuarioId;

  /// Datos del autor; null si es el sistema o si la cuenta ya no existe.
  final String? actorNombre;
  final String? actorCedula;
  final Perfil? actorPerfil;

  /// URL firmada (dura pocos minutos) de la foto del autor; null sin foto.
  final String? actorUrlFoto;
  final String? procesoSistema;
  final Map<String, Object?>? datosAnteriores;
  final Map<String, Object?>? datosNuevos;

  /// Sobre qué se actuó, con nombre («Paciente Juan Pérez (CI 123)»);
  /// null si el backend no lo describe.
  final String? objeto;

  /// Nombres de las filas que aparecen en los datos, con clave
  /// `"<tipo>:<id>"` (`usuario:7`, `turno:3`…).
  final Map<String, String> referencias;

  /// Imágenes agregadas y quitadas en la misma operación (solo anuncios).
  final int? imagenesAgregadas;
  final int? imagenesQuitadas;

  /// `id` de la fila afectada, si la clave es simple.
  int? get idFila => switch (filaId['id']) {
    final num id => id.toInt(),
    _ => null,
  };

  factory RegistroAuditoria.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final fecha = json['fechaRegistro'];
    final tabla = json['tabla'];
    final operacion = json['operacion'];
    final tipoActor = json['tipoActor'];
    final fechaParseada = fecha is String ? DateTime.tryParse(fecha) : null;
    if (id is! num ||
        fechaParseada == null ||
        tabla is! String ||
        operacion is! String ||
        (tipoActor != 'USUARIO' && tipoActor != 'SISTEMA')) {
      throw const FormatException(
        'El servidor devolvió un registro de auditoría inválido.',
      );
    }
    return RegistroAuditoria(
      id: id.toInt(),
      fecha: fechaParseada.toLocal(),
      tabla: tabla,
      operacion: OperacionAuditoria.desdeTransporte(operacion),
      esSistema: tipoActor == 'SISTEMA',
      filaId: _mapa(json['filaId']) ?? const {},
      usuarioId: switch (json['usuarioId']) {
        final num valor => valor.toInt(),
        _ => null,
      },
      actorNombre: _texto(json['actorNombre']),
      actorCedula: _texto(json['actorCedula']),
      actorPerfil: _perfil(json['actorPerfil']),
      actorUrlFoto: urlFotoDe(json['actorUrlFoto']),
      procesoSistema: _texto(json['procesoSistema']),
      datosAnteriores: _mapa(json['datosAnteriores']),
      datosNuevos: _mapa(json['datosNuevos']),
      objeto: _texto(json['objeto']),
      referencias: {
        for (final entrada in (_mapa(json['referencias']) ?? const {}).entries)
          if (entrada.value is String) entrada.key: entrada.value! as String,
      },
      imagenesAgregadas: switch (json['imagenesAgregadas']) {
        final num valor => valor.toInt(),
        _ => null,
      },
      imagenesQuitadas: switch (json['imagenesQuitadas']) {
        final num valor => valor.toInt(),
        _ => null,
      },
    );
  }

  static String? _texto(Object? valor) =>
      valor is String && valor.trim().isNotEmpty ? valor : null;

  static Map<String, Object?>? _mapa(Object? valor) =>
      valor is Map ? Map<String, Object?>.from(valor) : null;

  static Perfil? _perfil(Object? valor) {
    if (valor is! String) return null;
    for (final perfil in Perfil.values) {
      if (perfil.name.toUpperCase() == valor.toUpperCase()) return perfil;
    }
    return null;
  }
}

/// Una página del registro (lo más reciente primero).
class PaginaAuditoria {
  const PaginaAuditoria({required this.registros, required this.total});

  final List<RegistroAuditoria> registros;

  /// Cantidad total de registros que cumplen el filtro.
  final int total;
}
