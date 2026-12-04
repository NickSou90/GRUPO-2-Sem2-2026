import '../../l10n/idioma_app.dart';

/// Notificación de la interfaz (campana de la barra): el mismo aviso que el
/// usuario recibe por correo o push. Los avisos de cuenta (activación,
/// recuperación de contraseña) solo dicen que el enlace se envió al correo.
class Notificacion {
  const Notificacion({
    required this.id,
    required this.titulo,
    required this.mensaje,
    required this.fecha,
    required this.leida,
  });

  /// Título cuando el backend no lo trae (notificaciones viejas).
  static String get tituloPorDefecto => textosActuales.domNotificacion;

  final int id;
  final String titulo;
  final String mensaje;

  /// Fecha de envío en hora local.
  final DateTime fecha;
  final bool leida;

  /// `NotificacionDTO` del backend: `{id, titulo, mensaje, fechaEnvio, leida}`.
  factory Notificacion.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final mensaje = json['mensaje'];
    final fecha = DateTime.tryParse('${json['fechaEnvio']}');
    if (id is! num || mensaje is! String || fecha == null) {
      throw const FormatException(
        'El servidor devolvió una notificación inválida.',
      );
    }
    final titulo = json['titulo'];
    return Notificacion(
      id: id.toInt(),
      titulo: titulo is String && titulo.trim().isNotEmpty
          ? titulo
          : tituloPorDefecto,
      mensaje: mensaje,
      fecha: fecha.toLocal(),
      leida: json['leida'] == true,
    );
  }
}
