// Presentación legible del registro de auditoría: traduce «tabla +
// operación (+ cambio de estado)» a la acción que hizo el usuario
// («Canceló una reserva») y lista los campos modificados. Función pura: sin
// Flutter, testeable por separado.
import 'models/registro_auditoria.dart';

/// Campo que cambió en una modificación (valores ya en texto).
class CambioAuditoria {
  const CambioAuditoria(this.campo, this.antes, this.despues);

  final String campo;
  final String antes;
  final String despues;
}

/// Frase de la acción: «Creó una reserva», «Suspendió un turno»…
String accionAuditoria(RegistroAuditoria registro) {
  final antes = registro.datosAnteriores;
  final despues = registro.datosNuevos;
  final estadoNuevo = despues?['estado'];
  final cambioEstado =
      registro.operacion == OperacionAuditoria.modificacion &&
      antes?['estado'] != estadoNuevo;

  // Acciones de la propia persona sin sesión (el backend las atribuye a ella).
  if (!registro.esSistema) {
    switch (registro.procesoSistema) {
      case 'REGISTRO_PACIENTE':
        return registro.tabla == 'paciente'
            ? 'Se registró en el sistema'
            : 'Creó su cuenta de acceso';
      case 'ACTIVACION_CUENTA':
        return 'Activó su cuenta';
    }
  }

  switch (registro.tabla) {
    case 'reserva_orden':
      if (cambioEstado && estadoNuevo == 'CANCELADO') return 'Canceló una reserva';
      if (cambioEstado && estadoNuevo == 'EMITIDO') return 'Emitió una orden';
    case 'turno_semanal':
      if (cambioEstado && '$estadoNuevo'.startsWith('SUSPENDIDO')) {
        return 'Suspendió un turno';
      }
      if (cambioEstado && estadoNuevo == 'HABILITADO') return 'Rehabilitó un turno';
    case 'usuario':
      if (registro.operacion == OperacionAuditoria.modificacion &&
          antes?['activo'] == true &&
          despues?['activo'] == false) {
        return 'Dio de baja un usuario';
      }
      if (registro.operacion == OperacionAuditoria.modificacion &&
          antes?['activo'] == false &&
          despues?['activo'] == true) {
        return 'Reactivó un usuario';
      }
    case 'pase':
      if (cambioEstado && estadoNuevo == 'CONSUMIDO') return 'Consumió un pase';
      if (cambioEstado && estadoNuevo == 'EN_USO') return 'Usó un pase en una reserva';
      if (cambioEstado && estadoNuevo == 'HABILITADO') return 'Liberó un pase';
  }

  // Anuncios: las imágenes de la misma operación vienen como cantidad.
  final agregadas = registro.imagenesAgregadas ?? 0;
  final quitadas = registro.imagenesQuitadas ?? 0;
  if (registro.tabla == 'anuncio_imagen') {
    if (agregadas > 0 && quitadas == 0) {
      return 'Agregó ${_imagenes(agregadas)} a un anuncio';
    }
    if (quitadas > 0 && agregadas == 0) {
      return 'Quitó ${_imagenes(quitadas)} de un anuncio';
    }
    if (agregadas > 0 && quitadas > 0) {
      return 'Cambió las imágenes de un anuncio '
          '(agregó $agregadas, quitó $quitadas)';
    }
  }
  if (registro.tabla == 'anuncio') {
    if (registro.operacion == OperacionAuditoria.alta && agregadas > 0) {
      return 'Publicó un anuncio con ${_imagenes(agregadas)}';
    }
    if (registro.operacion == OperacionAuditoria.modificacion &&
        agregadas + quitadas > 0) {
      return 'Modificó un anuncio (agregó ${_imagenes(agregadas)}, '
          'quitó $quitadas)';
    }
  }

  // Datos personales: distingue si la persona se modificó a sí misma.
  if (registro.operacion == OperacionAuditoria.modificacion &&
      _tablasDeUsuario.contains(registro.tabla)) {
    final propio = _sobreSiMismo(registro);
    if (_soloCambioLaFoto(registro)) {
      final quito = despues?['foto_perfil'] == 'Sin foto';
      return switch ((propio, quito)) {
        (true, true) => 'Quitó su foto de perfil',
        (true, false) => 'Cambió su foto de perfil',
        (false, true) => 'Quitó la foto de perfil de otro usuario',
        (false, false) => 'Cambió la foto de perfil de otro usuario',
      };
    }
    return propio ? 'Modificó sus datos' : 'Modificó datos de otro usuario';
  }

  final acciones = _acciones[registro.tabla];
  if (acciones != null) {
    return switch (registro.operacion) {
      OperacionAuditoria.alta => acciones.$1,
      OperacionAuditoria.modificacion => acciones.$2,
      OperacionAuditoria.baja => acciones.$3,
    };
  }
  final verbo = switch (registro.operacion) {
    OperacionAuditoria.alta => 'Creó',
    OperacionAuditoria.modificacion => 'Modificó',
    OperacionAuditoria.baja => 'Eliminó',
  };
  return '$verbo un registro de ${registro.tabla.replaceAll('_', ' ')}';
}

/// Sobre qué se hizo, con nombre: «Juan Pérez (CI 123)», «Reserva …». Lo
/// arma el backend; si no viene, cae a «Reserva #12». Null cuando la persona
/// actuó sobre sí misma: el autor ya está en la cabecera.
String? objetoAuditoria(RegistroAuditoria registro) {
  if (_tablasDeUsuario.contains(registro.tabla) && _sobreSiMismo(registro)) {
    return null;
  }
  final descrito = registro.objeto;
  if (descrito != null) return descrito;
  final nombre =
      _objetos[registro.tabla] ??
      _capitalizar(registro.tabla.replaceAll('_', ' '));
  final id = registro.idFila;
  return id == null ? nombre : '$nombre #$id';
}

/// Autor legible: el nombre del usuario, «Usuario `#<id>` (cuenta eliminada)»
/// o el proceso del sistema («Sistema · Registro paciente»).
String autorAuditoria(RegistroAuditoria registro) {
  if (registro.esSistema) {
    final proceso = registro.procesoSistema;
    return proceso == null
        ? 'Sistema'
        : 'Sistema · ${_capitalizar(proceso.toLowerCase().replaceAll('_', ' '))}';
  }
  return registro.actorNombre ??
      'Usuario #${registro.usuarioId ?? '?'} (cuenta eliminada)';
}

/// Campos que cambiaron en una modificación (sin columnas técnicas). Vacío
/// para altas y bajas.
List<CambioAuditoria> cambiosAuditoria(RegistroAuditoria registro) {
  final antes = registro.datosAnteriores;
  final despues = registro.datosNuevos;
  if (registro.operacion != OperacionAuditoria.modificacion ||
      antes == null ||
      despues == null) {
    return const [];
  }
  // la frase ya dice que cambió la foto: sin etiqueta repetida
  if (_soloCambioLaFoto(registro)) return const [];
  final campos = {...antes.keys, ...despues.keys}
    ..removeWhere(_camposOcultos.contains);
  return [
    for (final campo in campos)
      if ('${antes[campo]}' != '${despues[campo]}')
        CambioAuditoria(
          _referencias[campo]?.$1 ?? _capitalizar(campo.replaceAll('_', ' ')),
          _valorDe(registro, campo, antes[campo]),
          _valorDe(registro, campo, despues[campo]),
        ),
  ];
}

/// La persona actuó sobre su propio usuario.
bool _sobreSiMismo(RegistroAuditoria registro) =>
    !registro.esSistema &&
    registro.usuarioId != null &&
    registro.usuarioId == registro.idFila;

/// Lo único que cambió fue la foto de perfil (`foto_perfil` lo manda el
/// backend en lugar de la ruta interna).
bool _soloCambioLaFoto(RegistroAuditoria registro) {
  final antes = registro.datosAnteriores;
  final despues = registro.datosNuevos;
  if (antes == null || despues == null) return false;
  final cambiados = {...antes.keys, ...despues.keys}.where(
    (campo) =>
        !_camposOcultos.contains(campo) &&
        '${antes[campo]}' != '${despues[campo]}',
  );
  return cambiados.length == 1 && cambiados.single == 'foto_perfil';
}

/// Valor legible; los ids de otras filas se muestran con su nombre.
String _valorDe(RegistroAuditoria registro, String campo, Object? valor) {
  final referencia = _referencias[campo];
  if (referencia == null || valor is! num) return _valor(valor);
  return registro.referencias['${referencia.$2}:${valor.toInt()}'] ??
      '#${valor.toInt()}';
}

/// Campo con id de otra fila → (nombre del campo, tipo de referencia).
const _referencias = <String, (String, String)>{
  'id_paciente': ('Paciente', 'usuario'),
  'id_medico': ('Médico', 'usuario'),
  'id_funcionario': ('Funcionario', 'usuario'),
  'id_usuario': ('Usuario', 'usuario'),
  'id_especialidad': ('Especialidad', 'especialidad'),
  'id_consultorio': ('Consultorio', 'consultorio'),
  'id_turno': ('Turno', 'turno'),
  'id_reserva': ('Reserva', 'reserva'),
  'id_consulta': ('Consulta', 'consulta'),
  'id_pase': ('Pase', 'pase'),
  'foto_perfil': ('Foto de perfil', ''),
};

String _valor(Object? valor) => switch (valor) {
  null => '—',
  true => 'Sí',
  false => 'No',
  final String texto when texto.isEmpty => '—',
  _ => '$valor',
};

String _imagenes(int cantidad) =>
    cantidad == 1 ? '1 imagen' : '$cantidad imágenes';

String _capitalizar(String texto) =>
    texto.isEmpty ? texto : texto[0].toUpperCase() + texto.substring(1);

/// Tablas con los datos de una persona (la fila es el propio usuario).
const _tablasDeUsuario = {
  'usuario',
  'paciente',
  'medico',
  'funcionario',
  'administrador',
};

/// Columnas técnicas que no aportan al administrador.
const _camposOcultos = {
  'id',
  'auth_id',
  'ruta_foto_perfil',
};

/// (alta, modificación, baja) por tabla.
const _acciones = <String, (String, String, String)>{
  'reserva_orden': (
    'Creó una reserva',
    'Modificó una reserva',
    'Eliminó una reserva',
  ),
  'consulta': (
    'Registró una consulta',
    'Modificó una consulta',
    'Eliminó una consulta',
  ),
  'pase': ('Otorgó un pase', 'Modificó un pase', 'Eliminó un pase'),
  'usuario': (
    'Dio de alta un usuario',
    'Modificó datos de un usuario',
    'Eliminó un usuario',
  ),
  'paciente': (
    'Registró un paciente',
    'Modificó datos de un paciente',
    'Eliminó un paciente',
  ),
  'medico': (
    'Registró un médico',
    'Modificó datos de un médico',
    'Eliminó un médico',
  ),
  'funcionario': (
    'Registró un funcionario',
    'Modificó datos de un funcionario',
    'Eliminó un funcionario',
  ),
  'administrador': (
    'Registró un administrador',
    'Modificó datos de un administrador',
    'Eliminó un administrador',
  ),
  'especialidad': (
    'Creó una especialidad',
    'Modificó una especialidad',
    'Eliminó una especialidad',
  ),
  'medico_especialidad': (
    'Asignó una especialidad a un médico',
    'Modificó la especialidad de un médico',
    'Quitó una especialidad a un médico',
  ),
  'consultorio': (
    'Creó un consultorio',
    'Modificó un consultorio',
    'Eliminó un consultorio',
  ),
  'turno_semanal': ('Creó un turno', 'Modificó un turno', 'Eliminó un turno'),
  'anuncio': (
    'Publicó un anuncio',
    'Modificó un anuncio',
    'Eliminó un anuncio',
  ),
  'anuncio_imagen': (
    'Agregó una imagen a un anuncio',
    'Modificó una imagen de un anuncio',
    'Quitó una imagen de un anuncio',
  ),
  'antecedente_paciente': (
    'Agregó una enfermedad o alergia a un paciente',
    'Modificó una enfermedad o alergia de un paciente',
    'Quitó una enfermedad o alergia de un paciente',
  ),
};

/// Nombre del objeto afectado por tabla.
const _objetos = <String, String>{
  'reserva_orden': 'Reserva',
  'consulta': 'Consulta',
  'pase': 'Pase',
  'usuario': 'Usuario',
  'paciente': 'Paciente',
  'medico': 'Médico',
  'funcionario': 'Funcionario',
  'administrador': 'Administrador',
  'especialidad': 'Especialidad',
  'medico_especialidad': 'Especialidad de médico',
  'consultorio': 'Consultorio',
  'turno_semanal': 'Turno',
  'anuncio': 'Anuncio',
  'anuncio_imagen': 'Imagen de anuncio',
  'antecedente_paciente': 'Enfermedad o alergia',
};
