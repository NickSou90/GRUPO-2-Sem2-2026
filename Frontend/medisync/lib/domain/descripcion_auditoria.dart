// Presentación legible del registro de auditoría: traduce «tabla +
// operación (+ cambio de estado)» a la acción que hizo el usuario
// («Canceló una reserva») y lista los campos modificados. Función pura: sin
// Flutter, testeable por separado.
import 'models/registro_auditoria.dart';
import '../l10n/idioma_app.dart';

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
            ? textosActuales.audSeRegistro
            : textosActuales.audCreoCuenta;
      case 'ACTIVACION_CUENTA':
        return textosActuales.audActivoCuenta;
    }
  }

  switch (registro.tabla) {
    case 'reserva_orden':
      if (cambioEstado && estadoNuevo == 'CANCELADO') return textosActuales.audCanceloReserva;
      if (cambioEstado && estadoNuevo == 'EMITIDO') return textosActuales.audEmitioOrden;
    case 'turno_semanal':
      if (cambioEstado && '$estadoNuevo'.startsWith('SUSPENDIDO')) {
        return textosActuales.audSuspendioTurno;
      }
      if (cambioEstado && estadoNuevo == 'HABILITADO') return textosActuales.audRehabilitoTurno;
    case 'usuario':
      if (registro.operacion == OperacionAuditoria.modificacion &&
          antes?['activo'] == true &&
          despues?['activo'] == false) {
        return textosActuales.audDioDeBajaUsuario;
      }
      if (registro.operacion == OperacionAuditoria.modificacion &&
          antes?['activo'] == false &&
          despues?['activo'] == true) {
        return textosActuales.audReactivoUsuario;
      }
    case 'pase':
      if (cambioEstado && estadoNuevo == 'CONSUMIDO') return textosActuales.audConsumioPase;
      if (cambioEstado && estadoNuevo == 'EN_USO') return textosActuales.audUsoPase;
      if (cambioEstado && estadoNuevo == 'HABILITADO') return textosActuales.audLiberoPase;
  }

  // Anuncios: las imágenes de la misma operación vienen como cantidad.
  final agregadas = registro.imagenesAgregadas ?? 0;
  final quitadas = registro.imagenesQuitadas ?? 0;
  if (registro.tabla == 'anuncio_imagen') {
    if (agregadas > 0 && quitadas == 0) {
      return textosActuales.audAgregoImagenes(_imagenes(agregadas));
    }
    if (quitadas > 0 && agregadas == 0) {
      return textosActuales.audQuitoImagenes(_imagenes(quitadas));
    }
    if (agregadas > 0 && quitadas > 0) {
      return textosActuales.audCambioImagenes(agregadas, quitadas);
    }
  }
  if (registro.tabla == 'anuncio') {
    if (registro.operacion == OperacionAuditoria.alta && agregadas > 0) {
      return textosActuales.audPublicoConImagenes(_imagenes(agregadas));
    }
    if (registro.operacion == OperacionAuditoria.modificacion &&
        agregadas + quitadas > 0) {
      return textosActuales.audModificoAnuncioImagenes(_imagenes(agregadas), quitadas);
    }
  }

  // Datos personales: distingue si la persona se modificó a sí misma.
  if (registro.operacion == OperacionAuditoria.modificacion &&
      _tablasDeUsuario.contains(registro.tabla)) {
    final propio = _sobreSiMismo(registro);
    if (_soloCambioLaFoto(registro)) {
      final quito = despues?['foto_perfil'] == 'Sin foto';
      return switch ((propio, quito)) {
        (true, true) => textosActuales.audQuitoSuFoto,
        (true, false) => textosActuales.audCambioSuFoto,
        (false, true) => textosActuales.audQuitoFotoOtro,
        (false, false) => textosActuales.audCambioFotoOtro,
      };
    }
    return propio ? textosActuales.audModificoSusDatos : textosActuales.audModificoDatosOtro;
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
    OperacionAuditoria.alta => textosActuales.audCreo,
    OperacionAuditoria.modificacion => textosActuales.audModifico,
    OperacionAuditoria.baja => textosActuales.audElimino,
  };
  return textosActuales.audRegistroDe(verbo, registro.tabla.replaceAll('_', ' '));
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
        ? textosActuales.admSistema
        : textosActuales.audSistemaProceso(_capitalizar(proceso.toLowerCase().replaceAll('_', ' ')));
  }
  return registro.actorNombre ??
      textosActuales.audUsuarioEliminado(registro.usuarioId ?? '?');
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
Map<String, (String, String)> get _referencias => {
  'id_paciente': (textosActuales.rolPaciente, 'usuario'),
  'id_medico': (textosActuales.rolMedico, 'usuario'),
  'id_funcionario': (textosActuales.rolFuncionario, 'usuario'),
  'id_usuario': (textosActuales.admUsuario, 'usuario'),
  'id_especialidad': (textosActuales.comunEspecialidad, 'especialidad'),
  'id_consultorio': (textosActuales.comunConsultorio, 'consultorio'),
  'id_turno': (textosActuales.audTurno, 'turno'),
  'id_reserva': (textosActuales.audReserva, 'reserva'),
  'id_consulta': (textosActuales.audConsulta, 'consulta'),
  'id_pase': (textosActuales.audPase, 'pase'),
  'foto_perfil': (textosActuales.audFotoPerfil, ''),
};

String _valor(Object? valor) => switch (valor) {
  null => '—',
  true => textosActuales.comunSi,
  false => textosActuales.comunNo,
  final String texto when texto.isEmpty => '—',
  _ => '$valor',
};

String _imagenes(int cantidad) => textosActuales.audImagenes(cantidad);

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
Map<String, (String, String, String)> get _acciones => {
  'reserva_orden': (
    textosActuales.audCreoReserva,
    textosActuales.audModificoReserva,
    textosActuales.audEliminoReserva,
  ),
  'consulta': (
    textosActuales.audRegistroConsulta,
    textosActuales.audModificoConsulta,
    textosActuales.audEliminoConsulta,
  ),
  'pase': (textosActuales.audOtorgoPase, textosActuales.audModificoPase, textosActuales.audEliminoPase),
  'usuario': (
    textosActuales.audAltaUsuario,
    textosActuales.audModificoUsuario,
    textosActuales.audEliminoUsuario,
  ),
  'paciente': (
    textosActuales.audRegistroPaciente,
    textosActuales.audModificoPaciente,
    textosActuales.audEliminoPaciente,
  ),
  'medico': (
    textosActuales.audRegistroMedico,
    textosActuales.audModificoMedico,
    textosActuales.audEliminoMedico,
  ),
  'funcionario': (
    textosActuales.audRegistroFuncionario,
    textosActuales.audModificoFuncionario,
    textosActuales.audEliminoFuncionario,
  ),
  'administrador': (
    textosActuales.audRegistroAdministrador,
    textosActuales.audModificoAdministrador,
    textosActuales.audEliminoAdministrador,
  ),
  'especialidad': (
    textosActuales.audCreoEspecialidad,
    textosActuales.audModificoEspecialidad,
    textosActuales.audEliminoEspecialidad,
  ),
  'medico_especialidad': (
    textosActuales.audAsignoEspecialidad,
    textosActuales.audModificoEspecialidadMedico,
    textosActuales.audQuitoEspecialidad,
  ),
  'consultorio': (
    textosActuales.audCreoConsultorio,
    textosActuales.audModificoConsultorio,
    textosActuales.audEliminoConsultorio,
  ),
  'turno_semanal': (textosActuales.audCreoTurno, textosActuales.audModificoTurno, textosActuales.audEliminoTurno),
  'anuncio': (
    textosActuales.audPublicoAnuncio,
    textosActuales.audModificoAnuncio,
    textosActuales.audEliminoAnuncio,
  ),
  'anuncio_imagen': (
    textosActuales.audAgregoImagen,
    textosActuales.audModificoImagen,
    textosActuales.audQuitoImagen,
  ),
  'antecedente_paciente': (
    textosActuales.audAgregoAntecedente,
    textosActuales.audModificoAntecedente,
    textosActuales.audQuitoAntecedente,
  ),
};

/// Nombre del objeto afectado por tabla.
Map<String, String> get _objetos => {
  'reserva_orden': textosActuales.audReserva,
  'consulta': textosActuales.audConsulta,
  'pase': textosActuales.audPase,
  'usuario': textosActuales.admUsuario,
  'paciente': textosActuales.rolPaciente,
  'medico': textosActuales.rolMedico,
  'funcionario': textosActuales.rolFuncionario,
  'administrador': textosActuales.rolAdministrador,
  'especialidad': textosActuales.comunEspecialidad,
  'medico_especialidad': textosActuales.audEspecialidadMedico,
  'consultorio': textosActuales.comunConsultorio,
  'turno_semanal': textosActuales.audTurno,
  'anuncio': textosActuales.audAnuncio,
  'anuncio_imagen': textosActuales.audImagenAnuncio,
  'antecedente_paciente': textosActuales.audEnfermedadAlergia,
};
