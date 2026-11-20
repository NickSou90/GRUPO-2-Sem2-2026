import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../ui/paciente/movil/plataforma_cliente.dart';
import 'notificaciones_push.dart';

/// [ProveedorPush] real: Firebase Cloud Messaging (proyecto
/// `grupo2-sem2-2026`, configurado por `android/app/google-services.json`).
class ProveedorPushFirebase implements ProveedorPush {
  ProveedorPushFirebase(this._mensajeria);

  final FirebaseMessaging _mensajeria;

  @override
  Future<bool> pedirPermiso() async {
    final ajustes = await _mensajeria.requestPermission();
    return ajustes.authorizationStatus == AuthorizationStatus.authorized ||
        ajustes.authorizationStatus == AuthorizationStatus.provisional;
  }

  // getToken/onTokenRefresh están deprecados en favor de register() y
  // onRegistered, pero esos entregan el FID (Firebase Installation ID), no el
  // token de registro. El backend envía con `Message.setToken(...)`
  // (FirebaseMessagingIntegration), que espera el token de registro: si se
  // migra a FID, hay que cambiar los dos lados juntos.

  @override
  // ignore: deprecated_member_use
  Future<String?> obtenerToken() => _mensajeria.getToken();

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenRenovado => _mensajeria.onTokenRefresh;

  @override
  Stream<MensajePush> get mensajesEnPrimerPlano =>
      FirebaseMessaging.onMessage.map(
        (mensaje) => MensajePush(
          titulo: mensaje.notification?.title ?? 'mediSync',
          cuerpo: mensaje.notification?.body ?? '',
        ),
      );
}

/// Inicializa Firebase y devuelve el proveedor SOLO en Android. En la web
/// (y en escritorio, usado para desarrollo) no hay push: devuelve `null`,
/// igual que si la inicialización falla, y la app sigue sin push.
Future<ProveedorPush?> iniciarProveedorPush() async {
  if (!esClienteMovil || defaultTargetPlatform != TargetPlatform.android) {
    return null;
  }
  try {
    await Firebase.initializeApp();
    return ProveedorPushFirebase(FirebaseMessaging.instance);
  } catch (_) {
    return null;
  }
}
