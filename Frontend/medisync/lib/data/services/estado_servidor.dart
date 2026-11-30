import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Espera a que el backend responda antes de mandarle pedidos, y avisa a la
/// interfaz mientras tanto.
///
/// En el plan gratuito de Render el backend se apaga tras 15 minutos sin uso
/// y el primer pedido después tarda hasta unos 2 minutos, más que el timeout
/// normal de [ApiClient] (10 s). Por eso, si pasó demasiado tiempo desde la
/// última respuesta del servidor, antes del pedido real se hace un GET liviano
/// a una ruta pública (`/api/anuncios`) con un timeout largo.
///
/// Se despierta con un GET y no reintentando el pedido real porque un POST
/// que vence por timeout puede igual ejecutarse cuando el servidor arranca:
/// reintentarlo duplicaría, por ejemplo, una reserva.
///
/// Es compartido por todas las instancias de [ApiClient] ([instancia]).
class EstadoServidor {
  EstadoServidor({http.Client? cliente, DateTime Function()? reloj})
    : _cliente = cliente ?? http.Client(),
      _reloj = reloj ?? DateTime.now;

  /// Instancia que usan los [ApiClient] de la app.
  static final EstadoServidor instancia = EstadoServidor();

  /// Pasado este tiempo sin respuestas, el servidor puede estar dormido.
  static const inactividadMaxima = Duration(minutes: 14);

  /// Tiempo máximo que se espera a que el servidor arranque.
  static const esperaMaxima = Duration(minutes: 3);

  /// El aviso solo aparece si el servidor tarda más que esto en responder,
  /// para no mostrarlo en cada arranque con el servidor ya despierto.
  static const demoraAntesDeAvisar = Duration(seconds: 2);

  /// El aviso de "Cargando" aparece si un pedido tarda más que esto, para no
  /// parpadear en las respuestas rápidas.
  static const demoraAntesDeAvisarCarga = Duration(seconds: 1);

  final http.Client _cliente;
  final DateTime Function() _reloj;

  /// `true` mientras se espera que el servidor arranque; la interfaz muestra
  /// el aviso de "Conectando con el servidor".
  final ValueNotifier<bool> conectando = ValueNotifier(false);

  /// `true` mientras algún pedido al backend lleva más de
  /// [demoraAntesDeAvisarCarga] sin respuesta; la interfaz muestra el aviso
  /// de "Cargando".
  final ValueNotifier<bool> cargando = ValueNotifier(false);

  DateTime? _ultimoContacto;
  Future<void>? _despertando;
  int _pedidosEnCurso = 0;
  Timer? _avisoCarga;

  /// Registra que empezó un pedido que el usuario está esperando. Cada
  /// llamada debe cerrarse con [terminarPedido].
  void iniciarPedido() {
    _pedidosEnCurso++;
    _avisoCarga ??= Timer(
      demoraAntesDeAvisarCarga,
      () => cargando.value = true,
    );
  }

  /// Registra que terminó un pedido (con respuesta o con error). Al no quedar
  /// pedidos en curso se oculta el aviso de "Cargando".
  void terminarPedido() {
    if (_pedidosEnCurso == 0) return;
    _pedidosEnCurso--;
    if (_pedidosEnCurso > 0) return;
    _avisoCarga?.cancel();
    _avisoCarga = null;
    cargando.value = false;
  }

  /// Registra que el servidor acaba de responder (con cualquier código).
  void registrarContacto() => _ultimoContacto = _reloj();

  /// Vuelve enseguida si el servidor respondió hace poco; si no, espera a que
  /// responda. Los pedidos simultáneos comparten la misma espera. Nunca lanza
  /// errores: si el servidor no responde, el pedido real informará la falla.
  Future<void> asegurarDespierto(String baseUrl) {
    final ultimo = _ultimoContacto;
    if (ultimo != null && _reloj().difference(ultimo) < inactividadMaxima) {
      return Future.value();
    }
    return _despertando ??= _despertar(
      baseUrl,
    ).whenComplete(() => _despertando = null);
  }

  Future<void> _despertar(String baseUrl) async {
    final aviso = Timer(demoraAntesDeAvisar, () => conectando.value = true);
    try {
      final base = Uri.parse(baseUrl);
      await _cliente
          .get(base.replace(path: '${base.path}/api/anuncios'))
          .timeout(esperaMaxima);
      registrarContacto();
    } on Exception {
      // Sin respuesta: el pedido real se intenta igual y muestra su error.
    } finally {
      aviso.cancel();
      conectando.value = false;
    }
  }
}
